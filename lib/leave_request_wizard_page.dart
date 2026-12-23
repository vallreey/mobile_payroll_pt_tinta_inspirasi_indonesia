import 'package:flutter/material.dart';

import 'approval_data.dart';
import 'leave_request_data.dart';

typedef PickLeaveAttachmentCallback =
    Future<LeaveAttachmentDraft?> Function({required LeaveSettings settings});

typedef SubmitLeaveRequestCallback =
    Future<void> Function({
      required LeaveHubData hub,
      required LeaveTypeOption type,
      required DateTime startDate,
      required DateTime endDate,
      required String reason,
      LeaveCategoryOption? category,
      String? customSubJenis,
      LeaveAttachmentDraft? attachment,
    });

class LeaveRequestWizardPage extends StatefulWidget {
  const LeaveRequestWizardPage({
    required this.hub,
    this.initialType,
    this.onPickAttachment,
    this.onSubmit,
    super.key,
  });

  final LeaveHubData hub;
  final LeaveTypeOption? initialType;
  final PickLeaveAttachmentCallback? onPickAttachment;
  final SubmitLeaveRequestCallback? onSubmit;

  @override
  State<LeaveRequestWizardPage> createState() => _LeaveRequestWizardPageState();
}

class _LeaveRequestWizardPageState extends State<LeaveRequestWizardPage> {
  static const _blue = Color(0xFF2563EB);
  static const _cyan = Color(0xFF0EA5E9);
  static const _indigo = Color(0xFF3730A3);
  static const _navy = Color(0xFF172554);
  static const _ink = Color(0xFF0F172A);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);
  static const _bg = Color(0xFFF8FAFC);
  static const _danger = Color(0xFFD13B3B);
  static const _success = Color(0xFF16A34A);
  static const _warning = Color(0xFFD97706);

  static const _primaryGradient = LinearGradient(
    colors: [_cyan, _blue, _indigo],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  late int _step; // 0 = Jenis, 1 = Detail, 2 = Review
  LeaveTypeOption? _selectedType;
  LeaveCategoryOption? _selectedCategory;
  final _subJenisController = TextEditingController();
  final _reasonController = TextEditingController();

  late DateTime _startDate;
  late DateTime _endDate;
  LeaveAttachmentDraft? _attachment;
  String? _validationError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, now.day);
    _endDate = _startDate;

    if (widget.initialType != null) {
      _selectType(widget.initialType!, advance: false);
      _step = 1;
    } else {
      _step = 0;
    }
  }

  @override
  void dispose() {
    _subJenisController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  void _selectType(LeaveTypeOption type, {bool advance = true}) {
    final matchingCategories = widget.hub.categoriesForType(type);
    _selectedType = type;
    _selectedCategory = matchingCategories.isNotEmpty
        ? matchingCategories.first
        : null;
    _subJenisController.text = _selectedCategory?.nama ?? type.nama;
    _validationError = null;
    if (advance) {
      setState(() => _step = 1);
    }
  }

  int get _durationDays {
    final diff = _endDate.difference(_startDate).inDays + 1;
    return diff > 0 ? diff : 1;
  }

  bool get _deductsQuota {
    if (_selectedCategory != null) return _selectedCategory!.potongKuota;
    return ApprovalCenterData.shouldDeductLeaveQuota(_selectedType?.kode);
  }

  bool get _attachmentRequired {
    final after = _selectedCategory?.wajibDokumenSetelahHari;
    return after != null && _durationDays >= after;
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstAllowed = today.subtract(
      Duration(days: widget.hub.settings.batasHariMundur),
    );
    final lastAllowed = today.add(const Duration(days: 365));

    final initial = isStart ? _startDate : _endDate;
    final clampedInitial = initial.isBefore(firstAllowed)
        ? firstAllowed
        : (initial.isAfter(lastAllowed) ? lastAllowed : initial);

    final picked = await showDatePicker(
      context: context,
      initialDate: clampedInitial,
      firstDate: isStart ? firstAllowed : _startDate,
      lastDate: lastAllowed,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _validationError = null;
      if (isStart) {
        _startDate = picked;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate;
        }
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _pickAttachment() async {
    try {
      final picker =
          widget.onPickAttachment ?? LeaveRequestService.pickAttachment;
      final file = await picker(settings: widget.hub.settings);
      if (file == null || !mounted) return;
      setState(() {
        _attachment = file;
        _validationError = null;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memilih lampiran: $error'),
          backgroundColor: _danger,
        ),
      );
    }
  }

  void _goToReview() {
    FocusScope.of(context).unfocus();
    final type = _selectedType;
    if (type == null) {
      setState(() => _step = 0);
      return;
    }
    final error = LeaveRequestService.validateSubmission(
      hub: widget.hub,
      type: type,
      startDate: _startDate,
      endDate: _endDate,
      reason: _reasonController.text,
      category: _selectedCategory,
      attachment: _attachment,
    );
    if (error != null) {
      setState(() => _validationError = error);
      return;
    }
    setState(() {
      _validationError = null;
      _step = 2;
    });
  }

  Future<void> _submit() async {
    final type = _selectedType;
    if (_isSubmitting || type == null) return;

    setState(() => _isSubmitting = true);
    try {
      final submitter = widget.onSubmit ?? LeaveRequestService.submit;
      await submitter(
        hub: widget.hub,
        type: type,
        startDate: _startDate,
        endDate: _endDate,
        reason: _reasonController.text.trim(),
        category: _selectedCategory,
        customSubJenis: _subJenisController.text.trim(),
        attachment: _attachment,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal mengirim pengajuan: $error'),
            backgroundColor: _danger,
          ),
        );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _handleBack() {
    if (_isSubmitting) return;
    if (_step == 2) {
      setState(() => _step = 1);
      return;
    }
    if (_step == 1 && widget.initialType == null) {
      setState(() => _step = 0);
      return;
    }
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final title = _step == 0 || _selectedType == null
        ? 'Buat Pengajuan'
        : 'Ajukan ${_selectedType!.nama}';

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(title),
            const SizedBox(height: 14),
            _buildStepper(),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                child: switch (_step) {
                  0 => _buildStepType(),
                  1 => _buildStepDetail(),
                  _ => _buildStepReview(),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(String title) {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: _handleBack,
            icon: const Icon(Icons.chevron_left, color: _navy, size: 28),
            tooltip: 'Kembali',
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _navy,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildStepper() {
    const labels = ['Jenis', 'Detail', 'Review'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0)
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    gradient: i <= _step ? _primaryGradient : null,
                    color: i <= _step ? null : _border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            _StepNode(
              number: '${i + 1}',
              label: labels[i],
              active: i <= _step,
              gradient: _primaryGradient,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStepType() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pilih Jenis Pengajuan',
          style: TextStyle(
            color: _navy,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Pilih jenis pengajuan yang ingin Anda ajukan',
          style: TextStyle(color: _muted, fontSize: 12),
        ),
        const SizedBox(height: 16),
        for (final type in widget.hub.types) ...[
          _TypeListCard(
            type: type,
            onTap: () => _selectType(type),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildStepDetail() {
    final type = _selectedType!;
    final categories = widget.hub.categoriesForType(type);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_validationError != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.error_outline, color: _danger, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _validationError!,
                    style: const TextStyle(
                      color: Color(0xFF991B1B),
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        _fieldLabel(
          categories.isNotEmpty ? 'Kategori ${type.nama}' : 'Jenis ${type.nama}',
        ),
        const SizedBox(height: 6),
        if (categories.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<LeaveCategoryOption>(
                value: _selectedCategory,
                isExpanded: true,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
                items: [
                  for (final category in categories)
                    DropdownMenuItem(
                      value: category,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              category.nama,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (category.potongKuota)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Potong kuota',
                                style: TextStyle(
                                  color: _blue,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedCategory = value;
                    if (value != null) _subJenisController.text = value.nama;
                    _validationError = null;
                  });
                },
              ),
            ),
          )
        else
          TextField(
            key: const Key('leave-subjenis-input'),
            controller: _subJenisController,
            style: const TextStyle(fontSize: 13.5, color: _ink),
            decoration: _inputDecoration('Contoh: Cuti Tahunan / Cuti Menikah'),
          ),
        const SizedBox(height: 16),
        _fieldLabel('Tanggal Mulai'),
        const SizedBox(height: 6),
        _DatePickerTile(
          key: const Key('leave-start-date'),
          label: ApprovalCenterData.formatSingleDate(_dateKey(_startDate)),
          onTap: () => _pickDate(isStart: true),
        ),
        const SizedBox(height: 16),
        _fieldLabel('Tanggal Selesai'),
        const SizedBox(height: 6),
        _DatePickerTile(
          key: const Key('leave-end-date'),
          label: ApprovalCenterData.formatSingleDate(_dateKey(_endDate)),
          onTap: () => _pickDate(isStart: false),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel('Durasi'),
                  const SizedBox(height: 4),
                  Text(
                    '$_durationDays Hari',
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (_deductsQuota)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _durationDays > widget.hub.leaveBalance
                      ? const Color(0xFFFEF2F2)
                      : const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _durationDays > widget.hub.leaveBalance
                        ? const Color(0xFFFECACA)
                        : const Color(0xFFDBEAFE),
                  ),
                ),
                child: Text(
                  'Sisa cuti: ${widget.hub.leaveBalance} hari',
                  style: TextStyle(
                    color: _durationDays > widget.hub.leaveBalance
                        ? _danger
                        : _blue,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _fieldLabel('Alasan'),
        const SizedBox(height: 6),
        TextField(
          key: const Key('leave-reason-input'),
          controller: _reasonController,
          maxLines: 4,
          minLines: 3,
          onChanged: (_) {
            if (_validationError != null) {
              setState(() => _validationError = null);
            }
          },
          style: const TextStyle(fontSize: 13, color: _ink, height: 1.4),
          decoration: _inputDecoration(
            'Jelaskan alasan pengajuan Anda secara singkat...',
          ),
        ),
        const SizedBox(height: 16),
        _fieldLabel(
          _attachmentRequired ? 'Lampiran (Wajib)' : 'Lampiran (Opsional)',
        ),
        const SizedBox(height: 6),
        if (_attachment != null)
          _AttachmentCard(
            fileName: _attachment!.fileName,
            subtitle: _attachment!.formattedSize,
            isPdf: _attachment!.extension == 'pdf',
            onRemove: () => setState(() => _attachment = null),
          )
        else
          InkWell(
            key: const Key('leave-pick-attachment'),
            onTap: _pickAttachment,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.upload_file_outlined,
                      color: _blue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Unggah Lampiran',
                          style: TextStyle(
                            color: _navy,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'PDF, JPG, PNG • Maks. ${(widget.hub.settings.ukuranDokumenMaksKb / 1024).toStringAsFixed(0)} MB',
                          style: const TextStyle(color: _muted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: _muted),
                ],
              ),
            ),
          ),
        const SizedBox(height: 24),
        _GradientPrimaryButton(
          key: const Key('leave-continue-button'),
          label: 'Lanjutkan',
          onTap: _goToReview,
        ),
      ],
    );
  }

  Widget _buildStepReview() {
    final type = _selectedType!;
    final displaySubJenis =
        _selectedCategory?.nama ??
        (_subJenisController.text.trim().isNotEmpty
            ? _subJenisController.text.trim()
            : type.nama);
    final dateRange = ApprovalCenterData.formatDateRange(
      _dateKey(_startDate),
      _dateKey(_endDate),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Detail Pengajuan',
                style: TextStyle(
                  color: _navy,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              _ReviewRow(label: 'Jenis ${type.nama}', value: displaySubJenis),
              const SizedBox(height: 12),
              _ReviewRow(label: 'Tanggal', value: dateRange),
              const SizedBox(height: 12),
              _ReviewRow(label: 'Durasi', value: '$_durationDays Hari'),
              const SizedBox(height: 12),
              _ReviewRow(
                label: 'Potong Kuota',
                value: _deductsQuota ? 'Ya (Sisa ${widget.hub.leaveBalance} hari)' : 'Tidak',
              ),
              const SizedBox(height: 12),
              _ReviewRow(
                label: 'Alasan',
                value: _reasonController.text.trim(),
                multiline: true,
              ),
              if (_attachment != null) ...[
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(
                      width: 104,
                      child: Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: Text(
                          'Lampiran',
                          style: TextStyle(color: _muted, fontSize: 12.5),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _AttachmentCard(
                        fileName: _attachment!.fileName,
                        subtitle: _attachment!.formattedSize,
                        isPdf: _attachment!.extension == 'pdf',
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Padding(
          padding: EdgeInsets.only(left: 2, bottom: 10),
          child: Text(
            'Alur Persetujuan',
            style: TextStyle(
              color: _navy,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            children: [
              if (widget.hub.supervisorName != null) ...[
                _ApproverFlowRow(
                  roleTitle: 'Atasan Langsung',
                  personName: widget.hub.supervisorName!,
                  dotColor: _success,
                  badgeLabel: 'Menunggu...',
                  badgeColor: _warning,
                  badgeBg: const Color(0xFFFEF3C7),
                  isLast: false,
                ),
              ],
              _ApproverFlowRow(
                roleTitle: 'HRD / Super Admin',
                personName: 'Verifikasi Pusat Persetujuan',
                dotColor: widget.hub.supervisorName != null
                    ? const Color(0xFFCBD5E1)
                    : _warning,
                badgeLabel: widget.hub.supervisorName == null
                    ? 'Menunggu...'
                    : null,
                badgeColor: _warning,
                badgeBg: const Color(0xFFFEF3C7),
                isLast: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _GradientPrimaryButton(
          key: const Key('leave-submit-button'),
          label: 'Kirim Pengajuan',
          busy: _isSubmitting,
          onTap: _submit,
        ),
      ],
    );
  }

  Widget _fieldLabel(String text) => Text(
    text,
    style: const TextStyle(
      color: _navy,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
  );

  InputDecoration _inputDecoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: _muted, fontSize: 12.5),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _blue, width: 1.4),
    ),
  );

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: _border),
    boxShadow: [
      BoxShadow(
        color: _navy.withValues(alpha: 0.04),
        blurRadius: 12,
        offset: const Offset(0, 3),
      ),
    ],
  );

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

class _StepNode extends StatelessWidget {
  const _StepNode({
    required this.number,
    required this.label,
    required this.active,
    required this.gradient,
  });

  final String number;
  final String label;
  final bool active;
  final LinearGradient gradient;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: active ? gradient : null,
            color: active ? null : Colors.white,
            border: active
                ? null
                : Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: const Color(0xFF2563EB).withValues(alpha: 0.24),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              number,
              style: TextStyle(
                color: active ? Colors.white : const Color(0xFF64748B),
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            color: active ? const Color(0xFF2563EB) : const Color(0xFF94A3B8),
            fontSize: 11,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _TypeListCard extends StatelessWidget {
  const _TypeListCard({required this.type, required this.onTap});

  final LeaveTypeOption type;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, bg, fg) = leaveTypeVisual(type.kode);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF172554).withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, color: fg, size: 21),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        type.nama,
                        style: const TextStyle(
                          color: Color(0xFF172554),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        type.subtitle,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF64748B),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  const _DatePickerTile({
    required this.label,
    required this.onTap,
    super.key,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(
              Icons.calendar_today_outlined,
              color: Color(0xFF64748B),
              size: 19,
            ),
          ],
        ),
      ),
    );
  }
}

class _AttachmentCard extends StatelessWidget {
  const _AttachmentCard({
    required this.fileName,
    required this.subtitle,
    required this.isPdf,
    this.onRemove,
  });

  final String fileName;
  final String subtitle;
  final bool isPdf;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isPdf ? Icons.picture_as_pdf_rounded : Icons.image_outlined,
              color: isPdf ? const Color(0xFFD13B3B) : const Color(0xFF2563EB),
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF172554),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
          if (onRemove != null)
            IconButton(
              onPressed: onRemove,
              icon: const Icon(Icons.close, color: Color(0xFF64748B), size: 18),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
        ],
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.label,
    required this.value,
    this.multiline = false,
  });

  final String label;
  final String value;
  final bool multiline;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: multiline
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 104,
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 12.5),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: multiline ? TextAlign.left : TextAlign.right,
            style: const TextStyle(
              color: Color(0xFF172554),
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _ApproverFlowRow extends StatelessWidget {
  const _ApproverFlowRow({
    required this.roleTitle,
    required this.personName,
    required this.dotColor,
    required this.isLast,
    this.badgeLabel,
    this.badgeColor,
    this.badgeBg,
  });

  final String roleTitle;
  final String personName;
  final Color dotColor;
  final bool isLast;
  final String? badgeLabel;
  final Color? badgeColor;
  final Color? badgeBg;

  @override
  Widget build(BuildContext context) {
    final initials = personName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 16,
            child: Column(
              children: [
                const SizedBox(height: 14),
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: const Color(0xFFE2E8F0),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFDBEAFE)),
              ),
              child: Center(
                child: Text(
                  initials.isEmpty ? 'AD' : initials,
                  style: const TextStyle(
                    color: Color(0xFF2563EB),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 1, bottom: isLast ? 0 : 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          roleTitle,
                          style: const TextStyle(
                            color: Color(0xFF172554),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          personName,
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (badgeLabel != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg ?? const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        badgeLabel!,
                        style: TextStyle(
                          color: badgeColor ?? const Color(0xFF64748B),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GradientPrimaryButton extends StatelessWidget {
  const _GradientPrimaryButton({
    required this.label,
    required this.onTap,
    this.busy = false,
    super.key,
  });

  final String label;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: busy
            ? null
            : const LinearGradient(
                colors: [
                  Color(0xFF0EA5E9),
                  Color(0xFF2563EB),
                  Color(0xFF3730A3),
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
        color: busy ? const Color(0xFFE2E8F0) : null,
        borderRadius: BorderRadius.circular(13),
        boxShadow: busy
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.28),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: busy ? null : onTap,
          borderRadius: BorderRadius.circular(13),
          child: SizedBox(
            height: 48,
            child: Center(
              child: busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.3,
                        color: Color(0xFF2563EB),
                      ),
                    )
                  : Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

(IconData, Color, Color) leaveTypeVisual(String kode) {
  return switch (kode.trim().toLowerCase()) {
    'cuti' => (
      Icons.calendar_month_outlined,
      const Color(0xFFDBEAFE),
      const Color(0xFF2563EB),
    ),
    'izin' => (
      Icons.description_outlined,
      const Color(0xFFFEF3C7),
      const Color(0xFFD97706),
    ),
    'sakit' => (
      Icons.favorite_rounded,
      const Color(0xFFFEE2E2),
      const Color(0xFFDC2626),
    ),
    'dinas' || 'dinas_luar' => (
      Icons.work_outline_rounded,
      const Color(0xFFCCFBF1),
      const Color(0xFF0D9488),
    ),
    _ => (
      Icons.edit_note_rounded,
      const Color(0xFFF1F5F9),
      const Color(0xFF475569),
    ),
  };
}
