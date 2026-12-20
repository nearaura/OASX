import 'dart:io';

// 原生侧的真实系统名，Web 侧由条件导出返回固定值。 见 docs/openspec/changes/theme/design.md
String themeOperatingSystem() => Platform.operatingSystem;
