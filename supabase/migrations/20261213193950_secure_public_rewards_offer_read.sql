drop policy if exists "Public can read rewards offer settings" on public.rbd_app_settings;
create policy "Public can read rewards offer settings"
on public.rbd_app_settings for select to anon, authenticated
using (setting_key='rewards_offer');
grant select on public.rbd_app_settings to anon, authenticated;

create or replace function public.rbd_get_rewards_offer_v1()
returns jsonb
language sql
security invoker
set search_path = ''
stable
as $$
  select coalesce(setting_value, '{}'::jsonb)
  from public.rbd_app_settings
  where setting_key='rewards_offer';
$$;
revoke all on function public.rbd_get_rewards_offer_v1() from public;
grant execute on function public.rbd_get_rewards_offer_v1() to anon, authenticated;
