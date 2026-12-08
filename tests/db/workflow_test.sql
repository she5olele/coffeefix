-- CoffeeFix database tests: permissions per role + the full acceptance scenario in SQL.
-- Run with tests/db/run.sh. Any failed check aborts with a message.
\set ON_ERROR_STOP 1
\pset pager off
set client_min_messages = warning;

-- ───────────── test helpers (invoker rights: they run as whatever role is active) ─────────────
create or replace function public.t_expect_error(p_sql text, p_expected text) returns void
language plpgsql as $$
begin
  execute p_sql;
  raise exception 'EXPECTED ERROR "%" BUT SUCCEEDED: %', p_expected, p_sql;
exception when others then
  if sqlerrm not like '%' || p_expected || '%' then
    raise exception 'EXPECTED ERROR "%" GOT "%" FOR: %', p_expected, sqlerrm, p_sql;
  end if;
end $$;

create or replace function public.t_expect_count(p_sql text, p_n bigint, p_label text) returns void
language plpgsql as $$
declare v bigint;
begin
  execute 'select count(*) from (' || p_sql || ') x' into v;
  if v <> p_n then raise exception 'FAIL [%]: expected % rows, got %', p_label, p_n, v; end if;
end $$;

create or replace function public.t_assert(p_ok boolean, p_label text) returns void
language plpgsql as $$
begin
  if not coalesce(p_ok, false) then raise exception 'FAIL [%]', p_label; end if;
end $$;
grant execute on function public.t_expect_error(text,text), public.t_expect_count(text,bigint,text),
  public.t_assert(boolean,text) to anon, authenticated;

-- ───────────── accounts (created through auth.users, like real sign-ups) ─────────────
insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-0000000000a1', 'super@test', '{"full_name":"Super Admin"}'),
  ('00000000-0000-0000-0000-0000000000a2', 'admin@test', '{"full_name":"Ops Admin"}'),
  ('00000000-0000-0000-0000-0000000000c1', 'cafe-a@test', '{"full_name":"Mona Adel","business_name":"Bean There","account_type":"customer"}'),
  ('00000000-0000-0000-0000-0000000000c2', 'cafe-b@test', '{"full_name":"Karim Fawzy","business_name":"Other Cafe"}'),
  ('00000000-0000-0000-0000-0000000000f1', 'tech1@test', '{"full_name":"Ahmed Samir Hassan","account_type":"technician","phone":"+201000000001"}'),
  ('00000000-0000-0000-0000-0000000000f2', 'tech2@test', '{"full_name":"Youssef Nabil","account_type":"technician"}'),
  ('00000000-0000-0000-0000-0000000000f3', 'mgr@test', '{"full_name":"Omar Company","account_type":"company_manager","company_name":"Cairo Espresso Service"}'),
  ('00000000-0000-0000-0000-0000000000e1', 'evil@test', '{"full_name":"Should Be Customer","account_type":"super_admin"}');

-- Role grants for the two admins happen out of band (setup script), as postgres:
update public.users set role = 'super_admin' where id = '00000000-0000-0000-0000-0000000000a1';
update public.users set role = 'admin' where id = '00000000-0000-0000-0000-0000000000a2';

select public.t_assert((select role = 'customer' from public.users where email = 'evil@test'),
                       'self sign-up cannot request an admin role');
select public.t_assert((select count(*) = 3 from public.technician_profiles), 'technician profiles created on sign-up');
select public.t_assert((select count(*) = 2 from public.customer_profiles), 'customer profiles created on sign-up');
select public.t_assert((select approval_status = 'pending' from public.technician_profiles tp join public.users u on u.id = tp.user_id where u.email = 'tech1@test'),
                       'technicians start pending');

\set SUPER '00000000-0000-0000-0000-0000000000a1'
\set ADMIN '00000000-0000-0000-0000-0000000000a2'
\set CA    '00000000-0000-0000-0000-0000000000c1'
\set CB    '00000000-0000-0000-0000-0000000000c2'
\set T1U   '00000000-0000-0000-0000-0000000000f1'
\set T2U   '00000000-0000-0000-0000-0000000000f2'
\set MGRU  '00000000-0000-0000-0000-0000000000f3'

