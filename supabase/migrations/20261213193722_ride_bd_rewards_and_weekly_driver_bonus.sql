create table if not exists public.rbd_reward_ledger (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.rbd_profiles(id) on delete restrict,
  reward_type text not null check (reward_type in ('customer_cashback','driver_weekly_bonus')),
  amount numeric(12,2) not null check (amount > 0),
  status text not null default 'available' check (status in ('available','pending','approved','paid')),
  ride_id uuid null references public.rbd_rides(id) on delete restrict,
  week_start date null,
  description text not null default '',
  created_at timestamptz not null default now(),
  reviewed_by uuid null references public.rbd_profiles(id),
  reviewed_at timestamptz null
);
create unique index if not exists rbd_reward_customer_ride_unique
  on public.rbd_reward_ledger(user_id, ride_id, reward_type)
  where reward_type='customer_cashback' and ride_id is not null;
create unique index if not exists rbd_reward_driver_week_unique
  on public.rbd_reward_ledger(user_id, week_start, reward_type)
  where reward_type='driver_weekly_bonus';
create index if not exists rbd_reward_user_created_idx on public.rbd_reward_ledger(user_id,created_at desc);
create index if not exists rbd_reward_week_type_idx on public.rbd_reward_ledger(week_start,reward_type);
alter table public.rbd_reward_ledger enable row level security;
revoke all on public.rbd_reward_ledger from anon,authenticated;
grant select on public.rbd_reward_ledger to authenticated;
drop policy if exists "Users read own Ride BD rewards" on public.rbd_reward_ledger;
create policy "Users read own Ride BD rewards" on public.rbd_reward_ledger
  for select to authenticated using(user_id=(select auth.uid()));

insert into public.rbd_app_settings(setting_key,setting_value)
values('rewards_offer',jsonb_build_object(
  'enabled',false,'customer_enabled',true,'driver_enabled',true,
  'customer_reward_percent',1,'customer_monthly_cap',100,
  'driver_weekly_tiers',jsonb_build_array(
    jsonb_build_object('rides',50,'bonus',200),
    jsonb_build_object('rides',100,'bonus',500),
    jsonb_build_object('rides',150,'bonus',900)
  ),'updated_at',now()
)) on conflict(setting_key) do nothing;

create or replace function public.rbd_get_rewards_offer_v1()
returns jsonb language sql security definer set search_path='' stable
as $$
  select coalesce(setting_value,'{}'::jsonb) from public.rbd_app_settings where setting_key='rewards_offer';
$$;

create or replace function public.rbd_my_rewards_v1()
returns jsonb language plpgsql security definer set search_path='' stable
as $$
declare v_user uuid:=auth.uid(); v_week date:=date_trunc('week',now() at time zone 'Asia/Dhaka')::date; v_result jsonb;
begin
  if v_user is null then raise exception 'Login required'; end if;
  select jsonb_build_object(
    'wallet_balance',coalesce(sum(amount) filter(where reward_type='customer_cashback' and status='available'),0),
    'customer_rewards_total',coalesce(sum(amount) filter(where reward_type='customer_cashback'),0),
    'driver_bonus_pending',coalesce(sum(amount) filter(where reward_type='driver_weekly_bonus' and status in ('pending','approved')),0),
    'driver_bonus_paid',coalesce(sum(amount) filter(where reward_type='driver_weekly_bonus' and status='paid'),0),
    'this_week_bonus',coalesce(sum(amount) filter(where reward_type='driver_weekly_bonus' and week_start=v_week),0),
    'this_week_bonus_status',coalesce(max(status) filter(where reward_type='driver_weekly_bonus' and week_start=v_week),'not_qualified')
  ) into v_result from public.rbd_reward_ledger where user_id=v_user;
  return coalesce(v_result,'{}'::jsonb);
end;
$$;

