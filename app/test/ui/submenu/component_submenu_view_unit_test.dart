import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/submenu/component_submenu_view.dart';

void main() {
  test('submenu showcase route metadata', () {
    final meta =
        ComponentSubmenuView.routeMeta[MainDestination.metaKey]
            as MainDestination;
    expect(ComponentSubmenuView.path, 'componentsubmenuview');
    expect(meta.primaryMenuId, 'home');
    expect(meta.id, 'component_submenu');
    expect(meta.label, 'menuComponentSubmenu');
    expect(meta.title, 'componentSubmenuTitle');
  });
}
