-- Ride BD direct sponsor advertising: campaign inventory, reporting and admin controls.
create table if not exists public.rbd_ad_campaigns (
  id uuid primary key default gen_random_uuid(),
  sponsor_name text not null,
  title text not null,
  description text,
  image_url text,
  target_url text,
  placement text not null default 'home_banner' check (placement in ('home_banner','offers','driver_dashboard')),
  audience text not null default 'both' check (audience in ('customer','driver','both')),
  package_name text not null default 'monthly_banner' check (package_name in ('monthly_banner','premium_banner','main_sponsor','campaign')),
  contract_amount numeric(12,2) not null default 0 check (contract_amount >= 0),
  payment_status text not null default 'pending' check (payment_status in ('pending','partial','paid')),
  starts_at timestamptz not null default now(),
  ends_at timestamptz not null,
  is_active boolean not null default false,
  impressions bigint not null default 0,
  clicks bigint not null default 0,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint rbd_ad_dates_valid check (ends_at > starts_at)
);
create index if not exists rbd_ad_campaigns_live_idx on public.rbd_ad_campaigns (is_active, starts_at, ends_at, audience, placement);
alter table public.rbd_ad_campaigns enable row level security;
grant select on public.rbd_ad_campaigns to anon, authenticated;
grant insert, update, delete, select on public.rbd_ad_campaigns to authenticated;
drop policy if exists "Public can view live Ride BD ads" on public.rbd_ad_campaigns;
create policy "Public can view live Ride BD ads" on public.rbd_ad_campaigns for select to anon, authenticated
using (is_active = true and now() >= starts_at and now() < ends_at);
drop policy if exists "Ride BD admins manage ad campaigns" on public.rbd_ad_campaigns;
create policy "Ride BD admins manage ad campaigns" on public.rbd_ad_campaigns for all to authenticated
using (public.rbd_is_admin()) with check (public.rbd_is_admin());
create or replace function public.rbd_record_ad_event_v1(p_ad_id uuid, p_event text)
returns void language plpgsql security definer set search_path = '' as $
begin
  if p_event not in ('impression','click') then raise exception 'Invalid ad event'; end if;
  update public.rbd_ad_campaigns
  set impressions = impressions + case when p_event = 'impression' then 1 else 0 end,
      clicks = clicks + case when p_event = 'click' then 1 else 0 end, updated_at = now()
  where id = p_ad_id and is_active = true and now() >= starts_at and now() < ends_at;
end;
$$;
revoke all on function public.rbd_record_ad_event_v1(uuid,text) from public, authenticated;
grant execute on function public.rbd_record_ad_event_v1(uuid,text) to anon, authenticated;
comment on table public.rbd_ad_campaigns is 'Ride BD paid sponsor campaigns; only live active ads are publicly readable.';
