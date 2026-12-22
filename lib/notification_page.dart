import 'package:flutter/material.dart';

import 'dashboard_data.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({
    required this.notifications,
    required this.isSuperAdmin,
    this.onClose,
    super.key,
  });

  final List<AttendanceRecord> notifications;
  final bool isSuperAdmin;
  final VoidCallback? onClose;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  static const _blue = Color(0xFF2563EB);
  static const _navy = Color(0xFF172554);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);

  static const _initialCount = 5;
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final visibleNotifications = _showAll
        ? widget.notifications
        : widget.notifications.take(_initialCount).toList(growable: false);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Notifikasi',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Pembaruan aktivitas akun Anda',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (widget.onClose != null)
                IconButton(
                  tooltip: 'Tutup notifikasi',
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.close, color: _muted),
                ),
            ],
          ),
        ),
        const Divider(height: 1, color: _border),
        Expanded(
          child: widget.notifications.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.notifications_none,
                          size: 38,
                          color: Color(0xFF94A3B8),
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Tidak ada absensi yang menunggu persetujuan.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: visibleNotifications.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1, indent: 42, color: _border),
                  itemBuilder: (context, index) => _NotificationRow(
                    record: visibleNotifications[index],
                    isSuperAdmin: widget.isSuperAdmin,
                  ),
                ),
        ),
        if (widget.notifications.length > _initialCount)
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: _border)),
            ),
            child: TextButton(
              onPressed: () => setState(() => _showAll = !_showAll),
              child: Text(
                _showAll ? 'Tampilkan lebih sedikit' : 'Tampilkan lebih banyak',
                style: const TextStyle(
                  color: _blue,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({required this.record, required this.isSuperAdmin});

  final AttendanceRecord record;
  final bool isSuperAdmin;

  static const _muted = _NotificationsPageState._muted;
  static const _navy = _NotificationsPageState._navy;

  @override
  Widget build(BuildContext context) {
    final late = record.status == 'terlambat';
    final actor = record.employeeName ?? 'Karyawan';
    final message = isSuperAdmin
        ? '$actor check-in pukul ${record.checkIn}'
              '${late ? ' (terlambat)' : ''}.'
        : 'Check-in pukul ${record.checkIn}'
              '${late ? ' (terlambat)' : ''}. Menunggu persetujuan Anda.';

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 16, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 5, right: 10),
            child: Icon(Icons.circle, size: 8, color: Color(0xFFCBD5E1)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(
                      child: Text(
                        'Absensi menunggu persetujuan',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Absensi',
                        style: TextStyle(color: _muted, fontSize: 10),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  message,
                  style: const TextStyle(
                    color: Color(0xFF475569),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  record.date,
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
