-- Sample records ported from the provided MySQL dump.
-- Password hashes, remember tokens, contact details, addresses, ID document paths,
-- and bank account fields are intentionally not imported.
-- Run once after mysql_port.sql; this is safe to re-run by primary key.

insert into public.tbl_departemen (id_departemen, nama_departemen, deskripsi, created_at, updated_at) values
  (1, 'General', NULL, '2026-10-24 09:25:12', '2026-10-24 09:25:12'),
  (2, 'Marketing', NULL, '2026-10-24 09:25:24', '2026-10-24 09:25:24'),
  (3, 'Creative', NULL, '2026-10-24 09:25:24', '2026-10-24 09:25:24'),
  (4, 'Teknis Lapangan', NULL, '2026-10-24 09:25:24', '2026-10-24 09:25:24'),
  (5, 'Administrasi', NULL, '2026-10-24 09:25:24', '2026-10-24 09:25:24')
on conflict do nothing;


insert into public.tbl_pengguna (id_pengguna, username, email, role, status, status_persetujuan, foto_profil, approved_by, approved_at, terakhir_aktif, email_verified_at, created_at, updated_at) values
  (1, 'superadmin', 'superadmin@tintainspirasi.co.id', 'super_admin', 'aktif', 'approved', NULL, NULL, '2026-10-24 09:25:13', '2026-11-28 03:29:09', NULL, '2026-10-24 09:25:13', '2026-10-24 20:37:37'),
  (2, 'demo1', 'demo1@tintainspirasi.test', 'karyawan', 'aktif', 'approved', NULL, NULL, '2026-10-24 09:25:24', NULL, NULL, '2026-10-24 09:25:24', '2026-10-24 09:25:24'),
  (3, 'demo2', 'demo2@tintainspirasi.test', 'karyawan', 'aktif', 'approved', NULL, NULL, '2026-10-24 09:25:24', NULL, NULL, '2026-10-24 09:25:24', '2026-10-24 09:25:24'),
  (4, 'demo3', 'demo3@tintainspirasi.test', 'karyawan', 'aktif', 'approved', NULL, NULL, '2026-10-24 09:25:24', NULL, NULL, '2026-10-24 09:25:25', '2026-10-24 09:25:25'),
  (5, 'demo4', 'demo4@tintainspirasi.test', 'karyawan', 'aktif', 'approved', NULL, NULL, '2026-10-24 09:25:25', NULL, NULL, '2026-10-24 09:25:25', '2026-10-24 09:25:25'),
  (6, 'demo5', 'demo5@tintainspirasi.test', 'karyawan', 'aktif', 'approved', NULL, NULL, '2026-10-24 09:25:25', NULL, NULL, '2026-10-24 09:25:25', '2026-10-24 09:25:25'),
  (7, 'demo6', 'demo6@tintainspirasi.test', 'karyawan', 'aktif', 'approved', NULL, NULL, '2026-10-24 09:25:25', NULL, NULL, '2026-10-24 09:25:25', '2026-10-24 09:25:25'),
  (8, 'demo7', 'demo7@tintainspirasi.test', 'karyawan', 'aktif', 'approved', NULL, NULL, '2026-10-24 09:25:25', NULL, NULL, '2026-10-24 09:25:26', '2026-10-24 09:25:26'),
  (9, 'demo8', 'demo8@tintainspirasi.test', 'karyawan', 'aktif', 'approved', NULL, NULL, '2026-10-24 09:25:26', NULL, NULL, '2026-10-24 09:25:26', '2026-10-24 09:25:26'),
  (10, 'demo9', 'demo9@tintainspirasi.test', 'karyawan', 'aktif', 'approved', NULL, NULL, '2026-10-24 09:25:26', NULL, NULL, '2026-10-24 09:25:26', '2026-10-24 09:25:26'),
  (11, 'demo10', 'demo10@tintainspirasi.test', 'karyawan', 'nonaktif', 'approved', NULL, NULL, '2026-10-24 09:25:26', NULL, NULL, '2026-10-24 09:25:26', '2026-11-03 03:27:22'),
  (12, 'demo11', 'demo11@tintainspirasi.test', 'karyawan', 'aktif', 'approved', NULL, NULL, '2026-10-24 09:25:26', NULL, NULL, '2026-10-24 09:25:26', '2026-10-24 09:25:26'),
  (13, 'demo12', 'demo12@tintainspirasi.test', 'karyawan', 'aktif', 'approved', NULL, NULL, '2026-10-24 09:25:26', NULL, NULL, '2026-10-24 09:25:27', '2026-10-24 09:25:27'),
  (14, 'adhi', 'adhi@gmail.com', 'karyawan', 'aktif', 'approved', NULL, 1, '2026-11-28 02:18:16', '2026-11-28 02:18:38', NULL, '2026-11-28 02:18:16', '2026-11-28 02:18:16')
on conflict do nothing;


