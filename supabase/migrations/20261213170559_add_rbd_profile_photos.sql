alter table public.rbd_profiles
  add column if not exists avatar_path text;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('rbd-profile-photos', 'rbd-profile-photos', false, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update
set public = false,
    file_size_limit = 5242880,
    allowed_mime_types = array['image/jpeg','image/png','image/webp'];

do $$
begin
  if not exists (select 1 from pg_policies where schemaname='storage' and tablename='objects' and policyname='rbd_profile_photos_insert_own') then
    create policy rbd_profile_photos_insert_own on storage.objects
      for insert to authenticated
      with check (bucket_id='rbd-profile-photos' and (storage.foldername(name))[1]=(select auth.uid())::text);
  end if;
  if not exists (select 1 from pg_policies where schemaname='storage' and tablename='objects' and policyname='rbd_profile_photos_select_own_or_admin') then
    create policy rbd_profile_photos_select_own_or_admin on storage.objects
      for select to authenticated
      using (bucket_id='rbd-profile-photos' and ((storage.foldername(name))[1]=(select auth.uid())::text or public.rbd_is_admin()));
  end if;
  if not exists (select 1 from pg_policies where schemaname='storage' and tablename='objects' and policyname='rbd_profile_photos_update_own') then
    create policy rbd_profile_photos_update_own on storage.objects
      for update to authenticated
      using (bucket_id='rbd-profile-photos' and (storage.foldername(name))[1]=(select auth.uid())::text)
      with check (bucket_id='rbd-profile-photos' and (storage.foldername(name))[1]=(select auth.uid())::text);
  end if;
  if not exists (select 1 from pg_policies where schemaname='storage' and tablename='objects' and policyname='rbd_profile_photos_delete_own') then
    create policy rbd_profile_photos_delete_own on storage.objects
      for delete to authenticated
      using (bucket_id='rbd-profile-photos' and (storage.foldername(name))[1]=(select auth.uid())::text);
  end if;
end $$;
