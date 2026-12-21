import 'package:flutter/material.dart';

// 旧页过渡约束只保留非字体项（透明底、图标尺寸、卡片圆角、导航轨透明）；字体统一由设计主题系统提供，这里不得替换 textTheme 或重建组件字体。此中间层待逐步删除。 见 docs/openspec/changes/theme/design.md$9
ThemeData legacyPageTheme(ThemeData theme) {
  return theme.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    iconTheme: IconThemeData(
      color: theme.colorScheme.onSurfaceVariant,
      size: 24,
    ),
    cardTheme: theme.cardTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    navigationRailTheme: theme.navigationRailTheme.copyWith(
      backgroundColor: Colors.transparent,
    ),
  );
}
