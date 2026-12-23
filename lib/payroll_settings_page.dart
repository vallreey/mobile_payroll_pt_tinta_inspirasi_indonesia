import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'payroll_rules.dart';

class PayrollSettingsPage extends StatefulWidget {
  const PayrollSettingsPage({
    required this.initialSettings,
    required this.onBack,
    required this.onSave,
    super.key,
  });

  final PayrollSettings initialSettings;
  final VoidCallback onBack;
  final Future<void> Function(PayrollSettings settings) onSave;

  @override
  State<PayrollSettingsPage> createState() => _PayrollSettingsPageState();
}

class _PayrollSettingsPageState extends State<PayrollSettingsPage> {
  static const _ink = Color(0xFF172554);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _cutoffController;
  late final TextEditingController _leaveWorkdaysController;
  late final TextEditingController _mealDailyController;
  late final TextEditingController _mealLateController;
  late final TextEditingController _mealMissingPunchController;
  late final TextEditingController _mealHalfDayController;
  late final TextEditingController _mealLeaveController;
  late final List<_PayrollComponentDraft> _components;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final settings = widget.initialSettings;
    _cutoffController = TextEditingController(text: '${settings.cutoffDay}');
    _leaveWorkdaysController = TextEditingController(
      text: '${settings.leaveWorkdays}',
    );
    _mealDailyController = TextEditingController(
      text: _numberText(settings.mealDailyAmount),
    );
    _mealLateController = TextEditingController(
      text: _numberText(settings.mealLateDeduction),
    );
    _mealMissingPunchController = TextEditingController(
      text: _numberText(settings.mealMissingPunchDeduction),
    );
    _mealHalfDayController = TextEditingController(
      text: _numberText(settings.mealHalfDayDeduction),
    );
    _mealLeaveController = TextEditingController(
      text: _numberText(settings.mealLeaveDeduction),
    );
    _components = settings.components
        .map(_PayrollComponentDraft.fromComponent)
        .toList();
  }

  @override
  void dispose() {
    _cutoffController.dispose();
    _leaveWorkdaysController.dispose();
    _mealDailyController.dispose();
    _mealLateController.dispose();
    _mealMissingPunchController.dispose();
    _mealHalfDayController.dispose();
    _mealLeaveController.dispose();
    for (final component in _components) {
      component.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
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
              const Expanded(
                child: Text(
                  'Aturan Penggajian',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Simpan'),
              ),
            ],
          ),
        ),
        Expanded(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                _section(
                  title: 'Periode Penggajian',
                  description: 'Periode dimulai sehari setelah cutoff sebelumnya dan berakhir pada cutoff bulan ini.',
                  children: [
                    _numberField(
                      controller: _cutoffController,
                      label: 'Tanggal cutoff (1–28)',
                      min: 1,
                      max: 28,
                    ),
                    const SizedBox(height: 12),
                    _numberField(
                      controller: _leaveWorkdaysController,
                      label: 'Pembagi hari kerja cuti (1–31)',
                      min: 1,
                      max: 31,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Potongan ketidakhadiran dihitung dari gaji pokok ÷ pembagi × hari absen. Cuti disetujui dikecualikan.',
                      style: TextStyle(color: _muted, fontSize: 10),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _section(
                  title: 'Uang Makan',
                  description: 'Nilai harian dikalikan hari Senin–Jumat pada periode, lalu dikurangi potongan. Kalender hari libur belum tersedia.',
                  children: [
                    _moneyField(
                      _mealDailyController,
                      'Uang makan per hari kerja',
                    ),
                    const SizedBox(height: 12),
                    _moneyField(_mealLateController, 'Potongan jika terlambat'),
                    const SizedBox(height: 12),
                    _moneyField(
                      _mealMissingPunchController,
                      'Potongan absen tidak lengkap',
                    ),
                    const SizedBox(height: 12),
                    _moneyField(
                      _mealHalfDayController,
                      'Potongan setengah hari',
                    ),
                    const SizedBox(height: 12),
                    _moneyField(
                      _mealLeaveController,
                      'Potongan cuti tahunan/khusus yang disetujui',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _section(
                  title: 'Premi / Tunjangan Tambahan',
                  description: 'Aturan ambang memakai nominal dasar sebelum ambang pertama. Nominal aturan terakhir yang tercapai berlaku. Data cuti dibaca dari absensi berstatus cuti/izin yang disetujui.',
                  children: [
                    for (var index = 0; index < _components.length; index++)
                      _buildComponent(index),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _addComponent,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Tambah komponen'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Menyimpan...' : 'Simpan aturan'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _section({
    required String title,
    required String description,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: const TextStyle(color: _muted, fontSize: 11),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    required int min,
    required int max,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: _decoration(label),
      validator: (value) {
        final number = int.tryParse(value ?? '');
        if (number == null || number < min || number > max) {
          return 'Masukkan angka antara $min dan $max.';
        }
        return null;
      },
    );
  }

  Widget _moneyField(TextEditingController controller, String label) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: _decoration('$label (Rp)'),
      validator: (value) {
        final amount = num.tryParse(value ?? '');
        if (amount == null || amount < 0) {
          return 'Masukkan nominal nol atau lebih.';
        }
        return null;
      },
    );
  }

  Widget _buildComponent(int index) {
    final component = _components[index];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: const Color(0xFFFBFCFE),
      child: ExpansionTile(
        key: ValueKey(component.key),
        title: TextFormField(
          controller: component.nameController,
          enabled: true,
          decoration: _decoration('Nama komponen'),
          maxLength: 80,
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Nama wajib diisi.'
              : null,
        ),
        subtitle: Text(
          component.isBuiltin
              ? 'Komponen bawaan'
              : 'Komponen tambahan yang dapat dihapus',
          style: const TextStyle(color: _muted, fontSize: 10),
        ),
        trailing: component.isBuiltin
            ? const Icon(Icons.expand_more)
            : IconButton(
                tooltip: 'Hapus komponen',
                onPressed: () => _removeComponent(index),
                icon: const Icon(Icons.delete_outline, color: Colors.red),
              ),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        children: [
          DropdownButtonFormField<PayrollCategory>(
            initialValue: component.category,
            decoration: _decoration('Jenis komponen'),
            items: PayrollCategory.values
                .map(
                  (category) => DropdownMenuItem(
                    value: category,
                    child: Text(
                      category == PayrollCategory.earning
                          ? 'Penerimaan'
                          : 'Potongan',
                    ),
                  ),
                )
                .toList(),
            onChanged: component.isBuiltin
                ? null
                : (value) {
                    if (value != null) {
                      setState(() => component.category = value);
                    }
                  },
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<PayrollMetric>(
            initialValue: component.metric,
            decoration: _decoration('Aturan nominal'),
            items: PayrollMetric.values
                .map(
                  (metric) => DropdownMenuItem(
                    value: metric,
                    child: Text(_metricLabel(metric)),
                  ),
                )
                .toList(),
            onChanged: component.isBuiltin
                ? null
                : (value) {
                    if (value != null) setState(() => component.metric = value);
                  },
          ),
          const SizedBox(height: 10),
          _moneyField(component.amountController, 'Nominal dasar'),
          if (component.metric == PayrollMetric.late ||
              component.metric == PayrollMetric.both) ...[
            const SizedBox(height: 12),
            _buildThresholdList(
              component: component,
              isLate: true,
              rules: component.lateRules,
            ),
          ],
          if (component.metric == PayrollMetric.absence ||
              component.metric == PayrollMetric.both) ...[
            const SizedBox(height: 12),
            _buildThresholdList(
              component: component,
              isLate: false,
              rules: component.absenceRules,
            ),
          ],
          if (component.metric == PayrollMetric.both) ...[
            const SizedBox(height: 8),
            Text(
              component.category == PayrollCategory.earning
                  ? 'Jika kedua aturan aktif, nominal penerimaan terendah yang berlaku.'
                  : 'Jika kedua aturan aktif, nominal potongan tertinggi yang berlaku.',
              style: const TextStyle(color: _muted, fontSize: 10),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildThresholdList({
    required _PayrollComponentDraft component,
    required bool isLate,
    required List<_PayrollThresholdDraft> rules,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isLate ? 'Ambang telat/absen check-in-out' : 'Ambang ketidakhadiran',
          style: const TextStyle(
            color: _ink,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 7),
        for (var index = 0; index < rules.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _numberField(
                    controller: rules[index].countController,
                    label: isLate ? 'Jumlah hari telat' : 'Jumlah hari absen',
                    min: 1,
                    max: 365,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _moneyField(
                    rules[index].amountController,
                    'Nominal (Rp)',
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus ambang',
                  onPressed: () => setState(() {
                    rules.removeAt(index).dispose();
                  }),
                  icon: const Icon(
                    Icons.remove_circle_outline,
                    color: Colors.red,
                  ),
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() {
              rules.add(_PayrollThresholdDraft());
            }),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Tambah ambang'),
          ),
        ),
      ],
    );
  }

  void _addComponent() {
    final key = 'custom_${DateTime.now().microsecondsSinceEpoch}';
    setState(() {
      _components.add(
        _PayrollComponentDraft(
          key: key,
          name: 'Komponen Baru',
          category: PayrollCategory.earning,
          metric: PayrollMetric.fixed,
          amount: 0,
        ),
      );
    });
  }

  void _removeComponent(int index) {
    setState(() {
      _components.removeAt(index).dispose();
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final settings = PayrollSettings(
      cutoffDay: int.parse(_cutoffController.text),
      leaveWorkdays: int.parse(_leaveWorkdaysController.text),
      mealDailyAmount: num.parse(_mealDailyController.text),
      mealLateDeduction: num.parse(_mealLateController.text),
      mealMissingPunchDeduction: num.parse(_mealMissingPunchController.text),
      mealHalfDayDeduction: num.parse(_mealHalfDayController.text),
      mealLeaveDeduction: num.parse(_mealLeaveController.text),
      components: _components.map((component) => component.toModel()).toList(),
    );

    setState(() => _saving = true);
    try {
      await widget.onSave(settings);
      if (mounted) widget.onBack();
    } on PostgrestException catch (error) {
      if (mounted) _showSaveError(error.message);
    } on AuthException catch (error) {
      if (mounted) _showSaveError(error.message);
    } on StateError catch (error) {
      if (mounted) _showSaveError(error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSaveError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Gagal menyimpan aturan: $message')));
  }

  InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    isDense: true,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(9)),
  );

  static String _metricLabel(PayrollMetric metric) => switch (metric) {
    PayrollMetric.fixed => 'Nominal tetap',
    PayrollMetric.late => 'Berdasarkan telat/absen check-in-out',
    PayrollMetric.absence => 'Berdasarkan tidak hadir',
    PayrollMetric.both => 'Berdasarkan keduanya',
  };

  static String _numberText(num value) =>
      value == value.roundToDouble() ? value.toInt().toString() : '$value';
}

class _PayrollComponentDraft {
  _PayrollComponentDraft({
    required this.key,
    required String name,
    required this.category,
    required this.metric,
    required num amount,
    List<PayrollThreshold>? lateRules,
    List<PayrollThreshold>? absenceRules,
  }) : nameController = TextEditingController(text: name),
       amountController = TextEditingController(
         text: _PayrollSettingsPageState._numberText(amount),
       ),
       lateRules = (lateRules ?? const [])
           .map(_PayrollThresholdDraft.fromThreshold)
           .toList(),
       absenceRules = (absenceRules ?? const [])
           .map(_PayrollThresholdDraft.fromThreshold)
           .toList();

  final String key;
  final TextEditingController nameController;
  final TextEditingController amountController;
  PayrollCategory category;
  PayrollMetric metric;
  final List<_PayrollThresholdDraft> lateRules;
  final List<_PayrollThresholdDraft> absenceRules;

  bool get isBuiltin =>
      key == 'premi_kehadiran' || key == 'potongan_keterlambatan';

  factory _PayrollComponentDraft.fromComponent(PayrollComponent component) {
    return _PayrollComponentDraft(
      key: component.key,
      name: component.name,
      category: component.category,
      metric: component.metric,
      amount: component.amount,
      lateRules: component.lateRules,
      absenceRules: component.absenceRules,
    );
  }

  PayrollComponent toModel() => PayrollComponent(
    key: key,
    name: nameController.text.trim(),
    category: category,
    metric: metric,
    amount: num.parse(amountController.text),
    lateRules: lateRules.map((rule) => rule.toModel()).toList(),
    absenceRules: absenceRules.map((rule) => rule.toModel()).toList(),
  );

  void dispose() {
    nameController.dispose();
    amountController.dispose();
    for (final rule in lateRules) {
      rule.dispose();
    }
    for (final rule in absenceRules) {
      rule.dispose();
    }
  }
}

class _PayrollThresholdDraft {
  _PayrollThresholdDraft({int? count, num? amount})
    : countController = TextEditingController(text: count?.toString() ?? '1'),
      amountController = TextEditingController(
        text: _PayrollSettingsPageState._numberText(amount ?? 0),
      );

  final TextEditingController countController;
  final TextEditingController amountController;

  factory _PayrollThresholdDraft.fromThreshold(PayrollThreshold threshold) =>
      _PayrollThresholdDraft(count: threshold.count, amount: threshold.amount);

  PayrollThreshold toModel() => PayrollThreshold(
    count: int.parse(countController.text),
    amount: num.parse(amountController.text),
  );

  void dispose() {
    countController.dispose();
    amountController.dispose();
  }
}
