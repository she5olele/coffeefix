-- CoffeeFix — 0002 security
-- Account bootstrap, role helpers, table privileges and Row Level Security.
-- Rule: the database is the security boundary. Hiding UI elements is never relied on.
-- Writes that change workflow state (requests, invitations, quotations, jobs, money,
-- reviews, settings) are NOT granted on the tables; they go through the security-definer
-- functions in 0003, which check role and state before writing.

-- ───────────────────────── Account bootstrap ─────────────────────────
create or replace function public.handle_new_auth_user() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare
  meta      jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  acct      text  := coalesce(meta->>'account_type', 'customer');
  v_role    public.user_role;
  v_company uuid;
begin
  -- Self sign-up can only create customer, technician or company manager accounts.
  -- Admin roles are granted later by a super admin (set_user_role) or the setup script.
  v_role := case acct
              when 'technician' then 'technician'::public.user_role
              when 'company_manager' then 'company_manager'::public.user_role
              else 'customer'::public.user_role end;

  insert into public.users (id, role, full_name, email, phone, locale)
  values (new.id, v_role,
          left(coalesce(meta->>'full_name', ''), 120),
          new.email,
          nullif(meta->>'phone', ''),
          case when meta->>'locale' = 'en' then 'en' else 'ar' end);

  if v_role = 'customer' and coalesce(meta->>'business_name', '') <> '' then
    insert into public.customer_profiles (owner_user_id, business_name, business_type)
    values (new.id, left(meta->>'business_name', 120),
            case when meta->>'business_type' in ('specialty_cafe','cafe','restaurant','hotel','office','bakery','other')
                 then meta->>'business_type' else 'specialty_cafe' end);
  elsif v_role = 'company_manager' then
    insert into public.maintenance_companies (manager_user_id, name)
    values (new.id, left(coalesce(nullif(meta->>'company_name', ''), meta->>'full_name', 'Company'), 120))
    returning id into v_company;
    insert into public.technician_profiles (user_id, company_id) values (new.id, v_company);
  elsif v_role = 'technician' then
    insert into public.technician_profiles (user_id) values (new.id);
  end if;
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_auth_user();

-- ───────────────────────── Role helpers ─────────────────────────
-- security definer + stable: they read role tables without tripping RLS recursion.
create or replace function public.current_user_role() returns public.user_role
language sql stable security definer set search_path = public, pg_temp as $$
  select role from public.users where id = auth.uid() and status = 'active'
$$;

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select role in ('admin','super_admin') from public.users
                   where id = auth.uid() and status = 'active'), false)
$$;

create or replace function public.is_super_admin() returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select role = 'super_admin' from public.users
                   where id = auth.uid() and status = 'active'), false)
$$;

create or replace function public.my_customer_profile_id() returns uuid
language sql stable security definer set search_path = public, pg_temp as $$
  select cp.id from public.customer_profiles cp
  join public.users u on u.id = cp.owner_user_id and u.status = 'active'
  where cp.owner_user_id = auth.uid()
$$;

create or replace function public.my_technician_id() returns uuid
language sql stable security definer set search_path = public, pg_temp as $$
  select tp.id from public.technician_profiles tp
  join public.users u on u.id = tp.user_id and u.status = 'active'
  where tp.user_id = auth.uid()
$$;

create or replace function public.my_company_id() returns uuid
language sql stable security definer set search_path = public, pg_temp as $$
  select mc.id from public.maintenance_companies mc
  join public.users u on u.id = mc.manager_user_id and u.status = 'active'
  where mc.manager_user_id = auth.uid()
$$;

-- The technician profiles this user acts for: their own, plus every member if they manage a company.
create or replace function public.managed_technician_ids() returns setof uuid
language sql stable security definer set search_path = public, pg_temp as $$
  select tp.id from public.technician_profiles tp
  join public.users u on u.id = auth.uid() and u.status = 'active'
  where tp.user_id = auth.uid()
     or tp.company_id in (select mc.id from public.maintenance_companies mc where mc.manager_user_id = auth.uid())
