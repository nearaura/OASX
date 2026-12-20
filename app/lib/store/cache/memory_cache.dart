// 进程内缓存，只给「provider 生命周期不够用」的场景：需要自定义 TTL 或容量时 用它。缓存丢什么都不会影响持久数据：miss 的唯一后果是重新取一次。 见 docs/openspec/changes/storage-architecture/design.md
final class MemoryCache<K extends Object, V extends Object> {
  MemoryCache({
    required this.ttl,
    required this.capacity,
    DateTime Function()? clock,
  }) : assert(capacity > 0),
       _clock = clock ?? DateTime.now;

  // 一条记录从写入到过期的时间。 见 docs/openspec/changes/storage-architecture/design.md
  final Duration ttl;

  // 最多留多少条；超了先淘汰最久没用的。 见 docs/openspec/changes/storage-architecture/design.md
  final int capacity;

  final DateTime Function() _clock;
  final _entries = <K, _Entry<V>>{};

  int get length => _entries.length;

  V? get(K key) {
    final entry = _entries.remove(key);
    if (entry == null) return null;
    if (!_clock().isBefore(entry.expiresAt)) return null;
    // 重新插到末尾，保持「最久没用的在最前」。 见 docs/openspec/changes/storage-architecture/design.md
    _entries[key] = entry;
    return entry.value;
  }

  void set(K key, V value) {
    _entries.remove(key);
    _entries[key] = _Entry(value, _clock().add(ttl));
    _evict();
  }

  void remove(K key) => _entries.remove(key);

  // 清空并保留容量与 TTL 设置。 见 docs/openspec/changes/storage-architecture/design.md
  void clear() => _entries.clear();

  void _evict() {
    final now = _clock();
    _entries.removeWhere((_, entry) => !now.isBefore(entry.expiresAt));
    while (_entries.length > capacity) {
      _entries.remove(_entries.keys.first);
    }
  }
}

final class _Entry<V> {
  const _Entry(this.value, this.expiresAt);

  final V value;
  final DateTime expiresAt;
}
