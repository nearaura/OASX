import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oas_platform/oas_platform.dart';

// 平台自启客户端；测试用 `overrideWithValue` 注入假实现。 见 docs/openspec/changes/skeleton/design.md
final autostartClientProvider = Provider<AutostartClient>(
  (ref) => createAutostartClient(),
);

// 状态以系统为准：离开设置页即释放，下次进入重新读注册表。 见 docs/openspec/changes/skeleton/design.md
final autostartProvider =
    AsyncNotifierProvider<AutostartController, AutostartStatus>(
      AutostartController.new,
      isAutoDispose: true,
    );

class AutostartController extends AsyncNotifier<AutostartStatus> {
  @override
  Future<AutostartStatus> build() => ref.watch(autostartClientProvider).read();

  // 写入后以系统回读结果为准；失败时状态不变，异常交给调用方提示。 见 docs/openspec/changes/skeleton/design.md
  Future<void> setEnabled(bool enabled) async {
    state = AsyncData(
      await ref.read(autostartClientProvider).setEnabled(enabled),
    );
  }
}