create or replace function public.rbd_admin_save_rewards_settings_v1(p_settings jsonb)
returns jsonb language plpgsql security definer set search_path=''
as $$
declare v_old jsonb; v_new jsonb; v_tiers jsonb;
begin
  if not public.rbd_is_admin() then raise exception 'Admin permission required'; end if;
  if jsonb_typeof(p_settings)<>'object' then raise exception 'Settings must be an object'; end if;
  v_tiers:=p_settings->'driver_weekly_tiers';
  if v_tiers is null or jsonb_typeof(v_tiers)<>'array' or jsonb_array_length(v_tiers)<1 then
    raise exception 'At least one weekly driver bonus tier is required';
  end if;
  if exists(select 1 from jsonb_array_elements(v_tiers) t
    where coalesce((t->>'rides')::int,0)<1 or coalesce((t->>'bonus')::numeric,0)<0) then
    raise exception 'Invalid weekly bonus tier';
  end if;
  if (p_settings->>'customer_reward_percent')::numeric not between 0 and 10 then
    raise exception 'Customer reward percentage must be between 0 and 10';
  end if;
  if (p_settings->>'customer_monthly_cap')::numeric not between 0 and 100000 then
    raise exception 'Customer monthly cap is invalid';
  end if;
  select setting_value into v_old from public.rbd_app_settings where setting_key='rewards_offer' for update;
  v_new:=coalesce(v_old,'{}'::jsonb)||jsonb_build_object(
    'enabled',coalesce((p_settings->>'enabled')::boolean,false),
    'customer_enabled',coalesce((p_settings->>'customer_enabled')::boolean,true),
    'driver_enabled',coalesce((p_settings->>'driver_enabled')::boolean,true),
    'customer_reward_percent',(p_settings->>'customer_reward_percent')::numeric,
    'customer_monthly_cap',(p_settings->>'customer_monthly_cap')::numeric,
    'driver_weekly_tiers',v_tiers,'updated_at',now()
  );
  insert into public.rbd_app_settings(setting_key,setting_value,updated_at)
  values('rewards_offer',v_new,now())
  on conflict(setting_key) do update set setting_value=excluded.setting_value,updated_at=now();
  return v_new;
end;
$$;

create or replace function public.rbd_admin_rewards_overview_v1()
returns jsonb language plpgsql security definer set search_path='' stable
as $$
declare v_settings jsonb; v_result jsonb;
begin
  if not public.rbd_is_admin() then raise exception 'Admin permission required'; end if;
  select coalesce(setting_value,'{}'::jsonb) into v_settings from public.rbd_app_settings where setting_key='rewards_offer';
  select jsonb_build_object(
    'settings',coalesce(v_settings,'{}'::jsonb),
    'customer_reward_total',coalesce(sum(amount) filter(where reward_type='customer_cashback'),0),
    'driver_bonus_pending',coalesce(sum(amount) filter(where reward_type='driver_weekly_bonus' and status in ('pending','approved')),0),
    'driver_bonus_paid',coalesce(sum(amount) filter(where reward_type='driver_weekly_bonus' and status='paid'),0),
    'pending_items',coalesce((
      select jsonb_agg(x order by (x->>'created_at') desc) from (
        select jsonb_build_object('id',l.id,'user_id',l.user_id,'full_name',p.full_name,
          'phone',p.phone,'amount',l.amount,'status',l.status,'reward_type',l.reward_type,
          'week_start',l.week_start,'description',l.description,'created_at',l.created_at) x
        from public.rbd_reward_ledger l left join public.rbd_profiles p on p.id=l.user_id
        where l.reward_type='driver_weekly_bonus' order by l.created_at desc limit 100
      ) q
    ),'[]'::jsonb)
  ) into v_result from public.rbd_reward_ledger;
  return v_result;
end;
$$;

