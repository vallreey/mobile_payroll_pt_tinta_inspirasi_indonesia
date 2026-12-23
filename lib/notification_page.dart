import 'package:flutter/material.dart';

import 'announcement_data.dart';
import 'dashboard_data.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({
    required this.notifications,
    required this.isSuperAdmin,
    this.payrollNotifications = const [],
    this.onOpenPayroll,
    this.showAnnouncements = true,
    this.announcementData,
    this.onClose,
    super.key,
  });

  final List<AttendanceRecord> notifications;
  final bool isSuperAdmin;
  final List<PayrollNotificationRecord> payrollNotifications;
  final VoidCallback? onOpenPayroll;
  final bool showAnnouncements;
  final Future<AnnouncementData>? announcementData;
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
  late Future<AnnouncementData> _announcements;
  bool _showAll = false;

  @override
  void initState() {
    super.initState();
    if (widget.showAnnouncements) {
      _announcements =
          widget.announcementData ??
          AnnouncementData.load(isSuperAdmin: widget.isSuperAdmin);
    }
  }

  void _reloadAnnouncements() {
    setState(() {
      _announcements = AnnouncementData.load(isSuperAdmin: widget.isSuperAdmin);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.showAnnouncements) {
      return _buildContent(
        announcements: const [],
        payrollNotifications: const [],
        isLoading: false,
        announcementError: null,
      );
    }
    return FutureBuilder<AnnouncementData>(
      future: _announcements,
      builder: (context, snapshot) => _buildContent(
        announcements: snapshot.data?.items ?? const [],
        payrollNotifications: widget.payrollNotifications,
        isLoading: !snapshot.hasData && !snapshot.hasError,
        announcementError: snapshot.error,
      ),
    );
  }

  Widget _buildContent({
    required List<AnnouncementRecord> announcements,
    required List<PayrollNotificationRecord> payrollNotifications,
    required bool isLoading,
    required Object? announcementError,
  }) {
    final items = <_NotificationItem>[
      for (final record in widget.notifications)
        _NotificationItem.attendance(record),
      for (final announcement in announcements)
        _NotificationItem.announcement(announcement),
      for (final notification in payrollNotifications)
        _NotificationItem.payroll(notification),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final visibleItems = _showAll
        ? items
        : items.take(_initialCount).toList(growable: false);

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
          child: items.isEmpty && !isLoading && announcementError == null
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
                          'Tidak ada notifikasi terbaru.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  children: [
                    if (isLoading) const LinearProgressIndicator(minHeight: 2),
                    if (announcementError != null)
                      _AnnouncementLoadError(
                        error: announcementError,
                        onRetry: _reloadAnnouncements,
                      ),
                    if (items.isEmpty &&
                        (isLoading || announcementError != null))
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Belum ada notifikasi absensi.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _muted, fontSize: 13),
                        ),
                      ),
                    for (
                      var index = 0;
                      index < visibleItems.length;
                      index++
                    ) ...[
                      if (index > 0)
                        const Divider(height: 1, indent: 42, color: _border),
                      if (visibleItems[index].attendance case final record?)
                        _AttendanceNotificationRow(
                          record: record,
                          isSuperAdmin: widget.isSuperAdmin,
                        )
                      else if (visibleItems[index].announcement
                          case final announcement?)
                        _AnnouncementNotificationRow(
                          announcement: announcement,
                          onTap: () => _showAnnouncement(announcement),
                        )
                      else
                        _PayrollNotificationRow(
                          notification: visibleItems[index].payroll!,
                          onTap: widget.onOpenPayroll,
                        ),
                    ],
                  ],
                ),
        ),
        if (items.length > _initialCount)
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

  void _showAnnouncement(AnnouncementRecord announcement) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(announcement.title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _formatDate(announcement.createdAt),
                style: const TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 12),
              Text(announcement.body),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  static String _formatDate(DateTime? date) => date == null
      ? 'Tanggal tidak tersedia'
      : '${date.day.toString().padLeft(2, '0')}-'
            '${date.month.toString().padLeft(2, '0')}-${date.year}';

  static String _formatAttendanceDate(String value) {
    final date = DateTime.tryParse(value);
    return date == null ? value : _formatDate(date);
  }
}

class _NotificationItem {
  _NotificationItem.attendance(AttendanceRecord record)
    : attendance = record,
      announcement = null,
      payroll = null,
      createdAt = DateTime.tryParse(record.date) ?? DateTime(1970);

  _NotificationItem.announcement(AnnouncementRecord value)
    : attendance = null,
      announcement = value,
      payroll = null,
      createdAt = value.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);

  _NotificationItem.payroll(PayrollNotificationRecord value)
    : attendance = null,
      announcement = null,
      payroll = value,
      createdAt = value.createdAt;

  final AttendanceRecord? attendance;
  final AnnouncementRecord? announcement;
  final PayrollNotificationRecord? payroll;
  final DateTime createdAt;
}

class _AnnouncementLoadError extends StatelessWidget {
  const _AnnouncementLoadError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Material(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Icon(Icons.error_outline, color: Color(0xFFB91C1C)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pengumuman tidak dapat dimuat: $error',
                  style: const TextStyle(
                    color: Color(0xFF7F1D1D),
                    fontSize: 11,
                  ),
                ),
              ),
              TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnnouncementNotificationRow extends StatelessWidget {
  const _AnnouncementNotificationRow({
    required this.announcement,
    required this.onTap,
  });

  final AnnouncementRecord announcement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 16, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2, right: 10),
              child: Icon(
                Icons.campaign_outlined,
                size: 18,
                color: _NotificationsPageState._blue,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          announcement.title,
                          style: const TextStyle(
                            color: _NotificationsPageState._navy,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const _NotificationCategory(label: 'Pengumuman'),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    announcement.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF475569),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _NotificationsPageState._formatDate(announcement.createdAt),
                    style: const TextStyle(
                      color: _NotificationsPageState._muted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }
}

class _PayrollNotificationRow extends StatelessWidget {
  const _PayrollNotificationRow({
    required this.notification,
    required this.onTap,
  });

  final PayrollNotificationRecord notification;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 16, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2, right: 10),
              child: Icon(
                Icons.receipt_long_outlined,
                size: 18,
                color: _NotificationsPageState._blue,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: const TextStyle(
                            color: _NotificationsPageState._navy,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const _NotificationCategory(label: 'Slip Gaji'),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    notification.message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF475569),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _NotificationsPageState._formatDate(notification.createdAt),
                    style: const TextStyle(
                      color: _NotificationsPageState._muted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
            ],
          ],
        ),
      ),
    );
  }
}

class _AttendanceNotificationRow extends StatelessWidget {
  const _AttendanceNotificationRow({
    required this.record,
    required this.isSuperAdmin,
  });

  final AttendanceRecord record;
  final bool isSuperAdmin;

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
            padding: EdgeInsets.only(top: 2, right: 10),
            child: Icon(
              Icons.schedule_outlined,
              size: 18,
              color: _NotificationsPageState._blue,
            ),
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
                          color: _NotificationsPageState._navy,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const _NotificationCategory(label: 'Absensi'),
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
                  _NotificationsPageState._formatAttendanceDate(record.date),
                  style: const TextStyle(
                    color: _NotificationsPageState._muted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationCategory extends StatelessWidget {
  const _NotificationCategory({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: _NotificationsPageState._muted,
          fontSize: 10,
        ),
      ),
    );
  }
}
