create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  nik text unique,
  role text not null default 'employee'
    check (role in ('employee', 'supervisor', 'hr', 'admin')),
  manager_id uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.payroll_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  request_type text not null check (
    request_type in (
      'Cuti',
      'Izin',
      'Sakit',
      'Lembur',
      'Koreksi Absensi',
      'Ambil Gaji',
      'On Call',
      'Lainnya'
    )
  ),
  reason text not null,
  start_date date,
  end_date date,
  duration_days integer check (duration_days is null or duration_days > 0),
  amount numeric(14, 2) check (amount is null or amount > 0),
  attachment_path text,
  status text not null default 'pending'
    check (status in ('pending', 'approved', 'rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (end_date is null or start_date is null or end_date >= start_date)
);

create table if not exists public.approval_steps (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.payroll_requests(id) on delete cascade,
  approver_id uuid not null references public.profiles(id) on delete restrict,
  step_order integer not null check (step_order > 0),
  status text not null default 'pending'
    check (status in ('pending', 'approved', 'rejected')),
  note text,
  created_at timestamptz not null default now(),
  decided_at timestamptz,
  unique (request_id, step_order),
  unique (request_id, approver_id)
);

create table if not exists public.payroll_records (
  id uuid primary key default gen_random_uuid(),
  employee_id uuid not null references public.profiles(id) on delete restrict,
  period_start date not null,
  period_end date not null,
  base_salary numeric(14, 2) not null default 0 check (base_salary >= 0),
  allowances numeric(14, 2) not null default 0 check (allowances >= 0),
  deductions numeric(14, 2) not null default 0 check (deductions >= 0),
  net_salary numeric(14, 2) generated always as
    (base_salary + allowances - deductions) stored,
  status text not null default 'processing'
    check (status in ('processing', 'paid')),
  paid_at timestamptz,
  created_at timestamptz not null default now(),
  check (period_end >= period_start)
);

create index if not exists payroll_requests_user_created_idx
  on public.payroll_requests (user_id, created_at desc);
create index if not exists approval_steps_approver_status_idx
  on public.approval_steps (approver_id, status, created_at desc);
create index if not exists payroll_records_employee_period_idx
  on public.payroll_records (employee_id, period_start desc);

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  insert into public.profiles (id, full_name, nik)
  values (
    new.id,
    coalesce(nullif(new.raw_user_meta_data ->> 'full_name', ''), 'Pengguna'),
    nullif(new.raw_user_meta_data ->> 'nik', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

create or replace function public.current_user_role()
returns text
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select role from public.profiles where id = auth.uid()
$$;

create or replace function public.is_request_visible(p_request_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.payroll_requests r
    where r.id = p_request_id
      and r.user_id = auth.uid()
  ) or exists (
    select 1
    from public.approval_steps s
    where s.request_id = p_request_id
      and s.approver_id = auth.uid()
  )
$$;

create or replace function public.submit_payroll_request(
  p_request_type text,
  p_reason text,
  p_start_date date default null,
  p_end_date date default null,
  p_duration_days integer default null,
  p_amount numeric default null,
  p_attachment_path text default null
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_user_id uuid := auth.uid();
  v_request_id uuid;
  v_manager_id uuid;
  v_admin_id uuid;
begin
  if v_user_id is null then
    raise exception 'Login diperlukan untuk mengirim pengajuan.';
  end if;

  insert into public.payroll_requests (
    user_id, request_type, reason, start_date, end_date,
    duration_days, amount, attachment_path
  )
  values (
    v_user_id, p_request_type, trim(p_reason), p_start_date, p_end_date,
    p_duration_days, p_amount, p_attachment_path
  )
  returning id into v_request_id;

  select manager_id into v_manager_id
  from public.profiles
  where id = v_user_id;

  select id into v_admin_id
  from public.profiles
  where role in ('admin', 'hr')
    and id <> v_user_id
    and (v_manager_id is null or id <> v_manager_id)
  order by case role when 'admin' then 0 else 1 end, created_at
  limit 1;

  if v_manager_id is not null then
    insert into public.approval_steps (request_id, approver_id, step_order)
    values (v_request_id, v_manager_id, 1);
    if v_admin_id is not null then
      insert into public.approval_steps (request_id, approver_id, step_order)
      values (v_request_id, v_admin_id, 2);
    end if;
  elsif v_admin_id is not null then
    insert into public.approval_steps (request_id, approver_id, step_order)
    values (v_request_id, v_admin_id, 1);
  else
    raise exception
      'Belum ada penyetuju. Minta admin mengatur supervisor atau HR terlebih dahulu.';
  end if;

  return v_request_id;
end;
$$;

create or replace function public.review_payroll_request(
  p_step_id uuid,
  p_decision text,
  p_note text default null
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_step public.approval_steps%rowtype;
begin
  if auth.uid() is null then
    raise exception 'Login diperlukan untuk meninjau pengajuan.';
  end if;
  if p_decision not in ('approved', 'rejected') then
    raise exception 'Keputusan tidak valid.';
  end if;

  select * into v_step
  from public.approval_steps
  where id = p_step_id
  for update;

  if not found or v_step.approver_id <> auth.uid() then
    raise exception 'Pengajuan tidak ditemukan atau bukan wewenang Anda.';
  end if;
  if v_step.status <> 'pending' then
    raise exception 'Pengajuan ini sudah ditinjau.';
  end if;
  if exists (
    select 1
    from public.approval_steps previous
    where previous.request_id = v_step.request_id
      and previous.step_order < v_step.step_order
      and previous.status <> 'approved'
  ) then
    raise exception 'Tunggu persetujuan tahap sebelumnya.';
  end if;

  update public.approval_steps
  set status = p_decision,
      note = nullif(trim(p_note), ''),
      decided_at = now()
  where id = p_step_id;

  if p_decision = 'rejected' then
    update public.payroll_requests
    set status = 'rejected', updated_at = now()
    where id = v_step.request_id;
  elsif not exists (
    select 1
    from public.approval_steps
    where request_id = v_step.request_id
      and status = 'pending'
  ) then
    update public.payroll_requests
    set status = 'approved', updated_at = now()
    where id = v_step.request_id;
  end if;
end;
$$;

alter table public.profiles enable row level security;
alter table public.payroll_requests enable row level security;
alter table public.approval_steps enable row level security;
alter table public.payroll_records enable row level security;

drop policy if exists "profiles_read_self_or_admin" on public.profiles;
create policy "profiles_read_self_or_admin"
  on public.profiles for select to authenticated
  using (id = auth.uid() or public.current_user_role() = 'admin');

drop policy if exists "requests_read_owner_or_approver" on public.payroll_requests;
create policy "requests_read_owner_or_approver"
  on public.payroll_requests for select to authenticated
  using (public.is_request_visible(id));

drop policy if exists "approval_steps_read_participants" on public.approval_steps;
create policy "approval_steps_read_participants"
  on public.approval_steps for select to authenticated
  using (
    approver_id = auth.uid()
    or public.is_request_visible(request_id)
  );

drop policy if exists "payroll_read_self_or_hr" on public.payroll_records;
create policy "payroll_read_self_or_hr"
  on public.payroll_records for select to authenticated
  using (
    employee_id = auth.uid()
    or public.current_user_role() in ('hr', 'admin')
  );

insert into storage.buckets (id, name, public, file_size_limit)
values ('request-attachments', 'request-attachments', false, 10485760)
on conflict (id) do update
set public = false, file_size_limit = 10485760;

drop policy if exists "request_attachments_insert_own" on storage.objects;
create policy "request_attachments_insert_own"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'request-attachments'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "request_attachments_read_own" on storage.objects;
create policy "request_attachments_read_own"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'request-attachments'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

revoke all on function public.submit_payroll_request(
  text, text, date, date, integer, numeric, text
) from public, anon;
grant execute on function public.submit_payroll_request(
  text, text, date, date, integer, numeric, text
) to authenticated;

revoke all on function public.review_payroll_request(uuid, text, text)
  from public, anon;
grant execute on function public.review_payroll_request(uuid, text, text)
  to authenticated;

grant select on public.profiles, public.payroll_requests,
  public.approval_steps, public.payroll_records to authenticated;
