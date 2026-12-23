DROP POLICY IF EXISTS "employees can read own approved payroll"
  ON public.tbl_penggajian;

CREATE POLICY "employees can read own approved payroll"
  ON public.tbl_penggajian
  FOR SELECT
  TO authenticated
  USING (
    status IN ('approved', 'paid')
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
