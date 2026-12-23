import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'employee_document_service.dart';

class EmployeeDocumentsPage extends StatefulWidget {
  const EmployeeDocumentsPage({super.key});

  @override
  State<EmployeeDocumentsPage> createState() => _EmployeeDocumentsPageState();
}

class _EmployeeDocumentsPageState extends State<EmployeeDocumentsPage> {
  static const _blue = Color(0xFF2563EB);
  static const _navy = Color(0xFF172554);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);

  late Future<EmployeeDocumentOwner> _owner;
  final Set<String> _uploadingTypes = {};

  @override
  void initState() {
    super.initState();
    _owner = EmployeeDocumentOwner.load();
  }

  void _reload() {
    setState(() => _owner = EmployeeDocumentOwner.load());
  }

  Future<void> _upload(
    EmployeeDocumentOwner owner,
    EmployeeDocumentType type,
  ) async {
    if (_uploadingTypes.contains(type.key)) return;
    setState(() => _uploadingTypes.add(type.key));
    try {
      final file = await EmployeeDocumentService.pickDocument();
      if (file == null || !mounted) return;
      await EmployeeDocumentService.upload(
        employeeId: owner.employeeId,
        documentType: type,
        file: file,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${type.label} berhasil diunggah.')),
      );
      _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengunggah ${type.label}: $error')),
      );
    } finally {
      if (mounted) setState(() => _uploadingTypes.remove(type.key));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: _border)),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Profil Karyawan',
                      style: TextStyle(color: _muted, fontSize: 11),
                    ),
                    Text(
                      'Dokumen Saya',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang dokumen',
                onPressed: _reload,
                icon: const Icon(Icons.refresh, color: _navy),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<EmployeeDocumentOwner>(
            future: _owner,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _buildError(snapshot.error!);
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: _blue),
                );
              }
              return _buildContent(snapshot.data!);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildContent(EmployeeDocumentOwner owner) {
    final documentByType = <String, List<EmployeeDocumentRecord>>{};
    for (final document in owner.documents) {
      documentByType
          .putIfAbsent(document.typeKey ?? '', () => [])
          .add(document);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
      children: [
        const Text(
          'Unggah dokumen untuk akun Anda',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Dokumen hanya dapat diunggah ke profil karyawan yang sedang login.',
          style: TextStyle(color: _muted, fontSize: 13),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: _border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFEFF6FF),
                child: Icon(Icons.person_outline, color: _blue),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Karyawan',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      owner.name,
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final type in EmployeeDocumentType.all) ...[
          _buildDocumentCard(owner, type, documentByType[type.key] ?? const []),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildDocumentCard(
    EmployeeDocumentOwner owner,
    EmployeeDocumentType type,
    List<EmployeeDocumentRecord> documents,
  ) {
    final isUploading = _uploadingTypes.contains(type.key);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            type.label,
            style: const TextStyle(
              color: _navy,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          if (documents.isEmpty)
            const Text(
              'Belum ada dokumen.',
              style: TextStyle(color: _muted, fontSize: 12),
            )
          else
            for (final document in documents.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.description_outlined,
                      size: 16,
                      color: _blue,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        document.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF334155),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: isUploading ? null : () => _upload(owner, type),
            icon: isUploading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.upload_file, size: 17),
            label: Text(isUploading ? 'Mengunggah...' : 'Pilih dan unggah'),
          ),
          const SizedBox(height: 3),
          const Text(
            'JPG, PNG, atau PDF; maksimal 4 MB.',
            style: TextStyle(color: _muted, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildError(Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 38, color: Color(0xFFD13B3B)),
            const SizedBox(height: 12),
            const Text(
              'Data dokumen tidak dapat dimuat.',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _reload,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class EmployeeDocumentOwner {
  const EmployeeDocumentOwner({
    required this.employeeId,
    required this.name,
    required this.documents,
  });

  final int employeeId;
  final String name;
  final List<EmployeeDocumentRecord> documents;

  static Future<EmployeeDocumentOwner> load() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    final profile = await client
        .from('tbl_pengguna')
        .select('id_pengguna,role,status,status_persetujuan')
        .eq('auth_id', user.id)
        .maybeSingle();
    if (profile == null) {
      throw StateError('Profil pengguna tidak ditemukan.');
    }
    if (profile['role'] == 'super_admin') {
      throw StateError('Halaman ini hanya untuk akun karyawan.');
    }
    if (profile['status'] != 'aktif' ||
        profile['status_persetujuan'] != 'approved') {
      throw StateError('Akun belum aktif atau belum disetujui.');
    }

    final userId = _intValue(profile['id_pengguna']);
    if (userId == null) {
      throw const FormatException('ID pengguna tidak valid.');
    }
    final employee = await client
        .from('tbl_karyawan')
        .select('id_karyawan,nama_lengkap,status')
        .eq('id_pengguna', userId)
        .maybeSingle();
    if (employee == null || employee['status'] != 'aktif') {
      throw StateError('Data karyawan aktif tidak ditemukan.');
    }

    final employeeId = _intValue(employee['id_karyawan']);
    if (employeeId == null) {
      throw const FormatException('ID karyawan tidak valid.');
    }
    final documentRows = await client
        .from('tbl_dokumen_karyawan')
        .select('id_dokumen,jenis_dokumen,type_key,path_file,created_at')
        .eq('id_karyawan', employeeId)
        .order('created_at', ascending: false);

    return EmployeeDocumentOwner(
      employeeId: employeeId,
      name: employee['nama_lengkap']?.toString() ?? 'Karyawan',
      documents: documentRows
          .map(EmployeeDocumentRecord.fromMap)
          .toList(growable: false),
    );
  }

  static int? _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}

class EmployeeDocumentRecord {
  const EmployeeDocumentRecord({
    required this.label,
    required this.typeKey,
    required this.path,
  });

  final String label;
  final String? typeKey;
  final String path;

  String get fileName => path.split('/').last;

  factory EmployeeDocumentRecord.fromMap(Map<String, dynamic> row) {
    return EmployeeDocumentRecord(
      label: row['jenis_dokumen']?.toString() ?? 'Dokumen',
      typeKey: row['type_key']?.toString(),
      path: row['path_file']?.toString() ?? '',
    );
  }
}