select id as t1 from public.technician_profiles where user_id = :'T1U' \gset
select id as t2 from public.technician_profiles where user_id = :'T2U' \gset
select id as tm from public.technician_profiles where user_id = :'MGRU' \gset
select id as area_nasr from public.service_areas where name_en = 'Nasr City' \gset
select id as area_maadi from public.service_areas where name_en = 'Maadi' \gset
select id as cat_espresso from public.equipment_categories where slug = 'espresso-machines' \gset
select id as cat_2g from public.equipment_categories where slug = 'espresso-two-group' \gset
select id as brand_lm from public.equipment_brands where name = 'La Marzocco' \gset
select id as model_pb from public.equipment_models where name = 'Linea PB' \gset

-- ───────────── 1–3. Customer A: branch + espresso machine ─────────────
select set_config('request.jwt.claim.sub', :'CA', false);
set role authenticated;
insert into public.business_branches (customer_profile_id, name, service_area_id, address_line, contact_phone)
values (public.my_customer_profile_id(), 'Nasr City branch', :'area_nasr', '12 Abbas El Akkad St', '+201111111111')
returning id as branch_a \gset
insert into public.customer_equipment (branch_id, category_id, brand_id, model_id, serial_number)
values (:'branch_a', :'cat_2g', :'brand_lm', :'model_pb', 'LM-2201') returning id as equip_a \gset

-- Customer cannot escalate their own role or write workflow tables directly
select public.t_expect_error($$update public.users set role = 'admin' where id = auth.uid()$$, 'permission denied');
select public.t_expect_error($$insert into public.commissions (completed_job_id, technician_id, commission_base, commission_rate, commission_amount, invoice_total, technician_net) values (gen_random_uuid(), gen_random_uuid(), 1, 0, 0, 0, 0)$$, 'permission denied');

-- ───────────── 4. Submit request with photos ─────────────
select (public.create_maintenance_request(:'branch_a', :'equip_a', 'Group head leaking and low pressure', 'urgent', null, null, 'Morning rush is affected')).id as req \gset
select request_number as req_no from public.maintenance_requests where id = :'req' \gset
select public.t_assert(:'req_no' ~ '^CF-\d{4}-\d{6}$', 'request number format');
insert into public.request_attachments (request_id, storage_path, mime_type, size_bytes, uploaded_by)
values (:'req', :'req' || '/photo1.jpg', 'image/jpeg', 204800, auth.uid());
insert into storage.objects (bucket_id, name) values ('request-media', :'req' || '/photo1.jpg');
select public.t_expect_error($$update public.maintenance_requests set status = 'completed'$$, 'permission denied');
select public.t_expect_error(format($$select public.submit_review(%L, 5,5,5,5,5)$$, :'req'), 'job_not_completed');
reset role;

-- ───────────── Customer B is isolated from A ─────────────
select set_config('request.jwt.claim.sub', :'CB', false);
set role authenticated;
select public.t_expect_count('select * from public.maintenance_requests', 0, 'B cannot see A requests');
select public.t_expect_count('select * from public.business_branches', 0, 'B cannot see A branches');
select public.t_expect_count('select * from public.customer_equipment', 0, 'B cannot see A equipment');
select public.t_expect_count('select * from public.request_attachments', 0, 'B cannot see A attachments');
select public.t_expect_count('select * from storage.objects', 0, 'B cannot read A files');
select public.t_expect_error(format($$select public.create_maintenance_request(%L, %L, 'hijack attempt', 'normal')$$, :'branch_a', :'equip_a'), 'branch_not_found');
select public.t_expect_error(format($$insert into storage.objects (bucket_id, name) values ('request-media', %L)$$, :'req' || '/x.jpg'), 'row-level security');
reset role;

-- ───────────── Pending technician sees nothing; admins approve ─────────────
select set_config('request.jwt.claim.sub', :'T1U', false);
set role authenticated;
select public.t_expect_count('select * from public.maintenance_requests', 0, 'uninvited tech sees no requests');
select public.t_expect_error($$update public.technician_profiles set approval_status = 'approved' where user_id = auth.uid()$$, 'permission denied');
-- Technician fills in capabilities (allowed while pending)
insert into public.technician_specializations values (:'t1', :'cat_espresso');
insert into public.technician_service_areas values (:'t1', :'area_nasr');
insert into public.technician_brands (technician_id, brand_id) values (:'t1', :'brand_lm');
update public.technician_profiles set is_available = true, years_experience = 8 where id = :'t1';
insert into public.technician_documents (technician_id, doc_type, storage_path) values (:'t1', 'national_id', :'t1' || '/id.pdf');
reset role;

