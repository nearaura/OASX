import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/submenu/menu_view.dart';

void main() {
  test('SecondaryMenu leaf callback takes a path string, not a tree node', () {
    final paths = <String>[];
    final menu = SecondaryMenu(primaryMenuId: 'home', onLeafTap: paths.add);
    menu.onLeafTap('/homeview');
    expect(paths, [
      '/homeview',
    ], reason: '骨架只接收目标路径，不接收 ui/submenu 的渲染节点 TreeNodeData。');
  });
}
