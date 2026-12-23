ALTER TABLE public.tbl_penggajian
  ADD COLUMN IF NOT EXISTS slip_sent_at timestamp with time zone NULL;

DROP POLICY IF EXISTS "employees can read own approved payroll"
  ON public.tbl_penggajian;
CREATE POLICY "employees can read own approved payroll"
  ON public.tbl_penggajian
  FOR SELECT
  TO authenticated
  USING (
    status IN ('approved', 'paid')
    AND slip_sent_at IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.tbl_pengguna AS pengguna
      JOIN public.tbl_karyawan AS karyawan
        ON karyawan.id_pengguna = pengguna.id_pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
        AND karyawan.status = 'aktif'
        AND karyawan.id_karyawan = tbl_penggajian.id_karyawan
    )
  );

DROP POLICY IF EXISTS "users can read own notifications"
  ON public.tbl_notifikasi;
CREATE POLICY "users can read own notifications"
  ON public.tbl_notifikasi
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.id_pengguna = tbl_notifikasi.id_pengguna
        AND pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  );

DROP POLICY IF EXISTS "super admins can read payroll slip notifications"
  ON public.tbl_notifikasi;
CREATE POLICY "super admins can read payroll slip notifications"
  ON public.tbl_notifikasi
  FOR SELECT
  TO authenticated
  USING (
    tipe = 'penggajian'
    AND url LIKE 'slip-gaji:%'
    AND EXISTS (
      SELECT 1
      FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role = 'super_admin'
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  );

DROP POLICY IF EXISTS "super admins can send payroll slip notifications"
  ON public.tbl_notifikasi;
CREATE POLICY "super admins can send payroll slip notifications"
  ON public.tbl_notifikasi
  FOR INSERT
  TO authenticated
  WITH CHECK (
    tipe = 'penggajian'
    AND url LIKE 'slip-gaji:%'
    AND EXISTS (
      SELECT 1
      FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role = 'super_admin'
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
    AND EXISTS (
      SELECT 1
      FROM public.tbl_penggajian AS penggajian
      JOIN public.tbl_karyawan AS karyawan
        ON karyawan.id_karyawan = penggajian.id_karyawan
      WHERE penggajian.status IN ('approved', 'paid')
        AND tbl_notifikasi.url =
          'slip-gaji:' || penggajian.id_penggajian::text
        AND karyawan.id_pengguna = tbl_notifikasi.id_pengguna
        AND karyawan.status = 'aktif'
    )
  );
