import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/store/cache/memory_cache.dart';

/// 内存缓存的 TTL、容量与清理，见
/// `docs/openspec/changes/storage-architecture/tasks.md` 6.5。
void main() {
  test('取值时过期的条目当作没有', () {
    var now = DateTime(2026);
    final cache = MemoryCache<String, String>(
      ttl: const Duration(minutes: 5),
      capacity: 4,
      clock: () => now,
    );
    cache.set('a', '1');
    expect(cache.get('a'), '1');
    now = now.add(const Duration(minutes: 5));
    expect(cache.get('a'), isNull);
    expect(cache.length, 0);
  });

  test('超过容量淘汰最久没用的', () {
    final cache = MemoryCache<String, int>(
      ttl: const Duration(hours: 1),
      capacity: 2,
    );
    cache.set('a', 1);
    cache.set('b', 2);
    expect(cache.get('a'), 1);
    cache.set('c', 3);
    expect(cache.get('a'), 1);
    expect(cache.get('b'), isNull);
    expect(cache.get('c'), 3);
  });

  test('clear 清空，remove 只摘一条', () {
    final cache = MemoryCache<String, int>(
      ttl: const Duration(hours: 1),
      capacity: 2,
    );
    cache.set('a', 1);
    cache.set('b', 2);
    cache.remove('a');
    expect(cache.get('a'), isNull);
    expect(cache.get('b'), 2);
    cache.clear();
    expect(cache.get('b'), isNull);
    expect(cache.length, 0);
  });
}
