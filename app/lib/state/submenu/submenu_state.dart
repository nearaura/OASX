import 'package:flutter_riverpod/flutter_riverpod.dart';

final submenuExpansionProvider =
    NotifierProvider.family<SubmenuExpansion, Set<String>, String>(
      SubmenuExpansion.new,
    );

// 按一级菜单分组保存分支的展开/收起结果；同一 App 会话内有效。 见 docs/openspec/changes/navigator/design.md
class SubmenuExpansion extends Notifier<Set<String>> {
  SubmenuExpansion(String _);

  @override
  Set<String> build() => const {};

  void expand(String branchId) {
    if (state.contains(branchId)) return;
    state = {...state, branchId};
  }

  void collapse(String branchId) {
    if (!state.contains(branchId)) return;
    state = {...state}..remove(branchId);
  }

  void toggle(String branchId) =>
      state.contains(branchId) ? collapse(branchId) : expand(branchId);
}
