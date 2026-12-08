-- CoffeeFix — 0003 workflows
-- Every state-changing action in the marketplace. Each function:
--   1. identifies the caller (auth.uid()) and their role,
--   2. checks the request's current state,
--   3. writes in one transaction, with status history, notifications and audit rows.
-- Errors use SQLSTATE 'P0001' with a stable message key the app translates.

-- ───────────────────────── Internals (not callable by clients) ─────────────────────────
create or replace function public._audit(p_action text, p_entity text, p_id text,
                                         p_before jsonb default null, p_after jsonb default null)
returns void language sql security definer set search_path = public, pg_temp as $$
  insert into public.audit_logs (actor_id, action, entity_type, entity_id, before, after)
  values (auth.uid(), p_action, p_entity, p_id, p_before, p_after);
$$;

create or replace function public._notify(p_user uuid, p_type text, p_title text,
                                          p_body text default null, p_link text default null)
returns void language sql security definer set search_path = public, pg_temp as $$
  insert into public.notifications (user_id, type, title, body, link)
  select p_user, p_type, p_title, p_body, p_link
  where p_user is not null and p_user is distinct from auth.uid();
$$;

create or replace function public._notify_admins(p_type text, p_title text,
                                                 p_body text default null, p_link text default null)
returns void language sql security definer set search_path = public, pg_temp as $$
  insert into public.notifications (user_id, type, title, body, link)
  select u.id, p_type, p_title, p_body, p_link
  from public.users u
  where u.role in ('admin','super_admin') and u.status = 'active' and u.id is distinct from auth.uid();
$$;

create or replace function public._setting(p_key text) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select value from public.platform_settings where key = p_key
$$;

create or replace function public._fail(p_key text) returns void
language plpgsql as $$
begin
  raise exception '%', p_key using errcode = 'P0001';
end $$;

-- The customer owner's user id and the assigned technician's user id for a request
create or replace function public._request_parties(p_request uuid, out customer_user uuid, out technician_user uuid)
language sql stable security definer set search_path = public, pg_temp as $$
  select cp.owner_user_id, tp.user_id
  from public.maintenance_requests r
  join public.customer_profiles cp on cp.id = r.customer_profile_id
  left join public.technician_profiles tp on tp.id = r.assigned_technician_id
  where r.id = p_request
$$;

-- Single place that changes a request's status.
create or replace function public._set_status(p_request uuid, p_to public.request_status, p_note text default null)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_from public.request_status;
  v_number text;
  v_parties record;
begin
  select status, request_number into v_from, v_number
  from public.maintenance_requests where id = p_request for update;
  if v_from is null then perform public._fail('request_not_found'); end if;
  if v_from = p_to then return; end if;

  update public.maintenance_requests
     set status = p_to,
         closed_at = case when p_to in ('completed','cancelled') then now() else null end
   where id = p_request;

  insert into public.maintenance_status_history (request_id, from_status, to_status, changed_by, note)
  values (p_request, v_from, p_to, auth.uid(), p_note);

  select * into v_parties from public._request_parties(p_request);
  perform public._notify(v_parties.customer_user, 'request_status', 'status.' || p_to, v_number,
                         '/customer/requests/' || p_request);
  perform public._notify(v_parties.technician_user, 'request_status', 'status.' || p_to, v_number,
                         '/technician/jobs/' || p_request);
end $$;

