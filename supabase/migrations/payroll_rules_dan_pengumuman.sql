BEGIN;

-- Link existing application accounts to Supabase Auth by matching email.
ALTER TABLE public.tbl_pengguna
  ADD COLUMN IF NOT EXISTS auth_id UUID
    REFERENCES auth.users(id) ON DELETE SET NULL;

UPDATE public.tbl_pengguna AS pengguna
SET auth_id = auth_user.id
FROM auth.users AS auth_user
WHERE pengguna.auth_id IS NULL
  AND lower(pengguna.email) = lower(auth_user.email)
  AND (
    SELECT count(*)
    FROM public.tbl_pengguna AS matching_pengguna
    WHERE lower(matching_pengguna.email) = lower(auth_user.email)
  ) = 1
  AND (
    SELECT count(*)
    FROM auth.users AS matching_auth_user
    WHERE lower(matching_auth_user.email) = lower(auth_user.email)
  ) = 1;

CREATE UNIQUE INDEX IF NOT EXISTS tbl_pengguna_auth_id_unique
  ON public.tbl_pengguna (auth_id)
  WHERE auth_id IS NOT NULL;

ALTER TABLE public.tbl_pengguna ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "users can read own account" ON public.tbl_pengguna;
CREATE POLICY "users can read own account"
  ON public.tbl_pengguna
  FOR SELECT
  TO authenticated
  USING (auth_id = (SELECT auth.uid()));

-- Store payroll rules in the existing application-settings table.
INSERT INTO public.tbl_pengaturan_aplikasi (kunci, nilai, created_at, updated_at)
VALUES (
  'aturan_penggajian',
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
  }'::JSONB,
  now(),
  now()
)
ON CONFLICT (kunci) DO NOTHING;

-- Payroll management reads these existing records to calculate and submit pay.
DROP POLICY IF EXISTS "payroll admins can read employees" ON public.tbl_karyawan;
CREATE POLICY "payroll admins can read employees"
  ON public.tbl_karyawan
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role = 'super_admin'
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  );

DROP POLICY IF EXISTS "employees can read own employee record" ON public.tbl_karyawan;
CREATE POLICY "employees can read own employee record"
  ON public.tbl_karyawan
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.id_pengguna = tbl_karyawan.id_pengguna
        AND pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  );

DROP POLICY IF EXISTS "payroll admins can read departments" ON public.tbl_departemen;
CREATE POLICY "payroll admins can read departments"
  ON public.tbl_departemen
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role = 'super_admin'
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  );

DROP POLICY IF EXISTS "approved users can read departments" ON public.tbl_departemen;
CREATE POLICY "approved users can read departments"
  ON public.tbl_departemen
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
        AND (
          pengguna.role = 'super_admin'
          OR EXISTS (
            SELECT 1 FROM public.tbl_karyawan AS karyawan
            WHERE karyawan.id_pengguna = pengguna.id_pengguna
              AND karyawan.id_departemen = tbl_departemen.id_departemen
              AND karyawan.status = 'aktif'
          )
        )
    )
  );

DROP POLICY IF EXISTS "payroll admins can read attendance" ON public.tbl_absensi;
CREATE POLICY "payroll admins can read attendance"
  ON public.tbl_absensi
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role = 'super_admin'
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  );

DROP POLICY IF EXISTS "payroll admins can read approved leave"
  ON public.tbl_izin_cuti;
CREATE POLICY "payroll admins can read approved leave"
  ON public.tbl_izin_cuti
  FOR SELECT
  TO authenticated
  USING (
    status = 'approved'
    AND EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role = 'super_admin'
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  );

DROP POLICY IF EXISTS "super admins can read payroll settings"
  ON public.tbl_pengaturan_aplikasi;
CREATE POLICY "super admins can read payroll settings"
  ON public.tbl_pengaturan_aplikasi
  FOR SELECT
  TO authenticated
  USING (
    kunci = 'aturan_penggajian'
    AND EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role = 'super_admin'
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  );

