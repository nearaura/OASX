import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';

void main() {
  test(
    'navigation contract: invalid paths do not publish state or a request',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final router = AppRouter();
      addTearDown(router.dispose);
      final controller = container.read(navigationProvider.notifier)
        ..resolve = router.resolveTarget;
      final before = container.read(navigationProvider);
      for (final path in [
        'app/settings/generalview',
        '//other/app/homeview',
        'https://other/app/homeview',
        '/settings/generalview',
        '/app/not-registered',
        r'/app\homeview',
      ]) {
        expect(controller.open(path), isFalse, reason: path);
        expect(container.read(navigationProvider), same(before));
      }
      expect(controller.open('/app/settings/generalview'), isTrue);
      final after = container.read(navigationProvider);
      expect(after.rootPath, '/app');
      expect(after.active?.menuId, 'settings');
      expect(after.active?.subMenuId, 'general');
      expect(after.request?.path, '/app/settings/generalview');
    },
  );
}
