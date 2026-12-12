-- Run this once in Supabase: SQL Editor > New query > paste > Run.
create extension if not exists pgcrypto;

create table individuals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  full_name text not null, date_of_birth date not null,
  blood_group text, gender text, photo_path text,
  created_at timestamptz default now(), updated_at timestamptz default now());
create table doctors (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  name text not null, specialization text, created_at timestamptz default now());
create table hospitals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  name text not null, created_at timestamptz default now());
create table medical_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  individual_id uuid not null references individuals on delete cascade,
  event_date date not null, category text not null, title text not null,
  hospital_id uuid references hospitals, doctor_id uuid references doctors,
  description text, created_at timestamptz default now());
create table documents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  individual_id uuid not null references individuals on delete cascade,
  event_id uuid references medical_events on delete set null,
  category text, file_path text not null, file_name text,
  file_hash text not null, review_status text not null default 'pending_review',
  created_at timestamptz default now(), unique (individual_id, file_hash));
create table extracted_document_data (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  document_id uuid not null references documents on delete cascade,
  data jsonb not null, uncertain_fields jsonb,
  status text not null default 'pending_review', created_at timestamptz default now());
create table prescriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  individual_id uuid not null references individuals on delete cascade,
  event_id uuid references medical_events on delete set null,
  document_id uuid references documents on delete set null,
  doctor_id uuid references doctors, prescribed_on date);
create table medications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  prescription_id uuid not null references prescriptions on delete cascade,
  name text not null, strength text,
  morning numeric, afternoon numeric, night numeric, -- NULL means not stated, never 0
  food_timing text, start_date date, days int check (days > 0), end_date date,
  status text not null default 'pending_review');
create table consultations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  event_id uuid not null references medical_events on delete cascade,
  diagnosis text, advice text, follow_up_date date, fee numeric);
create table hospital_admissions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  event_id uuid references medical_events on delete set null,
  admission_date date not null, discharge_date date,
  diagnosis text, treatment text, procedures text,
  check (discharge_date is null or discharge_date >= admission_date));
create table discharge_summaries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  admission_id uuid not null references hospital_admissions on delete cascade,
  document_id uuid references documents on delete set null,
  advice text, follow_up text);
create table medical_bills (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  individual_id uuid not null references individuals on delete cascade,
  event_id uuid references medical_events on delete set null,
  document_id uuid references documents on delete set null,
  hospital_name text, bill_number text, bill_date date,
  total_amount numeric not null check (total_amount >= 0),
  unique (user_id, hospital_name, bill_number, bill_date));
create table medical_expenses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  bill_id uuid not null references medical_bills on delete cascade,
  category text, amount numeric not null);

-- Row Level Security: every table is private to its owner.
do $$ declare t text; begin
  foreach t in array array['individuals','doctors','hospitals','medical_events','documents',
    'extracted_document_data','prescriptions','medications','consultations','hospital_admissions',
    'discharge_summaries','medical_bills','medical_expenses'] loop
    execute format('alter table %I enable row level security', t);
    execute format('create policy "owner only" on %I for all using (user_id = auth.uid()) with check (user_id = auth.uid())', t);
    execute format('create index on %I (user_id)', t);
  end loop; end $$;
create index on medical_events (individual_id, event_date desc);

-- Private PDF storage: files live under <user id>/...
insert into storage.buckets (id, name, public) values ('medical-docs', 'medical-docs', false);
create policy "own files" on storage.objects for all
  using (bucket_id = 'medical-docs' and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'medical-docs' and (storage.foldername(name))[1] = auth.uid()::text);