select set_config('request.jwt.claim.sub', :'T2U', false);
set role authenticated;
insert into public.technician_specializations values (:'t2', :'cat_espresso');
insert into public.technician_service_areas values (:'t2', :'area_maadi');
update public.technician_profiles set is_available = true where id = :'t2';
select public.t_expect_count('select * from public.technician_documents', 0, 'T2 cannot see T1 ID documents');
reset role;

-- ───────────── 5–7. Admin receives, finds and invites technicians ─────────────
select set_config('request.jwt.claim.sub', :'ADMIN', false);
set role authenticated;
select public.t_assert((select count(*) >= 1 from public.notifications where type = 'new_request'), 'admin notified of new request');
select public.t_expect_error(format($$select public.invite_technicians(%L, array[%L]::uuid[])$$, :'req', :'t1'), 'technician_not_approved');
select public.set_technician_status(:'t1', 'approved');
select public.set_technician_status(:'t2', 'approved');
select public.t_expect_error(format($$select public.set_technician_status(%L, 'rejected')$$, :'tm'), 'reason_required');
select public.t_assert((select technician_id = :'t1' from public.admin_technician_candidates(:'req') limit 1),
                       'best match ranks first (specialization + brand + area)');
select public.transition_request(:'req', 'under_review');
select public.t_assert(public.invite_technicians(:'req', array[:'t1', :'t2']::uuid[]) = 2, 'two invitations sent');
select public.t_assert((select status = 'waiting_responses' from public.maintenance_requests where id = :'req'), 'status waiting_responses');
select public.t_expect_error(format($$select public.set_user_role(%L, 'admin')$$, :'CB'), 'forbidden');
reset role;

-- ───────────── 8–9. Technicians accept and send inspection fees ─────────────
select set_config('request.jwt.claim.sub', :'T1U', false);
set role authenticated;
select public.t_expect_count('select * from public.maintenance_requests', 1, 'invited tech sees the request');
select public.t_expect_count('select * from public.business_branches', 0, 'invited tech cannot see the address yet');
select public.t_expect_count('select * from public.customer_equipment', 1, 'invited tech sees the machine');
select public.t_expect_error(format($$select public.submit_quotation(%L, 'initial', '[{"item_type":"inspection","description":"Visit","unit_price":300}]')$$, :'req'), 'invitation_not_accepted');
select public.respond_to_invitation((select id from public.technician_invitations where technician_id = :'t1'), true);
select public.t_expect_error(format($$select public.submit_quotation(%L, 'initial', '[{"item_type":"labor","description":"x","unit_price":10}]')$$, :'req'), 'inspection_fee_required');
select public.submit_quotation(:'req', 'initial',
  '[{"item_type":"inspection","description":"Inspection visit","unit_price":300},{"item_type":"labor","description":"Estimated gasket job","unit_price":900}]',
  '1 day', '3 months on labor', 'Can come today') as q1_initial \gset
reset role;

select set_config('request.jwt.claim.sub', :'T2U', false);
set role authenticated;
select public.respond_to_invitation((select id from public.technician_invitations where technician_id = :'t2'), true);
select public.submit_quotation(:'req', 'initial', '[{"item_type":"inspection","description":"Visit","unit_price":250}]') as q2_initial \gset
select public.t_expect_count('select * from public.quotations', 1, 'tech sees only own quotation');
select public.t_expect_count('select * from public.quotation_items', 1, 'tech sees only own quotation items');
select public.t_expect_count('select * from public.commissions', 0, 'no commissions yet');
reset role;

-- ───────────── 10. Customer compares and selects T1 ─────────────
select set_config('request.jwt.claim.sub', :'CA', false);
set role authenticated;
select public.t_expect_count(format('select * from public.quotations where request_id = %L', :'req'), 2, 'customer sees both offers');
select public.t_expect_count('select * from public.technician_profiles', 2, 'customer sees profiles of technicians who quoted');
select public.select_technician(:'q1_initial');
select public.t_assert((select status = 'technician_assigned' and assigned_technician_id = :'t1' from public.maintenance_requests where id = :'req'), 'T1 assigned');
reset role;

