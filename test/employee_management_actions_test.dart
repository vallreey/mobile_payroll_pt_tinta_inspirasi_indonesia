import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/employee_management_actions.dart';

void main() {
  test('role updates reject roles outside the employee role set', () async {
    await expectLater(
      EmployeeManagementActions.updateRole(employeeId: 1, role: 'super_admin'),
      throwsArgumentError,
    );
  });

  test('password updates require at least eight characters', () async {
    await expectLater(
      EmployeeManagementActions.updatePassword(
        employeeId: 1,
        password: 'short',
      ),
      throwsFormatException,
    );
  });
}
