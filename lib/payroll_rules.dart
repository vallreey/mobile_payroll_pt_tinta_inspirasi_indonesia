enum PayrollCategory { earning, deduction }

enum PayrollMetric { fixed, late, absence, both }

class PayrollThreshold {
  const PayrollThreshold({required this.count, required this.amount});

  final int count;
  final num amount;

  factory PayrollThreshold.fromJson(Map<String, dynamic> json) {
    final count = _intValue(json['count'], 'count');
    if (count < 1 || count > 365) {
      throw const FormatException('Ambang harus antara 1 dan 365.');
    }
    return PayrollThreshold(
      count: count,
      amount: _numValue(json['amount'], 'amount'),
    );
  }

  Map<String, Object> toJson() => {'count': count, 'amount': amount};
}

class PayrollComponent {
  const PayrollComponent({
    required this.key,
    required this.name,
    required this.category,
    required this.metric,
    required this.amount,
    this.lateRules = const [],
    this.absenceRules = const [],
  });

  final String key;
  final String name;
  final PayrollCategory category;
  final PayrollMetric metric;
  final num amount;
  final List<PayrollThreshold> lateRules;
  final List<PayrollThreshold> absenceRules;

  bool get isBuiltin =>
      key == 'premi_kehadiran' || key == 'potongan_keterlambatan';

  factory PayrollComponent.fromJson(Map<String, dynamic> json) {
    return PayrollComponent(
      key: _stringValue(json['key'], 'key'),
      name: _stringValue(json['name'], 'name'),
      category: PayrollCategory.values.byName(
        _stringValue(json['category'], 'category'),
      ),
      metric: PayrollMetric.values.byName(
        _stringValue(json['attendance_metric'], 'attendance_metric'),
      ),
      amount: _numValue(json['amount'], 'amount'),
      lateRules: _thresholds(json['late_rules']),
      absenceRules: _thresholds(json['absence_rules']),
    );
  }

  Map<String, Object> toJson() => {
    'key': key,
    'name': name,
    'category': category.name,
    'attendance_metric': metric.name,
    'amount': amount,
    'late_rules': lateRules.map((rule) => rule.toJson()).toList(),
    'absence_rules': absenceRules.map((rule) => rule.toJson()).toList(),
  };

  num calculate({required int lateDays, required int absenceDays}) {
    final lateAmount = _amountFor(lateDays, lateRules);
    final absenceAmount = _amountFor(absenceDays, absenceRules);
    return switch (metric) {
      PayrollMetric.fixed => amount,
      PayrollMetric.late => lateAmount,
      PayrollMetric.absence => absenceAmount,
      PayrollMetric.both =>
        category == PayrollCategory.earning
            ? (lateAmount < absenceAmount ? lateAmount : absenceAmount)
            : (lateAmount > absenceAmount ? lateAmount : absenceAmount),
    };
  }

  num _amountFor(int count, List<PayrollThreshold> rules) {
    var result = amount;
    final sortedRules = [...rules]
      ..sort((first, second) => first.count.compareTo(second.count));
    for (final rule in sortedRules) {
      if (count < rule.count) break;
      result = rule.amount;
    }
    return result;
  }
}

class PayrollSettings {
  const PayrollSettings({
    required this.cutoffDay,
    required this.leaveWorkdays,
    required this.mealDailyAmount,
    required this.mealLateDeduction,
    required this.mealMissingPunchDeduction,
    required this.mealHalfDayDeduction,
    required this.mealLeaveDeduction,
    required this.components,
  });

  final int cutoffDay;
  final int leaveWorkdays;
  final num mealDailyAmount;
  final num mealLateDeduction;
  final num mealMissingPunchDeduction;
  final num mealHalfDayDeduction;
  final num mealLeaveDeduction;
  final List<PayrollComponent> components;

  static const defaults = PayrollSettings(
    cutoffDay: 28,
    leaveWorkdays: 22,
    mealDailyAmount: 0,
    mealLateDeduction: 0,
    mealMissingPunchDeduction: 0,
    mealHalfDayDeduction: 0,
    mealLeaveDeduction: 0,
    components: [
      PayrollComponent(
        key: 'premi_kehadiran',
        name: 'Premi Kehadiran',
        category: PayrollCategory.earning,
        metric: PayrollMetric.both,
        amount: 0,
      ),
      PayrollComponent(
        key: 'potongan_keterlambatan',
        name: 'Potongan Keterlambatan',
        category: PayrollCategory.deduction,
        metric: PayrollMetric.late,
        amount: 0,
      ),
    ],
  );

