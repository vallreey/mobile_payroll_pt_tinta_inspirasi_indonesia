import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'announcement_data.dart';

class AnnouncementPage extends StatefulWidget {
  const AnnouncementPage({
    required this.isSuperAdmin,
    required this.onBack,
    super.key,
  });

  final bool isSuperAdmin;
  final VoidCallback onBack;

  @override
  State<AnnouncementPage> createState() => _AnnouncementPageState();
}

class _AnnouncementPageState extends State<AnnouncementPage> {
  static const _blue = Color(0xFF2563EB);
  static const _ink = Color(0xFF172033);
  static const _muted = Color(0xFF758096);
  static const _border = Color(0xFFE5E9F0);

  late Future<AnnouncementData> _announcements;

  @override
  void initState() {
    super.initState();
    _announcements = AnnouncementData.load(isSuperAdmin: widget.isSuperAdmin);
  }

  void _reload() {
    setState(() {
      _announcements = AnnouncementData.load(isSuperAdmin: widget.isSuperAdmin);
    });
  }

  Future<void> _openEditor([AnnouncementRecord? record]) async {
    final draft = await showDialog<_AnnouncementDraft>(
      context: context,
      builder: (context) => _AnnouncementEditor(initial: record),
    );
    if (draft == null) return;

    try {
      await AnnouncementData.save(
        id: record?.id,
        title: draft.title,
        body: draft.body,
        isPublished: draft.isPublished,
        existingPublishedAt: record?.publishedAt,
      );
      if (!mounted) return;
      _showMessage(
        record == null
            ? 'Pengumuman berhasil dibuat.'
            : 'Pengumuman diperbarui.',
      );
      _reload();
    } on PostgrestException catch (error) {
      _showMessage('Gagal menyimpan pengumuman: ${error.message}');
    } on AuthException catch (error) {
      _showMessage('Gagal menyimpan pengumuman: ${error.message}');
    } on FormatException catch (error) {
      _showMessage('Gagal menyimpan pengumuman: ${error.message}');
    } on StateError catch (error) {
      _showMessage('Gagal menyimpan pengumuman: $error');
    }
  }

  Future<void> _delete(AnnouncementRecord record) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus pengumuman?'),
        content: Text('“${record.title}” akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;

    try {
      await AnnouncementData.delete(record.id);
      if (!mounted) return;
      _showMessage('Pengumuman berhasil dihapus.');
      _reload();
    } on PostgrestException catch (error) {
      _showMessage('Gagal menghapus pengumuman: ${error.message}');
    } on AuthException catch (error) {
      _showMessage('Gagal menghapus pengumuman: ${error.message}');
    } on StateError catch (error) {
      _showMessage('Gagal menghapus pengumuman: $error');
    }
  }

