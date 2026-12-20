import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/store/store.dart';
import 'package:url_launcher/url_launcher.dart';

// 求 star 提示的编译开关：正式发行包经 `--dart-define=OASX_STAR_PROMPT=true` 打开。关闭时自动提示不启动：不计时、不加载或写回记录、不弹窗。 见 docs/design/star-prompt.md
const starPromptEnabled = bool.fromEnvironment('OASX_STAR_PROMPT');

// 邀请用户点 star 的仓库（OAS 脚本本体，不是 OASX）。 见 docs/design/star-prompt.md
const starProjectPage = 'https://github.com/nearaura/OnmyojiAutoScript';

// 自动提示是否启用。测试用它覆盖编译开关。 见 docs/design/star-prompt.md
final starPromptGateProvider = Provider<bool>((ref) => starPromptEnabled);

// 单调时钟与每分钟一次的心跳。改系统时间不影响计时。 见 docs/design/star-prompt.md
final starPromptClockProvider = Provider<StarPromptClock>(
  (ref) => StopwatchStarPromptClock(),
);

// 打开仓库的方式（系统浏览器）。返回 false 表示没打开。 见 docs/design/star-prompt.md
typedef StarPromptLinkOpener = Future<bool> Function(Uri url);

final starPromptLinkOpenerProvider = Provider<StarPromptLinkOpener>(
  (ref) => (url) async {
    try {
      return await launchUrl(url, mode: LaunchMode.externalApplication);
    } on Object {
      return false;
    }
  },
);

abstract interface class StarPromptClock {
  // 从进程启动起累计的单调时长。 见 docs/design/star-prompt.md
  Duration get elapsed;

  // 前台计时用的心跳；间隔 [StarPromptRules.tick]。 见 docs/design/star-prompt.md
  Stream<void> get ticks;
}

final class StopwatchStarPromptClock implements StarPromptClock {
  final _watch = Stopwatch()..start();

  @override
  Duration get elapsed => _watch.elapsed;

  @override
  Stream<void> get ticks => Stream<void>.periodic(StarPromptRules.tick);
}

abstract final class StarPromptRules {
  // 五档到期时长：30 分钟、2、5、10、20 小时。 见 docs/design/star-prompt.md
  static const tiers = <Duration>[
    Duration(minutes: 30),
    Duration(hours: 2),
    Duration(hours: 5),
    Duration(hours: 10),
    Duration(hours: 20),
  ];

  // 下一档至少比上次弹出多用满这么久，拖晚后不会紧跟着再弹。 见 docs/design/star-prompt.md
  static const gap = Duration(hours: 1);

  // 前台计时的心跳间隔；进程被杀最多丢一分钟。 见 docs/design/star-prompt.md
  static const tick = Duration(minutes: 1);

  // 安静条件要连续保持多久才弹。 见 docs/design/star-prompt.md
  static const settle = Duration(seconds: 3);
}

// 本机记录：累计前台时长、问过几次、上次问时的累计时长、是否结束。存在 `store/` 门面的 kv 表（键 [storageKey]），JSON 版本 [jsonVersion]。 见 docs/design/star-prompt.md
final class StarPromptRecord {
  const StarPromptRecord({
    this.used = Duration.zero,
    this.shows = 0,
    this.askedAt = Duration.zero,
    this.finished = false,
  });

  static const storageKey = 'community.star_prompt';
  static const jsonVersion = 1;

  final Duration used;
  final int shows;
  final Duration askedAt;
  final bool finished;

  // 问完五次或已经结束，之后不再问也不计时。 见 docs/design/star-prompt.md
  bool get over => finished || shows >= StarPromptRules.tiers.length;

  // 下一个该问的累计时长；没有下一档时为 null。 见 docs/design/star-prompt.md
  Duration? get nextAt {
    if (over) return null;
    final tier = StarPromptRules.tiers[shows];
    if (shows == 0) return tier;
    final gated = askedAt + StarPromptRules.gap;
    return gated > tier ? gated : tier;
  }

  bool get due {
    final at = nextAt;
    return at != null && used >= at;
  }

  StarPromptRecord copyWith({
    Duration? used,
    int? shows,
    Duration? askedAt,
    bool? finished,
  }) => StarPromptRecord(
    used: used ?? this.used,
    shows: shows ?? this.shows,
    askedAt: askedAt ?? this.askedAt,
    finished: finished ?? this.finished,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'version': jsonVersion,
    'usedMs': used.inMilliseconds,
    'shows': shows,
    'askedAtMs': askedAt.inMilliseconds,
    'finished': finished,
  };

  // 读不出或版本不认识时返回 null，调用方按读失败处理。 见 docs/design/star-prompt.md
  static StarPromptRecord? fromJson(String value) {
    final Object? decoded;
    try {
      decoded = jsonDecode(value);
    } on FormatException {
      return null;
    }
    if (decoded is! Map<String, Object?>) return null;
    if (decoded['version'] != jsonVersion) return null;
    final usedMs = decoded['usedMs'];
    final shows = decoded['shows'];
    final askedAtMs = decoded['askedAtMs'];
    final finished = decoded['finished'];
    if (usedMs is! int || usedMs < 0) return null;
    if (shows is! int || shows < 0) return null;
    if (askedAtMs is! int || askedAtMs < 0 || askedAtMs > usedMs) return null;
    if (finished is! bool) return null;
    return StarPromptRecord(
      used: Duration(milliseconds: usedMs),
      shows: shows,
      askedAt: Duration(milliseconds: askedAtMs),
      finished: finished,
    );
  }
}

