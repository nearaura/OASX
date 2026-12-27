import 'package:integration_test/integration_test.dart';

import 'gate_widget_test.dart' as gate_tests;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  gate_tests.main();
}
