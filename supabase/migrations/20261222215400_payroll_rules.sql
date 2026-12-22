create table if not exists public.tbl_aturan_penggajian (
    id smallint primary key check (id = 1),
    konfigurasi jsonb not null,
    updated_at timestamptz not null default now(),
    updated_by uuid references auth.users(id)
);

alter table public.tbl_aturan_penggajian enable row level security;

create policy "super admins can read payroll settings"
on public.tbl_aturan_penggajian
for select
to authenticated
using (
    exists (
        select 1
        from public.tbl_pengguna
        where tbl_pengguna.auth_id = auth.uid()
          and tbl_pengguna.role = 'super_admin'
    )
);

create policy "super admins can insert payroll settings"
on public.tbl_aturan_penggajian
for insert
to authenticated
with check (
    exists (
        select 1
        from public.tbl_pengguna
        where tbl_pengguna.auth_id = auth.uid()
          and tbl_pengguna.role = 'super_admin'
    )
);

create policy "super admins can update payroll settings"
on public.tbl_aturan_penggajian
for update
to authenticated
using (
    exists (
        select 1
        from public.tbl_pengguna
        where tbl_pengguna.auth_id = auth.uid()
          and tbl_pengguna.role = 'super_admin'
    )
)
with check (
    exists (
        select 1
        from public.tbl_pengguna
        where tbl_pengguna.auth_id = auth.uid()
          and tbl_pengguna.role = 'super_admin'
    )
);

insert into public.tbl_aturan_penggajian (id, konfigurasi)
values (
    1,
    '{
      "cutoff_day": 28,
      "leave_workdays": 22,
      "meal_daily_amount": 0,
      "meal_late_deduction": 0,
      "meal_missing_punch_deduction": 0,
      "meal_half_day_deduction": 0,
      "meal_leave_deduction": 0,
      "components": [
        {
          "key": "premi_kehadiran",
          "name": "Premi Kehadiran",
          "category": "earning",
          "attendance_metric": "both",
          "amount": 0,
          "late_rules": [],
          "absence_rules": []
        },
        {
          "key": "potongan_keterlambatan",
          "name": "Potongan Keterlambatan",
          "category": "deduction",
          "attendance_metric": "late",
          "amount": 0,
          "late_rules": [],
          "absence_rules": []
        }
      ]
    }'::jsonb
)
on conflict (id) do nothing;
