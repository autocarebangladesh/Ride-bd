-- Cap all Ride BD rewards and weekly driver bonuses to a configurable share of platform commission.
-- Default 30% of commission; Admin may configure 0-50%.

do $$
declare
  v_def text;
  v_save text;
begin
  select pg_get_functiondef('public.rbd_process_completed_ride_rewards_v1()'::regprocedure) into v_def;
  v_def := replace(v_def,
    'v_available := greatest(v_week_commission-v_week_rewards,0);',
    'v_available := greatest(v_week_commission * coalesce((v_settings->>''rewards_budget_percent_of_commission'')::numeric,30) / 100 - v_week_rewards,0);');
  if v_def not like '%rewards_budget_percent_of_commission%' then
    raise exception 'Could not update Ride BD reward budget trigger safely';
  end if;
  execute v_def;

  select pg_get_functiondef('public.rbd_admin_save_rewards_settings_v1(jsonb)'::regprocedure) into v_save;
  if position('rewards_budget_percent_of_commission' in v_save)=0 then
    v_save := replace(v_save,
      'if (p_settings->>''customer_monthly_cap'')::numeric not between 0 and 100000 then',
      'if coalesce((p_settings->>''rewards_budget_percent_of_commission'')::numeric,30) not between 0 and 50 then raise exception ''Rewards budget must be between 0 and 50 percent of commission''; end if;' || chr(10) ||
      '  if (p_settings->>''customer_monthly_cap'')::numeric not between 0 and 100000 then');
    v_save := replace(v_save,
      '''customer_monthly_cap'', (p_settings->>''customer_monthly_cap'')::numeric,',
      '''customer_monthly_cap'', (p_settings->>''customer_monthly_cap'')::numeric,' || chr(10) ||
      '    ''rewards_budget_percent_of_commission'', coalesce((p_settings->>''rewards_budget_percent_of_commission'')::numeric,30),');
    if v_save not like '%rewards_budget_percent_of_commission%' then
      raise exception 'Could not update Ride BD Admin reward settings safely';
    end if;
    execute v_save;
  end if;
end $$;

update public.rbd_app_settings
set setting_value=jsonb_set(setting_value,'{rewards_budget_percent_of_commission}',
  coalesce(setting_value->'rewards_budget_percent_of_commission','30'::jsonb),true),
  updated_at=now()
where setting_key='rewards_offer';