select set_config('request.jwt.claim.sub', :'T2U', false);
set role authenticated;
select public.t_expect_count('select * from public.maintenance_requests', 0, 'non-selected tech loses access');
select public.t_assert((select count(*) = 1 from public.notifications where type = 'not_selected'), 'non-selected tech notified');
reset role;

-- ───────────── 11–12. Inspection, final quotation (with one rejection), approval ─────────────
select set_config('request.jwt.claim.sub', :'T1U', false);
set role authenticated;
select public.t_expect_count('select * from public.business_branches', 1, 'assigned tech now sees the address');
select public.t_expect_error(format($$select public.submit_quotation(%L, 'final', '[{"item_type":"labor","description":"x","unit_price":1}]')$$, :'req'), 'invalid_transition');
select public.schedule_appointment(:'req', 'inspection', now() + interval '2 hours');
select public.transition_request(:'req', 'inspection_completed');
select public.submit_quotation(:'req', 'final',
  '[{"item_type":"labor","description":"Replace gasket and shower screen","unit_price":1200},{"item_type":"spare_part","description":"Group gasket","unit_price":300},{"item_type":"spare_part","description":"Shower screen","unit_price":200}]') as q_final_1 \gset
select public.t_assert((select status = 'awaiting_approval' from public.maintenance_requests where id = :'req'), 'awaiting approval after final quote');
select public.t_expect_error(format($$select public.transition_request(%L, 'repair_in_progress')$$, :'req'), 'invalid_transition');
reset role;

select set_config('request.jwt.claim.sub', :'CB', false);
set role authenticated;
select public.t_expect_error(format($$select public.decide_quotation(%L, true)$$, :'q_final_1'), 'quotation_not_found');
reset role;

select set_config('request.jwt.claim.sub', :'CA', false);
set role authenticated;
select public.t_expect_error(format($$select public.decide_quotation(%L, false)$$, :'q_final_1'), 'reason_required');
select public.decide_quotation(:'q_final_1', false, 'Labor too high');
select public.t_assert((select status = 'inspection_completed' from public.maintenance_requests where id = :'req'), 'rejection returns to inspection_completed');
reset role;

select set_config('request.jwt.claim.sub', :'T1U', false);
set role authenticated;
select public.submit_quotation(:'req', 'final',
  '[{"item_type":"labor","description":"Replace gasket and shower screen","unit_price":1000},{"item_type":"spare_part","description":"Group gasket","unit_price":300},{"item_type":"spare_part","description":"Shower screen","unit_price":200}]',
  '2 hours', '3 months', null) as q_final_2 \gset
select public.t_assert((select version_no = 3 and supersedes_id = :'q_final_1' from public.quotations where id = :'q_final_2'), 'versions chain');
reset role;

select set_config('request.jwt.claim.sub', :'CA', false);
set role authenticated;
select public.decide_quotation(:'q_final_2', true, null);
select public.t_assert((select status = 'approved' and selected_quotation_id = :'q_final_2' from public.maintenance_requests where id = :'req'), 'approved');
select public.t_assert((select count(*) = 3 from public.quotation_approvals qa join public.quotations q on q.id = qa.quotation_id where q.request_id = :'req'),
                       'every decision recorded (select + reject + approve)');
reset role;

-- ───────────── 13–15. Repair, a rejected revision, invoice ─────────────
select set_config('request.jwt.claim.sub', :'T1U', false);
set role authenticated;
select public.transition_request(:'req', 'repair_in_progress');
select public.submit_quotation(:'req', 'revision',
  '[{"item_type":"labor","description":"Also replace solenoid","unit_price":1300},{"item_type":"spare_part","description":"Parts","unit_price":800}]') as q_rev \gset
select public.t_assert((select status = 'awaiting_approval' from public.maintenance_requests where id = :'req'), 'revision needs new approval');
reset role;

select set_config('request.jwt.claim.sub', :'CA', false);
set role authenticated;
select public.decide_quotation(:'q_rev', false, 'Keep the original scope');
select public.t_assert((select status = 'repair_in_progress' and selected_quotation_id = :'q_final_2' from public.maintenance_requests where id = :'req'),
                       'rejected revision keeps approved quote and resumes repair');
