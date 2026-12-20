import 'dart:async';
import 'dart:ui';

// 一次订阅推送的翻译，按 locale 分组。key 可带 `context::` 前缀。 见 docs/openspec/changes/dynamic-l10n/design.md
typedef OasTranslationPayload = Map<Locale, Map<String, String>>;

// OAS 翻译数据源契约，对应新的 WebSocket 消息订阅机制。 见 docs/openspec/changes/dynamic-l10n/design.md
abstract interface class OasTranslationSource {
  Stream<OasTranslationPayload> get translations;
}

// 本地夹具：延迟异步推送一份 payload，用来验证订阅链路，不接 OAS 后端。 见 docs/openspec/changes/dynamic-l10n/design.md
final class FakeOasTranslationSource implements OasTranslationSource {
  FakeOasTranslationSource({
    OasTranslationPayload? payload,
    this.delay = const Duration(milliseconds: 10),
  }) : payload = payload ?? fakeTranslationPayload;

  final OasTranslationPayload payload;
  final Duration delay;

  final Completer<void> _delivered = Completer<void>();

  // 测试等待推送完成用。 见 docs/openspec/changes/dynamic-l10n/design.md
  Future<void> get delivered => _delivered.future;

  @override
  Stream<OasTranslationPayload> get translations async* {
    await Future<void>.delayed(delay);
    yield payload;
    if (!_delivered.isCompleted) _delivered.complete();
  }
}

// 夹具内容：新增 key 与带 context 的 key 各一条，两种语言都有译文。 见 docs/openspec/changes/dynamic-l10n/design.md
final fakeTranslationPayload = <Locale, Map<String, String>>{
  const Locale('zh', 'CN'): {'save': '保存', 'dialog::save': '确认保存'},
  const Locale('en', 'US'): {'save': 'Save', 'dialog::save': 'Save changes'},
};