  void _showDetail(AnnouncementRecord record) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(record.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatDate(record.publishedAt ?? record.createdAt),
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
              const SizedBox(height: 14),
              SelectableText(
                record.body,
                style: const TextStyle(color: _ink, fontSize: 13, height: 1.5),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AnnouncementData>(
      future: _announcements,
      builder: (context, snapshot) {
        final data = snapshot.data;
        return Column(
          children: [
            _buildHeader(
              canCreate:
                  widget.isSuperAdmin && data != null && !data.migrationPending,
            ),
            Expanded(
              child: snapshot.hasError
                  ? _buildError(snapshot.error!)
                  : data == null
                  ? const Center(child: CircularProgressIndicator(color: _blue))
                  : _buildList(data),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeader({required bool canCreate}) {
    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: widget.onBack,
            icon: const Icon(Icons.arrow_back, color: _ink),
            tooltip: 'Kembali',
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pengumuman',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  widget.isSuperAdmin
                      ? 'Kelola informasi untuk karyawan'
                      : 'Informasi perusahaan',
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _reload,
            icon: const Icon(Icons.refresh, color: _ink),
            tooltip: 'Muat ulang',
          ),
          if (widget.isSuperAdmin)
            IconButton(
              onPressed: canCreate ? _openEditor : null,
              icon: Icon(
                Icons.add_circle_outline,
                color: canCreate ? _blue : _muted,
              ),
              tooltip: 'Buat pengumuman',
            ),
        ],
      ),
    );
  }

  Widget _buildList(AnnouncementData data) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          if (data.migrationPending) ...[
            _buildMigrationNotice(),
            const SizedBox(height: 12),
          ],
          if (data.items.isEmpty)
            _buildEmptyState(data)
          else
            for (final announcement in data.items) ...[
              _AnnouncementCard(
                announcement: announcement,
                isSuperAdmin: widget.isSuperAdmin,
                onTap: () => _showDetail(announcement),
                onEdit: () => _openEditor(announcement),
                onDelete: () => _delete(announcement),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildMigrationNotice() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E6),
        border: Border.all(color: const Color(0xFFF3D18A)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: Color(0xFF9A6700), size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              widget.isSuperAdmin
                  ? 'Mode preview: tabel atau kolom pengumuman belum sesuai. Halaman tetap dapat dilihat, tetapi fitur buat, edit, dan hapus aktif setelah migration Supabase dijalankan.'
                  : 'Tabel atau kolom pengumuman belum tersedia. Halaman Notifikasi akan memuat pengumuman setelah migration Supabase dijalankan.',
              style: const TextStyle(
                color: Color(0xFF754F00),
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(AnnouncementData data) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.campaign_outlined, color: _blue, size: 42),
          const SizedBox(height: 12),
          Text(
            data.migrationPending
                ? 'Pengumuman belum dapat dimuat.'
                : widget.isSuperAdmin
                ? 'Belum ada pengumuman.'
                : 'Belum ada pengumuman untuk ditampilkan.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _ink,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (widget.isSuperAdmin && !data.migrationPending) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _openEditor,
              icon: const Icon(Icons.add),
              label: const Text('Buat pengumuman'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _refresh() async {
    final next = AnnouncementData.load(isSuperAdmin: widget.isSuperAdmin);
    setState(() => _announcements = next);
    await next;
  }

  Widget _buildError(Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, color: Color(0xFFD13B3B)),
            const SizedBox(height: 10),
            const Text(
              'Pengumuman tidak dapat dimuat',
              style: TextStyle(color: _ink, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 11),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _reload,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({
    required this.announcement,
    required this.isSuperAdmin,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final AnnouncementRecord announcement;
  final bool isSuperAdmin;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final published = announcement.isPublished;
    final statusColor = published
        ? const Color(0xFF16834A)
        : const Color(0xFFD97706);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE5E9F0)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 19,
                    backgroundColor: Color(0xFFEAF1FF),
                    child: Icon(
                      Icons.campaign_outlined,
                      color: _AnnouncementPageState._blue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          announcement.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _AnnouncementPageState._ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _AnnouncementPageState._formatDate(
                            announcement.publishedAt ?? announcement.createdAt,
                          ),
                          style: const TextStyle(
                            color: _AnnouncementPageState._muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isSuperAdmin) ...[
                    const SizedBox(width: 6),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Edit',
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Hapus',
                      onPressed: onDelete,
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                        size: 18,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Text(
                announcement.body,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _AnnouncementPageState._muted,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
              if (isSuperAdmin) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    published ? 'Dipublikasikan' : 'Draft',
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AnnouncementEditor extends StatefulWidget {
  const _AnnouncementEditor({this.initial});

  final AnnouncementRecord? initial;

  @override
  State<_AnnouncementEditor> createState() => _AnnouncementEditorState();
}

class _AnnouncementEditorState extends State<_AnnouncementEditor> {
  static const _ink = Color(0xFF172033);
  static const _muted = Color(0xFF758096);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  late bool _isPublished;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initial?.title ?? '');
    _bodyController = TextEditingController(text: widget.initial?.body ?? '');
    _isPublished = widget.initial?.isPublished ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.initial == null ? 'Buat pengumuman' : 'Edit pengumuman',
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Judul',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Judul wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bodyController,
                minLines: 5,
                maxLines: 9,
                maxLength: 5000,
                decoration: const InputDecoration(
                  labelText: 'Isi pengumuman',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Isi pengumuman wajib diisi.'
                    : null,
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Publikasikan',
                  style: TextStyle(color: _ink, fontSize: 13),
                ),
                subtitle: const Text(
                  'Karyawan dapat melihat pengumuman yang dipublikasikan.',
                  style: TextStyle(color: _muted, fontSize: 10),
                ),
                value: _isPublished,
                onChanged: (value) => setState(() => _isPublished = value),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Simpan')),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _AnnouncementDraft(
        title: _titleController.text,
        body: _bodyController.text,
        isPublished: _isPublished,
      ),
    );
  }
}

class _AnnouncementDraft {
  const _AnnouncementDraft({
    required this.title,
    required this.body,
    required this.isPublished,
  });

  final String title;
  final String body;
  final bool isPublished;
}