final starPromptProvider =
    NotifierProvider<StarPromptController, StarPromptRecord>(
      StarPromptController.new,
    );

// 通知测试页「触发求 star 提示」用：手动请求预览一次，不写记录。 见 docs/design/star-prompt.md$9
final starPromptPreviewProvider = NotifierProvider<StarPromptPreview, int>(
  StarPromptPreview.new,
);

class StarPromptPreview extends Notifier<int> {
  @override
  int build() => 0;

  void request() => state++;
}

// 前台计时和记录的唯一写入方。UI 只读 [starPromptProvider]，经 [shown] / [finish] 写记录。 见 docs/design/star-prompt.md
class StarPromptController extends Notifier<StarPromptRecord>
    with WidgetsBindingObserver {
  StarPromptClock? _clock;
  StructuredStore? _store;
  StreamSubscription<void>? _ticks;
  Future<void>? _loading;
  Future<void> _writes = Future<void>.value();
  Duration _base = Duration.zero;
  Duration _session = Duration.zero;
  Duration? _foregroundSince;
  bool _loaded = false;
  bool _writable = true;
  bool _disposed = false;

  @override
  StarPromptRecord build() {
    final enabled = ref.watch(starPromptGateProvider);
    final clock = ref.watch(starPromptClockProvider);
    _clock = clock;
    final binding = WidgetsBinding.instance;
    if (enabled) {
      _foregroundSince = _resumed(binding) ? clock.elapsed : null;
      binding.addObserver(this);
    }
    ref.onDispose(() {
      _disposed = true;
      if (enabled) binding.removeObserver(this);
      final ticks = _ticks;
      _ticks = null;
      if (ticks != null) unawaited(ticks.cancel());
    });
    if (enabled) unawaited(_ensureLoaded());
    return const StarPromptRecord();
  }

  bool _resumed(WidgetsBinding binding) =>
      binding.lifecycleState == null ||
      binding.lifecycleState == AppLifecycleState.resumed;

  Future<void> _ensureLoaded() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final store = await ref.read(storageReadyProvider.future);
      if (_disposed) return;
      _store = store;
      final row = await store.read(StarPromptRecord.storageKey);
      if (_disposed) return;
      if (row != null) {
        final record = StarPromptRecord.fromJson(row.valueJson);
        if (record == null) {
          _writable = false;
        } else {
          _base = record.used;
          state = record;
          if (record.over) _foregroundSince = null;
        }
      }
    } on Object {
      // 读不出来：这次运行从零计时，不回写，免得覆盖以前存下的结束状态。 见 docs/design/star-prompt.md
      _writable = false;
    }
    if (_disposed) return;
    _loaded = true;
    _emit();
    _startTicks();
  }

  Duration _usedNow() {
    final since = _foregroundSince;
    if (since == null) return _base + _session;
    return _base + _session + (_clock!.elapsed - since);
  }

  void _emit() {
    if (_disposed || !_loaded || state.over) return;
    final used = _usedNow();
    if (used == state.used) return;
    state = state.copyWith(used: used);
  }

  void _startTicks() {
    if (_disposed || !_loaded || state.over || _foregroundSince == null) return;
    if (_ticks != null) return;
    final ticks = _clock!.ticks.listen((_) => _onTick());
    _ticks = ticks;
    ref.onDispose(() => unawaited(ticks.cancel()));
  }

  Future<void> _stopTicks() async {
    final ticks = _ticks;
    _ticks = null;
    if (ticks != null) await ticks.cancel();
  }

  void _onTick() {
    if (_disposed || !_loaded || state.over || _foregroundSince == null) return;
    _emit();
    unawaited(_persist());
  }

  @override
  // 数名与 Notifier 的状态 getter 冲突，保留 lifecycle 并在这里说明。 见 docs/design/star-prompt.md
  // ignore: avoid_renaming_method_parameters
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (_disposed || !ref.mounted) return;
    final clock = _clock;
    if (clock == null) return;
    if (lifecycle == AppLifecycleState.resumed) {
      if (state.over) return;
      _foregroundSince ??= clock.elapsed;
      _startTicks();
      return;
    }
    final since = _foregroundSince;
    if (since == null) return;
    if (!state.over) _session += clock.elapsed - since;
    _foregroundSince = null;
    _emit();
    unawaited(_stopTicks());
    unawaited(_persist());
  }

  // 对话框真正出现时记下这一档（次数和当时的累计时长）。 见 docs/design/star-prompt.md
  void shown() {
    if (_disposed || !_loaded || state.over) return;
    _emit();
    state = state.copyWith(shows: state.shows + 1, askedAt: _usedNow());
    if (state.over) {
      _foregroundSince = null;
      unawaited(_stopTicks());
    }
    unawaited(_persist());
  }

  // 永不再问：用户点过 star、已经点过，或在设置里主动使用入口。 见 docs/design/star-prompt.md
  Future<void> finish() async {
    if (_disposed) return;
    await _ensureLoaded();
    if (_disposed) return;
    _emit();
    state = state.copyWith(finished: true);
    _foregroundSince = null;
    await _stopTicks();
    await _persist();
  }

  Future<void> _persist() {
    final store = _store;
    if (!_writable || !_loaded || store == null || _disposed) {
      return Future<void>.value();
    }
    final json = jsonEncode(state.toJson());
    final write = _writes.then((_) async {
      try {
        await store.write(
          StarPromptRecord.storageKey,
          json,
          domain: 'community',
        );
      } on Object {
        // 写不进去：只在这次运行里生效，不再重试。 见 docs/design/star-prompt.md
        _writable = false;
      }
    });
    _writes = write;
    return write;
  }
}