create or replace function public.rbd_admin_update_reward_payout_v1(p_reward_id uuid,p_status text)
returns boolean language plpgsql security definer set search_path=''
as $$
declare v_user uuid; v_amount numeric;
begin
  if not public.rbd_is_admin() then raise exception 'Admin permission required'; end if;
  if p_status not in ('approved','paid') then raise exception 'Status must be approved or paid'; end if;
  update public.rbd_reward_ledger set status=p_status,reviewed_by=auth.uid(),reviewed_at=now()
  where id=p_reward_id and reward_type='driver_weekly_bonus'
    and ((p_status='approved' and status='pending') or (p_status='paid' and status in ('pending','approved')))
  returning user_id,amount into v_user,v_amount;
  if not found then raise exception 'Pending driver bonus not found'; end if;
  insert into public.rbd_notifications(user_id,title,message)
  values(v_user,'Ride BD সাপ্তাহিক বোনাস',
    case when p_status='approved' then 'আপনার সাপ্তাহিক বোনাস ৳'||v_amount||' অনুমোদিত হয়েছে।'
    else 'আপনার সাপ্তাহিক বোনাস ৳'||v_amount||' Paid হিসেবে চিহ্নিত হয়েছে।' end);
  return true;
end;
$$;

create or replace function public.rbd_process_completed_ride_rewards_v1()
returns trigger language plpgsql security definer set search_path=''
as $$
declare
  v_ride public.rbd_rides%rowtype; v_settings jsonb; v_week date; v_month_start date;
  v_percent numeric; v_cap numeric; v_month_used numeric; v_cashback numeric;
  v_week_commission numeric; v_week_rewards numeric; v_available numeric;
  v_week_rides integer; v_target_bonus numeric; v_existing_bonus numeric; v_bonus_id uuid;
