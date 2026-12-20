// Web 没有 dart:io；调用方用 kIsWeb 判断时这里返回非目标系统名。 见 docs/openspec/changes/theme/design.md
String themeOperatingSystem() => 'web';
