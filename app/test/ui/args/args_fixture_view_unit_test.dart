import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/args/args_fixture_demo.dart';
import 'package:oasx/ui/args/args_fixture_view.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';

void main() {
  test('fixture page defaults to the display demo loader', () {
    expect(const ArgsFixtureView().loadFixture, loadArgsFixtureDemo);
  });

  test('fixture showcase route metadata belongs to home components', () {
    final meta = ArgsFixtureView.routeMeta[MainDestination.metaKey]!;
    expect(ArgsFixtureView.path, 'argsfixtureview');
    expect(meta.menuId, 'home');
    expect(meta.id, 'args_fixture');
    expect(meta.label, 'menuComponentArgsFixture');
  });
}
