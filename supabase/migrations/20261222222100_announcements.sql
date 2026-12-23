create table if not exists public.tbl_pengumuman (
    id uuid primary key default gen_random_uuid(),
    title text not null check (char_length(btrim(title)) between 1 and 120),
    body text not null check (char_length(btrim(body)) between 1 and 5000),
    is_published boolean not null default false,
    created_by uuid not null references auth.users(id),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    published_at timestamptz,
    check (not is_published or published_at is not null)
);

create index if not exists tbl_pengumuman_created_at_idx
    on public.tbl_pengumuman (created_at desc);

create index if not exists tbl_pengumuman_published_at_idx
    on public.tbl_pengumuman (published_at desc)
    where is_published = true;

alter table public.tbl_pengumuman enable row level security;

create policy "authenticated users can read published announcements"
on public.tbl_pengumuman
for select
to authenticated
using (
    exists (
        select 1
        from public.tbl_pengguna
        where tbl_pengguna.auth_id = auth.uid()
          and tbl_pengguna.status = 'aktif'
          and tbl_pengguna.status_persetujuan = 'approved'
          and (
              tbl_pengguna.role = 'super_admin'
              or tbl_pengumuman.is_published
          )
    )
);

create policy "super admins can create announcements"
on public.tbl_pengumuman
for insert
to authenticated
with check (
    created_by = auth.uid()
    and exists (
        select 1
        from public.tbl_pengguna
        where tbl_pengguna.auth_id = auth.uid()
          and tbl_pengguna.role = 'super_admin'
          and tbl_pengguna.status = 'aktif'
          and tbl_pengguna.status_persetujuan = 'approved'
    )
);

create policy "super admins can update announcements"
on public.tbl_pengumuman
for update
to authenticated
using (
    exists (
        select 1
        from public.tbl_pengguna
        where tbl_pengguna.auth_id = auth.uid()
          and tbl_pengguna.role = 'super_admin'
          and tbl_pengguna.status = 'aktif'
          and tbl_pengguna.status_persetujuan = 'approved'
    )
)
with check (
    exists (
        select 1
        from public.tbl_pengguna
        where tbl_pengguna.auth_id = auth.uid()
          and tbl_pengguna.role = 'super_admin'
          and tbl_pengguna.status = 'aktif'
          and tbl_pengguna.status_persetujuan = 'approved'
    )
);

create policy "super admins can delete announcements"
on public.tbl_pengumuman
for delete
to authenticated
using (
    exists (
        select 1
        from public.tbl_pengguna
        where tbl_pengguna.auth_id = auth.uid()
          and tbl_pengguna.role = 'super_admin'
          and tbl_pengguna.status = 'aktif'
          and tbl_pengguna.status_persetujuan = 'approved'
    )
);
