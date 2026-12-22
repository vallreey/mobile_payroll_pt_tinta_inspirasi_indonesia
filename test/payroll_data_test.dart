import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/payroll_data.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/payroll_rules.dart';

void main() {
  test('pay period begins the day after the previous cutoff', () {
    final period = PayrollPeriod.forMonth(DateTime(2026, 6), 20);

    expect(period.start, DateTime(2026, 5, 21));
    expect(period.end, DateTime(2026, 6, 20));
  });

  test('wrapped PostgREST missing-table errors enable payroll preview', () {
    final error = PostgrestException(
      message:
          '{"code":"PGRST205","message":"Could not find the table '
          '\'public.tbl_aturan_penggajian\' in the schema cache"}',
      code: '404',
    );

    expect(PayrollData.isMissingRulesSchemaError(error), isTrue);
    expect(
      PayrollData.isMissingRulesSchemaError(
        PostgrestException(
          message: 'permission denied for table tbl_aturan_penggajian',
          code: '403',
        ),
      ),
      isFalse,
    );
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
          approvalStatus: null,
        ),
        PayrollAttendance(
          date: '2026-06-02',
          status: 'alpha',
          checkIn: null,
          checkOut: null,
          approvalStatus: null,
        ),
        PayrollAttendance(
          date: '2026-06-03',
          status: 'alpha',
          checkIn: null,
          checkOut: null,
          approvalStatus: null,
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
          approvalStatus: null,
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
}
