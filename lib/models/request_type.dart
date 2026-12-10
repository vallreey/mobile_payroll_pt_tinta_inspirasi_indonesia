import 'package:flutter/material.dart';

class RequestType {
  final String label;
  final String description;
  final IconData icon;
  final Color color;
  final Color background;

  const RequestType({
    required this.label,
    required this.description,
    required this.icon,
    required this.color,
    required this.background,
  });

  static const all = [
    RequestType(
      label: 'Cuti',
      description: 'Ajukan cuti',
      icon: Icons.calendar_month_rounded,
      color: Color(0xFF2F6BFF),
      background: Color(0xFFE3EEFF),
    ),
    RequestType(
      label: 'Izin',
      description: 'Ajukan izin pribadi',
      icon: Icons.event_note_rounded,
      color: Color(0xFFFFA51F),
      background: Color(0xFFFFF1D6),
    ),
    RequestType(
      label: 'Sakit',
      description: 'Izin karena sakit',
      icon: Icons.favorite_rounded,
      color: Color(0xFFD64545),
      background: Color(0xFFFBE3E3),
    ),
    RequestType(
      label: 'Lembur',
      description: 'Ajukan lembur',
      icon: Icons.schedule_rounded,
      color: Color(0xFFF08A3C),
      background: Color(0xFFFDEBDD),
    ),
    RequestType(
      label: 'Koreksi Absensi',
      description: 'Perbaiki data absensi',
      icon: Icons.edit_note_rounded,
      color: Color(0xFF2FA8A1),
      background: Color(0xFFDDF4F1),
    ),
    RequestType(
      label: 'On Call',
      description: 'Ajukan jadwal panggilan',
      icon: Icons.call_rounded,
      color: Color(0xFF8AAB20),
      background: Color(0xFFF0F5D6),
    ),
    RequestType(
      label: 'Ambil Gaji',
      description: 'Ajukan pencairan gaji',
      icon: Icons.account_balance_wallet_rounded,
      color: Color(0xFFC52DE8),
      background: Color(0xFFF6DFFF),
    ),
    RequestType(
      label: 'Lainnya',
      description: 'Buat pengajuan lainnya',
      icon: Icons.note_alt_rounded,
      color: Color(0xFF777777),
      background: Color(0xFFEEEEEE),
    ),
  ];

  static RequestType? find(String? label) {
    for (final type in all) {
      if (type.label == label) return type;
    }
    return null;
  }
}
