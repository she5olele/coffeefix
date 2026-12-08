-- CoffeeFix — 0004 storage
-- Private buckets; files are served through short-lived signed URLs.
-- Path convention: <bucket>/<owner id>/<random file name>
--   request-media/<request_id>/...         customer photos and videos, chat attachments
--   job-photos/<request_id>/...            technician before/after photos
--   technician-documents/<technician_id>/... ID and certificates (technician + admins only)
--   public-assets/...                      logo and site images (public, admin-managed)

create or replace function public.safe_uuid(p text) returns uuid
language plpgsql immutable as $$
begin
  return p::uuid;
exception when others then
  return null;
end $$;
grant execute on function public.safe_uuid(text) to anon, authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('request-media', 'request-media', false, 52428800,
   array['image/jpeg','image/png','image/webp','image/heic','video/mp4','video/quicktime','video/webm']),
  ('job-photos', 'job-photos', false, 10485760,
   array['image/jpeg','image/png','image/webp','image/heic']),
  ('technician-documents', 'technician-documents', false, 10485760,
   array['application/pdf','image/jpeg','image/png','image/webp']),
  ('public-assets', 'public-assets', true, 5242880,
   array['image/jpeg','image/png','image/webp','image/svg+xml'])
on conflict (id) do update set public = excluded.public, file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- request-media
create policy request_media_read on storage.objects for select to authenticated
  using (bucket_id = 'request-media'
         and public.can_view_request(public.safe_uuid((storage.foldername(name))[1])));
create policy request_media_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'request-media'
              and public.is_request_participant(public.safe_uuid((storage.foldername(name))[1])));

-- job-photos
create policy job_photos_read on storage.objects for select to authenticated
  using (bucket_id = 'job-photos'
         and public.is_request_participant(public.safe_uuid((storage.foldername(name))[1])));
create policy job_photos_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'job-photos'
              and public.tech_is_assigned(public.safe_uuid((storage.foldername(name))[1])));

-- technician-documents
create policy tech_documents_read on storage.objects for select to authenticated
  using (bucket_id = 'technician-documents'
         and (public.is_admin()
              or public.safe_uuid((storage.foldername(name))[1]) in (select public.managed_technician_ids())));
create policy tech_documents_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'technician-documents'
              and public.safe_uuid((storage.foldername(name))[1]) in (select public.managed_technician_ids()));

-- public-assets
create policy public_assets_admin_write on storage.objects for insert to authenticated
  with check (bucket_id = 'public-assets' and public.is_admin());
create policy public_assets_admin_update on storage.objects for update to authenticated
  using (bucket_id = 'public-assets' and public.is_admin());
create policy public_assets_admin_delete on storage.objects for delete to authenticated
  using (bucket_id = 'public-assets' and public.is_admin());
