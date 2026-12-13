create or replace function public.rbd_my_rewards_v1()
returns jsonb
language plpgsql
security invoker
set search_path = ''
stable
as $$
declare
  v_user uuid := auth.uid();
  v_week date := date_trunc('week', now() at time zone 'Asia/Dhaka')::date;
  v_result jsonb;
begin
  if v_user is null then raise exception 'Login required'; end if;
  select jsonb_build_object(
    'wallet_balance', coalesce(sum(amount) filter (where reward_type='customer_cashback' and status='available'),0),
    'customer_rewards_total', coalesce(sum(amount) filter (where reward_type='customer_cashback'),0),
    'driver_bonus_pending', coalesce(sum(amount) filter (where reward_type='driver_weekly_bonus' and status in ('pending','approved')),0),
    'driver_bonus_paid', coalesce(sum(amount) filter (where reward_type='driver_weekly_bonus' and status='paid'),0),
    'this_week_bonus', coalesce(sum(amount) filter (where reward_type='driver_weekly_bonus' and week_start=v_week),0),
    'this_week_bonus_status', coalesce(max(status) filter (where reward_type='driver_weekly_bonus' and week_start=v_week),'not_qualified')
  ) into v_result from public.rbd_reward_ledger where user_id=v_user;
  return coalesce(v_result,'{}'::jsonb);
end;
$$;
revoke all on function public.rbd_my_rewards_v1() from public, anon;
grant execute on function public.rbd_my_rewards_v1() to authenticated;
