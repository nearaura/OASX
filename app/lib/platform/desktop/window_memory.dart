// 窗口位置与大小的读取、恢复与保存。 见 docs/openspec/changes/app-start/design.md$10
import 'package:oasx/platform/desktop/desktop_host.dart';
import 'package:oasx/platform/desktop/window_bounds.dart';
import 'package:oasx/store/store.dart';

Future<void> restoreSavedWindowBounds({
  required DesktopHost host,
  required StructuredStore store,
}) async {
  if (!usesCustomWindowChrome) return;
  final record = await store.read(windowBoundsKey);
  if (record == null) return;
  final saved = WindowBounds.decode(record.valueJson);
  if (saved == null) {
    throw const FormatException('invalid window bounds record');
  }
  final fitted = fitWindowBounds(saved, await host.displayWorkAreas());
  if (fitted == null) {
    throw StateError('window bounds do not fit any display work area');
  }
  await host.setBounds(fitted.rect);
  if (fitted.maximized) await host.maximize();
}

Future<void> saveCurrentWindowBounds({
  required DesktopHost host,
  required StructuredStore store,
}) async {
  if (!usesCustomWindowChrome) return;
  final normal = await host.captureNormalBounds();
  if (normal == null) return;
  final bounds = WindowBounds.fromRect(
    normal.bounds,
    maximized: normal.maximized,
  );
  if (!bounds.isUsable) return;
  await store.write(
    windowBoundsKey,
    bounds.encode(),
    domain: windowBoundsDomain,
  );
}
