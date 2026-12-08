-- CoffeeFix — 0001 schema
-- Tables, enums, constraints, indexes and timestamp triggers.
-- Money: numeric(12,2) in EGP. Times: timestamptz (UTC), displayed in Africa/Cairo.

create extension if not exists pgcrypto;

-- ───────────────────────── Enums ─────────────────────────
create type public.user_role as enum ('customer','technician','company_manager','admin','super_admin');
create type public.account_status as enum ('active','suspended');
create type public.approval_status as enum ('pending','approved','rejected','suspended');
create type public.request_status as enum (
  'new_request','under_review','waiting_responses','technician_assigned',
  'inspection_scheduled','inspection_completed','quotation_submitted','awaiting_approval',
  'approved','repair_in_progress','awaiting_confirmation','completed','cancelled','disputed');
create type public.urgency_level as enum ('emergency','urgent','normal');
create type public.invitation_status as enum ('sent','accepted','declined','expired','withdrawn');
create type public.quotation_kind as enum ('initial','final','revision');
create type public.quotation_status as enum ('submitted','approved','rejected','superseded','withdrawn');
create type public.quotation_item_type as enum ('inspection','labor','spare_part','transport','other');
create type public.approval_decision as enum ('approved','rejected');
create type public.commission_status as enum ('pending','due','partially_paid','paid','waived');
create type public.payment_method as enum ('cash','bank_transfer','instapay','wallet','other');
create type public.document_status as enum ('pending','verified','rejected');
create type public.complaint_status as enum ('open','investigating','resolved','rejected');
create type public.review_status as enum ('published','hidden');
create type public.report_status as enum ('open','dismissed','actioned');
create type public.notification_channel as enum ('in_app','email','whatsapp');
create type public.delivery_status as enum ('queued','sent','failed');
create type public.appointment_kind as enum ('inspection','repair');
create type public.appointment_status as enum ('scheduled','done','cancelled');

-- ───────────────────────── Helpers ─────────────────────────
create or replace function public.tg_set_updated_at() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

-- ───────────────────────── Identity ─────────────────────────
create table public.roles (
  code     public.user_role primary key,
  name_ar  text not null,
  name_en  text not null
);