insert into public.tbl_karyawan (id_karyawan, id_pengguna, id_departemen, id_atasan, nik, nama_lengkap, jabatan, tanggal_masuk, no_telepon, alamat, jenis_kelamin, tanggal_lahir, status_kepegawaian, gaji_pokok, sisa_cuti, status, dokumen_ktp, nama_bank, no_rekening, nama_pemilik_rekening, created_at, updated_at) values
  (1, 2, 3, NULL, '33023123123123', 'Ageng Saputro', 'Staff Marketing', '2026-04-24', NULL, NULL, 'L', NULL, 'tetap', 4500000.00, 122, 'aktif', NULL, NULL, NULL, NULL, '2026-10-24 09:25:24', '2026-11-03 03:25:17'),
  (2, 3, 3, NULL, '3302000000000002', 'Eka Bayu Wiguna', 'Desainer', '2026-04-24', NULL, NULL, NULL, NULL, 'tetap', 4500000.00, 12, 'aktif', NULL, NULL, NULL, NULL, '2026-10-24 09:25:24', '2026-10-24 09:25:24'),
  (3, 4, 4, NULL, '3302000000000003', 'Dewi Lestari', 'Teknisi Lapangan', '2026-04-24', NULL, NULL, NULL, NULL, 'tetap', 4500000.00, 12, 'aktif', NULL, NULL, NULL, NULL, '2026-10-24 09:25:25', '2026-10-24 09:25:25'),
  (4, 5, 5, NULL, '3302000000000004', 'Rizky Pratama', 'Admin', '2026-04-24', NULL, NULL, NULL, NULL, 'tetap', 4500000.00, 12, 'aktif', NULL, NULL, NULL, NULL, '2026-10-24 09:25:25', '2026-10-24 09:25:25'),
  (5, 6, 2, NULL, '3302000000000005', 'Siti Nurhaliza', 'Staff Marketing', '2026-04-24', NULL, NULL, NULL, NULL, 'tetap', 4500000.00, 12, 'aktif', NULL, NULL, NULL, NULL, '2026-10-24 09:25:25', '2026-10-24 09:25:25'),
  (6, 7, 3, NULL, '3302000000000006', 'Bagas Wicaksono', 'Desainer', '2026-04-24', NULL, NULL, NULL, NULL, 'tetap', 4500000.00, 12, 'aktif', NULL, NULL, NULL, NULL, '2026-10-24 09:25:25', '2026-10-24 09:25:25'),
  (7, 8, 4, NULL, '3302000000000007', 'Putri Anggraini', 'Teknisi Lapangan', '2026-04-24', NULL, NULL, NULL, NULL, 'tetap', 4500000.00, 12, 'aktif', NULL, NULL, NULL, NULL, '2026-10-24 09:25:26', '2026-10-24 09:25:26'),
  (8, 9, 5, NULL, '3302000000000008', 'Fajar Nugroho', 'Admin', '2026-04-24', NULL, NULL, NULL, NULL, 'tetap', 4500000.00, 12, 'aktif', NULL, NULL, NULL, NULL, '2026-10-24 09:25:26', '2026-10-24 09:25:26'),
  (9, 10, 2, NULL, '3302000000000009', 'Rina Kusuma', 'Staff Marketing', '2026-04-24', NULL, NULL, NULL, NULL, 'tetap', 4500000.00, 12, 'aktif', NULL, NULL, NULL, NULL, '2026-10-24 09:25:26', '2026-10-24 09:25:26'),
  (10, 11, 3, NULL, '3302000000000010', 'Dimas Aditya', 'Desainer', '2026-04-24', NULL, NULL, NULL, NULL, 'tetap', 4500000.00, 12, 'nonaktif', NULL, NULL, NULL, NULL, '2026-10-24 09:25:26', '2026-11-03 03:27:22'),
  (11, 12, 4, NULL, '3302000000000011', 'Lia Permata', 'Teknisi Lapangan', '2026-04-24', NULL, NULL, NULL, NULL, 'tetap', 4500000.00, 12, 'aktif', NULL, NULL, NULL, NULL, '2026-10-24 09:25:26', '2026-10-24 09:25:26'),
  (12, 13, 5, NULL, '3302000000000012', 'Yoga Firmansyah', 'Admin', '2026-04-24', NULL, NULL, NULL, NULL, 'tetap', 4500000.00, 12, 'aktif', NULL, NULL, NULL, NULL, '2026-10-24 09:25:27', '2026-10-24 09:25:27'),
  (13, 14, NULL, NULL, '3302312312312323', 'Adhi', NULL, NULL, NULL, NULL, NULL, NULL, 'tetap', 0.00, 12, 'aktif', NULL, NULL, NULL, NULL, '2026-11-28 02:18:16', '2026-11-28 02:18:16')
on conflict do nothing;