create or replace function public._commission_rate(p_technician uuid) returns numeric
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(
    (select commission_rate_override from public.technician_profiles where id = p_technician),
    (select (value #>> '{}')::numeric from public.platform_settings where key = 'default_commission_rate'),
    0.12)
$$;

create or replace function public._quotation_snapshot(p_quotation uuid) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select to_jsonb(q) || jsonb_build_object('items',
           coalesce((select jsonb_agg(to_jsonb(i) order by i.sort_order)
                     from public.quotation_items i where i.quotation_id = q.id), '[]'::jsonb))
  from public.quotations q where q.id = p_quotation
$$;

-- Invitations past their deadline are marked expired whenever someone looks at them.
create or replace function public._expire_invitations(p_request uuid default null) returns void
language sql security definer set search_path = public, pg_temp as $$
  update public.technician_invitations
     set status = 'expired'
   where status = 'sent' and expires_at is not null and expires_at < now()
     and (p_request is null or request_id = p_request);
$$;

-- ───────────────────────── Customer: create a request ─────────────────────────
create or replace function public.create_maintenance_request(
  p_branch uuid, p_equipment uuid, p_description text, p_urgency public.urgency_level,
  p_service_category uuid default null, p_problem_type uuid default null, p_notes text default null)
returns public.maintenance_requests
language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_customer uuid := public.my_customer_profile_id();
  v_branch   public.business_branches;
  v_req      public.maintenance_requests;
begin
  if v_customer is null then perform public._fail('not_a_customer'); end if;

  select * into v_branch from public.business_branches
   where id = p_branch and customer_profile_id = v_customer and is_active;
  if not found then perform public._fail('branch_not_found'); end if;

  if not exists (select 1 from public.customer_equipment
                 where id = p_equipment and branch_id = p_branch and status = 'active') then
    perform public._fail('equipment_not_in_branch');
  end if;

  if char_length(coalesce(trim(p_description), '')) < 5 then perform public._fail('description_too_short'); end if;

  -- Simple abuse guard: at most 10 new requests per customer per hour
  if (select count(*) from public.maintenance_requests
      where customer_profile_id = v_customer and created_at > now() - interval '1 hour') >= 10 then
    perform public._fail('rate_limited');
  end if;

  insert into public.maintenance_requests (
    request_number, customer_profile_id, branch_id, service_area_id, equipment_id,
    service_category_id, problem_type_id, description, additional_notes, urgency, created_by)
  values (
    'CF-' || to_char(now() at time zone 'Africa/Cairo', 'YYYY') || '-' || lpad(nextval('public.request_number_seq')::text, 6, '0'),
    v_customer, p_branch, v_branch.service_area_id, p_equipment,
    p_service_category, p_problem_type, trim(p_description), nullif(trim(p_notes), ''), p_urgency, auth.uid())
  returning * into v_req;

  insert into public.maintenance_status_history (request_id, from_status, to_status, changed_by)
  values (v_req.id, null, 'new_request', auth.uid());

  perform public._notify_admins('new_request', 'notify.new_request', v_req.request_number,
                                '/admin/requests/' || v_req.id);
  return v_req;
end $$;

-- ───────────────────────── Generic status moves ─────────────────────────
-- Moves that carry no extra data. Moves that do (assignment, quotations, invoice,
-- confirmation) have their own functions below and are refused here.
create or replace function public.transition_request(p_request uuid, p_to public.request_status, p_note text default null)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare
  r         public.maintenance_requests;
  v_admin   boolean := public.is_admin();
  v_owner   boolean := public.owns_request(p_request);
  v_tech    boolean := public.tech_is_assigned(p_request);
  v_note    text := nullif(trim(coalesce(p_note, '')), '');
begin
  select * into r from public.maintenance_requests where id = p_request for update;
  if not found or not public.can_view_request(p_request) then perform public._fail('request_not_found'); end if;
  if r.status in ('completed','cancelled') then perform public._fail('request_closed'); end if;

  if p_to in ('technician_assigned','quotation_submitted','awaiting_approval','awaiting_confirmation','completed','new_request') then
    perform public._fail('use_dedicated_action');
  end if;

  -- Cancellation
  if p_to = 'cancelled' then
    if v_admin then
      if v_note is null then perform public._fail('reason_required'); end if;
    elsif v_owner then
      if r.status in ('repair_in_progress','awaiting_confirmation','disputed') then
        perform public._fail('cannot_cancel_now');
      end if;
      if r.status not in ('new_request','under_review','waiting_responses') and v_note is null then
        perform public._fail('reason_required');
      end if;
    else
      perform public._fail('forbidden');
    end if;
    update public.maintenance_requests set cancel_reason = v_note where id = p_request;
    update public.technician_invitations set status = 'withdrawn'
     where request_id = p_request and status in ('sent','accepted');
    update public.quotations set status = 'withdrawn'
     where request_id = p_request and status = 'submitted';
    perform public._set_status(p_request, 'cancelled', v_note);
    if not v_admin then
      perform public._notify_admins('request_cancelled', 'notify.request_cancelled', r.request_number,
                                    '/admin/requests/' || p_request);
    end if;
    return;
  end if;

  -- Dispute
  if p_to = 'disputed' then
    if not (v_admin or v_owner or v_tech) then perform public._fail('forbidden'); end if;
    if r.status not in ('technician_assigned','inspection_scheduled','inspection_completed','quotation_submitted',
                        'awaiting_approval','approved','repair_in_progress','awaiting_confirmation') then
      perform public._fail('invalid_transition');
    end if;
    if v_note is null then perform public._fail('reason_required'); end if;
    update public.maintenance_requests set status_before_dispute = r.status where id = p_request;
    perform public._set_status(p_request, 'disputed', v_note);
    perform public._notify_admins('request_disputed', 'notify.request_disputed', r.request_number,
                                  '/admin/requests/' || p_request);
    return;
  end if;

  -- Technician progress
  if v_tech and not v_admin then
    if (r.status, p_to) in (('technician_assigned','inspection_scheduled'),
                            ('inspection_scheduled','inspection_completed'),
                            ('technician_assigned','inspection_completed')) then
      perform public._set_status(p_request, p_to, v_note);
      return;
    end if;
    if r.status = 'approved' and p_to = 'repair_in_progress' then
      if not exists (select 1 from public.quotations q where q.id = r.selected_quotation_id
                     and q.status = 'approved' and q.kind in ('final','revision')) then
        perform public._fail('approval_required');
      end if;
      perform public._set_status(p_request, p_to, v_note);
      return;
    end if;
    perform public._fail('invalid_transition');
  end if;

  -- Admin moves
  if v_admin then
    if r.status = 'disputed' then
      -- Resolving a dispute: back to where it was, or any open state, with a note
      if v_note is null then perform public._fail('reason_required'); end if;
      update public.maintenance_requests set status_before_dispute = null where id = p_request;
      perform public._set_status(p_request, p_to, v_note);
      perform public._audit('resolve_dispute', 'maintenance_request', p_request::text,
                            jsonb_build_object('status', r.status), jsonb_build_object('status', p_to, 'note', v_note));
      return;
    end if;
    if (r.status, p_to) in (('new_request','under_review'), ('waiting_responses','under_review')) then
      perform public._set_status(p_request, p_to, v_note);
      return;
    end if;
    -- Any other move is a manual intervention: needs a reason and is audited
    if p_to = 'approved' and not exists (select 1 from public.quotations q where q.id = r.selected_quotation_id
                                         and q.status = 'approved' and q.kind in ('final','revision')) then
      perform public._fail('approval_required');
    end if;
    if v_note is null then perform public._fail('reason_required'); end if;
    perform public._set_status(p_request, p_to, v_note);
    perform public._audit('manual_status_change', 'maintenance_request', p_request::text,
                          jsonb_build_object('status', r.status), jsonb_build_object('status', p_to, 'note', v_note));
    return;
  end if;

  perform public._fail('forbidden');
end $$;

-- ───────────────────────── Admin: matching ─────────────────────────
create or replace function public.admin_technician_candidates(p_request uuid)
returns table (
  technician_id uuid, full_name text, company_name text, is_available boolean,
  specialization_match boolean, brand_match boolean, area_match boolean,
  rating_avg numeric, rating_count int, jobs_completed int, completion_rate numeric,
  invitation_status public.invitation_status, match_score numeric)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare
  r public.maintenance_requests;
  e public.customer_equipment;
  w jsonb := coalesce(public._setting('matching_weights'),
                      '{"specialization":0.35,"proximity":0.25,"rating":0.20,"availability":0.15,"price":0.05}');
begin
  if not public.is_admin() then perform public._fail('forbidden'); end if;
  select * into r from public.maintenance_requests where id = p_request;
  if not found then perform public._fail('request_not_found'); end if;
  select * into e from public.customer_equipment where id = r.equipment_id;

  return query
  with base as (
    select tp.id, u.full_name, mc.name as company_name, tp.is_available,
           exists (select 1 from public.technician_specializations s
                   join public.equipment_categories c on c.id = s.category_id
                   where s.technician_id = tp.id
                     and (s.category_id = e.category_id
                          or s.category_id = (select parent_id from public.equipment_categories where id = e.category_id)
                          or c.parent_id = e.category_id)) as spec,
           exists (select 1 from public.technician_brands b
                   where b.technician_id = tp.id and b.brand_id = e.brand_id
                     and (b.model_id is null or b.model_id = e.model_id)) as brand,
           exists (select 1 from public.technician_service_areas a
                   where a.technician_id = tp.id and a.service_area_id = r.service_area_id) as area,
           tp.rating_avg, tp.rating_count, tp.jobs_completed,
           (select count(*) from public.maintenance_requests x
             where x.assigned_technician_id = tp.id and x.status in ('completed','cancelled','disputed')) as closed_jobs,
           (select i.status from public.technician_invitations i
             where i.request_id = p_request and i.technician_id = tp.id) as inv
    from public.technician_profiles tp
    join public.users u on u.id = tp.user_id and u.status = 'active'
    left join public.maintenance_companies mc on mc.id = tp.company_id
    where tp.approval_status = 'approved'
  )
  select b.id, b.full_name, b.company_name, b.is_available, b.spec, b.brand, b.area,
         b.rating_avg, b.rating_count, b.jobs_completed,
         case when b.closed_jobs = 0 then null else round(b.jobs_completed::numeric / b.closed_jobs, 2) end,
         b.inv,
         round(
             (w->>'specialization')::numeric * (case when b.spec then (case when b.brand then 1 else 0.7 end) else 0 end)
           + (w->>'proximity')::numeric      * (case when b.area then 1 else 0 end)
           + (w->>'rating')::numeric         * (case when b.rating_count = 0 then 0.5 else b.rating_avg / 5 end)
           + (w->>'availability')::numeric   * (case when b.is_available then 1 else 0 end)
           + (w->>'price')::numeric          * 0.5   -- neutral until price history exists
         , 3)
  from base b
  order by 13 desc, b.full_name;
end $$;

create or replace function public.invite_technicians(p_request uuid, p_technicians uuid[])
returns int language plpgsql security definer set search_path = public, pg_temp as $$
declare
  r       public.maintenance_requests;
  v_hours numeric;
  v_count int := 0;
  v_tech  uuid;
  v_user  uuid;
begin
  if not public.is_admin() then perform public._fail('forbidden'); end if;
  select * into r from public.maintenance_requests where id = p_request for update;
  if not found then perform public._fail('request_not_found'); end if;
  if r.status not in ('new_request','under_review','waiting_responses') then perform public._fail('invalid_transition'); end if;
  if coalesce(array_length(p_technicians, 1), 0) = 0 then perform public._fail('no_technicians'); end if;

  v_hours := coalesce((public._setting('invitation_expiry_hours') ->> r.urgency::text)::numeric,
                      case r.urgency when 'emergency' then 0.5 when 'urgent' then 2 else 24 end);

  foreach v_tech in array p_technicians loop
    select tp.user_id into v_user from public.technician_profiles tp
      join public.users u on u.id = tp.user_id and u.status = 'active'
     where tp.id = v_tech and tp.approval_status = 'approved';
    if v_user is null then perform public._fail('technician_not_approved'); end if;

    insert into public.technician_invitations (request_id, technician_id, invited_by, expires_at)
    values (p_request, v_tech, auth.uid(), now() + make_interval(secs => v_hours * 3600))
    on conflict (request_id, technician_id) do update
      set status = 'sent', invited_by = excluded.invited_by, expires_at = excluded.expires_at,
          responded_at = null, created_at = now()
      where technician_invitations.status in ('expired','withdrawn');
    if found then
      v_count := v_count + 1;
      perform public._notify(v_user, 'invitation', 'notify.invitation', r.request_number,
                             '/technician/invitations');
    end if;
    v_user := null;
  end loop;

  if r.status = 'new_request' then perform public._set_status(p_request, 'under_review'); end if;
  if r.status <> 'waiting_responses' then perform public._set_status(p_request, 'waiting_responses'); end if;
  perform public._audit('invite_technicians', 'maintenance_request', p_request::text, null,
                        jsonb_build_object('technicians', p_technicians));
  return v_count;
end $$;

create or replace function public.respond_to_invitation(p_invitation uuid, p_accept boolean)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare
  i public.technician_invitations;
  v_number text;
begin
  perform public._expire_invitations();
  select * into i from public.technician_invitations where id = p_invitation for update;
  if not found or i.technician_id not in (select public.managed_technician_ids()) then
    perform public._fail('invitation_not_found');
  end if;
  if i.status = 'expired' then perform public._fail('invitation_expired'); end if;
  if i.status <> 'sent' then perform public._fail('invitation_closed'); end if;

  update public.technician_invitations
     set status = case when p_accept then 'accepted' else 'declined' end::public.invitation_status,
         responded_at = now()
   where id = p_invitation;

  select request_number into v_number from public.maintenance_requests where id = i.request_id;
  perform public._notify_admins(case when p_accept then 'invitation_accepted' else 'invitation_declined' end,
                                case when p_accept then 'notify.invitation_accepted' else 'notify.invitation_declined' end,
                                v_number, '/admin/requests/' || i.request_id);
end $$;

-- ───────────────────────── Quotations ─────────────────────────
-- p_items: [{"item_type":"labor","description":"...","quantity":1,"unit_price":1000}, ...]
create or replace function public.submit_quotation(
  p_request uuid, p_kind public.quotation_kind, p_items jsonb,
  p_estimated_duration text default null, p_warranty text default null, p_notes text default null,
  p_technician uuid default null)
returns uuid language plpgsql security definer set search_path = public, pg_temp as $$
declare
  r        public.maintenance_requests;
  v_tech   uuid := coalesce(p_technician, public.my_technician_id());
  v_prev   public.quotations;
  v_q      uuid;
  v_item   jsonb;
  v_n      int := 0;
  v_resume public.request_status;
  v_customer uuid;
begin
  if v_tech is null or v_tech not in (select public.managed_technician_ids()) then perform public._fail('forbidden'); end if;
  select * into r from public.maintenance_requests where id = p_request for update;
  if not found then perform public._fail('request_not_found'); end if;

  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then perform public._fail('items_required'); end if;
  if jsonb_array_length(p_items) > 50 then perform public._fail('too_many_items'); end if;

  if p_kind = 'initial' then
    perform public._expire_invitations(p_request);
    if r.status <> 'waiting_responses' then perform public._fail('invalid_transition'); end if;
    if not exists (select 1 from public.technician_invitations
                   where request_id = p_request and technician_id = v_tech and status = 'accepted') then
      perform public._fail('invitation_not_accepted');
    end if;
    if not exists (select 1 from jsonb_array_elements(p_items) x where x->>'item_type' = 'inspection') then
      perform public._fail('inspection_fee_required');
    end if;
  elsif p_kind = 'final' then
    if r.assigned_technician_id is distinct from v_tech then perform public._fail('forbidden'); end if;
    if r.status <> 'inspection_completed' then perform public._fail('invalid_transition'); end if;
  else -- revision
    if r.assigned_technician_id is distinct from v_tech then perform public._fail('forbidden'); end if;
    if r.status not in ('approved','repair_in_progress') then perform public._fail('invalid_transition'); end if;
    v_resume := r.status;
  end if;

  select * into v_prev from public.quotations
   where request_id = p_request and technician_id = v_tech
   order by version_no desc limit 1;

  insert into public.quotations (request_id, technician_id, kind, version_no, supersedes_id, resume_status,
                                 estimated_duration, warranty_terms, notes)
  values (p_request, v_tech, p_kind, coalesce(v_prev.version_no, 0) + 1, v_prev.id, v_resume,
          nullif(trim(p_estimated_duration), ''), nullif(trim(p_warranty), ''), nullif(trim(p_notes), ''))
  returning id into v_q;

  for v_item in select * from jsonb_array_elements(p_items) loop
    if (v_item->>'item_type') is null or (v_item->>'unit_price') is null
       or (v_item->>'unit_price')::numeric < 0 or coalesce((v_item->>'quantity')::numeric, 1) <= 0
       or char_length(coalesce(trim(v_item->>'description'), '')) = 0 then
      perform public._fail('invalid_item');
    end if;
    insert into public.quotation_items (quotation_id, item_type, description, quantity, unit_price, sort_order)
    values (v_q, (v_item->>'item_type')::public.quotation_item_type, trim(v_item->>'description'),
            coalesce((v_item->>'quantity')::numeric, 1), round((v_item->>'unit_price')::numeric, 2), v_n);
    v_n := v_n + 1;
  end loop;

  update public.quotations q set
    inspection_total = coalesce((select sum(line_total) from public.quotation_items where quotation_id = v_q and item_type = 'inspection'), 0),
    labor_total      = coalesce((select sum(line_total) from public.quotation_items where quotation_id = v_q and item_type = 'labor'), 0),
    parts_total      = coalesce((select sum(line_total) from public.quotation_items where quotation_id = v_q and item_type = 'spare_part'), 0),
    transport_total  = coalesce((select sum(line_total) from public.quotation_items where quotation_id = v_q and item_type = 'transport'), 0),
    other_total      = coalesce((select sum(line_total) from public.quotation_items where quotation_id = v_q and item_type = 'other'), 0)
  where q.id = v_q;

  -- A newer version replaces the technician's still-open one
  update public.quotations set status = 'superseded'
   where request_id = p_request and technician_id = v_tech and id <> v_q and status = 'submitted';

  select customer_user into v_customer from public._request_parties(p_request);
  if p_kind = 'initial' then
    perform public._notify(v_customer, 'new_quotation', 'notify.new_offer', r.request_number,
                           '/customer/requests/' || p_request);
  else
    perform public._set_status(p_request, 'quotation_submitted');
    perform public._set_status(p_request, 'awaiting_approval');
  end if;
  return v_q;
end $$;

-- Customer picks one technician's initial offer (inspection fee agreed)
create or replace function public.select_technician(p_quotation uuid, p_comment text default null)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare
  q public.quotations;
  r public.maintenance_requests;
  v_user uuid;
  v_loser record;
begin
  select * into q from public.quotations where id = p_quotation for update;
  if not found or not public.owns_request(q.request_id) then perform public._fail('quotation_not_found'); end if;
  if q.kind <> 'initial' or q.status <> 'submitted' then perform public._fail('quotation_closed'); end if;
  select * into r from public.maintenance_requests where id = q.request_id for update;
  if r.status <> 'waiting_responses' then perform public._fail('invalid_transition'); end if;

  update public.quotations set status = 'approved' where id = q.id;
  insert into public.quotation_approvals (quotation_id, decided_by, decision, comment, quotation_snapshot)
  values (q.id, auth.uid(), 'approved', nullif(trim(p_comment), ''), public._quotation_snapshot(q.id));

  -- Everyone else is told they were not selected
  for v_loser in
    select tp.user_id from public.technician_invitations i
    join public.technician_profiles tp on tp.id = i.technician_id
    where i.request_id = r.id and i.technician_id <> q.technician_id and i.status in ('sent','accepted')
  loop
    perform public._notify(v_loser.user_id, 'not_selected', 'notify.not_selected', r.request_number, '/technician/invitations');
  end loop;
  update public.technician_invitations set status = 'withdrawn'
   where request_id = r.id and technician_id <> q.technician_id and status in ('sent','accepted');
  update public.quotations set status = 'rejected'
   where request_id = r.id and technician_id <> q.technician_id and status = 'submitted';

  update public.maintenance_requests
     set assigned_technician_id = q.technician_id, selected_quotation_id = q.id
   where id = r.id;
  perform public._set_status(r.id, 'technician_assigned');

  select user_id into v_user from public.technician_profiles where id = q.technician_id;
  perform public._notify(v_user, 'selected', 'notify.selected', r.request_number, '/technician/jobs/' || r.id);
end $$;

-- Admin assigns directly (override), audited
create or replace function public.admin_assign_technician(p_request uuid, p_technician uuid, p_note text)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare
  r public.maintenance_requests;
  v_user uuid;
begin
  if not public.is_admin() then perform public._fail('forbidden'); end if;
  if nullif(trim(coalesce(p_note, '')), '') is null then perform public._fail('reason_required'); end if;
  select * into r from public.maintenance_requests where id = p_request for update;
  if not found then perform public._fail('request_not_found'); end if;
  if r.status not in ('new_request','under_review','waiting_responses') then perform public._fail('invalid_transition'); end if;
  select tp.user_id into v_user from public.technician_profiles tp
    join public.users u on u.id = tp.user_id and u.status = 'active'
   where tp.id = p_technician and tp.approval_status = 'approved';
  if v_user is null then perform public._fail('technician_not_approved'); end if;

  insert into public.technician_invitations (request_id, technician_id, invited_by, status, responded_at)
  values (p_request, p_technician, auth.uid(), 'accepted', now())
  on conflict (request_id, technician_id) do update set status = 'accepted', responded_at = now();
  update public.technician_invitations set status = 'withdrawn'
   where request_id = p_request and technician_id <> p_technician and status in ('sent','accepted');
  update public.quotations set status = 'rejected'
   where request_id = p_request and technician_id <> p_technician and status = 'submitted';

  update public.maintenance_requests set assigned_technician_id = p_technician,
         selected_quotation_id = (select id from public.quotations where request_id = p_request
                                   and technician_id = p_technician and kind = 'initial' and status = 'submitted'
                                   order by version_no desc limit 1)
   where id = p_request;
  update public.quotations set status = 'approved'
   where id = (select selected_quotation_id from public.maintenance_requests where id = p_request);
  perform public._set_status(p_request, 'technician_assigned', p_note);
  perform public._notify(v_user, 'selected', 'notify.selected', r.request_number, '/technician/jobs/' || p_request);
  perform public._audit('admin_assign_technician', 'maintenance_request', p_request::text, null,
                        jsonb_build_object('technician', p_technician, 'note', p_note));
end $$;

create or replace function public.schedule_appointment(p_request uuid, p_kind public.appointment_kind, p_at timestamptz)
returns uuid language plpgsql security definer set search_path = public, pg_temp as $$
declare
  r public.maintenance_requests;
  v_id uuid;
  v_customer uuid;
begin
  select * into r from public.maintenance_requests where id = p_request for update;
  if not found or not (public.tech_is_assigned(p_request) or public.is_admin()) then perform public._fail('forbidden'); end if;
  if p_at < now() - interval '1 hour' then perform public._fail('date_in_past'); end if;
  if p_kind = 'inspection' and r.status not in ('technician_assigned','inspection_scheduled') then
    perform public._fail('invalid_transition');
  end if;
  if p_kind = 'repair' and r.status not in ('approved','repair_in_progress') then perform public._fail('invalid_transition'); end if;

  update public.request_appointments set status = 'cancelled'
   where request_id = p_request and kind = p_kind and status = 'scheduled';
  insert into public.request_appointments (request_id, technician_id, kind, scheduled_for)
  values (p_request, r.assigned_technician_id, p_kind, p_at) returning id into v_id;

  if p_kind = 'inspection' and r.status = 'technician_assigned' then
    perform public._set_status(p_request, 'inspection_scheduled');
  end if;
  select customer_user into v_customer from public._request_parties(p_request);
  perform public._notify(v_customer, 'appointment', 'notify.appointment', r.request_number, '/customer/requests/' || p_request);
  return v_id;
end $$;

-- Customer approves or rejects the exact final quotation / revision
create or replace function public.decide_quotation(p_quotation uuid, p_approve boolean, p_comment text default null)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare
  q public.quotations;
  r public.maintenance_requests;
  v_user uuid;
begin
  select * into q from public.quotations where id = p_quotation for update;
  if not found or not public.owns_request(q.request_id) then perform public._fail('quotation_not_found'); end if;
  if q.kind = 'initial' then perform public._fail('use_select_technician'); end if;
  if q.status <> 'submitted' then perform public._fail('quotation_closed'); end if;
  select * into r from public.maintenance_requests where id = q.request_id for update;
  if r.status <> 'awaiting_approval' then perform public._fail('invalid_transition'); end if;
  if not p_approve and nullif(trim(coalesce(p_comment, '')), '') is null then perform public._fail('reason_required'); end if;

  insert into public.quotation_approvals (quotation_id, decided_by, decision, comment, quotation_snapshot)
  values (q.id, auth.uid(), case when p_approve then 'approved' else 'rejected' end::public.approval_decision,
          nullif(trim(p_comment), ''), public._quotation_snapshot(q.id));

  if p_approve then
    update public.quotations set status = 'superseded'
     where request_id = q.request_id and status = 'approved' and kind in ('final','revision') and id <> q.id;
    update public.quotations set status = 'approved' where id = q.id;
    update public.maintenance_requests set selected_quotation_id = q.id where id = q.request_id;
    perform public._set_status(q.request_id,
      case when q.kind = 'revision' then coalesce(q.resume_status, 'approved') else 'approved' end, p_comment);
  else
    update public.quotations set status = 'rejected' where id = q.id;
    perform public._set_status(q.request_id,
      case when q.kind = 'revision' then coalesce(q.resume_status, 'approved') else 'inspection_completed' end, p_comment);
  end if;

  select user_id into v_user from public.technician_profiles where id = q.technician_id;
  perform public._notify(v_user, case when p_approve then 'quotation_approved' else 'quotation_rejected' end,
                         case when p_approve then 'notify.quotation_approved' else 'notify.quotation_rejected' end,
                         r.request_number, '/technician/jobs/' || q.request_id);
end $$;

-- ───────────────────────── Invoice, completion, commission ─────────────────────────
-- The invoice is the approved quotation: prices cannot change without a new customer approval.
-- If the customer rejected the final quotation, the technician can invoice the inspection only.
create or replace function public.submit_final_invoice(
  p_request uuid, p_work_summary text, p_parts_replaced jsonb default '[]'::jsonb,
  p_before_photos text[] default '{}', p_after_photos text[] default '{}')
returns uuid language plpgsql security definer set search_path = public, pg_temp as $$
declare
  r public.maintenance_requests;
  q public.quotations;
  v_job uuid;
  v_inspection_only boolean := false;
  v_customer uuid;
  p text;
begin
  select * into r from public.maintenance_requests where id = p_request for update;
  if not found or not public.tech_is_assigned(p_request) then perform public._fail('forbidden'); end if;

  if r.status = 'repair_in_progress' then
    select * into q from public.quotations where id = r.selected_quotation_id;
    if q.status <> 'approved' or q.kind not in ('final','revision') then perform public._fail('approval_required'); end if;
  elsif r.status = 'inspection_completed'
        and exists (select 1 from public.quotations where request_id = p_request and kind = 'final' and status = 'rejected')
        and not exists (select 1 from public.quotations where request_id = p_request and kind = 'final' and status in ('submitted','approved')) then
    v_inspection_only := true;
    select * into q from public.quotations
     where request_id = p_request and technician_id = r.assigned_technician_id and kind = 'initial' and status = 'approved'
     order by version_no desc limit 1;
    if not found then perform public._fail('approval_required'); end if;
  else
    perform public._fail('invalid_transition');
  end if;

  foreach p in array coalesce(p_before_photos, '{}') || coalesce(p_after_photos, '{}') loop
    if p not like p_request::text || '/%' then perform public._fail('invalid_photo_path'); end if;
  end loop;

  insert into public.completed_jobs (request_id, technician_id, final_quotation_id, work_summary, parts_replaced,
                                     before_photo_paths, after_photo_paths,
                                     inspection_total, labor_total, parts_total, transport_total, other_total, invoice_total)
  values (p_request, r.assigned_technician_id, q.id, trim(p_work_summary), coalesce(p_parts_replaced, '[]'::jsonb),
          coalesce(p_before_photos, '{}'), coalesce(p_after_photos, '{}'),
          q.inspection_total,
          case when v_inspection_only then 0 else q.labor_total end,
          case when v_inspection_only then 0 else q.parts_total end,
          case when v_inspection_only then 0 else q.transport_total end,
          case when v_inspection_only then 0 else q.other_total end,
          case when v_inspection_only then q.inspection_total else q.total end)
  returning id into v_job;

  perform public._set_status(p_request, 'awaiting_confirmation');
  select customer_user into v_customer from public._request_parties(p_request);
  perform public._notify(v_customer, 'invoice', 'notify.invoice', r.request_number, '/customer/requests/' || p_request);
  return v_job;
end $$;

-- Customer confirms. Commission = 12% (or the technician's override) of LABOR ONLY.
-- Inspection fees, spare parts, transport and other costs are excluded.
create or replace function public.confirm_completion(p_request uuid)
returns uuid language plpgsql security definer set search_path = public, pg_temp as $$
declare
  r public.maintenance_requests;
  j public.completed_jobs;
  v_rate numeric;
  v_amount numeric(12,2);
  v_commission uuid;
  v_user uuid;
begin
  select * into r from public.maintenance_requests where id = p_request for update;
  if not found or not (public.owns_request(p_request) or public.is_admin()) then perform public._fail('forbidden'); end if;
  if r.status <> 'awaiting_confirmation' then perform public._fail('invalid_transition'); end if;
  select * into j from public.completed_jobs where request_id = p_request for update;
  if not found then perform public._fail('invoice_missing'); end if;

  update public.completed_jobs set customer_confirmed_at = now() where id = j.id;

  v_rate := public._commission_rate(j.technician_id);
  v_amount := round(j.labor_total * v_rate, 2);
  insert into public.commissions (completed_job_id, technician_id, commission_base, commission_rate,
                                  commission_amount, invoice_total, technician_net, status)
  values (j.id, j.technician_id, j.labor_total, v_rate, v_amount, j.invoice_total, j.invoice_total - v_amount,
          case when v_amount = 0 then 'paid' else 'due' end::public.commission_status)
  returning id into v_commission;

  update public.technician_profiles set jobs_completed = jobs_completed + 1 where id = j.technician_id;
  perform public._set_status(p_request, 'completed',
                             case when not public.owns_request(p_request) then 'confirmed by admin' end);
  if not public.owns_request(p_request) then
    perform public._audit('admin_confirm_completion', 'maintenance_request', p_request::text);
  end if;
  select user_id into v_user from public.technician_profiles where id = j.technician_id;
  perform public._notify(v_user, 'job_completed', 'notify.job_completed', r.request_number, '/technician/earnings');
  return v_commission;
end $$;

create or replace function public.submit_review(
  p_request uuid, p_overall int, p_quality int, p_punctuality int, p_communication int,
  p_price_transparency int, p_comment text default null)
returns uuid language plpgsql security definer set search_path = public, pg_temp as $$
declare
  j public.completed_jobs;
  v_id uuid;
  v_user uuid;
begin
  if not public.owns_request(p_request) then perform public._fail('forbidden'); end if;
  select * into j from public.completed_jobs where request_id = p_request;
  if not found or j.customer_confirmed_at is null then perform public._fail('job_not_completed'); end if;
  if exists (select 1 from public.reviews where completed_job_id = j.id) then perform public._fail('already_reviewed'); end if;

  insert into public.reviews (completed_job_id, customer_profile_id, technician_id, overall, quality, punctuality,
                              communication, price_transparency, comment)
  values (j.id, public.my_customer_profile_id(), j.technician_id, p_overall, p_quality, p_punctuality,
          p_communication, p_price_transparency, nullif(trim(p_comment), ''))
  returning id into v_id;

  update public.technician_profiles tp set
    rating_avg = coalesce((select round(avg(overall)::numeric, 2) from public.reviews
                           where technician_id = tp.id and status = 'published'), 0),
    rating_count = (select count(*) from public.reviews where technician_id = tp.id and status = 'published')
  where tp.id = j.technician_id;

  select user_id into v_user from public.technician_profiles where id = j.technician_id;
  perform public._notify(v_user, 'review', 'notify.review', null, '/technician/profile');
  return v_id;
end $$;

-- ───────────────────────── Admin: money ─────────────────────────
create or replace function public.record_commission_payment(
  p_commission uuid, p_amount numeric, p_method public.payment_method,
  p_reference text default null, p_paid_at timestamptz default now())
returns uuid language plpgsql security definer set search_path = public, pg_temp as $$
declare
  c public.commissions;
  v_id uuid;
  v_paid numeric(12,2);
begin
  if not public.is_admin() then perform public._fail('forbidden'); end if;
  select * into c from public.commissions where id = p_commission for update;
  if not found then perform public._fail('commission_not_found'); end if;
  if c.status in ('paid','waived') then perform public._fail('commission_closed'); end if;
  if p_amount is null or p_amount <= 0 then perform public._fail('invalid_amount'); end if;
  v_paid := c.amount_paid + round(p_amount, 2);
  if v_paid > c.commission_amount then perform public._fail('overpayment'); end if;

  insert into public.commission_payments (commission_id, amount, method, reference, recorded_by, paid_at)
  values (p_commission, round(p_amount, 2), p_method, nullif(trim(p_reference), ''), auth.uid(), coalesce(p_paid_at, now()))
  returning id into v_id;

  update public.commissions
     set amount_paid = v_paid,
         status = case when v_paid = commission_amount then 'paid' else 'partially_paid' end::public.commission_status
   where id = p_commission;
  perform public._audit('record_commission_payment', 'commission', p_commission::text,
                        jsonb_build_object('amount_paid', c.amount_paid, 'status', c.status),
                        jsonb_build_object('amount_paid', v_paid, 'payment', p_amount, 'method', p_method));
  return v_id;
end $$;

create or replace function public.waive_commission(p_commission uuid, p_note text)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare c public.commissions;
begin
  if not public.is_admin() then perform public._fail('forbidden'); end if;
  if nullif(trim(coalesce(p_note, '')), '') is null then perform public._fail('reason_required'); end if;
  select * into c from public.commissions where id = p_commission for update;
  if not found then perform public._fail('commission_not_found'); end if;
  if c.status in ('paid','waived') then perform public._fail('commission_closed'); end if;
  update public.commissions set status = 'waived' where id = p_commission;
  perform public._audit('waive_commission', 'commission', p_commission::text,
                        jsonb_build_object('status', c.status), jsonb_build_object('status', 'waived', 'note', p_note));
end $$;

-- ───────────────────────── Admin: people ─────────────────────────
create or replace function public.set_technician_status(p_technician uuid, p_status public.approval_status, p_note text default null)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare t public.technician_profiles;
begin
  if not public.is_admin() then perform public._fail('forbidden'); end if;
  select * into t from public.technician_profiles where id = p_technician for update;
  if not found then perform public._fail('technician_not_found'); end if;
  if p_status in ('rejected','suspended') and nullif(trim(coalesce(p_note, '')), '') is null then
    perform public._fail('reason_required');
  end if;
  update public.technician_profiles
     set approval_status = p_status, approval_note = nullif(trim(p_note), ''),
         approved_by = case when p_status = 'approved' then auth.uid() else approved_by end,
         approved_at = case when p_status = 'approved' then now() else approved_at end,
         is_available = case when p_status = 'approved' then is_available else false end
   where id = p_technician;
  perform public._notify(t.user_id, 'technician_status', 'notify.technician_' || p_status, p_note, '/technician/profile');
  perform public._audit('set_technician_status', 'technician_profile', p_technician::text,
                        jsonb_build_object('status', t.approval_status), jsonb_build_object('status', p_status, 'note', p_note));
end $$;

create or replace function public.verify_technician_document(p_document uuid, p_status public.document_status)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if not public.is_admin() then perform public._fail('forbidden'); end if;
  update public.technician_documents
     set verification_status = p_status, verified_by = auth.uid(), verified_at = now()
   where id = p_document;
  if not found then perform public._fail('document_not_found'); end if;
  perform public._audit('verify_document', 'technician_document', p_document::text, null, jsonb_build_object('status', p_status));
end $$;

create or replace function public.set_technician_commission_override(p_technician uuid, p_rate numeric)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare v_old numeric;
begin
  if not public.is_admin() then perform public._fail('forbidden'); end if;
  if p_rate is not null and (p_rate < 0 or p_rate > 1) then perform public._fail('invalid_rate'); end if;
  select commission_rate_override into v_old from public.technician_profiles where id = p_technician for update;
  if not found then perform public._fail('technician_not_found'); end if;
  update public.technician_profiles set commission_rate_override = p_rate where id = p_technician;
  perform public._audit('set_commission_override', 'technician_profile', p_technician::text,
                        jsonb_build_object('rate', v_old), jsonb_build_object('rate', p_rate));
end $$;

create or replace function public.set_user_status(p_user uuid, p_status public.account_status, p_note text default null)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare u public.users;
begin
  if not public.is_admin() then perform public._fail('forbidden'); end if;
  select * into u from public.users where id = p_user for update;
  if not found then perform public._fail('user_not_found'); end if;
  if u.role in ('admin','super_admin') and not public.is_super_admin() then perform public._fail('forbidden'); end if;
  if p_user = auth.uid() then perform public._fail('cannot_change_self'); end if;
  update public.users set status = p_status where id = p_user;
  perform public._audit('set_user_status', 'user', p_user::text,
                        jsonb_build_object('status', u.status), jsonb_build_object('status', p_status, 'note', p_note));
end $$;

-- Only a super admin creates admins or changes anyone's role
create or replace function public.set_user_role(p_user uuid, p_role public.user_role)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare v_old public.user_role;
begin
  if not public.is_super_admin() then perform public._fail('forbidden'); end if;
  if p_user = auth.uid() then perform public._fail('cannot_change_self'); end if;
  select role into v_old from public.users where id = p_user for update;
  if not found then perform public._fail('user_not_found'); end if;
  update public.users set role = p_role where id = p_user;
  perform public._audit('set_user_role', 'user', p_user::text,
                        jsonb_build_object('role', v_old), jsonb_build_object('role', p_role));
end $$;

create or replace function public.update_setting(p_key text, p_value jsonb)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare s public.platform_settings;
begin
  if not public.is_admin() then perform public._fail('forbidden'); end if;
  select * into s from public.platform_settings where key = p_key for update;
  if not found then perform public._fail('setting_not_found'); end if;
  if s.requires_super_admin and not public.is_super_admin() then perform public._fail('forbidden'); end if;
  if p_key = 'default_commission_rate' and
     (jsonb_typeof(p_value) <> 'number' or (p_value #>> '{}')::numeric not between 0 and 1) then
    perform public._fail('invalid_rate');
  end if;
  if p_key = 'matching_weights' and
     abs((select sum(value::numeric) from jsonb_each_text(p_value)) - 1) > 0.001 then
    perform public._fail('weights_must_sum_to_one');
  end if;
  update public.platform_settings set value = p_value, updated_by = auth.uid(), updated_at = now() where key = p_key;
  perform public._audit('update_setting', 'platform_setting', p_key, s.value, p_value);
end $$;

create or replace function public.resolve_complaint(p_complaint uuid, p_status public.complaint_status, p_resolution text)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare c public.complaints;
begin
  if not public.is_admin() then perform public._fail('forbidden'); end if;
  select * into c from public.complaints where id = p_complaint for update;
  if not found then perform public._fail('complaint_not_found'); end if;
  update public.complaints
     set status = p_status, resolution = nullif(trim(p_resolution), ''),
         resolved_by = case when p_status in ('resolved','rejected') then auth.uid() end,
         resolved_at = case when p_status in ('resolved','rejected') then now() end
   where id = p_complaint;
  perform public._notify(c.opened_by, 'complaint', 'notify.complaint_' || p_status, p_resolution, null);
  perform public._audit('resolve_complaint', 'complaint', p_complaint::text,
                        jsonb_build_object('status', c.status), jsonb_build_object('status', p_status));
end $$;

create or replace function public.moderate_review(p_review uuid, p_status public.review_status, p_report uuid default null)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare v_tech uuid;
begin
  if not public.is_admin() then perform public._fail('forbidden'); end if;
  update public.reviews set status = p_status where id = p_review returning technician_id into v_tech;
  if not found then perform public._fail('review_not_found'); end if;
  if p_report is not null then
    update public.review_reports
       set status = case when p_status = 'hidden' then 'actioned' else 'dismissed' end::public.report_status,
           resolved_by = auth.uid(), resolved_at = now()
     where id = p_report;
  end if;
  update public.technician_profiles tp set
    rating_avg = coalesce((select round(avg(overall)::numeric, 2) from public.reviews
                           where technician_id = tp.id and status = 'published'), 0),
    rating_count = (select count(*) from public.reviews where technician_id = tp.id and status = 'published')
  where tp.id = v_tech;
  perform public._audit('moderate_review', 'review', p_review::text, null, jsonb_build_object('status', p_status));
end $$;

-- ───────────────────────── Read models ─────────────────────────
create or replace function public.admin_dashboard_stats() returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  if not public.is_admin() then perform public._fail('forbidden'); end if;
  return jsonb_build_object(
    'customers',              (select count(*) from public.users where role = 'customer'),
    'technicians',            (select count(*) from public.technician_profiles),
    'technicians_pending',    (select count(*) from public.technician_profiles where approval_status = 'pending'),
    'technicians_approved',   (select count(*) from public.technician_profiles where approval_status = 'approved'),
    'technicians_rejected',   (select count(*) from public.technician_profiles where approval_status = 'rejected'),
    'technicians_suspended',  (select count(*) from public.technician_profiles where approval_status = 'suspended'),
    'requests_total',         (select count(*) from public.maintenance_requests),
    'requests_active',        (select count(*) from public.maintenance_requests where status not in ('completed','cancelled')),
    'requests_completed',     (select count(*) from public.maintenance_requests where status = 'completed'),
    'requests_cancelled',     (select count(*) from public.maintenance_requests where status = 'cancelled'),
    'requests_disputed',      (select count(*) from public.maintenance_requests where status = 'disputed'),
    'requests_unassigned',    (select count(*) from public.maintenance_requests
                               where assigned_technician_id is null and status not in ('completed','cancelled')),
    'transaction_value',      (select coalesce(sum(invoice_total), 0) from public.completed_jobs where customer_confirmed_at is not null),
    'commission_total',       (select coalesce(sum(commission_amount), 0) from public.commissions where status <> 'waived'),
    'commission_collected',   (select coalesce(sum(amount_paid), 0) from public.commissions),
    'commission_outstanding', (select coalesce(sum(commission_amount - amount_paid), 0) from public.commissions
                               where status in ('pending','due','partially_paid')),
    'rating_avg',             (select round(avg(overall)::numeric, 2) from public.reviews where status = 'published'),
    'reviews_count',          (select count(*) from public.reviews where status = 'published'),
    'complaints_open',        (select count(*) from public.complaints where status in ('open','investigating')),
    'reports_open',           (select count(*) from public.review_reports where status = 'open'));
end $$;

-- Public directory: approved technicians only, no contact details, first name + last initial.
create or replace function public.public_technician_directory(p_category uuid default null, p_area uuid default null)
returns table (technician_id uuid, display_name text, company_name text, years_experience int,
               rating_avg numeric, rating_count int, jobs_completed int, is_available boolean,
               categories text[], areas text[])
language sql stable security definer set search_path = public, pg_temp as $$
  select tp.id,
         split_part(trim(u.full_name), ' ', 1) ||
           case when position(' ' in trim(u.full_name)) > 0
                then ' ' || left(split_part(trim(u.full_name), ' ', array_length(string_to_array(trim(u.full_name), ' '), 1)), 1) || '.'
                else '' end,
         mc.name, tp.years_experience, tp.rating_avg, tp.rating_count, tp.jobs_completed, tp.is_available,
         coalesce((select array_agg(c.slug order by c.sort_order) from public.technician_specializations s
                   join public.equipment_categories c on c.id = s.category_id where s.technician_id = tp.id), '{}'),
         coalesce((select array_agg(a.name_ar order by a.sort_order) from public.technician_service_areas sa
                   join public.service_areas a on a.id = sa.service_area_id where sa.technician_id = tp.id), '{}')
  from public.technician_profiles tp
  join public.users u on u.id = tp.user_id and u.status = 'active'
  left join public.maintenance_companies mc on mc.id = tp.company_id
  where tp.approval_status = 'approved'
    and (p_category is null or exists (select 1 from public.technician_specializations s
                                       where s.technician_id = tp.id and s.category_id = p_category))
    and (p_area is null or exists (select 1 from public.technician_service_areas sa
                                   where sa.technician_id = tp.id and sa.service_area_id = p_area))
  order by tp.rating_avg desc, tp.jobs_completed desc
  limit 200
$$;

create or replace function public.mark_all_notifications_read() returns void
language sql security definer set search_path = public, pg_temp as $$
  update public.notifications set read_at = now() where user_id = auth.uid() and read_at is null;
$$;

-- ───────────────────────── Grants ─────────────────────────
revoke execute on all functions in schema public from public, anon, authenticated;
grant execute on function
  public.current_user_role(), public.is_admin(), public.is_super_admin(),
  public.my_customer_profile_id(), public.my_technician_id(), public.my_company_id(),
  public.managed_technician_ids(), public.owns_request(uuid), public.tech_is_assigned(uuid),
  public.tech_is_invited(uuid), public.can_view_request(uuid), public.is_request_participant(uuid),
  public.is_related_user(uuid), public.technician_visible_to_customer(uuid),
  public.public_technician_directory(uuid, uuid)
  to anon, authenticated;
grant execute on function
  public.create_maintenance_request(uuid, uuid, text, public.urgency_level, uuid, uuid, text),
  public.transition_request(uuid, public.request_status, text),
  public.admin_technician_candidates(uuid),
  public.invite_technicians(uuid, uuid[]),
  public.respond_to_invitation(uuid, boolean),
  public.submit_quotation(uuid, public.quotation_kind, jsonb, text, text, text, uuid),
  public.select_technician(uuid, text),
  public.admin_assign_technician(uuid, uuid, text),
  public.schedule_appointment(uuid, public.appointment_kind, timestamptz),
  public.decide_quotation(uuid, boolean, text),
  public.submit_final_invoice(uuid, text, jsonb, text[], text[]),
  public.confirm_completion(uuid),
  public.submit_review(uuid, int, int, int, int, int, text),
  public.record_commission_payment(uuid, numeric, public.payment_method, text, timestamptz),
  public.waive_commission(uuid, text),
  public.set_technician_status(uuid, public.approval_status, text),
  public.verify_technician_document(uuid, public.document_status),
  public.set_technician_commission_override(uuid, numeric),
  public.set_user_status(uuid, public.account_status, text),
  public.set_user_role(uuid, public.user_role),
  public.update_setting(text, jsonb),
  public.resolve_complaint(uuid, public.complaint_status, text),
  public.moderate_review(uuid, public.review_status, uuid),
  public.admin_dashboard_stats(),
  public.mark_all_notifications_read()
  to authenticated;
-- Internal helpers (_audit, _notify, _set_status, ...) stay unexecutable by clients.
