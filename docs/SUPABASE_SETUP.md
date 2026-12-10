flutter run --dart-define=SUPABASE_URL=https://URL_PROJECT_ASLI.supabase.co --dart-define=SUPABASE_ANON_KEY=KEY_ANON_ASLI# Panduan setup Supabase

Ikuti langkah-langkah ini agar login dan fitur payroll terhubung ke project
Supabase milik Anda. Aplikasi belum terhubung sampai URL dan key dimasukkan saat
menjalankan Flutter.

## 1. Buat project dan jalankan skema

1. Buat project di [supabase.com](https://supabase.com/), lalu catat password
   database dengan aman.
2. Buka **SQL Editor** pada project tersebut.
3. Buka file `supabase/schema.sql` di repository, salin seluruh isinya ke query
   baru, lalu pilih **Run**.
4. Pastikan query selesai tanpa error. Skema membuat tabel profil, pengajuan,
   persetujuan, penggajian, kebijakan akses (RLS), fungsi transaksi, serta
   bucket privat `request-attachments` dengan batas ukuran 10 MB.

Jalankan skema ini pada project baru atau setelah memahami dampak perubahan
skema jika project sudah berisi data.

## 2. Atur autentikasi

1. Di Supabase buka **Authentication → Providers → Email** dan aktifkan email
   provider.
2. Untuk penggunaan nyata, biarkan konfirmasi email aktif dan atur SMTP pada
   **Authentication → SMTP Settings**. Tanpa SMTP, email konfirmasi mungkin
   hanya dapat dikirim terbatas selama pengujian.
3. Buka **Authentication → URL Configuration**. Tambahkan URL callback berikut
   di daftar **Redirect URLs**:

   ```text
   com.example.payroll://login-callback/
   ```

### Opsional: login Google

1. Buat OAuth Client ID bertipe Web di Google Cloud Console dan atur halaman
   OAuth consent.
2. Salin **Callback URL** yang ditampilkan pada konfigurasi Google provider
   Supabase ke daftar authorized redirect URI di Google Cloud.
3. Masukkan Client ID dan Client Secret di **Authentication → Providers →
   Google** pada Supabase, lalu aktifkan providernya.
4. Pastikan redirect aplikasi `com.example.payroll://login-callback/` juga
   terdaftar pada **Redirect URLs** Supabase seperti langkah di atas.

Jangan masukkan Client Secret Google atau Supabase `service_role` key ke dalam
aplikasi.

## 3. Buat akun admin dan atur penyetuju

1. Jalankan aplikasi dengan URL dan publishable key (langkah 5), lalu daftarkan
   akun untuk admin/HR serta akun karyawan.
2. Setelah akun admin muncul di Supabase **Authentication → Users**, buka SQL
   Editor dan naikkan role akun tersebut:

   ```sql
   update public.profiles p
   set role = 'admin'
   from auth.users u
   where p.id = u.id
     and u.email = 'admin@perusahaan.co.id';
   ```

   Ganti alamat email contoh dengan email admin yang benar. Role yang tersedia:
   `employee`, `supervisor`, `hr`, dan `admin`.
3. Untuk mengatur supervisor bagi karyawan, jalankan query berikut setelah
   kedua akun terdaftar:

   ```sql
   update public.profiles employee
   set manager_id = manager.id
   from public.profiles manager
   join auth.users manager_auth on manager_auth.id = manager.id
   where employee.id = (
       select id from auth.users where email = 'karyawan@perusahaan.co.id'
     )
     and manager_auth.email = 'supervisor@perusahaan.co.id';
   ```

Pengajuan membutuhkan minimal satu akun lain ber-role `admin` atau `hr`.
Apabila karyawan punya `manager_id`, pengajuannya terlebih dahulu dikirim ke
supervisor tersebut, lalu ke akun admin/HR. Jika tidak ada manager, pengajuan
langsung dikirim ke admin/HR. Pastikan ada akun penyetuju selain akun pemohon.

## 4. Masukkan data penggajian

Skema tidak membuat data gaji contoh secara otomatis. Admin dapat menambahkan
data melalui SQL Editor. Contoh berikut memasukkan satu periode gaji:

```sql
insert into public.payroll_records (
  employee_id, period_start, period_end,
  base_salary, allowances, deductions, status, paid_at
)
select
  id, date '2025-01-01', date '2025-01-31',
  5000000, 500000, 100000, 'processing', null
from public.profiles
where id = (
  select id from auth.users where email = 'karyawan@perusahaan.co.id'
);
```

Ganti tanggal, nominal, status, dan email sesuai data Anda. `net_salary`
dihitung otomatis sebagai gaji pokok + tunjangan - potongan. Status yang
didukung adalah `processing` dan `paid`; untuk data yang sudah dibayar,
gunakan `paid_at` dengan waktu pembayaran.

## 5. Jalankan aplikasi dengan kredensial

Di Supabase buka **Project Settings → API** (atau **API Keys**) lalu salin:

- **Project URL**
- **Publishable key** (key publik yang digunakan aplikasi)

Kemudian, dari root repository jalankan di PowerShell:

```powershell
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://PROJECT_REF.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_xxx
```

Ganti kedua nilai contoh dengan nilai project Anda. `SUPABASE_ANON_KEY` juga
diterima untuk project yang masih menggunakan nama key lama. Key publik memang
dipakai pada aplikasi klien; keamanan data tetap bergantung pada RLS. Jangan
pernah memasukkan `service_role` key ke perintah build, source code, atau aplikasi.

## Catatan akses data dan pemecahan masalah

- Jika halaman konfigurasi muncul, periksa kembali kedua `--dart-define` dan
  jalankan ulang aplikasi.
- Jika pengajuan gagal karena belum ada penyetuju, daftarkan akun admin/HR lain
  dan pastikan role-nya sudah diubah pada tabel `profiles`.
- Jika akun baru belum bisa login, selesaikan konfirmasi email atau periksa
  pengaturan SMTP dan status pengguna di **Authentication → Users**.
- Jika muncul error tabel/fungsi tidak ditemukan, pastikan seluruh
  `supabase/schema.sql` berhasil dijalankan pada project yang sama.
- RLS membatasi data pengajuan kepada pemohon dan penyetuju yang ditugaskan;
  data gaji dapat dibaca oleh karyawan terkait serta HR/admin. Lampiran
  disimpan privat dan dibatasi maksimum 10 MB.
- Absensi kamera dan lokasi menggunakan izin perangkat; data absensi pada
  dashboard saat ini tidak disimpan dalam skema Supabase ini.
