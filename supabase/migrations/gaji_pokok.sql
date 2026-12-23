CREATE OR REPLACE FUNCTION public.update_employee_base_salary(
  p_employee_id bigint,
  p_base_salary numeric
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public, pg_temp
AS $$
BEGIN
  IF p_base_salary IS NULL
     OR p_base_salary <= 0
     OR p_base_salary > 9999999999999.99 THEN
    RAISE EXCEPTION 'Gaji pokok harus lebih dari 0 dan sesuai batas kolom.'
    USING ERRCODE = '22023';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.tbl_pengguna AS pengguna
    WHERE pengguna.auth_id = auth.uid()
    AND pengguna.role = 'super_admin'
    AND pengguna.status = 'aktif'
    AND pengguna.status_persetujuan = 'approved'
  ) THEN
    RAISE EXCEPTION 'Hanya superadmin aktif yang dapat mengubah gaji pokok.'
    USING ERRCODE = '42501';
  END IF;

  UPDATE public.tbl_karyawan
  SET gaji_pokok = p_base_salary,
    updated_at = CURRENT_TIMESTAMP
  WHERE id_karyawan = p_employee_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Data karyawan tidak ditemukan.'
    USING ERRCODE = 'P0002';
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.update_employee_base_salary(bigint, numeric)
  FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.update_employee_base_salary(bigint, numeric)
  TO authenticated;