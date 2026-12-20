// OAS 连接判断契约。真实探测后续替换实现，门闩只依赖这个接口。 见 docs/openspec/changes/dynamic-l10n/design.md
abstract interface class OasConnectionProbe {
  Future<bool> isReachable();
}

// 假探针：默认可达，测试可注入不可达。 见 docs/openspec/changes/dynamic-l10n/design.md
final class FakeConnectionProbe implements OasConnectionProbe {
  FakeConnectionProbe({this.reachable = true});

  final bool reachable;

  @override
  Future<bool> isReachable() async => reachable;
}