select public.t_expect_error(format($$insert into public.request_messages (request_id, sender_id, body) values (%L, %L, 'spoof')$$, :'req', :'T1U'), 'row-level security');
insert into public.request_messages (request_id, sender_id, body) values (:'req', auth.uid(), 'Thanks, see you at 10');
reset role;

select set_config('request.jwt.claim.sub', :'T1U', false);
set role authenticated;
select public.t_expect_error(format($$select public.submit_final_invoice(%L, 'Done', '[]', array['../evil.jpg'])$$, :'req'), 'invalid_photo_path');
select public.submit_final_invoice(:'req', 'Replaced group gasket and shower screen; pressure back to 9 bar',
  '[{"name":"Group gasket","qty":1},{"name":"Shower screen","qty":1}]',
  array[:'req' || '/before1.jpg'], array[:'req' || '/after1.jpg']) as job \gset
select public.t_expect_error(format($$select public.confirm_completion(%L)$$, :'req'), 'forbidden');
reset role;

-- ───────────── 16–18. Customer confirms; 12% of labor only ─────────────
select set_config('request.jwt.claim.sub', :'CA', false);
set role authenticated;
select public.confirm_completion(:'req') as commission \gset
select public.t_expect_count('select * from public.commissions', 0, 'customer never sees platform commission');
reset role;

select public.t_assert((select labor_total = 1000 and parts_total = 500 and invoice_total = 1500 from public.completed_jobs where id = :'job'),
                       'invoice = approved quotation');
select public.t_assert((select commission_base = 1000 and commission_rate = 0.12 and commission_amount = 120.00
                               and technician_net = 1380.00 and status = 'due' from public.commissions where id = :'commission'),
                       'brief example: 12% of 1,000 labor = 120; technician keeps 1,380');
select public.t_assert((select status = 'completed' and closed_at is not null from public.maintenance_requests where id = :'req'), 'request completed');

-- ───────────── 19. Review (once) ─────────────
select set_config('request.jwt.claim.sub', :'CA', false);
set role authenticated;
select public.submit_review(:'req', 5, 5, 4, 5, 5, 'Fast and clear pricing');
select public.t_expect_error(format($$select public.submit_review(%L, 1,1,1,1,1)$$, :'req'), 'already_reviewed');
reset role;
select public.t_assert((select rating_avg = 5 and rating_count = 1 and jobs_completed = 1 from public.technician_profiles where id = :'t1'), 'rating and job count updated');

-- ───────────── 20. Admin sees everything; settles commission ─────────────
select set_config('request.jwt.claim.sub', :'ADMIN', false);
set role authenticated;
select public.record_commission_payment(:'commission', 100, 'instapay', 'TX-1');
select public.t_assert((select status = 'partially_paid' and amount_paid = 100 from public.commissions where id = :'commission'), 'partial payment');
select public.t_expect_error(format($$select public.record_commission_payment(%L, 30, 'cash')$$, :'commission'), 'overpayment');
select public.record_commission_payment(:'commission', 20, 'cash');
select public.t_assert((select status = 'paid' from public.commissions where id = :'commission'), 'fully paid');
select public.t_assert((select (s->>'commission_total')::numeric = 120 and (s->>'commission_outstanding')::numeric = 0
                               and (s->>'transaction_value')::numeric = 1500 and (s->>'requests_completed')::int = 1
                        from (select public.admin_dashboard_stats() s) x), 'dashboard totals');
select public.t_expect_count(format('select * from public.maintenance_status_history where request_id = %L', :'req'), 18, 'full status history kept (18 moves incl. rejection and revision)');
select public.t_assert((select count(*) >= 4 from public.audit_logs), 'audit log written');
select public.t_expect_error(format($$select public.set_user_role(%L, 'admin')$$, :'CB'), 'forbidden');  -- admin is not super admin
reset role;

select set_config('request.jwt.claim.sub', :'SUPER', false);
set role authenticated;
select public.set_user_role(:'MGRU', 'company_manager');
select public.update_setting('currency', '"EGP"');
reset role;
select set_config('request.jwt.claim.sub', :'ADMIN', false);
set role authenticated;
select public.t_expect_error($$select public.update_setting('currency', '"USD"')$$, 'forbidden');
select public.t_expect_error($$select public.update_setting('default_commission_rate', '1.5')$$, 'invalid_rate');
reset role;