$$;

create or replace function public.owns_request(p_request uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select exists (select 1 from public.maintenance_requests r
                 where r.id = p_request and r.customer_profile_id = public.my_customer_profile_id())
$$;

-- Assigned technician (or their company manager): full access to the job, including the address.
create or replace function public.tech_is_assigned(p_request uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select exists (select 1 from public.maintenance_requests r
                 where r.id = p_request
                   and r.assigned_technician_id in (select public.managed_technician_ids()))
$$;

-- Invited technician: sees the job details (equipment, problem, district), not the customer's contact data.
create or replace function public.tech_is_invited(p_request uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select exists (select 1 from public.technician_invitations i
                 where i.request_id = p_request
                   and i.status in ('sent','accepted')
                   and i.technician_id in (select public.managed_technician_ids()))
$$;

create or replace function public.can_view_request(p_request uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select public.is_admin() or public.owns_request(p_request)
      or public.tech_is_assigned(p_request) or public.tech_is_invited(p_request)
$$;

-- Participants of the job conversation: the customer, the assigned technician side, admins.
create or replace function public.is_request_participant(p_request uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select public.is_admin() or public.owns_request(p_request) or public.tech_is_assigned(p_request)
$$;

-- Users another user may see by name: people on the other side of a shared request.
create or replace function public.is_related_user(p_user uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select exists (
    -- I am the technician side; p_user owns the request
    select 1 from public.maintenance_requests r
    join public.customer_profiles cp on cp.id = r.customer_profile_id
    where cp.owner_user_id = p_user
      and r.assigned_technician_id in (select public.managed_technician_ids()))
  or exists (
    -- I own the request; p_user is a technician who quoted on it or is assigned
    select 1 from public.maintenance_requests r
    join public.technician_profiles tp on tp.user_id = p_user
    where r.customer_profile_id = public.my_customer_profile_id()
      and (r.assigned_technician_id = tp.id
           or exists (select 1 from public.quotations q where q.request_id = r.id and q.technician_id = tp.id)))
  or exists (
    -- company manager and member
    select 1 from public.technician_profiles tp
    where tp.user_id = p_user and tp.company_id = public.my_company_id())
$$;

-- Technicians visible to a customer: those who quoted on, or are assigned to, one of the customer's requests.
create or replace function public.technician_visible_to_customer(p_tech uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select exists (
    select 1 from public.maintenance_requests r
    where r.customer_profile_id = public.my_customer_profile_id()
      and (r.assigned_technician_id = p_tech
           or exists (select 1 from public.quotations q where q.request_id = r.id and q.technician_id = p_tech)))
$$;

-- ───────────────────────── Privileges ─────────────────────────
-- Start from nothing, then grant exactly what each role needs. RLS filters rows on top.
revoke all on all tables in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;
revoke execute on all functions in schema public from public, anon, authenticated;

-- Readable reference data (public website uses these)
grant select on public.roles, public.service_areas, public.equipment_categories, public.equipment_brands,
  public.equipment_models, public.problem_types, public.service_categories, public.reviews,
  public.announcements, public.platform_settings
  to anon, authenticated;

-- Authenticated reads (rows filtered by RLS)
grant select on public.users, public.customer_profiles, public.business_branches, public.maintenance_companies,
  public.technician_profiles, public.technician_documents, public.technician_specializations,
  public.technician_brands, public.technician_service_areas, public.technician_working_hours,
  public.customer_equipment, public.maintenance_requests, public.request_attachments, public.request_messages,
  public.maintenance_status_history, public.request_appointments, public.technician_invitations,
  public.quotations, public.quotation_items, public.quotation_approvals, public.completed_jobs,
  public.commissions, public.commission_payments, public.review_reports, public.complaints,
  public.notifications, public.audit_logs
  to authenticated;

-- Direct writes, column-limited where a row has fields its owner must not change
grant update (full_name, phone, locale) on public.users to authenticated;
grant insert (owner_user_id, business_name, business_type, tax_id),
      update (business_name, business_type, tax_id) on public.customer_profiles to authenticated;
grant insert, update, delete on public.business_branches to authenticated;
grant update (name, commercial_register_no) on public.maintenance_companies to authenticated;
grant update (bio, years_experience, is_available) on public.technician_profiles to authenticated;
grant insert (technician_id, doc_type, storage_path), delete on public.technician_documents to authenticated;
grant insert, delete on public.technician_specializations, public.technician_brands,
  public.technician_service_areas, public.technician_working_hours to authenticated;
grant insert, update, delete on public.customer_equipment to authenticated;
grant insert (request_id, storage_path, mime_type, size_bytes, uploaded_by), delete on public.request_attachments to authenticated;
grant insert (request_id, sender_id, body, attachment_path), update (read_at) on public.request_messages to authenticated;
grant insert (review_id, reported_by, reason) on public.review_reports to authenticated;
grant insert (request_id, opened_by, against_user_id, category, description) on public.complaints to authenticated;
grant update (read_at) on public.notifications to authenticated;

-- Admin-managed catalogue and content (RLS restricts to admins)
grant insert, update, delete on public.service_areas, public.equipment_categories, public.equipment_brands,
  public.equipment_models, public.problem_types, public.service_categories, public.announcements
  to authenticated;

-- Helpers used inside RLS policies must be callable by the roles the policies apply to
grant execute on function public.current_user_role(), public.is_admin(), public.is_super_admin(),
  public.my_customer_profile_id(), public.my_technician_id(), public.my_company_id(),
  public.managed_technician_ids(), public.owns_request(uuid), public.tech_is_assigned(uuid),
  public.tech_is_invited(uuid), public.can_view_request(uuid), public.is_request_participant(uuid),
  public.is_related_user(uuid), public.technician_visible_to_customer(uuid)
  to anon, authenticated;

-- ───────────────────────── Row Level Security ─────────────────────────
do $$
declare t text;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('alter table public.%I enable row level security', t);
  end loop;
end $$;

-- Reference data
create policy roles_read on public.roles for select using (true);

create policy catalogue_read on public.service_areas for select using (is_active or public.is_admin());
create policy catalogue_admin_write on public.service_areas for all to authenticated
  using (public.is_admin()) with check (public.is_admin());
create policy catalogue_read on public.equipment_categories for select using (is_active or public.is_admin());
create policy catalogue_admin_write on public.equipment_categories for all to authenticated
  using (public.is_admin()) with check (public.is_admin());
create policy catalogue_read on public.equipment_brands for select using (is_active or public.is_admin());
create policy catalogue_admin_write on public.equipment_brands for all to authenticated
  using (public.is_admin()) with check (public.is_admin());
create policy catalogue_read on public.equipment_models for select using (is_active or public.is_admin());
create policy catalogue_admin_write on public.equipment_models for all to authenticated
  using (public.is_admin()) with check (public.is_admin());
create policy catalogue_read on public.problem_types for select using (is_active or public.is_admin());
create policy catalogue_admin_write on public.problem_types for all to authenticated
  using (public.is_admin()) with check (public.is_admin());
create policy catalogue_read on public.service_categories for select using (is_active or public.is_admin());
create policy catalogue_admin_write on public.service_categories for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- users
create policy users_read on public.users for select to authenticated
  using (id = auth.uid() or public.is_admin() or public.is_related_user(id));
create policy users_update_self on public.users for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- customer_profiles
create policy customer_profiles_read on public.customer_profiles for select to authenticated
  using (owner_user_id = auth.uid() or public.is_admin() or public.is_related_user(owner_user_id));
create policy customer_profiles_insert on public.customer_profiles for insert to authenticated
  with check (owner_user_id = auth.uid() and public.current_user_role() = 'customer');
create policy customer_profiles_update on public.customer_profiles for update to authenticated
  using (owner_user_id = auth.uid()) with check (owner_user_id = auth.uid());

-- business_branches: the address is visible to the assigned technician only, never to invited ones
create policy branches_read on public.business_branches for select to authenticated
  using (customer_profile_id = public.my_customer_profile_id()
         or public.is_admin()
         or exists (select 1 from public.maintenance_requests r
                    where r.branch_id = business_branches.id
                      and r.assigned_technician_id in (select public.managed_technician_ids())));
create policy branches_write on public.business_branches for all to authenticated
  using (customer_profile_id = public.my_customer_profile_id())
  with check (customer_profile_id = public.my_customer_profile_id());

-- maintenance_companies
create policy companies_read on public.maintenance_companies for select to authenticated
  using (manager_user_id = auth.uid() or public.is_admin()
         or id in (select tp.company_id from public.technician_profiles tp where tp.user_id = auth.uid()));
create policy companies_update on public.maintenance_companies for update to authenticated
  using (manager_user_id = auth.uid()) with check (manager_user_id = auth.uid());

-- technician_profiles
create policy technicians_read on public.technician_profiles for select to authenticated
  using (id in (select public.managed_technician_ids())
         or public.is_admin()
         or public.technician_visible_to_customer(id));
create policy technicians_update_self on public.technician_profiles for update to authenticated
  using (id in (select public.managed_technician_ids()))
  with check (id in (select public.managed_technician_ids()));

-- technician_documents: identity documents stay between the technician and admins
create policy tech_docs_read on public.technician_documents for select to authenticated
  using (technician_id in (select public.managed_technician_ids()) or public.is_admin());
create policy tech_docs_insert on public.technician_documents for insert to authenticated
  with check (technician_id in (select public.managed_technician_ids()));
create policy tech_docs_delete on public.technician_documents for delete to authenticated
  using (technician_id in (select public.managed_technician_ids()) and verification_status = 'pending');

-- technician capabilities: readable by the technician side, admins, and customers comparing offers
create policy tech_spec_read on public.technician_specializations for select to authenticated
  using (technician_id in (select public.managed_technician_ids()) or public.is_admin()
         or public.technician_visible_to_customer(technician_id));
create policy tech_spec_write on public.technician_specializations for all to authenticated
  using (technician_id in (select public.managed_technician_ids()))
  with check (technician_id in (select public.managed_technician_ids()));
create policy tech_brands_read on public.technician_brands for select to authenticated
  using (technician_id in (select public.managed_technician_ids()) or public.is_admin()
         or public.technician_visible_to_customer(technician_id));
create policy tech_brands_write on public.technician_brands for all to authenticated
  using (technician_id in (select public.managed_technician_ids()))
  with check (technician_id in (select public.managed_technician_ids()));
create policy tech_areas_read on public.technician_service_areas for select to authenticated
  using (technician_id in (select public.managed_technician_ids()) or public.is_admin()
         or public.technician_visible_to_customer(technician_id));
create policy tech_areas_write on public.technician_service_areas for all to authenticated
  using (technician_id in (select public.managed_technician_ids()))
  with check (technician_id in (select public.managed_technician_ids()));
create policy tech_hours_read on public.technician_working_hours for select to authenticated
  using (technician_id in (select public.managed_technician_ids()) or public.is_admin()
         or public.technician_visible_to_customer(technician_id));
create policy tech_hours_write on public.technician_working_hours for all to authenticated
  using (technician_id in (select public.managed_technician_ids()))
  with check (technician_id in (select public.managed_technician_ids()));

-- customer_equipment
create policy equipment_read on public.customer_equipment for select to authenticated
  using (branch_id in (select b.id from public.business_branches b
                       where b.customer_profile_id = public.my_customer_profile_id())
         or public.is_admin()
         or exists (select 1 from public.maintenance_requests r
                    where r.equipment_id = customer_equipment.id
                      and (public.tech_is_assigned(r.id) or public.tech_is_invited(r.id))));
create policy equipment_write on public.customer_equipment for all to authenticated
  using (branch_id in (select b.id from public.business_branches b
                       where b.customer_profile_id = public.my_customer_profile_id()))
  with check (branch_id in (select b.id from public.business_branches b
                            where b.customer_profile_id = public.my_customer_profile_id()));

-- maintenance_requests (writes only through functions)
create policy requests_read on public.maintenance_requests for select to authenticated
  using (public.can_view_request(id));

create policy attachments_read on public.request_attachments for select to authenticated
  using (public.can_view_request(request_id));
create policy attachments_insert on public.request_attachments for insert to authenticated
  with check (uploaded_by = auth.uid() and public.owns_request(request_id)
              and storage_path like request_id::text || '/%'
              and exists (select 1 from public.maintenance_requests r where r.id = request_id
                          and r.status not in ('completed','cancelled')));
create policy attachments_delete on public.request_attachments for delete to authenticated
  using (uploaded_by = auth.uid()
         and exists (select 1 from public.maintenance_requests r where r.id = request_id and r.status = 'new_request'));

create policy messages_read on public.request_messages for select to authenticated
  using (public.is_request_participant(request_id));
create policy messages_insert on public.request_messages for insert to authenticated
  with check (sender_id = auth.uid() and public.is_request_participant(request_id)
              and exists (select 1 from public.maintenance_requests r where r.id = request_id
                          and r.status not in ('completed','cancelled')));
create policy messages_mark_read on public.request_messages for update to authenticated
  using (public.is_request_participant(request_id) and sender_id <> auth.uid())
  with check (public.is_request_participant(request_id));

create policy status_history_read on public.maintenance_status_history for select to authenticated
  using (public.can_view_request(request_id));
create policy appointments_read on public.request_appointments for select to authenticated
  using (public.is_request_participant(request_id));

create policy invitations_read on public.technician_invitations for select to authenticated
  using (public.is_admin() or technician_id in (select public.managed_technician_ids())
         or public.owns_request(request_id));

-- Quotations: a technician never sees a competitor's quotation; the customer sees all on their request
create policy quotations_read on public.quotations for select to authenticated
  using (public.is_admin() or technician_id in (select public.managed_technician_ids())
         or public.owns_request(request_id));
create policy quotation_items_read on public.quotation_items for select to authenticated
  using (exists (select 1 from public.quotations q where q.id = quotation_id));  -- inherits quotations RLS
create policy quotation_approvals_read on public.quotation_approvals for select to authenticated
  using (exists (select 1 from public.quotations q where q.id = quotation_id));

create policy jobs_read on public.completed_jobs for select to authenticated
  using (public.is_admin() or technician_id in (select public.managed_technician_ids())
         or public.owns_request(request_id));

-- Money: technicians see their own commission ledger; customers never see platform commission
create policy commissions_read on public.commissions for select to authenticated
  using (public.is_admin() or technician_id in (select public.managed_technician_ids()));
create policy commission_payments_read on public.commission_payments for select to authenticated
  using (exists (select 1 from public.commissions c where c.id = commission_id));

-- Reviews: published ones are public
create policy reviews_read on public.reviews for select
  using (status = 'published' or public.is_admin()
         or customer_profile_id = public.my_customer_profile_id()
         or technician_id in (select public.managed_technician_ids()));

create policy review_reports_insert on public.review_reports for insert to authenticated
  with check (reported_by = auth.uid());
create policy review_reports_read on public.review_reports for select to authenticated
  using (reported_by = auth.uid() or public.is_admin());

create policy complaints_insert on public.complaints for insert to authenticated
  with check (opened_by = auth.uid() and (request_id is null or public.is_request_participant(request_id)));
create policy complaints_read on public.complaints for select to authenticated
  using (opened_by = auth.uid() or public.is_admin());

create policy notifications_read on public.notifications for select to authenticated
  using (user_id = auth.uid());
create policy notifications_mark_read on public.notifications for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy announcements_read on public.announcements for select
  using (published_at is not null and published_at <= now() or public.is_admin());
create policy announcements_admin_write on public.announcements for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

create policy audit_read on public.audit_logs for select to authenticated using (public.is_admin());

create policy settings_read on public.platform_settings for select using (true);
