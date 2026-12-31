import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/submenu/menu_view.dart';

void main() {
  test('SubMenu leaf callback takes a path string, not a tree node', () {
    final paths = <String>[];
    final menu = SubMenu(menuId: 'home', onLeafTap: paths.add);
    menu.onLeafTap('/app/homeview');
    expect(paths, [
      '/app/homeview',
    ], reason: '骨架只接收目标路径，不接收 ui/submenu 的渲染节点 TreeNodeData。');
  });
}
