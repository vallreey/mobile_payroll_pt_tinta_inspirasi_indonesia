import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/payroll_data.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/payroll_rules.dart';

void main() {
  test('pay period begins the day after the previous cutoff', () {
    final period = PayrollPeriod.forMonth(DateTime(2026, 6), 20);

    expect(period.start, DateTime(2026, 5, 21));
    expect(period.end, DateTime(2026, 6, 20));
  });

  test('combined thresholds use lower earnings and higher deductions', () {
    final earnings = PayrollComponent(
      key: 'bonus',
      name: 'Premi',
      category: PayrollCategory.earning,
      metric: PayrollMetric.both,
      amount: 100,
      lateRules: const [PayrollThreshold(count: 2, amount: 80)],
      absenceRules: const [PayrollThreshold(count: 1, amount: 50)],
    );
    final deductions = PayrollComponent(
      key: 'deduction',
      name: 'Potongan',
      category: PayrollCategory.deduction,
      metric: PayrollMetric.both,
      amount: 0,
      lateRules: const [PayrollThreshold(count: 2, amount: 80)],
      absenceRules: const [PayrollThreshold(count: 1, amount: 110)],
    );

    expect(earnings.calculate(lateDays: 2, absenceDays: 1), 50);
    expect(deductions.calculate(lateDays: 2, absenceDays: 1), 110);
  });

  test('payroll settings round-trip through the stored JSON shape', () {
    final settings = PayrollSettings.fromJson(
      PayrollSettings.defaults.toJson(),
    );

    expect(settings.cutoffDay, 28);
    expect(settings.leaveWorkdays, 22);
    expect(settings.components.length, 2);
    expect(settings.components.first.key, 'premi_kehadiran');
  });

  test('payroll settings reject malformed stored values', () {
    expect(
      () => PayrollSettings.fromJson({'components': 'invalid'}),
      throwsFormatException,
    );

    final invalidAmount = PayrollSettings.defaults.toJson()
      ..['meal_daily_amount'] = -1;
    expect(
      () => PayrollSettings.fromJson(invalidAmount),
      throwsFormatException,
    );

    final invalidThreshold = PayrollSettings.defaults.toJson()
      ..['components'] = [
        {
          ...PayrollSettings.defaults.components.first.toJson(),
          'late_rules': [
            {'count': 0, 'amount': 100},
          ],
        },
      ];
    expect(
      () => PayrollSettings.fromJson(invalidThreshold),
      throwsFormatException,
    );
  });

  test('payroll calculation applies attendance and meal deductions', () {
    const employee = PayrollEmployee(
      id: 1,
      name: 'Karyawan',
      position: null,
      department: null,
      baseSalary: 2200000,
      status: 'aktif',
    );
    const settings = PayrollSettings(
      cutoffDay: 28,
      leaveWorkdays: 22,
      mealDailyAmount: 10000,
      mealLateDeduction: 1000,
      mealMissingPunchDeduction: 500,
      mealHalfDayDeduction: 2000,
      mealLeaveDeduction: 3000,
      components: [],
    );
    final result = PayrollResult.calculate(
      employee: employee,
      settings: settings,
      period: PayrollPeriod(
        start: DateTime(2026, 6, 1),
        end: DateTime(2026, 6, 1),
      ),
      attendance: const [
        PayrollAttendance(
          date: '2026-06-01',
          status: 'terlambat',
          checkIn: '09:00',
          checkOut: '17:00',
          approvalStatus: 'approved',
        ),
        PayrollAttendance(
          date: '2026-06-02',
          status: 'alpha',
          checkIn: null,
          checkOut: null,
          approvalStatus: 'approved',
        ),
        PayrollAttendance(
          date: '2026-06-03',
          status: 'alpha',
          checkIn: null,
          checkOut: null,
          approvalStatus: 'approved',
        ),
        PayrollAttendance(
          date: '2026-06-03',
          status: 'cuti_tahunan',
          checkIn: null,
          checkOut: null,
          approvalStatus: 'approved',
        ),
        PayrollAttendance(
          date: '2026-06-04',
          status: 'setengah_hari',
          checkIn: '09:00',
          checkOut: '12:00',
          approvalStatus: 'approved',
        ),
      ],
    );

    expect(result.lateDays, 1);
    expect(result.absenceDays, 1);
    expect(result.approvedLeaveDays, 1);
    expect(result.mealAllowance, 10000);
    expect(result.mealDeductions, 6000);
    expect(result.absenceDeduction, 100000);
    expect(result.net, 2104000);
  });

  test('payroll calculation ignores unapproved attendance records', () {
    const employee = PayrollEmployee(
      id: 1,
      name: 'Karyawan',
      position: null,
      department: null,
      baseSalary: 2200000,
      status: 'aktif',
    );
    final result = PayrollResult.calculate(
      employee: employee,
      settings: PayrollSettings.defaults,
      period: PayrollPeriod(
        start: DateTime(2026, 6, 1),
        end: DateTime(2026, 6, 5),
      ),
      attendance: const [
        PayrollAttendance(
          date: '2026-06-01',
          status: 'alpha',
          checkIn: null,
          checkOut: null,
          approvalStatus: 'pending',
        ),
        PayrollAttendance(
          date: '2026-06-02',
          status: 'terlambat',
          checkIn: '09:00',
          checkOut: '17:00',
          approvalStatus: 'rejected',
        ),
      ],
    );

    expect(result.absenceDays, 0);
    expect(result.lateDays, 0);
    expect(result.absenceDeduction, 0);
  });

  test('saved payroll record uses persisted amounts and approval status', () {
    final record = PayrollSavedRecord.fromMap({
      'id_penggajian': 25,
      'id_karyawan': 10,
      'gaji_pokok': 3000000,
      'tunjangan': 250000,
      'potongan_absensi': 50000,
      'pph21': 0,
      'bpjs_tk': 0,
      'bpjs_kes': 0,
      'gaji_bersih': 3200000,
      'status': 'pending_approval',
    });

    expect(record.grossSalary, 3250000);
    expect(record.totalDeductions, 50000);
    expect(record.netSalary, 3200000);
    expect(record.status, 'pending_approval');
  });

  test('saved payroll record rejects missing or invalid salary columns', () {
    expect(
      () => PayrollSavedRecord.fromMap({
        'id_karyawan': 10,
        'status': 'pending_approval',
      }),
      throwsFormatException,
    );

    expect(
      () => PayrollSavedRecord.fromMap({
        'id_karyawan': 10,
        'gaji_pokok': -1,
        'tunjangan': 0,
        'potongan_absensi': 0,
        'pph21': 0,
        'bpjs_tk': 0,
        'bpjs_kes': 0,
        'gaji_bersih': 0,
        'status': 'pending_approval',
      }),
      throwsFormatException,
    );
  });
}