begin
  select * into v_ride from public.rbd_rides where id=new.ride_id;
  if not found or v_ride.status<>'completed' then return new; end if;
  select coalesce(setting_value,'{}'::jsonb) into v_settings from public.rbd_app_settings where setting_key='rewards_offer';
  if coalesce((v_settings->>'enabled')::boolean,false) is false then return new; end if;
  v_week:=date_trunc('week',new.created_at at time zone 'Asia/Dhaka')::date;
  v_month_start:=date_trunc('month',new.created_at at time zone 'Asia/Dhaka')::date;

  if coalesce((v_settings->>'customer_enabled')::boolean,true) and v_ride.customer_user_id is not null then
    perform 1 from public.rbd_profiles where id=v_ride.customer_user_id for update;
    v_percent:=coalesce((v_settings->>'customer_reward_percent')::numeric,1);
    v_cap:=coalesce((v_settings->>'customer_monthly_cap')::numeric,100);
    select coalesce(sum(amount),0) into v_month_used from public.rbd_reward_ledger
      where user_id=v_ride.customer_user_id and reward_type='customer_cashback'
      and created_at >= (v_month_start::timestamp at time zone 'Asia/Dhaka')
      and created_at < ((v_month_start+interval '1 month')::timestamp at time zone 'Asia/Dhaka');
    v_cashback:=least(round(new.gross_fare*v_percent/100,2),greatest(v_cap-v_month_used,0));
    select coalesce(sum(commission_amount),0) into v_week_commission from public.rbd_rider_earnings
      where created_at >= (v_week::timestamp at time zone 'Asia/Dhaka')
      and created_at < ((v_week+7)::timestamp at time zone 'Asia/Dhaka');
    select coalesce(sum(amount),0) into v_week_rewards from public.rbd_reward_ledger where week_start=v_week;
    v_available:=greatest(v_week_commission-v_week_rewards,0);
    v_cashback:=least(v_cashback,v_available);
    if v_cashback>0 then
      insert into public.rbd_reward_ledger(user_id,reward_type,amount,status,ride_id,week_start,description)
      values(v_ride.customer_user_id,'customer_cashback',v_cashback,'available',new.ride_id,v_week,'সম্পন্ন রাইডের রিওয়ার্ড')
      on conflict do nothing;
      if found then insert into public.rbd_notifications(user_id,title,message)
        values(v_ride.customer_user_id,'Ride BD Reward','আপনার অ্যাপ ব্যালেন্সে ৳'||v_cashback||' রিওয়ার্ড যোগ হয়েছে।'); end if;
    end if;
  end if;

  if coalesce((v_settings->>'driver_enabled')::boolean,true) and new.rider_user_id is not null then
    perform 1 from public.rbd_profiles where id=new.rider_user_id for update;
    select count(*)::int into v_week_rides from public.rbd_rider_earnings e
      where e.rider_user_id=new.rider_user_id
      and e.created_at >= (v_week::timestamp at time zone 'Asia/Dhaka')
      and e.created_at < ((v_week+7)::timestamp at time zone 'Asia/Dhaka');
    select coalesce((t->>'bonus')::numeric,0) into v_target_bonus
      from jsonb_array_elements(coalesce(v_settings->'driver_weekly_tiers','[]'::jsonb)) t
      where (t->>'rides')::int<=v_week_rides order by (t->>'rides')::int desc limit 1;
    v_target_bonus:=coalesce(v_target_bonus,0);
    if v_target_bonus>0 then
      select id,amount into v_bonus_id,v_existing_bonus from public.rbd_reward_ledger
        where user_id=new.rider_user_id and reward_type='driver_weekly_bonus' and week_start=v_week for update;
      v_existing_bonus:=coalesce(v_existing_bonus,0);
      if v_target_bonus>v_existing_bonus then
        select coalesce(sum(commission_amount),0) into v_week_commission from public.rbd_rider_earnings
          where created_at >= (v_week::timestamp at time zone 'Asia/Dhaka')
          and created_at < ((v_week+7)::timestamp at time zone 'Asia/Dhaka');
        select coalesce(sum(amount),0) into v_week_rewards from public.rbd_reward_ledger where week_start=v_week;
        v_available:=greatest(v_week_commission-v_week_rewards,0);
        if v_target_bonus-v_existing_bonus<=v_available then
          if v_bonus_id is null then
            insert into public.rbd_reward_ledger(user_id,reward_type,amount,status,week_start,description)
            values(new.rider_user_id,'driver_weekly_bonus',v_target_bonus,'pending',v_week,'সাপ্তাহিক সম্পন্ন রাইড: '||v_week_rides)
            returning id into v_bonus_id;
          elsif exists(select 1 from public.rbd_reward_ledger where id=v_bonus_id and status='pending') then
            update public.rbd_reward_ledger set amount=v_target_bonus,description='সাপ্তাহিক সম্পন্ন রাইড: '||v_week_rides where id=v_bonus_id;
          end if;
          insert into public.rbd_notifications(user_id,title,message)
          values(new.rider_user_id,'সাপ্তাহিক ড্রাইভার বোনাস',
            'আপনি এই সপ্তাহে '||v_week_rides||'টি রাইড সম্পন্ন করেছেন। সম্ভাব্য বোনাস ৳'||v_target_bonus||' (Admin অনুমোদন সাপেক্ষে)।');
        end if;
      end if;
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists rbd_completed_ride_rewards on public.rbd_rider_earnings;
create trigger rbd_completed_ride_rewards after insert on public.rbd_rider_earnings
for each row execute function public.rbd_process_completed_ride_rewards_v1();

revoke all on function public.rbd_get_rewards_offer_v1() from public;
revoke all on function public.rbd_my_rewards_v1() from public;
revoke all on function public.rbd_admin_save_rewards_settings_v1(jsonb) from public;
revoke all on function public.rbd_admin_rewards_overview_v1() from public;
revoke all on function public.rbd_admin_update_reward_payout_v1(uuid,text) from public;
revoke all on function public.rbd_process_completed_ride_rewards_v1() from public;
grant execute on function public.rbd_get_rewards_offer_v1() to anon,authenticated;
grant execute on function public.rbd_my_rewards_v1() to authenticated;
grant execute on function public.rbd_admin_save_rewards_settings_v1(jsonb) to authenticated;
grant execute on function public.rbd_admin_rewards_overview_v1() to authenticated;
grant execute on function public.rbd_admin_update_reward_payout_v1(uuid,text) to authenticated;
