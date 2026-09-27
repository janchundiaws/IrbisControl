import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/controllers/dashboard_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('DashboardController singleton instance exists', () {
    final controller1 = DashboardController();
    final controller2 = DashboardController();
    expect(identical(controller1, controller2), isTrue);
  });
}
