import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/community/star_prompt_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _TestClock clock;

  setUp(() {
    clock = _TestClock();
  });
  tearDown(() => clock.dispose());
  test('记录 JSON 版本与非法值', () {
    const record = StarPromptRecord(
      used: Duration(minutes: 30),
      shows: 2,
      askedAt: Duration(minutes: 30),
    );
    expect(StarPromptRecord.fromJson('{"version":2}'), isNull);
    expect(StarPromptRecord.fromJson('不是 JSON'), isNull);
    expect(StarPromptRecord.fromJson('[]'), isNull);
    expect(
      StarPromptRecord.fromJson(
        '{"version":1,"usedMs":1,"shows":0,"askedAtMs":2,"finished":false}',
      ),
      isNull,
    );
    final restored = StarPromptRecord.fromJson(
      '{"version":1,"usedMs":1800000,"shows":2,"askedAtMs":1800000,'
      '"finished":false}',
    );
    expect(restored!.used, record.used);
    expect(restored.shows, record.shows);
    expect(restored.askedAt, record.askedAt);
    expect(restored.finished, isFalse);
  });
}

Duration containerUsed(ProviderContainer container) =>
    container.read(starPromptProvider).used;

final class _TestClock implements StarPromptClock {
  @override
  Duration elapsed = Duration.zero;

  final _ticks = StreamController<void>.broadcast(sync: true);

  @override
  Stream<void> get ticks => _ticks.stream;

  void tick() => _ticks.add(null);

  void dispose() {
    unawaited(_ticks.close());
  }
}