  factory PayrollSettings.fromJson(Map<String, dynamic> json) {
    final componentsValue = json['components'];
    if (componentsValue is! List) {
      throw const FormatException('Daftar komponen payroll tidak valid.');
    }
    return PayrollSettings(
      cutoffDay: _intValue(json['cutoff_day'], 'cutoff_day'),
      leaveWorkdays: _intValue(json['leave_workdays'], 'leave_workdays'),
      mealDailyAmount: _numValue(
        json['meal_daily_amount'],
        'meal_daily_amount',
      ),
      mealLateDeduction: _numValue(
        json['meal_late_deduction'],
        'meal_late_deduction',
      ),
      mealMissingPunchDeduction: _numValue(
        json['meal_missing_punch_deduction'],
        'meal_missing_punch_deduction',
      ),
      mealHalfDayDeduction: _numValue(
        json['meal_half_day_deduction'],
        'meal_half_day_deduction',
      ),
      mealLeaveDeduction: _numValue(
        json['meal_leave_deduction'],
        'meal_leave_deduction',
      ),
      components: componentsValue
          .map(
            (component) => PayrollComponent.fromJson(
              Map<String, dynamic>.from(component as Map),
            ),
          )
          .toList(growable: false),
    );
  }

  Map<String, Object> toJson() => {
    'cutoff_day': cutoffDay,
    'leave_workdays': leaveWorkdays,
    'meal_daily_amount': mealDailyAmount,
    'meal_late_deduction': mealLateDeduction,
    'meal_missing_punch_deduction': mealMissingPunchDeduction,
    'meal_half_day_deduction': mealHalfDayDeduction,
    'meal_leave_deduction': mealLeaveDeduction,
    'components': components.map((component) => component.toJson()).toList(),
  };

  PayrollSettings copyWith({
    int? cutoffDay,
    int? leaveWorkdays,
    num? mealDailyAmount,
    num? mealLateDeduction,
    num? mealMissingPunchDeduction,
    num? mealHalfDayDeduction,
    num? mealLeaveDeduction,
    List<PayrollComponent>? components,
  }) {
    return PayrollSettings(
      cutoffDay: cutoffDay ?? this.cutoffDay,
      leaveWorkdays: leaveWorkdays ?? this.leaveWorkdays,
      mealDailyAmount: mealDailyAmount ?? this.mealDailyAmount,
      mealLateDeduction: mealLateDeduction ?? this.mealLateDeduction,
      mealMissingPunchDeduction:
          mealMissingPunchDeduction ?? this.mealMissingPunchDeduction,
      mealHalfDayDeduction: mealHalfDayDeduction ?? this.mealHalfDayDeduction,
      mealLeaveDeduction: mealLeaveDeduction ?? this.mealLeaveDeduction,
      components: components ?? this.components,
    );
  }
}

class PayrollPeriod {
  const PayrollPeriod({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  factory PayrollPeriod.forMonth(DateTime month, int cutoffDay) {
    final end = DateTime(month.year, month.month, cutoffDay);
    final previousCutoff = DateTime(month.year, month.month - 1, cutoffDay);
    return PayrollPeriod(
      start: DateTime(
        previousCutoff.year,
        previousCutoff.month,
        previousCutoff.day + 1,
      ),
      end: end,
    );
  }

  int get weekdays {
    var count = 0;
    for (
      var date = start;
      !date.isAfter(end);
      date = date.add(const Duration(days: 1))
    ) {
      if (date.weekday <= DateTime.friday) count++;
    }
    return count;
  }
}

class PayrollAttendance {
  const PayrollAttendance({
    required this.date,
    required this.status,
    required this.checkIn,
    required this.checkOut,
    required this.approvalStatus,
  });

  final String date;
  final String status;
  final String? checkIn;
  final String? checkOut;
  final String? approvalStatus;

  bool get isApproved => approvalStatus?.toLowerCase() == 'approved';

  bool get isApprovedLeave {
    final normalizedStatus = status.toLowerCase();
    return isApproved &&
        (normalizedStatus.contains('cuti') ||
            normalizedStatus.contains('izin'));
  }

  bool get isHalfDay =>
      status.toLowerCase().contains('setengah') ||
      status.toLowerCase().contains('half');

  bool get isAbsent => status.toLowerCase() == 'alpha' && !isApprovedLeave;

  bool get isPresent =>
      status.toLowerCase() == 'hadir' ||
      status.toLowerCase() == 'terlambat' ||
      isHalfDay;

  bool get hasMissingPunch =>
      isPresent &&
      (checkIn == null ||
          checkIn!.isEmpty ||
          checkOut == null ||
          checkOut!.isEmpty);

  bool get isLate => status.toLowerCase() == 'terlambat' || hasMissingPunch;
}

int _intValue(Object? value, String field) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  final parsed = int.tryParse(value?.toString() ?? '');
  if (parsed != null) return parsed;
  throw FormatException('Nilai $field tidak valid.');
}

num _numValue(Object? value, String field) {
  if (value is num && value >= 0) return value;
  final parsed = num.tryParse(value?.toString() ?? '');
  if (parsed != null && parsed >= 0) return parsed;
  throw FormatException('Nilai $field harus berupa angka non-negatif.');
}

String _stringValue(Object? value, String field) {
  final text = value?.toString();
  if (text == null || text.isEmpty) {
    throw FormatException('Nilai $field tidak valid.');
  }
  return text;
}

List<PayrollThreshold> _thresholds(Object? value) {
  if (value == null) return const [];
  if (value is! List) {
    throw const FormatException('Aturan ambang payroll tidak valid.');
  }
  return value
      .map(
        (rule) =>
            PayrollThreshold.fromJson(Map<String, dynamic>.from(rule as Map)),
      )
      .toList(growable: false);
}