insert into public.tbl_absensi (id_absensi, id_karyawan, tanggal, jam_masuk, jam_keluar, foto_masuk, foto_keluar, lat_masuk, long_masuk, lat_keluar, long_keluar, status, status_persetujuan, approved_by, approved_at, keterangan, created_at, updated_at) values
  (1, 1, '2026-10-24', '08:45:00', NULL, 'demo/placeholder.jpg', NULL, -7.4243000, 109.2302000, NULL, NULL, 'hadir', 'pending', NULL, NULL, NULL, '2026-10-24 09:25:24', '2026-10-24 09:25:24'),
  (2, 2, '2026-10-24', '08:50:00', NULL, 'demo/placeholder.jpg', NULL, -7.4243000, 109.2302000, NULL, NULL, 'hadir', 'pending', NULL, NULL, NULL, '2026-10-24 09:25:24', '2026-10-24 09:25:24'),
  (3, 3, '2026-10-24', '08:55:00', NULL, 'demo/placeholder.jpg', NULL, -7.4243000, 109.2302000, NULL, NULL, 'hadir', 'pending', NULL, NULL, NULL, '2026-10-24 09:25:25', '2026-10-24 09:25:25'),
  (4, 4, '2026-10-24', '09:30:00', NULL, 'demo/placeholder.jpg', NULL, -7.4243000, 109.2302000, NULL, NULL, 'terlambat', 'pending', NULL, NULL, NULL, '2026-10-24 09:25:25', '2026-10-24 09:25:25'),
  (5, 7, '2026-10-24', '08:45:00', NULL, 'demo/placeholder.jpg', NULL, -7.4243000, 109.2302000, NULL, NULL, 'hadir', 'pending', NULL, NULL, NULL, '2026-10-24 09:25:26', '2026-10-24 09:25:26'),
  (6, 8, '2026-10-24', '08:50:00', NULL, 'demo/placeholder.jpg', NULL, -7.4243000, 109.2302000, NULL, NULL, 'hadir', 'pending', NULL, NULL, NULL, '2026-10-24 09:25:26', '2026-10-24 09:25:26'),
  (7, 9, '2026-10-24', '08:55:00', NULL, 'demo/placeholder.jpg', NULL, -7.4243000, 109.2302000, NULL, NULL, 'hadir', 'pending', NULL, NULL, NULL, '2026-10-24 09:25:26', '2026-10-24 09:25:26'),
  (8, 10, '2026-10-24', '09:30:00', NULL, 'demo/placeholder.jpg', NULL, -7.4243000, 109.2302000, NULL, NULL, 'terlambat', 'pending', NULL, NULL, NULL, '2026-10-24 09:25:26', '2026-10-24 09:25:26'),
  (9, 1, '2026-10-26', '08:45:00', NULL, 'absensi/demo/placeholder.png', NULL, -7.4243000, 109.2302000, NULL, NULL, 'hadir', 'approved', 1, '2026-11-07 06:58:51', NULL, '2026-10-26 16:48:24', '2026-11-07 06:58:51'),
  (10, 2, '2026-10-26', '08:50:00', NULL, 'absensi/demo/placeholder.png', NULL, -7.4243000, 109.2302000, NULL, NULL, 'hadir', 'pending', NULL, NULL, NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (11, 3, '2026-10-26', '08:55:00', NULL, 'absensi/demo/placeholder.png', NULL, -7.4243000, 109.2302000, NULL, NULL, 'hadir', 'pending', NULL, NULL, NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (12, 4, '2026-10-26', '09:30:00', NULL, 'absensi/demo/placeholder.png', NULL, -7.4243000, 109.2302000, NULL, NULL, 'terlambat', 'pending', NULL, NULL, NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (13, 7, '2026-10-26', '08:45:00', NULL, 'absensi/demo/placeholder.png', NULL, -7.4243000, 109.2302000, NULL, NULL, 'hadir', 'rejected', 1, '2026-11-07 06:59:32', NULL, '2026-10-26 16:48:24', '2026-11-07 06:59:32'),
  (14, 8, '2026-10-26', '08:50:00', NULL, 'absensi/demo/placeholder.png', NULL, -7.4243000, 109.2302000, NULL, NULL, 'hadir', 'pending', NULL, NULL, NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (15, 9, '2026-10-26', '08:55:00', NULL, 'absensi/demo/placeholder.png', NULL, -7.4243000, 109.2302000, NULL, NULL, 'hadir', 'pending', NULL, NULL, NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (16, 10, '2026-10-26', '09:30:00', NULL, 'absensi/demo/placeholder.png', NULL, -7.4243000, 109.2302000, NULL, NULL, 'terlambat', 'pending', NULL, NULL, NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (17, 1, '2026-10-23', '08:40:00', '16:05:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-23 09:05:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (18, 2, '2026-10-23', '08:43:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-23 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (19, 3, '2026-10-23', '08:46:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-23 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (20, 4, '2026-10-23', '09:13:00', '16:05:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'terlambat', 'approved', 1, '2026-10-23 09:05:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (21, 6, '2026-10-23', '08:55:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'rejected', 1, '2026-10-23 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (22, 7, '2026-10-23', '08:58:00', '16:05:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-23 09:05:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (23, 8, '2026-10-23', '08:41:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-23 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (24, 9, '2026-10-23', '08:44:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-23 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (25, 10, '2026-10-23', '09:19:00', '16:05:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'terlambat', 'approved', 1, '2026-10-23 09:05:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (26, 12, '2026-10-23', '08:53:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'rejected', 1, '2026-10-23 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (27, 1, '2026-10-22', '08:40:00', '16:05:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-22 09:05:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (28, 2, '2026-10-22', '08:43:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-22 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (29, 3, '2026-10-22', '09:12:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'terlambat', 'approved', 1, '2026-10-22 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (30, 5, '2026-10-22', '08:52:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'rejected', 1, '2026-10-22 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (31, 6, '2026-10-22', '08:55:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-22 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (32, 7, '2026-10-22', '08:58:00', '16:05:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-22 09:05:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (33, 8, '2026-10-22', '08:41:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-22 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (34, 9, '2026-10-22', '09:18:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'terlambat', 'approved', 1, '2026-10-22 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (35, 11, '2026-10-22', '08:50:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'rejected', 1, '2026-10-22 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (36, 12, '2026-10-22', '08:53:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-22 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (37, 1, '2026-10-21', '08:40:00', '16:05:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-21 09:05:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (38, 2, '2026-10-21', '09:11:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'terlambat', 'approved', 1, '2026-10-21 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (39, 4, '2026-10-21', '08:49:00', '16:05:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'rejected', 1, '2026-10-21 09:05:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (40, 5, '2026-10-21', '08:52:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-21 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (41, 6, '2026-10-21', '08:55:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-21 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (42, 7, '2026-10-21', '08:58:00', '16:05:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-21 09:05:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (43, 8, '2026-10-21', '09:17:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'terlambat', 'approved', 1, '2026-10-21 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (44, 10, '2026-10-21', '08:47:00', '16:05:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'rejected', 1, '2026-10-21 09:05:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (45, 11, '2026-10-21', '08:50:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-21 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (46, 12, '2026-10-21', '08:53:00', '16:20:00', 'absensi/demo/placeholder.png', 'absensi/demo/placeholder.png', -7.4243000, 109.2302000, -7.4243000, 109.2302000, 'hadir', 'approved', 1, '2026-10-21 09:20:00', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (47, 5, '2026-10-26', '23:54:08', NULL, 'absensi/2026/10/SMFYfyaCec1l7tdCeKT4o3o8tENUJ4A8rFvMKi0I.jpg', NULL, -7.4454696, 109.2500671, NULL, NULL, 'terlambat', 'approved', 1, '2026-10-26 16:54:54', NULL, '2026-10-26 16:54:08', '2026-10-26 16:54:54')
on conflict do nothing;


insert into public.tbl_izin_cuti (id_izin, id_karyawan, jenis, sub_jenis, tanggal_mulai, tanggal_selesai, total_hari, alasan, dokumen, status, approved_by, approved_at, catatan_approval, created_at, updated_at) values
  (1, 1, 'izin', NULL, '2026-10-25', '2026-10-25', 1, 'Keperluan administrasi', NULL, 'approved', NULL, '2026-10-24 09:25:24', NULL, '2026-10-24 09:25:24', '2026-10-24 09:25:24'),
  (2, 2, 'sakit', NULL, '2026-10-26', '2026-10-27', 2, 'Sakit, istirahat sesuai anjuran dokter', NULL, 'approved', NULL, '2026-10-24 09:25:24', NULL, '2026-10-24 09:25:24', '2026-10-24 09:25:24'),
  (3, 3, 'cuti', NULL, '2026-10-31', '2026-11-02', 3, 'Liburan', NULL, 'pending', NULL, NULL, NULL, '2026-10-24 09:25:25', '2026-10-24 09:25:25'),
  (4, 6, 'cuti', NULL, '2026-10-24', '2026-10-25', 2, 'Keperluan keluarga', NULL, 'approved', NULL, '2026-10-24 09:25:25', NULL, '2026-10-24 09:25:25', '2026-10-24 09:25:25'),
  (5, 7, 'izin', NULL, '2026-10-25', '2026-10-25', 1, 'Keperluan administrasi', NULL, 'approved', NULL, '2026-10-24 09:25:26', NULL, '2026-10-24 09:25:26', '2026-10-24 09:25:26'),
  (6, 8, 'sakit', NULL, '2026-10-26', '2026-10-27', 2, 'Sakit, istirahat sesuai anjuran dokter', NULL, 'approved', NULL, '2026-10-24 09:25:26', NULL, '2026-10-24 09:25:26', '2026-10-24 09:25:26'),
  (7, 9, 'cuti', NULL, '2026-10-31', '2026-11-02', 3, 'Liburan', NULL, 'pending', NULL, NULL, NULL, '2026-10-24 09:25:26', '2026-10-24 09:25:26'),
  (8, 12, 'cuti', NULL, '2026-10-24', '2026-10-25', 2, 'Keperluan keluarga', NULL, 'approved', NULL, '2026-10-24 09:25:27', NULL, '2026-10-24 09:25:27', '2026-10-24 09:25:27'),
  (9, 1, 'izin', NULL, '2026-10-27', '2026-10-27', 1, 'Keperluan administrasi', NULL, 'approved', NULL, '2026-10-26 16:48:24', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (10, 2, 'sakit', NULL, '2026-10-28', '2026-10-29', 2, 'Sakit, istirahat sesuai anjuran dokter', NULL, 'approved', NULL, '2026-10-26 16:48:24', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (11, 3, 'cuti', NULL, '2026-11-02', '2026-11-04', 3, 'Liburan', NULL, 'pending', NULL, NULL, NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (12, 6, 'cuti', NULL, '2026-10-26', '2026-10-27', 2, 'Keperluan keluarga', NULL, 'approved', NULL, '2026-10-26 16:48:24', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (13, 7, 'izin', NULL, '2026-10-27', '2026-10-27', 1, 'Keperluan administrasi', NULL, 'approved', NULL, '2026-10-26 16:48:24', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (14, 8, 'sakit', NULL, '2026-10-28', '2026-10-29', 2, 'Sakit, istirahat sesuai anjuran dokter', NULL, 'approved', NULL, '2026-10-26 16:48:24', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (15, 9, 'cuti', NULL, '2026-11-02', '2026-11-04', 3, 'Liburan', NULL, 'pending', NULL, NULL, NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (16, 12, 'cuti', NULL, '2026-10-26', '2026-10-27', 2, 'Keperluan keluarga', NULL, 'approved', NULL, '2026-10-26 16:48:24', NULL, '2026-10-26 16:48:24', '2026-10-26 16:48:24'),
  (17, 13, 'izin', 'Izin Keperluan Pribadi', '2026-11-28', '2026-11-30', 1, 'wewerwerwrwrwer', NULL, 'approved', 1, '2026-11-28 02:20:24', NULL, '2026-11-28 02:19:17', '2026-11-28 02:20:24')
on conflict do nothing;


insert into public.tbl_penggajian (id_penggajian, id_karyawan, bulan, tahun, gaji_pokok, tunjangan, potongan_absensi, pph21, bpjs_tk, bpjs_kes, gaji_bersih, status, tanggal_bayar, approved_by, approved_at, created_at, updated_at) values
  (1, 1, 10, 2026, 4500000.00, 500000.00, 0.00, 50000.00, 90000.00, 45000.00, 4815000.00, 'pending_approval', NULL, NULL, NULL, '2026-10-24 09:25:27', '2026-10-24 09:25:27'),
  (2, 2, 10, 2026, 4500000.00, 500000.00, 0.00, 50000.00, 90000.00, 45000.00, 4815000.00, 'pending_approval', NULL, NULL, NULL, '2026-10-24 09:25:27', '2026-10-24 09:25:27'),
  (3, 1, 11, 2026, 4500000.00, 0.00, 4285714.29, 0.00, 0.00, 0.00, 214285.71, 'draft', NULL, NULL, NULL, '2026-11-28 02:14:57', '2026-11-28 02:14:57'),
  (4, 2, 11, 2026, 4500000.00, 0.00, 4285714.29, 0.00, 0.00, 0.00, 214285.71, 'draft', NULL, NULL, NULL, '2026-11-28 02:14:57', '2026-11-28 02:14:57'),
  (5, 3, 11, 2026, 4500000.00, 0.00, 4285714.29, 0.00, 0.00, 0.00, 214285.71, 'draft', NULL, NULL, NULL, '2026-11-28 02:14:57', '2026-11-28 02:14:57'),
  (6, 4, 11, 2026, 4500000.00, 0.00, 4285714.29, 0.00, 0.00, 0.00, 214285.71, 'draft', NULL, NULL, NULL, '2026-11-28 02:14:57', '2026-11-28 02:14:57'),
  (7, 5, 11, 2026, 4500000.00, 0.00, 4285714.29, 0.00, 0.00, 0.00, 214285.71, 'draft', NULL, NULL, NULL, '2026-11-28 02:14:57', '2026-11-28 02:14:57'),
  (8, 6, 11, 2026, 4500000.00, 0.00, 4285714.29, 0.00, 0.00, 0.00, 214285.71, 'draft', NULL, NULL, NULL, '2026-11-28 02:14:57', '2026-11-28 02:14:57'),
  (9, 7, 11, 2026, 4500000.00, 0.00, 4285714.29, 0.00, 0.00, 0.00, 214285.71, 'draft', NULL, NULL, NULL, '2026-11-28 02:14:57', '2026-11-28 02:14:57'),
  (10, 8, 11, 2026, 4500000.00, 0.00, 4285714.29, 0.00, 0.00, 0.00, 214285.71, 'draft', NULL, NULL, NULL, '2026-11-28 02:14:57', '2026-11-28 02:14:57'),
  (11, 9, 11, 2026, 4500000.00, 0.00, 4285714.29, 0.00, 0.00, 0.00, 214285.71, 'draft', NULL, NULL, NULL, '2026-11-28 02:14:57', '2026-11-28 02:14:57'),
  (12, 11, 11, 2026, 4500000.00, 0.00, 4285714.29, 0.00, 0.00, 0.00, 214285.71, 'draft', NULL, NULL, NULL, '2026-11-28 02:14:57', '2026-11-28 02:14:57'),
  (13, 12, 11, 2026, 4500000.00, 0.00, 4285714.29, 0.00, 0.00, 0.00, 214285.71, 'draft', NULL, NULL, NULL, '2026-11-28 02:14:57', '2026-11-28 02:14:57')
on conflict do nothing;


insert into public.tbl_notifikasi (id_notifikasi, id_pengguna, judul, pesan, tipe, is_read, created_at) values
  (1, 1, 'Pengajuan cuti baru', 'Dewi Lestari mengajukan cuti tahunan 3 hari.', 'cuti', 0, '2026-10-24 09:25:27'),
  (2, 1, 'Absensi menunggu persetujuan', '8 absensi hari ini menunggu persetujuan.', 'absensi', 0, '2026-10-24 09:25:27'),
  (3, 1, 'Penggajian siap disetujui', 'Draft penggajian bulan ini sudah dibuat.', 'gaji', 1, '2026-10-24 09:25:27'),
  (4, 1, 'Absensi menunggu persetujuan', 'Siti Nurhaliza check-in pukul 23:54 (terlambat).', 'absensi', 0, '2026-10-26 16:54:08'),
  (5, 6, 'Absensi disetujui', 'Absensi Anda tanggal 26 Oktober 2026 telah disetujui oleh superadmin.', 'absensi', 0, '2026-10-26 16:54:54'),
  (6, 2, 'Absensi disetujui', 'Absensi Anda tanggal 26 Oktober 2026 telah disetujui oleh superadmin.', 'absensi', 0, '2026-11-07 06:58:51'),
  (7, 8, 'Absensi ditolak', 'Absensi Anda tanggal 26 Oktober 2026 telah ditolak oleh superadmin.', 'absensi', 0, '2026-11-07 06:59:32'),
  (8, 1, 'Pengajuan izin keperluan pribadi baru', 'Adhi mengajukan Izin Keperluan Pribadi (28 Nov 2026 - 30 Nov 2026). Menunggu persetujuan Anda.', 'izin', 0, '2026-11-28 02:19:17'),
  (9, 14, 'Izin Keperluan Pribadi disetujui', 'Pengajuan Izin Keperluan Pribadi Anda (28 Nov 2026 - 30 Nov 2026) telah disetujui oleh superadmin.', 'izin', 0, '2026-11-28 02:20:24')
on conflict do nothing;


insert into public.tbl_penugasan_lokasi_tujuan (id_tujuan, id_karyawan, nama_lokasi, keterangan, ikon, latitude, longitude, id_pemberi_tugas, created_at, updated_at) values
  (1, 1, 'Jalan Raden Patah', NULL, 'pin', -7.4190605, 109.2707172, 1, '2026-11-07 07:03:31', '2026-11-07 07:03:31')
on conflict do nothing;


insert into public.tbl_tracking_lokasi (id_tracking, id_karyawan, tanggal, waktu, latitude, longitude, keterangan, is_simulated, created_at) values
  (1, 1, '2026-11-07', '14:03:39', -7.4243000, 109.2302000, 'Lokasi simulasi', 1, '2026-11-07 07:03:39'),
  (2, 1, '2026-11-07', '14:03:44', -7.4237773, 109.2320856, 'Lokasi simulasi', 1, '2026-11-07 07:03:44'),
  (3, 1, '2026-11-07', '14:03:47', -7.4232614, 109.2339779, 'Lokasi simulasi', 1, '2026-11-07 07:03:47'),
  (4, 1, '2026-11-07', '14:03:50', -7.4227588, 109.2358835, 'Lokasi simulasi', 1, '2026-11-07 07:03:50'),
  (5, 1, '2026-11-07', '14:03:53', -7.4222756, 109.2378086, 'Lokasi simulasi', 1, '2026-11-07 07:03:53'),
  (6, 1, '2026-11-07', '14:03:56', -7.4218176, 109.2397588, 'Lokasi simulasi', 1, '2026-11-07 07:03:56'),
  (7, 1, '2026-11-07', '14:03:59', -7.4213897, 109.2417392, 'Lokasi simulasi', 1, '2026-11-07 07:03:59'),
  (8, 1, '2026-11-07', '14:04:02', -7.4209960, 109.2437537, 'Lokasi simulasi', 1, '2026-11-07 07:04:02'),
  (9, 1, '2026-11-07', '14:04:05', -7.4206398, 109.2458058, 'Lokasi simulasi', 1, '2026-11-07 07:04:05'),
  (10, 1, '2026-11-07', '14:04:08', -7.4203233, 109.2478975, 'Lokasi simulasi', 1, '2026-11-07 07:04:08'),
  (11, 1, '2026-11-07', '14:04:11', -7.4200475, 109.2500300, 'Lokasi simulasi', 1, '2026-11-07 07:04:11'),
  (12, 1, '2026-11-07', '14:04:14', -7.4198125, 109.2522032, 'Lokasi simulasi', 1, '2026-11-07 07:04:14'),
  (13, 1, '2026-11-07', '14:04:17', -7.4196172, 109.2544162, 'Lokasi simulasi', 1, '2026-11-07 07:04:17'),
  (14, 1, '2026-11-07', '14:04:20', -7.4194593, 109.2566665, 'Lokasi simulasi', 1, '2026-11-07 07:04:20'),
  (15, 1, '2026-11-07', '14:04:23', -7.4193357, 109.2589512, 'Lokasi simulasi', 1, '2026-11-07 07:04:23'),
  (16, 1, '2026-11-07', '14:04:26', -7.4192422, 109.2612659, 'Lokasi simulasi', 1, '2026-11-07 07:04:26'),
  (17, 1, '2026-11-07', '14:04:29', -7.4191739, 109.2636058, 'Lokasi simulasi', 1, '2026-11-07 07:04:29'),
  (18, 1, '2026-11-07', '14:04:32', -7.4191250, 109.2659652, 'Lokasi simulasi', 1, '2026-11-07 07:04:32'),
  (19, 1, '2026-11-07', '14:04:35', -7.4190894, 109.2683378, 'Lokasi simulasi', 1, '2026-11-07 07:04:35'),
  (20, 1, '2026-11-07', '14:04:38', -7.4190605, 109.2707172, 'Lokasi simulasi', 1, '2026-11-07 07:04:38'),
  (21, 1, '2026-11-07', '14:04:41', -7.4243000, 109.2302000, 'Lokasi simulasi', 1, '2026-11-07 07:04:41'),
  (22, 1, '2026-11-07', '14:04:44', -7.4237773, 109.2320856, 'Lokasi simulasi', 1, '2026-11-07 07:04:44'),
  (23, 1, '2026-11-07', '14:04:47', -7.4232614, 109.2339779, 'Lokasi simulasi', 1, '2026-11-07 07:04:47'),
  (24, 1, '2026-11-07', '14:04:50', -7.4227588, 109.2358835, 'Lokasi simulasi', 1, '2026-11-07 07:04:50'),
  (25, 1, '2026-11-07', '14:04:53', -7.4222756, 109.2378086, 'Lokasi simulasi', 1, '2026-11-07 07:04:53'),
  (26, 1, '2026-11-07', '14:04:56', -7.4218176, 109.2397588, 'Lokasi simulasi', 1, '2026-11-07 07:04:56'),
  (27, 1, '2026-11-07', '14:04:59', -7.4213897, 109.2417392, 'Lokasi simulasi', 1, '2026-11-07 07:04:59'),
  (28, 1, '2026-11-07', '14:05:02', -7.4209960, 109.2437537, 'Lokasi simulasi', 1, '2026-11-07 07:05:02'),
  (29, 1, '2026-11-07', '14:05:05', -7.4206398, 109.2458058, 'Lokasi simulasi', 1, '2026-11-07 07:05:05'),
  (30, 1, '2026-11-07', '14:05:08', -7.4203233, 109.2478975, 'Lokasi simulasi', 1, '2026-11-07 07:05:08'),
  (31, 1, '2026-11-07', '14:05:11', -7.4200475, 109.2500300, 'Lokasi simulasi', 1, '2026-11-07 07:05:11'),
  (32, 1, '2026-11-07', '14:05:14', -7.4198125, 109.2522032, 'Lokasi simulasi', 1, '2026-11-07 07:05:14'),
  (33, 1, '2026-11-07', '14:05:17', -7.4196172, 109.2544162, 'Lokasi simulasi', 1, '2026-11-07 07:05:17'),
  (34, 1, '2026-11-07', '14:05:20', -7.4194593, 109.2566665, 'Lokasi simulasi', 1, '2026-11-07 07:05:20'),
  (35, 1, '2026-11-07', '14:05:23', -7.4193357, 109.2589512, 'Lokasi simulasi', 1, '2026-11-07 07:05:23'),
  (36, 1, '2026-11-07', '14:05:26', -7.4192422, 109.2612659, 'Lokasi simulasi', 1, '2026-11-07 07:05:26'),
  (37, 1, '2026-11-07', '14:05:29', -7.4191739, 109.2636058, 'Lokasi simulasi', 1, '2026-11-07 07:05:29'),
  (38, 1, '2026-11-07', '14:05:32', -7.4191250, 109.2659652, 'Lokasi simulasi', 1, '2026-11-07 07:05:32'),
  (39, 1, '2026-11-07', '14:05:35', -7.4190894, 109.2683378, 'Lokasi simulasi', 1, '2026-11-07 07:05:35'),
  (40, 1, '2026-11-07', '14:05:38', -7.4190605, 109.2707172, 'Lokasi simulasi', 1, '2026-11-07 07:05:38'),
  (41, 1, '2026-11-07', '14:05:41', -7.4243000, 109.2302000, 'Lokasi simulasi', 1, '2026-11-07 07:05:41'),
  (42, 1, '2026-11-07', '14:05:44', -7.4237773, 109.2320856, 'Lokasi simulasi', 1, '2026-11-07 07:05:44'),
  (43, 1, '2026-11-07', '14:05:47', -7.4232614, 109.2339779, 'Lokasi simulasi', 1, '2026-11-07 07:05:47'),
  (44, 1, '2026-11-07', '14:05:50', -7.4227588, 109.2358835, 'Lokasi simulasi', 1, '2026-11-07 07:05:50'),
  (45, 1, '2026-11-07', '14:05:53', -7.4222756, 109.2378086, 'Lokasi simulasi', 1, '2026-11-07 07:05:53'),
  (46, 1, '2026-11-07', '14:05:56', -7.4218176, 109.2397588, 'Lokasi simulasi', 1, '2026-11-07 07:05:56'),
  (47, 1, '2026-11-07', '14:05:59', -7.4213897, 109.2417392, 'Lokasi simulasi', 1, '2026-11-07 07:05:59'),
  (48, 1, '2026-11-07', '14:06:02', -7.4209960, 109.2437537, 'Lokasi simulasi', 1, '2026-11-07 07:06:02'),
  (49, 1, '2026-11-07', '14:06:05', -7.4206398, 109.2458058, 'Lokasi simulasi', 1, '2026-11-07 07:06:05'),
  (50, 1, '2026-11-07', '14:06:08', -7.4203233, 109.2478975, 'Lokasi simulasi', 1, '2026-11-07 07:06:08'),
  (51, 1, '2026-11-07', '14:06:11', -7.4200475, 109.2500300, 'Lokasi simulasi', 1, '2026-11-07 07:06:11'),
  (52, 1, '2026-11-07', '14:06:14', -7.4198125, 109.2522032, 'Lokasi simulasi', 1, '2026-11-07 07:06:14'),
  (53, 1, '2026-11-07', '14:06:17', -7.4196172, 109.2544162, 'Lokasi simulasi', 1, '2026-11-07 07:06:17'),
  (54, 1, '2026-11-07', '14:06:20', -7.4194593, 109.2566665, 'Lokasi simulasi', 1, '2026-11-07 07:06:20'),
  (55, 1, '2026-11-07', '14:06:23', -7.4193357, 109.2589512, 'Lokasi simulasi', 1, '2026-11-07 07:06:23'),
  (56, 1, '2026-11-07', '14:06:26', -7.4192422, 109.2612659, 'Lokasi simulasi', 1, '2026-11-07 07:06:26'),
  (57, 1, '2026-11-07', '14:06:29', -7.4191739, 109.2636058, 'Lokasi simulasi', 1, '2026-11-07 07:06:29'),
  (58, 1, '2026-11-07', '14:06:32', -7.4191250, 109.2659652, 'Lokasi simulasi', 1, '2026-11-07 07:06:32'),
  (59, 1, '2026-11-07', '14:06:35', -7.4190894, 109.2683378, 'Lokasi simulasi', 1, '2026-11-07 07:06:35'),
  (60, 1, '2026-11-07', '14:06:38', -7.4190605, 109.2707172, 'Lokasi simulasi', 1, '2026-11-07 07:06:38'),
  (61, 1, '2026-11-07', '14:06:41', -7.4243000, 109.2302000, 'Lokasi simulasi', 1, '2026-11-07 07:06:41'),
  (62, 1, '2026-11-07', '14:06:44', -7.4237773, 109.2320856, 'Lokasi simulasi', 1, '2026-11-07 07:06:44'),
  (63, 1, '2026-11-07', '14:06:47', -7.4232614, 109.2339779, 'Lokasi simulasi', 1, '2026-11-07 07:06:47'),
  (64, 1, '2026-11-07', '14:06:50', -7.4227588, 109.2358835, 'Lokasi simulasi', 1, '2026-11-07 07:06:50'),
  (65, 1, '2026-11-07', '14:06:53', -7.4222756, 109.2378086, 'Lokasi simulasi', 1, '2026-11-07 07:06:53'),
  (66, 1, '2026-11-07', '14:06:56', -7.4218176, 109.2397588, 'Lokasi simulasi', 1, '2026-11-07 07:06:56'),
  (67, 1, '2026-11-07', '14:06:59', -7.4213897, 109.2417392, 'Lokasi simulasi', 1, '2026-11-07 07:06:59'),
  (68, 1, '2026-11-07', '14:07:02', -7.4209960, 109.2437537, 'Lokasi simulasi', 1, '2026-11-07 07:07:02'),
  (69, 1, '2026-11-07', '14:07:05', -7.4206398, 109.2458058, 'Lokasi simulasi', 1, '2026-11-07 07:07:05'),
  (70, 1, '2026-11-07', '14:07:08', -7.4203233, 109.2478975, 'Lokasi simulasi', 1, '2026-11-07 07:07:08'),
  (71, 1, '2026-11-07', '14:07:11', -7.4200475, 109.2500300, 'Lokasi simulasi', 1, '2026-11-07 07:07:11'),
  (72, 1, '2026-11-07', '14:07:14', -7.4198125, 109.2522032, 'Lokasi simulasi', 1, '2026-11-07 07:07:14'),
  (73, 1, '2026-11-07', '14:07:17', -7.4196172, 109.2544162, 'Lokasi simulasi', 1, '2026-11-07 07:07:17'),
  (74, 1, '2026-11-07', '14:07:20', -7.4194593, 109.2566665, 'Lokasi simulasi', 1, '2026-11-07 07:07:20'),
  (75, 1, '2026-11-07', '14:07:23', -7.4193357, 109.2589512, 'Lokasi simulasi', 1, '2026-11-07 07:07:23'),
  (76, 1, '2026-11-07', '14:07:26', -7.4192422, 109.2612659, 'Lokasi simulasi', 1, '2026-11-07 07:07:26'),
  (77, 1, '2026-11-07', '14:07:29', -7.4191739, 109.2636058, 'Lokasi simulasi', 1, '2026-11-07 07:07:29'),
  (78, 1, '2026-11-07', '14:07:32', -7.4191250, 109.2659652, 'Lokasi simulasi', 1, '2026-11-07 07:07:32'),
  (79, 1, '2026-11-07', '14:07:35', -7.4190894, 109.2683378, 'Lokasi simulasi', 1, '2026-11-07 07:07:35'),
  (80, 1, '2026-11-07', '14:07:38', -7.4190605, 109.2707172, 'Lokasi simulasi', 1, '2026-11-07 07:07:38'),
  (81, 1, '2026-11-07', '14:08:25', -7.4243000, 109.2302000, 'Lokasi simulasi', 1, '2026-11-07 07:08:25'),
  (82, 1, '2026-11-07', '14:09:14', -7.4237773, 109.2320856, 'Lokasi simulasi', 1, '2026-11-07 07:09:14')
on conflict do nothing;


do $$
declare
  item record;
begin
  for item in
    select * from (values
      ('tbl_departemen', 'id_departemen'), ('tbl_pengguna', 'id_pengguna'),
      ('tbl_karyawan', 'id_karyawan'), ('tbl_absensi', 'id_absensi'),
      ('tbl_izin_cuti', 'id_izin'), ('tbl_penggajian', 'id_penggajian'),
      ('tbl_notifikasi', 'id_notifikasi'), ('tbl_penugasan_lokasi_tujuan', 'id_tujuan'),
      ('tbl_tracking_lokasi', 'id_tracking')
    ) as sequences(table_name, column_name)
  loop
    execute format('select setval(pg_get_serial_sequence(''public.%I'', %L), coalesce(max(%I), 1), max(%I) is not null) from public.%I',
      item.table_name, item.column_name, item.column_name, item.column_name, item.table_name);
  end loop;
end;
$$;
