import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/app_colors.dart';
import '../core/format.dart';
import '../models/request_type.dart';
import '../services/payroll_service.dart';
import '../widgets/gradient_button.dart';

class RequestWizardScreen extends StatefulWidget {
  final String? initialType;

  const RequestWizardScreen({super.key, this.initialType});

  @override
  State<RequestWizardScreen> createState() => _RequestWizardScreenState();
}

class _RequestWizardScreenState extends State<RequestWizardScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();
  final _amount = TextEditingController();
  RequestType? _type;
  PlatformFile? _attachment;
  Uint8List? _attachmentBytes;
  DateTime? _startDate;
  DateTime? _endDate;
  int _step = 0;
  bool _submitting = false;
  String? _error;

  bool get _requiresDates =>
      _type?.label != 'Ambil Gaji' && _type?.label != 'Lainnya';

  @override
  void initState() {
    super.initState();
    _type = RequestType.find(widget.initialType);
    if (_type != null) _step = 1;
  }

  @override
  void dispose() {
    _reason.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _back() {
    if (_step > 0) {
      setState(() {
        _step--;
        _error = null;
      });
    } else {
      Navigator.pop(context);
    }
  }

  void _continue() {
    if (_step == 0) {
      if (_type == null) {
        setState(() => _error = 'Pilih jenis pengajuan terlebih dahulu.');
        return;
      }
      setState(() {
        _error = null;
        _step = 1;
      });
      return;
    }
    if (_step == 1) {
      final valid = _formKey.currentState?.validate() ?? false;
      if (!valid) return;
      if (_requiresDates && _startDate == null) {
        setState(() => _error = 'Pilih tanggal pengajuan.');
        return;
      }
      if (_endDate != null &&
          _startDate != null &&
          _endDate!.isBefore(_startDate!)) {
        setState(() => _error = 'Tanggal selesai tidak boleh sebelum tanggal mulai.');
        return;
      }
      setState(() {
        _error = null;
        _step = 2;
      });
      return;
    }
    _submit();
  }

  Future<void> _pickDate({required bool start}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (start ? _startDate : _endDate) ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 3),
      helpText: start ? 'Pilih tanggal mulai' : 'Pilih tanggal selesai',
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (start) {
        _startDate = DateTime(picked.year, picked.month, picked.day);
        if (_endDate != null && _endDate!.isBefore(_startDate!)) {
          _endDate = _startDate;
        }
      } else {
        _endDate = DateTime(picked.year, picked.month, picked.day);
      }
      _error = null;
    });
  }

  Future<void> _pickAttachment() async {
    try {
      final file = await FilePicker.pickFile(type: FileType.any);
      if (file == null || !mounted) return;
      final size = await file.length();
      if (size == null) {
        setState(() => _error = 'Ukuran file tidak dapat dibaca.');
        return;
      }
      if (size > 10 * 1024 * 1024) {
        setState(() => _error = 'Ukuran lampiran maksimal 10 MB.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _attachment = file;
        _attachmentBytes = bytes;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Lampiran tidak dapat dipilih: $error');
    }
  }

  Future<void> _submit() async {
    if (_type == null) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await PayrollService.submitRequest(
        type: _type!.label,
        reason: _reason.text.trim(),
        startDate: _startDate,
        endDate: _requiresDates ? (_endDate ?? _startDate) : null,
        durationDays: _requiresDates ? _durationDays : null,
        amount: _type!.label == 'Ambil Gaji'
            ? double.parse(_amount.text.trim())
            : null,
        attachmentName: _attachment?.name,
        attachmentBytes: _attachmentBytes,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengajuan berhasil dikirim.')),
      );
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error.toString();
      });
    }
  }

  int get _durationDays {
    final start = _startDate;
    final end = _endDate ?? start;
    if (start == null || end == null) return 1;
    return end.difference(start).inDays + 1;
  }

  @override
  Widget build(BuildContext context) {
    final title = _step == 0 ? 'Buat Pengajuan' : 'Ajukan ${_type?.label ?? ''}';
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: _back,
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
        ),
        title: Text(
          title,
          style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: _ProgressIndicator(step: _step),
          ),
          Expanded(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: _step == 0
                    ? _typeSelection()
                    : _step == 1
                        ? _details()
                        : _review(),
              ),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
            child: SizedBox(
              width: double.infinity,
              child: GradientButton(
                label: _submitting
                    ? 'Mengirim...'
                    : _step == 2
                        ? 'Kirim Pengajuan'
                        : _step == 1
                            ? 'Lihat Review'
                            : 'Lanjutkan',
                onPressed: _submitting ? null : _continue,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _typeSelection() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pilih Jenis Pengajuan',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
          Text(
            'Pilih jenis pengajuan yang ingin Anda ajukan.',
            style: GoogleFonts.poppins(fontSize: 11, color: Colors.black54),
          ),
          const SizedBox(height: 12),
          for (final type in RequestType.all)
            Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: () => setState(() {
                  _type = type;
                  _error = null;
                }),
                leading: CircleAvatar(
                  backgroundColor: type.background,
                  child: Icon(type.icon, color: type.color),
                ),
                title: Text(
                  type.label,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  type.description,
                  style: GoogleFonts.poppins(fontSize: 10),
                ),
                trailing: Icon(
                  _type == type
                      ? Icons.radio_button_checked
                      : Icons.chevron_right,
                  color: _type == type ? AppColors.cyan : Colors.black45,
                ),
              ),
            ),
        ],
      );

  Widget _details() {
    final isAdvance = _type?.label == 'Ambil Gaji';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel('Jenis Pengajuan'),
        _ReadOnlyField(value: _type?.label ?? '-'),
        if (_requiresDates) ...[
          const SizedBox(height: 14),
          _SectionLabel('Tanggal Mulai'),
          _DateField(
            value: _startDate,
            placeholder: 'Pilih tanggal mulai',
            onTap: () => _pickDate(start: true),
          ),
          const SizedBox(height: 12),
          _SectionLabel(
            _type?.label == 'Koreksi Absensi'
                ? 'Tanggal Absensi'
                : 'Tanggal Selesai',
          ),
          _DateField(
            value: _type?.label == 'Koreksi Absensi'
                ? _startDate
                : _endDate ?? _startDate,
            placeholder: 'Pilih tanggal selesai',
            onTap: _type?.label == 'Koreksi Absensi'
                ? () => _pickDate(start: true)
                : () => _pickDate(start: false),
          ),
          const SizedBox(height: 12),
          _SectionLabel('Durasi'),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              _startDate == null
                  ? 'Pilih tanggal untuk menghitung durasi'
                  : '$_durationDays hari',
              style: GoogleFonts.poppins(fontSize: 13),
            ),
          ),
        ],
        if (isAdvance) ...[
          const SizedBox(height: 14),
          _SectionLabel('Nominal Pengambilan'),
          TextFormField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: _decoration('Masukkan nominal'),
            validator: (value) {
              final amount = double.tryParse(value?.trim() ?? '');
              if (amount == null || amount <= 0) {
                return 'Masukkan nominal yang valid.';
              }
              return null;
            },
          ),
        ],
        const SizedBox(height: 14),
        _SectionLabel('Alasan'),
        TextFormField(
          controller: _reason,
          minLines: 4,
          maxLines: 6,
          maxLength: 500,
          decoration: _decoration('Tuliskan alasan pengajuan'),
          validator: (value) {
            if ((value ?? '').trim().length < 5) {
              return 'Alasan minimal 5 karakter.';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        _SectionLabel('Lampiran (Opsional, maks. 10 MB)'),
        OutlinedButton.icon(
          onPressed: _pickAttachment,
          icon: Icon(
            _attachment == null
                ? Icons.attach_file
                : Icons.insert_drive_file_outlined,
          ),
          label: Text(_attachment?.name ?? 'Pilih lampiran'),
        ),
        if (_attachment != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(() {
                _attachment = null;
                _attachmentBytes = null;
              }),
              icon: const Icon(Icons.close, size: 16),
              label: const Text('Hapus lampiran'),
            ),
          ),
      ],
    );
  }

  Widget _review() {
    final start = _startDate;
    final end = _endDate ?? start;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Detail Pengajuan',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                _ReviewLine('Jenis', _type?.label ?? '-'),
                if (start != null)
                  _ReviewLine(
                    'Tanggal',
                    '${tanggalSingkat(start)}'
                        '${end == null || end == start ? '' : ' - ${tanggalSingkat(end)}'}',
                  ),
                if (_requiresDates)
                  _ReviewLine('Durasi', '$_durationDays hari'),
                if (_type?.label == 'Ambil Gaji')
                  _ReviewLine(
                    'Nominal',
                    rupiah(double.tryParse(_amount.text) ?? 0),
                  ),
                _ReviewLine('Alasan', _reason.text.trim()),
                if (_attachment != null)
                  _ReviewLine('Lampiran', _attachment!.name),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Alur Persetujuan',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        const Card(
          color: Colors.white,
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                _ApprovalPreviewStep(
                  title: 'Supervisor langsung',
                  subtitle: 'Menunggu persetujuan',
                  active: true,
                ),
                SizedBox(height: 12),
                _ApprovalPreviewStep(
                  title: 'HR / Admin',
                  subtitle: 'Tahap berikutnya',
                  active: false,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressIndicator extends StatelessWidget {
  final int step;
  const _ProgressIndicator({required this.step});

  @override
  Widget build(BuildContext context) {
    const labels = ['Jenis', 'Detail', 'Review'];
    return Row(
      children: [
        for (var index = 0; index < labels.length; index++) ...[
          Column(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor:
                    index <= step ? AppColors.cyan : Colors.white,
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: index <= step ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                labels[index],
                style: TextStyle(
                  color: index <= step ? AppColors.link : Colors.black54,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          if (index < labels.length - 1)
            Expanded(
              child: Divider(
                color: index < step ? AppColors.cyan : Colors.black26,
                thickness: 1.5,
              ),
            ),
        ],
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          label,
          style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      );
}

class _DateField extends StatelessWidget {
  final DateTime? value;
  final String placeholder;
  final VoidCallback onTap;

  const _DateField({
    required this.value,
    required this.placeholder,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: InputDecorator(
          decoration: _decoration(placeholder),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value == null ? placeholder : tanggalSingkat(value!),
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: value == null ? Colors.black45 : Colors.black87,
                  ),
                ),
              ),
              const Icon(Icons.calendar_month_outlined, size: 18),
            ],
          ),
        ),
      );
}

class _ReadOnlyField extends StatelessWidget {
  final String value;
  const _ReadOnlyField({required this.value});

  @override
  Widget build(BuildContext context) => InputDecorator(
        decoration: _decoration(''),
        child: Text(value, style: GoogleFonts.poppins(fontSize: 11)),
      );
}

class _ReviewLine extends StatelessWidget {
  final String label;
  final String value;
  const _ReviewLine(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 76,
              child: Text(
                label,
                style: GoogleFonts.poppins(fontSize: 10, color: Colors.black54),
              ),
            ),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
}

class _ApprovalPreviewStep extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool active;

  const _ApprovalPreviewStep({
    required this.title,
    required this.subtitle,
    required this.active,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(
            Icons.circle,
            size: 12,
            color: active ? const Color(0xFF2FA84F) : Colors.black26,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.poppins(fontSize: 10)),
                Text(
                  subtitle,
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          if (active)
            const Chip(
              label: Text('Pending'),
              visualDensity: VisualDensity.compact,
            ),
        ],
      );
}

InputDecoration _decoration(String hint) => InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.blueGrey.shade100),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.blueGrey.shade100),
      ),
    );
