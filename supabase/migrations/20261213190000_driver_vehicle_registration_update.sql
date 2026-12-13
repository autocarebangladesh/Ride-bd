-- Allow an approved driver to submit a replacement vehicle/registration number.
-- The replacement remains pending until an administrator approves it.
create or replace function public.rbd_request_vehicle_update(
  p_vehicle_type text,
  p_brand text,
  p_model text,
  p_registration_number text,
  p_color text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_role text;
  v_vehicle_id uuid;
  v_registration text := upper(regexp_replace(trim(coalesce(p_registration_number, '')), '\\s+', '', 'g'));
begin
  if v_user is null then
    raise exception 'Login required';
  end if;
  if p_vehicle_type not in ('bike', 'car') then
    raise exception 'Vehicle type must be bike or car';
  end if;
  if length(trim(coalesce(p_brand, ''))) < 2
     or length(trim(coalesce(p_model, ''))) < 1
     or length(v_registration) < 4 then
    raise exception 'Vehicle brand, model and valid registration number are required';
  end if;

  select p.role into v_role
  from public.rbd_profiles p
  where p.id = v_user
  for update;

  if not found or v_role <> 'rider' then
    raise exception 'Approved rider account required';
  end if;

  if exists (
    select 1 from public.rbd_vehicles v
    where v.user_id = v_user and v.approval_status = 'pending'
  ) then
    raise exception 'A vehicle application is already pending admin review';
  end if;

  if exists (
    select 1 from public.rbd_vehicles v
    where upper(regexp_replace(coalesce(v.registration_number, ''), '\\s+', '', 'g')) = v_registration
      and v.approval_status = 'approved'
      and v.user_id <> v_user
  ) then
    raise exception 'This registration number is already linked to another approved vehicle';
  end if;

  insert into public.rbd_vehicles (
    user_id, vehicle_type, brand, model, registration_number, color, approval_status
  ) values (
    v_user, p_vehicle_type, trim(p_brand), trim(p_model), v_registration,
    nullif(trim(coalesce(p_color, '')), ''), 'pending'
  ) returning id into v_vehicle_id;

  insert into public.rbd_notifications(user_id, title, message)
  values (v_user, 'Vehicle update submitted',
    'আপনার নতুন গাড়ির তথ্য ও রেজিস্ট্রেশন নম্বর Admin যাচাইয়ের জন্য জমা হয়েছে। অনুমোদন না হওয়া পর্যন্ত বর্তমান অনুমোদিত গাড়িটি চালু থাকবে।');

  return v_vehicle_id;
end;
$$;

revoke all on function public.rbd_request_vehicle_update(text,text,text,text,text) from public, anon;
grant execute on function public.rbd_request_vehicle_update(text,text,text,text,text) to authenticated;

-- Approving a replacement vehicle automatically retires the previous approved vehicle.
create or replace function public.rbd_review_vehicle(p_vehicle_id uuid, p_decision text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid;
begin
  if not public.rbd_is_admin() then
    raise exception 'Admin access required';
  end if;
  if p_decision not in ('approved', 'rejected') then
    raise exception 'Invalid decision';
  end if;

  select v.user_id into v_user_id
  from public.rbd_vehicles v
  where v.id = p_vehicle_id and v.approval_status = 'pending'
  for update;

  if v_user_id is null then
    raise exception 'Pending vehicle not found';
  end if;

  if p_decision = 'approved' then
    update public.rbd_vehicles
    set approval_status = 'rejected'
    where user_id = v_user_id
      and approval_status = 'approved'
      and id <> p_vehicle_id;
  end if;

  update public.rbd_vehicles
  set approval_status = p_decision
  where id = p_vehicle_id;

  insert into public.rbd_notifications(user_id, title, message)
  values (
    v_user_id,
    'Vehicle Review',
    case when p_decision = 'approved'
      then 'আপনার নতুন গাড়ি ও রেজিস্ট্রেশন নম্বর অনুমোদিত হয়েছে।'
      else 'আপনার গাড়ির আবেদন অনুমোদিত হয়নি। Admin-এর সঙ্গে যোগাযোগ করুন।'
    end
  );
end;
$$;

revoke all on function public.rbd_review_vehicle(uuid,text) from public, anon;
grant execute on function public.rbd_review_vehicle(uuid,text) to authenticated;
