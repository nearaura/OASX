// `flutter drive` 的入口。integration_test 的用例跑在设备/桌面端，
// 结果由这个 driver 汇总回主机。
//
// 用法（很少用，桌面构建需要几分钟）：
//   cd app
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=integration_test/startup_smoke_test.dart -d windows
//
// 日常回归仍以 `flutter test` 为主；本目录只承载需要在真实窗口里跑的用例。
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver();
