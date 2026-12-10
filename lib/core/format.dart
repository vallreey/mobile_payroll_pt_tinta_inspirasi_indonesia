const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _bulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

/// Waktu sekarang dalam WIB (UTC+7), apa pun zona waktu perangkat.
DateTime nowWib() => DateTime.now().toUtc().add(const Duration(hours: 7));

String two(int n) => n.toString().padLeft(2, '0');

String jamWib(DateTime t) => '${two(t.hour)}:${two(t.minute)} WIB';

String tanggalPanjang(DateTime t, {bool hari = true}) =>
    '${hari ? '${_hari[t.weekday - 1]}, ' : ''}${t.day} ${_bulan[t.month - 1]} ${t.year}';

String tanggalSingkat(DateTime t) =>
    '${t.day} ${_bulan[t.month - 1]} ${t.year}';

String rupiah(num amount) {
  final digits = amount.round().toString();
  final grouped = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) grouped.write('.');
    grouped.write(digits[i]);
  }
  return 'Rp$grouped';
}
