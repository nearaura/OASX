// 规则与挂载方式见 docs/openspec/changes/style-system/design.md
// 「自定义 lint（style_lints）」一节。
import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';

import 'src/prefer_style_chain.dart';

class StyleLintsPlugin extends Plugin {
  @override
  String get name => 'style_lints';

  @override
  void register(PluginRegistry registry) {
    registry.registerLintRule(PreferStyleChainRule());
  }
}

final Plugin plugin = StyleLintsPlugin();