DROP POLICY IF EXISTS "super admins can insert payroll settings"
  ON public.tbl_pengaturan_aplikasi;
CREATE POLICY "super admins can insert payroll settings"
  ON public.tbl_pengaturan_aplikasi
  FOR INSERT
  TO authenticated
  WITH CHECK (
    kunci = 'aturan_penggajian'
    AND EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role = 'super_admin'
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  );

DROP POLICY IF EXISTS "super admins can update payroll settings"
  ON public.tbl_pengaturan_aplikasi;
CREATE POLICY "super admins can update payroll settings"
  ON public.tbl_pengaturan_aplikasi
  FOR UPDATE
  TO authenticated
  USING (
    kunci = 'aturan_penggajian'
    AND EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role = 'super_admin'
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  )
  WITH CHECK (
    kunci = 'aturan_penggajian'
    AND EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role = 'super_admin'
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  );

DROP POLICY IF EXISTS "payroll approvers can read payroll" ON public.tbl_penggajian;
CREATE POLICY "payroll approvers can read payroll"
  ON public.tbl_penggajian
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role IN ('super_admin', 'hrd', 'direktur')
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  );

DROP POLICY IF EXISTS "super admins can create payroll" ON public.tbl_penggajian;
CREATE POLICY "super admins can create payroll"
  ON public.tbl_penggajian
  FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role = 'super_admin'
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  );

DROP POLICY IF EXISTS "payroll approvers can update payroll" ON public.tbl_penggajian;
CREATE POLICY "payroll approvers can update payroll"
  ON public.tbl_penggajian
  FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role IN ('super_admin', 'hrd', 'direktur')
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role IN ('super_admin', 'hrd', 'direktur')
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  );

-- Announcements use the existing tbl_pengumuman columns and department mapping.
DROP POLICY IF EXISTS "approved users can read announcements"
  ON public.tbl_pengumuman;
CREATE POLICY "approved users can read announcements"
  ON public.tbl_pengumuman
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
        AND (
          pengguna.role = 'super_admin'
          OR lower(tbl_pengumuman.target) IN ('semua', 'all', 'everyone')
          OR EXISTS (
            SELECT 1
            FROM public.tbl_karyawan AS karyawan
            WHERE karyawan.id_pengguna = pengguna.id_pengguna
              AND karyawan.status = 'aktif'
              AND (
                karyawan.id_departemen = tbl_pengumuman.id_departemen
                OR EXISTS (
                  SELECT 1
                  FROM public.tbl_pengumuman_departemen AS pengumuman_departemen
                  WHERE pengumuman_departemen.id_pengumuman =
                        tbl_pengumuman.id_pengumuman
                    AND pengumuman_departemen.id_departemen =
                        karyawan.id_departemen
                )
              )
          )
        )
    )
  );

DROP POLICY IF EXISTS "super admins can create announcements"
  ON public.tbl_pengumuman;
CREATE POLICY "super admins can create announcements"
  ON public.tbl_pengumuman
  FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.id_pengguna = dibuat_oleh
        AND pengguna.role = 'super_admin'
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  );

DROP POLICY IF EXISTS "super admins can update announcements"
  ON public.tbl_pengumuman;
CREATE POLICY "super admins can update announcements"
  ON public.tbl_pengumuman
  FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role = 'super_admin'
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role = 'super_admin'
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  );

DROP POLICY IF EXISTS "super admins can delete announcements"
  ON public.tbl_pengumuman;
CREATE POLICY "super admins can delete announcements"
  ON public.tbl_pengumuman
  FOR DELETE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role = 'super_admin'
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  );

DROP POLICY IF EXISTS "approved users can read announcement departments"
  ON public.tbl_pengumuman_departemen;
