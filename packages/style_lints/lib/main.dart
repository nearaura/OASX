import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';

import 'src/avoid_long_pump.dart';
import 'src/comment_doc_pointer.dart';
import 'src/no_cached_translation.dart';
import 'src/no_hardcoded_chinese.dart';
import 'src/no_hardcoded_submenu_colors.dart';
import 'src/no_provider_state_mirror.dart';
import 'src/prefer_exui_chain.dart';
import 'src/prefer_select_for_partial.dart';
import 'src/prefer_slider_draft.dart';
import 'src/test_file_naming.dart';

class StyleLintsPlugin extends Plugin {
  @override
  String get name => 'style_lints';

  @override
  void register(PluginRegistry registry) {
    registry.registerLintRule(CommentDocPointerRule());
    registry.registerLintRule(PreferExuiChainRule());
    registry.registerLintRule(PreferSelectForPartialRule());
    registry.registerLintRule(NoHardcodedChineseRule());
    registry.registerLintRule(NoHardcodedSubmenuColorsRule());
    registry.registerLintRule(NoCachedTranslationRule());
    registry.registerLintRule(NoProviderStateMirrorRule());
    registry.registerLintRule(PreferSliderDraftRule());
    registry.registerLintRule(AvoidLongPumpRule());
    registry.registerLintRule(TestFileNamingRule());
  }
}

final Plugin plugin = StyleLintsPlugin();
