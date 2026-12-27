import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/base_messages.dart';
import 'package:oasx/state/update/oas_update_state.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/submenu/menu_data.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/update/oas_update_view.dart';

final _zh = baseMessages[const Locale('zh', 'CN')]!;

void main() {
  test('OAS 更新只有一个 Home 入口，不按实例拆分', () {final destination = OasUpdateView.routeMeta[MainDestination.metaKey] as MainDestination; expect(OasUpdateView.path, 'updaterview'); expect(destination.primaryMenuId, 'home'); expect(destination.id, 'updater'); final container = ProviderContainer(); addTearDown(container.dispose); Iterable<SecondaryMenuItem> items(String primaryMenuId) => container.read(secondaryMenuProvider(primaryMenuId)).expand((branch) => branch.items); expect(items('home').where((item) => item.path == '/updaterview'), hasLength(1)); expect(items('oas1').where((item) => item.path.endsWith('/update')), isEmpty);});
  test('默认 OAS 更新源明确返回不可用而不是伪造状态', () async {const source = UnavailableOasUpdateSource(); final projection = await source.read(); expect(projection.availability, OasUpdateAvailability.unavailable); expect(projection.version, isNull); expect(projection.reason, isNotNull);});
}
