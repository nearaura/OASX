import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/l10n/translation_map.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/home/home_view.dart';
import 'package:oasx/ui/submenu/menu_data.dart';
import 'package:oasx/ui/ui_state/common/menu_groups.dart';

void main() {
  setUp(() {
    L10nBinding.install(TranslationMap(), const Locale('zh', 'CN'));
  });

  test('home keeps the primary label and uses console for leaf and title', () {
    expect('menuHome'.tr(), '主页');
    expect('menuConsole'.tr(), '中控台');
    expect(menuGroupLabels()['home'], '主页');

    final container = ProviderContainer();
    addTearDown(container.dispose);
    final homeLeaf = container
        .read(subMenuProvider('home'))
        .expand((branch) => branch.items)
        .singleWhere((item) => item.id == 'home');
    expect(homeLeaf.label, '中控台');
    expect(homeLeaf.path, '/app/homeview');

    final destination = HomeView.routeMeta[MainDestination.metaKey]!;
    expect(destination.label, 'menuConsole');
  });
}
