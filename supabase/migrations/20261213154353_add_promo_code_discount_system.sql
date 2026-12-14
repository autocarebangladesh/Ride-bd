begin;

alter table public.rbd_rides
  add column if not exists original_fare numeric,
  add column if not exists discount_amount numeric not null default 0,
  add column if not exists promo_code text;

create table if not exists public.rbd_promo_codes (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  discount_type text not null check (discount_type in ('fixed','percent')),
  discount_value numeric not null check (discount_value > 0),
  max_discount numeric,
  minimum_fare numeric not null default 0 check (minimum_fare >= 0),
  starts_at timestamptz,
  ends_at timestamptz,
  usage_limit integer,
  per_user_limit integer not null default 1 check (per_user_limit > 0),
  is_active boolean not null default true,
  created_by uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (max_discount is null or max_discount >= 0),
  check (usage_limit is null or usage_limit > 0),
  check (discount_type <> 'percent' or discount_value <= 100),
  check (ends_at is null or starts_at is null or ends_at > starts_at)
);

create table if not exists public.rbd_promo_redemptions (
  id uuid primary key default gen_random_uuid(),
  promo_id uuid not null references public.rbd_promo_codes(id),
  customer_user_id uuid not null references public.rbd_profiles(id),
  ride_id uuid not null unique references public.rbd_rides(id),
  original_fare numeric not null check (original_fare >= 0),
  discount_amount numeric not null check (discount_amount >= 0),
  final_fare numeric not null check (final_fare >= 0),
  created_at timestamptz not null default now()
);

create index if not exists rbd_promo_redemptions_promo_idx on public.rbd_promo_redemptions(promo_id, created_at);
create index if not exists rbd_promo_redemptions_customer_idx on public.rbd_promo_redemptions(customer_user_id, promo_id);

alter table public.rbd_promo_codes enable row level security;
alter table public.rbd_promo_redemptions enable row level security;

create or replace function public.rbd_admin_list_promo_codes()
returns table(
  id uuid, code text, discount_type text, discount_value numeric,
  max_discount numeric, minimum_fare numeric, starts_at timestamptz,
  ends_at timestamptz, usage_limit integer, per_user_limit integer,
  is_active boolean, total_uses bigint
)
language plpgsql security definer set search_path = ''
as $$
begin
  if not exists (select 1 from public.rbd_profiles p where p.id=auth.uid() and p.role='admin') then
    raise exception 'Admin access required';
  end if;
  return query
  select c.id,c.code,c.discount_type,c.discount_value,c.max_discount,c.minimum_fare,
         c.starts_at,c.ends_at,c.usage_limit,c.per_user_limit,c.is_active,count(r.id)::bigint
  from public.rbd_promo_codes c
  left join public.rbd_promo_redemptions r on r.promo_id=c.id
  group by c.id order by c.created_at desc;
end;
$$;

create or replace function public.rbd_admin_upsert_promo_code(
  p_code text, p_discount_type text, p_discount_value numeric,
  p_max_discount numeric default null, p_minimum_fare numeric default 0,
  p_usage_limit integer default null, p_per_user_limit integer default 1,
  p_starts_at timestamptz default null, p_ends_at timestamptz default null,
  p_is_active boolean default true
)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_id uuid; v_code text;
begin
  if not exists (select 1 from public.rbd_profiles p where p.id=auth.uid() and p.role='admin') then
    raise exception 'Admin access required';
  end if;
  v_code := upper(trim(coalesce(p_code,'')));
  if length(v_code)<3 or length(v_code)>32 or v_code !~ '^[A-Z0-9_-]+$' then
    raise exception 'Promo code must be 3-32 characters (A-Z, 0-9, _ or -)';
  end if;
  if p_discount_type not in ('fixed','percent') or p_discount_value<=0 then
    raise exception 'Invalid discount settings';
  end if;
  if p_discount_type='percent' and p_discount_value>100 then
    raise exception 'Percentage discount cannot exceed 100';
  end if;
  if coalesce(p_minimum_fare,0)<0 or (p_max_discount is not null and p_max_discount<0)
     or (p_usage_limit is not null and p_usage_limit<1) or coalesce(p_per_user_limit,1)<1
     or (p_starts_at is not null and p_ends_at is not null and p_ends_at<=p_starts_at) then
    raise exception 'Invalid promo limits or dates';
  end if;
  insert into public.rbd_promo_codes(
    code,discount_type,discount_value,max_discount,minimum_fare,usage_limit,
    per_user_limit,starts_at,ends_at,is_active,created_by,updated_at
  ) values (
    v_code,p_discount_type,p_discount_value,p_max_discount,coalesce(p_minimum_fare,0),
    p_usage_limit,coalesce(p_per_user_limit,1),p_starts_at,p_ends_at,p_is_active,auth.uid(),now()
  )
  on conflict(code) do update set
    discount_type=excluded.discount_type, discount_value=excluded.discount_value,
    max_discount=excluded.max_discount, minimum_fare=excluded.minimum_fare,
    usage_limit=excluded.usage_limit, per_user_limit=excluded.per_user_limit,
    starts_at=excluded.starts_at, ends_at=excluded.ends_at,
    is_active=excluded.is_active, updated_at=now()
  returning id into v_id;
  return v_id;
