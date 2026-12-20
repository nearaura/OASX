import 'package:oasx/state/settings_state.dart';

// 测试用设置：只返回默认值，不初始化持久化，避免留下待处理的存储定时器。 见 docs/openspec/changes/storage-architecture/design.md
class TestSettingsController extends SettingsController {
  @override
  AppSettings build() => const AppSettings();
}