create table public.users (
  id          uuid primary key references auth.users(id) on delete cascade,
  role        public.user_role not null default 'customer' references public.roles(code),
  full_name   text not null default '' check (char_length(full_name) <= 120),
  email       text,
  phone       text check (phone is null or phone ~ '^\+?[0-9 ]{7,20}$'),
  locale      text not null default 'ar' check (locale in ('ar','en')),
  status      public.account_status not null default 'active',
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index users_role_idx on public.users(role);

create table public.service_areas (
  id          uuid primary key default gen_random_uuid(),
  governorate text not null,
  name_ar     text not null,
  name_en     text not null,
  is_active   boolean not null default true,
  sort_order  int not null default 0,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  unique (governorate, name_en)
);

create table public.customer_profiles (
  id             uuid primary key default gen_random_uuid(),
  owner_user_id  uuid not null unique references public.users(id) on delete cascade,
  business_name  text not null check (char_length(business_name) between 2 and 120),
  business_type  text not null default 'specialty_cafe'
                 check (business_type in ('specialty_cafe','cafe','restaurant','hotel','office','bakery','other')),
  tax_id         text,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

create table public.business_branches (
  id                   uuid primary key default gen_random_uuid(),
  customer_profile_id  uuid not null references public.customer_profiles(id) on delete cascade,
  name                 text not null check (char_length(name) between 1 and 120),
  service_area_id      uuid not null references public.service_areas(id),
  address_line         text not null check (char_length(address_line) between 3 and 300),
  lat                  numeric(9,6),
  lng                  numeric(9,6),
  contact_phone        text,
  is_active            boolean not null default true,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now()
);
create index business_branches_customer_idx on public.business_branches(customer_profile_id);
create index business_branches_area_idx on public.business_branches(service_area_id);

create table public.maintenance_companies (
  id                      uuid primary key default gen_random_uuid(),
  manager_user_id         uuid not null unique references public.users(id) on delete cascade,
  name                    text not null check (char_length(name) between 2 and 120),
  commercial_register_no  text,
  status                  public.approval_status not null default 'pending',
  created_at              timestamptz not null default now(),
  updated_at              timestamptz not null default now()
);

create table public.technician_profiles (
  id                        uuid primary key default gen_random_uuid(),
  user_id                   uuid not null unique references public.users(id) on delete cascade,
  company_id                uuid references public.maintenance_companies(id) on delete set null,
  bio                       text check (bio is null or char_length(bio) <= 2000),
  years_experience          int check (years_experience is null or years_experience between 0 and 60),
  approval_status           public.approval_status not null default 'pending',
  approval_note             text,
  approved_by               uuid references public.users(id),
  approved_at               timestamptz,
  is_available              boolean not null default false,
  commission_rate_override  numeric(5,4) check (commission_rate_override is null or commission_rate_override between 0 and 1),
  rating_avg                numeric(3,2) not null default 0,
  rating_count              int not null default 0,
  jobs_completed            int not null default 0,
  created_at                timestamptz not null default now(),
  updated_at                timestamptz not null default now()
);
create index technician_profiles_company_idx on public.technician_profiles(company_id);
create index technician_profiles_status_idx on public.technician_profiles(approval_status, is_available);

create table public.technician_documents (
  id                   uuid primary key default gen_random_uuid(),
  technician_id        uuid not null references public.technician_profiles(id) on delete cascade,
  doc_type             text not null check (doc_type in ('national_id','certificate','experience_letter','commercial_register','other')),
  storage_path         text not null,
  verification_status  public.document_status not null default 'pending',
  verified_by          uuid references public.users(id),
  verified_at          timestamptz,
  created_at           timestamptz not null default now()
);
create index technician_documents_tech_idx on public.technician_documents(technician_id);

-- ───────────────────────── Catalogue ─────────────────────────
create table public.equipment_categories (
  id          uuid primary key default gen_random_uuid(),
  parent_id   uuid references public.equipment_categories(id) on delete cascade,
  slug        text not null unique check (slug ~ '^[a-z0-9-]+$'),
  name_ar     text not null,
  name_en     text not null,
  sort_order  int not null default 0,
  is_active   boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index equipment_categories_parent_idx on public.equipment_categories(parent_id);

create table public.equipment_brands (
  id          uuid primary key default gen_random_uuid(),
  name        text not null unique,
  is_active   boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create table public.equipment_models (
  id           uuid primary key default gen_random_uuid(),
  brand_id     uuid not null references public.equipment_brands(id) on delete cascade,
  category_id  uuid not null references public.equipment_categories(id),
  name         text not null,
  is_active    boolean not null default true,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  unique (brand_id, name)
);
create index equipment_models_category_idx on public.equipment_models(category_id);

create table public.problem_types (
  id           uuid primary key default gen_random_uuid(),
  category_id  uuid not null references public.equipment_categories(id) on delete cascade,
  name_ar      text not null,
  name_en      text not null,
  sort_order   int not null default 0,
  is_active    boolean not null default true,
  created_at   timestamptz not null default now()
);
create index problem_types_category_idx on public.problem_types(category_id);

create table public.service_categories (
  id          uuid primary key default gen_random_uuid(),
  slug        text not null unique,
  name_ar     text not null,
  name_en     text not null,
  is_active   boolean not null default true,
  sort_order  int not null default 0,
  created_at  timestamptz not null default now()
);

-- Technician capabilities
create table public.technician_specializations (
  technician_id  uuid not null references public.technician_profiles(id) on delete cascade,
  category_id    uuid not null references public.equipment_categories(id) on delete cascade,
  primary key (technician_id, category_id)
);
create index technician_specializations_cat_idx on public.technician_specializations(category_id);

create table public.technician_brands (
  id             uuid primary key default gen_random_uuid(),
  technician_id  uuid not null references public.technician_profiles(id) on delete cascade,
  brand_id       uuid not null references public.equipment_brands(id) on delete cascade,
  model_id       uuid references public.equipment_models(id) on delete cascade,
  unique nulls not distinct (technician_id, brand_id, model_id)
);
create index technician_brands_brand_idx on public.technician_brands(brand_id);

create table public.technician_service_areas (
  technician_id    uuid not null references public.technician_profiles(id) on delete cascade,
  service_area_id  uuid not null references public.service_areas(id) on delete cascade,
  primary key (technician_id, service_area_id)
);
create index technician_service_areas_area_idx on public.technician_service_areas(service_area_id);

create table public.technician_working_hours (
  id             uuid primary key default gen_random_uuid(),
  technician_id  uuid not null references public.technician_profiles(id) on delete cascade,
  weekday        smallint not null check (weekday between 0 and 6),
  starts_at      time not null,
  ends_at        time not null,
  check (ends_at > starts_at)
);
create index technician_working_hours_tech_idx on public.technician_working_hours(technician_id);

-- ───────────────────────── Equipment & requests ─────────────────────────
create table public.customer_equipment (
  id                 uuid primary key default gen_random_uuid(),
  branch_id          uuid not null references public.business_branches(id) on delete cascade,
  category_id        uuid not null references public.equipment_categories(id),
  brand_id           uuid references public.equipment_brands(id),
  model_id           uuid references public.equipment_models(id),
  custom_model       text,
  serial_number      text,
  purchase_date      date,
  installation_date  date,
  notes              text,
  status             text not null default 'active' check (status in ('active','retired')),
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);
create index customer_equipment_branch_idx on public.customer_equipment(branch_id);

create sequence public.request_number_seq;

create table public.maintenance_requests (
  id                      uuid primary key default gen_random_uuid(),
  request_number          text not null unique,
  customer_profile_id     uuid not null references public.customer_profiles(id),
  branch_id               uuid not null references public.business_branches(id),
  service_area_id         uuid not null references public.service_areas(id),
  equipment_id            uuid not null references public.customer_equipment(id),
  service_category_id     uuid references public.service_categories(id),
  problem_type_id         uuid references public.problem_types(id),
  description             text not null check (char_length(description) between 5 and 4000),
  additional_notes        text check (additional_notes is null or char_length(additional_notes) <= 2000),
  urgency                 public.urgency_level not null,
  status                  public.request_status not null default 'new_request',
  status_before_dispute   public.request_status,
  assigned_technician_id  uuid references public.technician_profiles(id),
  selected_quotation_id   uuid,
  cancel_reason           text,
  created_by              uuid not null references public.users(id),
  created_at              timestamptz not null default now(),
  updated_at              timestamptz not null default now(),
  closed_at               timestamptz
);
create index maintenance_requests_customer_idx on public.maintenance_requests(customer_profile_id);
create index maintenance_requests_branch_idx on public.maintenance_requests(branch_id);
create index maintenance_requests_equipment_idx on public.maintenance_requests(equipment_id);
create index maintenance_requests_status_idx on public.maintenance_requests(status, created_at desc);
create index maintenance_requests_assigned_idx on public.maintenance_requests(assigned_technician_id);
create index maintenance_requests_area_idx on public.maintenance_requests(service_area_id);

create table public.request_attachments (
  id            uuid primary key default gen_random_uuid(),
  request_id    uuid not null references public.maintenance_requests(id) on delete cascade,
  storage_path  text not null,
  mime_type     text not null check (mime_type ~ '^(image|video)/'),
  size_bytes    bigint not null check (size_bytes > 0 and size_bytes <= 52428800),
  uploaded_by   uuid not null references public.users(id),
  created_at    timestamptz not null default now()
);
create index request_attachments_request_idx on public.request_attachments(request_id);

create table public.request_messages (
  id               uuid primary key default gen_random_uuid(),
  request_id       uuid not null references public.maintenance_requests(id) on delete cascade,
  sender_id        uuid not null references public.users(id),
  body             text not null check (char_length(body) between 1 and 4000),
  attachment_path  text,
  read_at          timestamptz,
  created_at       timestamptz not null default now()
);
create index request_messages_request_idx on public.request_messages(request_id, created_at);

create table public.maintenance_status_history (
  id           uuid primary key default gen_random_uuid(),
  request_id   uuid not null references public.maintenance_requests(id) on delete cascade,
  from_status  public.request_status,
  to_status    public.request_status not null,
  changed_by   uuid references public.users(id),
  note         text,
  changed_at   timestamptz not null default now()
);
create index maintenance_status_history_request_idx on public.maintenance_status_history(request_id, changed_at);

create table public.request_appointments (
  id             uuid primary key default gen_random_uuid(),
  request_id     uuid not null references public.maintenance_requests(id) on delete cascade,
  technician_id  uuid not null references public.technician_profiles(id),
  kind           public.appointment_kind not null,
  scheduled_for  timestamptz not null,
  status         public.appointment_status not null default 'scheduled',
  created_at     timestamptz not null default now()
);
create index request_appointments_request_idx on public.request_appointments(request_id);

-- ───────────────────────── Matching & quotations ─────────────────────────
create table public.technician_invitations (
  id             uuid primary key default gen_random_uuid(),
  request_id     uuid not null references public.maintenance_requests(id) on delete cascade,
  technician_id  uuid not null references public.technician_profiles(id) on delete cascade,
  invited_by     uuid references public.users(id),
  status         public.invitation_status not null default 'sent',
  expires_at     timestamptz,
  responded_at   timestamptz,
  created_at     timestamptz not null default now(),
  unique (request_id, technician_id)
);
create index technician_invitations_tech_idx on public.technician_invitations(technician_id, status);

create table public.quotations (
  id                  uuid primary key default gen_random_uuid(),
  request_id          uuid not null references public.maintenance_requests(id) on delete cascade,
  technician_id       uuid not null references public.technician_profiles(id),
  kind                public.quotation_kind not null,
  version_no          int not null check (version_no >= 1),
  supersedes_id       uuid references public.quotations(id),
  status              public.quotation_status not null default 'submitted',
  -- For a revision: the request status to return to once the customer decides
  resume_status       public.request_status,
  estimated_duration  text check (estimated_duration is null or char_length(estimated_duration) <= 200),
  warranty_terms      text check (warranty_terms is null or char_length(warranty_terms) <= 1000),
  notes               text check (notes is null or char_length(notes) <= 2000),
  inspection_total    numeric(12,2) not null default 0 check (inspection_total >= 0),
  labor_total         numeric(12,2) not null default 0 check (labor_total >= 0),
  parts_total         numeric(12,2) not null default 0 check (parts_total >= 0),
  transport_total     numeric(12,2) not null default 0 check (transport_total >= 0),
  other_total         numeric(12,2) not null default 0 check (other_total >= 0),
  total               numeric(12,2) generated always as
                      (inspection_total + labor_total + parts_total + transport_total + other_total) stored,
  created_at          timestamptz not null default now(),
  unique (request_id, technician_id, version_no)
);
create index quotations_request_idx on public.quotations(request_id, technician_id);

alter table public.maintenance_requests
  add constraint maintenance_requests_selected_quotation_fk
  foreign key (selected_quotation_id) references public.quotations(id);

create table public.quotation_items (
  id            uuid primary key default gen_random_uuid(),
  quotation_id  uuid not null references public.quotations(id) on delete cascade,
  item_type     public.quotation_item_type not null,
  description   text not null check (char_length(description) between 1 and 300),
  quantity      numeric(10,2) not null default 1 check (quantity > 0),
  unit_price    numeric(12,2) not null check (unit_price >= 0),
  line_total    numeric(12,2) generated always as (round(quantity * unit_price, 2)) stored,
  sort_order    int not null default 0
);
create index quotation_items_quotation_idx on public.quotation_items(quotation_id);

create table public.quotation_approvals (
  id                  uuid primary key default gen_random_uuid(),
  quotation_id        uuid not null references public.quotations(id) on delete cascade,
  decided_by          uuid not null references public.users(id),
  decision            public.approval_decision not null,
  comment             text,
  quotation_snapshot  jsonb not null,
  decided_at          timestamptz not null default now()
);
create index quotation_approvals_quotation_idx on public.quotation_approvals(quotation_id);

-- ───────────────────────── Jobs, money, trust ─────────────────────────
create table public.completed_jobs (
  id                     uuid primary key default gen_random_uuid(),
  request_id             uuid not null unique references public.maintenance_requests(id) on delete cascade,
  technician_id          uuid not null references public.technician_profiles(id),
  final_quotation_id     uuid not null references public.quotations(id),
  work_summary           text not null check (char_length(work_summary) between 3 and 4000),
  parts_replaced         jsonb not null default '[]'::jsonb,
  before_photo_paths     text[] not null default '{}',
  after_photo_paths      text[] not null default '{}',
  inspection_total       numeric(12,2) not null default 0,
  labor_total            numeric(12,2) not null default 0,
  parts_total            numeric(12,2) not null default 0,
  transport_total        numeric(12,2) not null default 0,
  other_total            numeric(12,2) not null default 0,
  invoice_total          numeric(12,2) not null,
  submitted_at           timestamptz not null default now(),
  customer_confirmed_at  timestamptz,
  check (invoice_total = inspection_total + labor_total + parts_total + transport_total + other_total)
);
create index completed_jobs_technician_idx on public.completed_jobs(technician_id);

create table public.commissions (
  id                 uuid primary key default gen_random_uuid(),
  completed_job_id   uuid not null unique references public.completed_jobs(id) on delete cascade,
  technician_id      uuid not null references public.technician_profiles(id),
  commission_base    numeric(12,2) not null check (commission_base >= 0),
  commission_rate    numeric(5,4) not null check (commission_rate between 0 and 1),
  commission_amount  numeric(12,2) not null check (commission_amount >= 0),
  invoice_total      numeric(12,2) not null,
  technician_net     numeric(12,2) not null,
  amount_paid        numeric(12,2) not null default 0 check (amount_paid >= 0),
  status             public.commission_status not null default 'pending',
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  check (amount_paid <= commission_amount),
  check (commission_amount = round(commission_base * commission_rate, 2)),
  check (technician_net = invoice_total - commission_amount)
);
create index commissions_technician_idx on public.commissions(technician_id, status);

create table public.commission_payments (
  id             uuid primary key default gen_random_uuid(),
  commission_id  uuid not null references public.commissions(id) on delete cascade,
  amount         numeric(12,2) not null check (amount > 0),
  method         public.payment_method not null,
  reference      text,
  recorded_by    uuid not null references public.users(id),
  paid_at        timestamptz not null default now(),
  created_at     timestamptz not null default now()
);
create index commission_payments_commission_idx on public.commission_payments(commission_id);

create table public.reviews (
  id                   uuid primary key default gen_random_uuid(),
  completed_job_id     uuid not null unique references public.completed_jobs(id) on delete cascade,
  customer_profile_id  uuid not null references public.customer_profiles(id),
  technician_id        uuid not null references public.technician_profiles(id),
  overall              smallint not null check (overall between 1 and 5),
  quality              smallint not null check (quality between 1 and 5),
  punctuality          smallint not null check (punctuality between 1 and 5),
  communication        smallint not null check (communication between 1 and 5),
  price_transparency   smallint not null check (price_transparency between 1 and 5),
  comment              text check (comment is null or char_length(comment) <= 2000),
  status               public.review_status not null default 'published',
  created_at           timestamptz not null default now()
);
create index reviews_technician_idx on public.reviews(technician_id, status);

create table public.review_reports (
  id           uuid primary key default gen_random_uuid(),
  review_id    uuid not null references public.reviews(id) on delete cascade,
  reported_by  uuid not null references public.users(id),
  reason       text not null check (char_length(reason) between 3 and 1000),
  status       public.report_status not null default 'open',
  resolved_by  uuid references public.users(id),
  resolved_at  timestamptz,
  created_at   timestamptz not null default now()
);

create table public.complaints (
  id               uuid primary key default gen_random_uuid(),
  request_id       uuid references public.maintenance_requests(id) on delete set null,
  opened_by        uuid not null references public.users(id),
  against_user_id  uuid references public.users(id),
  category         text not null check (category in ('quality','price','punctuality','behaviour','payment','other')),
  description      text not null check (char_length(description) between 5 and 4000),
  status           public.complaint_status not null default 'open',
  resolution       text,
  resolved_by      uuid references public.users(id),
  resolved_at      timestamptz,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);
create index complaints_status_idx on public.complaints(status, created_at desc);

-- ───────────────────────── Platform ─────────────────────────
create table public.notifications (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null references public.users(id) on delete cascade,
  type             text not null,
  title            text not null,
  body             text,
  link             text,
  channel          public.notification_channel not null default 'in_app',
  -- Only set for external channels once a provider reports back. In-app rows stay null:
  -- the platform never claims a delivery it cannot observe.
  delivery_status  public.delivery_status,
  read_at          timestamptz,
  created_at       timestamptz not null default now()
);
create index notifications_user_idx on public.notifications(user_id, created_at desc);

create table public.announcements (
  id            uuid primary key default gen_random_uuid(),
  audience      text not null default 'all' check (audience in ('all','customers','technicians','public')),
  title_ar      text not null,
  title_en      text,
  body_ar       text not null,
  body_en       text,
  published_at  timestamptz,
  created_by    uuid references public.users(id),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create table public.audit_logs (
  id           bigint generated always as identity primary key,
  actor_id     uuid references public.users(id) on delete set null,
  action       text not null,
  entity_type  text not null,
  entity_id    text,
  before       jsonb,
  after        jsonb,
  created_at   timestamptz not null default now()
);
create index audit_logs_entity_idx on public.audit_logs(entity_type, entity_id);
create index audit_logs_created_idx on public.audit_logs(created_at desc);

create table public.platform_settings (
  key                   text primary key check (key ~ '^[a-z_]+$'),
  value                 jsonb not null,
  description           text,
  requires_super_admin  boolean not null default false,
  updated_by            uuid references public.users(id),
  updated_at            timestamptz not null default now()
);

-- ───────────────────────── updated_at triggers ─────────────────────────
do $$
declare t text;
begin
  foreach t in array array[
    'users','service_areas','customer_profiles','business_branches','maintenance_companies',
    'technician_profiles','equipment_categories','equipment_brands','equipment_models',
    'customer_equipment','maintenance_requests','commissions','complaints','announcements']
  loop
    execute format('create trigger set_updated_at before update on public.%I
                    for each row execute function public.tg_set_updated_at()', t);
  end loop;
end $$;