end;
$$;

create or replace function public.rbd_apply_promo_to_ride(
  p_ride_id uuid, p_customer_id uuid, p_code text, p_original_fare numeric
)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  v_ride public.rbd_rides%rowtype;
  v_promo public.rbd_promo_codes%rowtype;
  v_uses bigint; v_user_uses bigint; v_discount numeric; v_final numeric;
  v_code text := upper(trim(coalesce(p_code,'')));
begin
  select * into v_ride from public.rbd_rides
   where id=p_ride_id and customer_user_id=p_customer_id for update;
  if not found then raise exception 'Ride not found for customer'; end if;
  if p_original_fare is null or p_original_fare<0 then raise exception 'Invalid original fare'; end if;
  select * into v_promo from public.rbd_promo_codes where code=v_code for update;
  if not found then raise exception 'Promo code is invalid'; end if;
  if not v_promo.is_active then raise exception 'Promo code is inactive'; end if;
  if v_promo.starts_at is not null and now()<v_promo.starts_at then raise exception 'Promo code is not active yet'; end if;
  if v_promo.ends_at is not null and now()>=v_promo.ends_at then raise exception 'Promo code has expired'; end if;
  if p_original_fare<v_promo.minimum_fare then raise exception 'Minimum fare for this promo is not met'; end if;
  select count(*) into v_uses from public.rbd_promo_redemptions where promo_id=v_promo.id;
  if v_promo.usage_limit is not null and v_uses>=v_promo.usage_limit then raise exception 'Promo code usage limit reached'; end if;
  select count(*) into v_user_uses from public.rbd_promo_redemptions
   where promo_id=v_promo.id and customer_user_id=p_customer_id;
  if v_user_uses>=v_promo.per_user_limit then raise exception 'You have already used this promo code'; end if;
  if v_promo.discount_type='percent' then
    v_discount:=round(p_original_fare*v_promo.discount_value/100,2);
  else
    v_discount:=v_promo.discount_value;
  end if;
  if v_promo.max_discount is not null then v_discount:=least(v_discount,v_promo.max_discount); end if;
  v_discount:=least(p_original_fare,greatest(0,v_discount));
  v_final:=greatest(0,round(p_original_fare-v_discount,2));
  insert into public.rbd_promo_redemptions(
    promo_id,customer_user_id,ride_id,original_fare,discount_amount,final_fare
  ) values (v_promo.id,p_customer_id,p_ride_id,p_original_fare,v_discount,v_final);
  update public.rbd_rides set original_fare=p_original_fare,discount_amount=v_discount,
    promo_code=v_code,estimated_fare=v_final where id=p_ride_id;
  return jsonb_build_object('promo_code',v_code,'original_fare',p_original_fare,
    'discount_amount',v_discount,'final_fare',v_final);
end;
$$;

revoke all on public.rbd_promo_codes from anon, authenticated;
revoke all on public.rbd_promo_redemptions from anon, authenticated;
revoke all on function public.rbd_admin_list_promo_codes() from public, anon;
revoke all on function public.rbd_admin_upsert_promo_code(text,text,numeric,numeric,numeric,integer,integer,timestamptz,timestamptz,boolean) from public, anon;
revoke all on function public.rbd_apply_promo_to_ride(uuid,uuid,text,numeric) from public, anon, authenticated;
grant execute on function public.rbd_admin_list_promo_codes() to authenticated;
grant execute on function public.rbd_admin_upsert_promo_code(text,text,numeric,numeric,numeric,integer,integer,timestamptz,timestamptz,boolean) to authenticated;
grant execute on function public.rbd_apply_promo_to_ride(uuid,uuid,text,numeric) to service_role;

commit;