CREATE POLICY "approved users can read announcement departments"
  ON public.tbl_pengumuman_departemen
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
        AND (
          pengguna.role = 'super_admin'
          OR EXISTS (
            SELECT 1 FROM public.tbl_karyawan AS karyawan
            WHERE karyawan.id_pengguna = pengguna.id_pengguna
              AND karyawan.id_departemen =
                  tbl_pengumuman_departemen.id_departemen
              AND karyawan.status = 'aktif'
          )
        )
    )
  );

DROP POLICY IF EXISTS "super admins can manage announcement departments"
  ON public.tbl_pengumuman_departemen;
CREATE POLICY "super admins can manage announcement departments"
  ON public.tbl_pengumuman_departemen
  FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role = 'super_admin'
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.tbl_pengguna AS pengguna
      WHERE pengguna.auth_id = (SELECT auth.uid())
        AND pengguna.role = 'super_admin'
        AND pengguna.status = 'aktif'
        AND pengguna.status_persetujuan = 'approved'
    )
  );

CREATE OR REPLACE FUNCTION public.save_announcement(
  p_id_pengumuman BIGINT,
  p_judul TEXT,
  p_isi TEXT,
  p_target TEXT,
  p_department_ids BIGINT[]
)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $function$
DECLARE
  actor_id BIGINT;
  announcement_id BIGINT;
BEGIN
  SELECT pengguna.id_pengguna
  INTO actor_id
  FROM public.tbl_pengguna AS pengguna
  WHERE pengguna.auth_id = (SELECT auth.uid())
    AND pengguna.role = 'super_admin'
    AND pengguna.status = 'aktif'
    AND pengguna.status_persetujuan = 'approved';

  IF actor_id IS NULL THEN
    RAISE EXCEPTION 'Akun tidak memiliki akses mengelola pengumuman.';
  END IF;

  IF p_target NOT IN ('semua', 'departemen') THEN
    RAISE EXCEPTION 'Target pengumuman tidak valid.';
  END IF;

  IF p_target = 'departemen'
     AND COALESCE(cardinality(p_department_ids), 0) = 0 THEN
    RAISE EXCEPTION 'Pilih minimal satu departemen.';
  END IF;

  IF p_id_pengumuman IS NULL THEN
    INSERT INTO public.tbl_pengumuman (
      judul,
      isi,
      target,
      id_departemen,
      dibuat_oleh,
      created_at,
      updated_at
    )
    VALUES (
      p_judul,
      p_isi,
      p_target,
      CASE
        WHEN p_target = 'departemen'
          AND cardinality(p_department_ids) = 1
        THEN p_department_ids[1]
        ELSE NULL
      END,
      actor_id,
      now(),
      now()
    )
    RETURNING id_pengumuman INTO announcement_id;
  ELSE
    UPDATE public.tbl_pengumuman
    SET judul = p_judul,
        isi = p_isi,
        target = p_target,
        id_departemen = CASE
          WHEN p_target = 'departemen'
            AND cardinality(p_department_ids) = 1
          THEN p_department_ids[1]
          ELSE NULL
        END,
        updated_at = now()
    WHERE id_pengumuman = p_id_pengumuman
    RETURNING id_pengumuman INTO announcement_id;

    IF announcement_id IS NULL THEN
      RAISE EXCEPTION 'Pengumuman tidak ditemukan atau akses ditolak.';
    END IF;
  END IF;

  DELETE FROM public.tbl_pengumuman_departemen
  WHERE id_pengumuman = announcement_id;

  IF p_target = 'departemen' THEN
    INSERT INTO public.tbl_pengumuman_departemen (
      id_pengumuman,
      id_departemen
    )
    SELECT announcement_id, department_id
    FROM unnest(p_department_ids) AS department_id
    ON CONFLICT (id_pengumuman, id_departemen) DO NOTHING;
  END IF;

  RETURN announcement_id;
END;
$function$;

REVOKE ALL ON FUNCTION public.save_announcement(
  BIGINT, TEXT, TEXT, TEXT, BIGINT[]
) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.save_announcement(
  BIGINT, TEXT, TEXT, TEXT, BIGINT[]
) TO authenticated;

COMMIT;