-- ───────────── Inspection-only job: no commission on the inspection fee ─────────────
select set_config('request.jwt.claim.sub', :'CA', false);
set role authenticated;
select (public.create_maintenance_request(:'branch_a', :'equip_a', 'Pump is noisy', 'normal')).id as req2 \gset
reset role;
select set_config('request.jwt.claim.sub', :'ADMIN', false);
set role authenticated;
select public.invite_technicians(:'req2', array[:'t1']::uuid[]);
reset role;
select set_config('request.jwt.claim.sub', :'T1U', false);
set role authenticated;
select public.respond_to_invitation((select id from public.technician_invitations where request_id = :'req2'), true);
select public.submit_quotation(:'req2', 'initial', '[{"item_type":"inspection","description":"Visit","unit_price":300}]') as q2i \gset
reset role;
select set_config('request.jwt.claim.sub', :'CA', false);
set role authenticated;
select public.select_technician(:'q2i');
reset role;
select set_config('request.jwt.claim.sub', :'T1U', false);
set role authenticated;
select public.transition_request(:'req2', 'inspection_completed');
select public.submit_quotation(:'req2', 'final', '[{"item_type":"labor","description":"Pump swap","unit_price":2500},{"item_type":"spare_part","description":"Pump","unit_price":4000}]') as q2f \gset
reset role;
select set_config('request.jwt.claim.sub', :'CA', false);
set role authenticated;
select public.decide_quotation(:'q2f', false, 'Will buy a new machine');
reset role;
select set_config('request.jwt.claim.sub', :'T1U', false);
set role authenticated;
select public.submit_final_invoice(:'req2', 'Inspection only: pump worn, replacement declined') as job2 \gset
reset role;
select set_config('request.jwt.claim.sub', :'CA', false);
set role authenticated;
select public.confirm_completion(:'req2') as commission2 \gset
reset role;
select public.t_assert((select invoice_total = 300 and inspection_total = 300 and labor_total = 0 from public.completed_jobs where id = :'job2'), 'inspection-only invoice');
select public.t_assert((select commission_amount = 0 and technician_net = 300 and status = 'paid' from public.commissions where id = :'commission2'),
                       'inspection fee carries no commission');

-- ───────────── Cancellation and dispute rules ─────────────
select set_config('request.jwt.claim.sub', :'CB', false);
set role authenticated;
insert into public.business_branches (customer_profile_id, name, service_area_id, address_line)
values (public.my_customer_profile_id(), 'Maadi', :'area_maadi', 'Road 9') returning id as branch_b \gset
insert into public.customer_equipment (branch_id, category_id) values (:'branch_b', :'cat_2g') returning id as equip_b \gset
select (public.create_maintenance_request(:'branch_b', :'equip_b', 'Routine service please', 'normal')).id as req3 \gset
select public.t_expect_error(format($$select public.transition_request(%L, 'disputed', 'x')$$, :'req3'), 'invalid_transition');
select public.transition_request(:'req3', 'cancelled');
select public.t_expect_error(format($$select public.transition_request(%L, 'under_review')$$, :'req3'), 'request_closed');
reset role;

-- ───────────── Anonymous visitors ─────────────
select set_config('request.jwt.claim.sub', '', false);
set role anon;
select public.t_expect_error('select * from public.maintenance_requests', 'permission denied');
select public.t_expect_error('select * from public.users', 'permission denied');
select public.t_expect_count('select * from public.equipment_categories', 24, 'public catalogue readable');
select public.t_expect_count('select * from public.public_technician_directory()', 2, 'directory lists approved technicians only');
select public.t_assert((select display_name = 'Ahmed H.' from public.public_technician_directory() where technician_id = :'t1'), 'directory hides full name');
select public.t_expect_count('select * from public.reviews', 1, 'published reviews are public');
select public.t_assert((select count(*) = 1 and bool_and(technician_name = 'Ahmed' and business_type = 'specialty_cafe')
                        from public.public_testimonials()), 'testimonials: real reviews only, first names only');
select public.t_expect_error($$select public.create_maintenance_request(gen_random_uuid(), gen_random_uuid(), 'xxxxxx', 'normal')$$, 'permission denied');
reset role;

\echo 'ALL DATABASE TESTS PASSED'
