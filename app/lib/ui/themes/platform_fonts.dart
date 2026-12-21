import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';

// 六平台的字体声明。这里显式给出族名，不依赖 `system` 的隐式解析：同一套主题在具备这些字体的 设备上才有一致的字形。族名不存在时系统会静默回退，声明不等于保证。 见 docs/openspec/changes/theme/design.md$6.3
@immutable
class AppPlatformFonts {
  const AppPlatformFonts({
    required this.uiFamily,
    this.cjkFallback = const [],
    this.monoFallback = const [],
  });

  // 界面拉丁字形所属的族。 见 docs/openspec/changes/theme/design.md
  final String uiFamily;

  // 中文回退链。空表示交给引擎/浏览器自行选择（仅 Web）。 见 docs/openspec/changes/theme/design.md
  final List<String> cjkFallback;

  // 等宽回退链。等宽族固定为打包的 JetBrainsMono，这里只补中文与兜底。 见 docs/openspec/changes/theme/design.md
  final List<String> monoFallback;

  // Web 同样加载随包的 Lato，中文由引擎回退选择。 见 docs/openspec/changes/theme/design.md$6.3
  static const web = AppPlatformFonts(
    uiFamily: uiFamilyLato,
    monoFallback: ['monospace'],
  );

  static const uiFamilyLato = 'Lato';

  static const _windows = AppPlatformFonts(
    uiFamily: uiFamilyLato,
    cjkFallback: ['Microsoft YaHei', 'SimSun'],
    monoFallback: ['Consolas', 'Microsoft YaHei'],
  );

  static const _macOS = AppPlatformFonts(
    uiFamily: uiFamilyLato,
    cjkFallback: ['PingFang SC', 'Hiragino Sans GB', 'Songti SC'],
    monoFallback: ['Menlo', 'PingFang SC'],
  );

  static const _iOS = AppPlatformFonts(
    uiFamily: uiFamilyLato,
    cjkFallback: ['PingFang SC', 'Hiragino Sans GB'],
    monoFallback: ['Menlo', 'PingFang SC'],
  );

  static const _android = AppPlatformFonts(
    uiFamily: uiFamilyLato,
    cjkFallback: ['Noto Sans CJK SC', 'Source Han Sans SC', 'sans-serif'],
    monoFallback: ['monospace'],
  );

  static const _linux = AppPlatformFonts(
    uiFamily: uiFamilyLato,
    cjkFallback: ['Noto Sans CJK SC', 'WenQuanYi Zen Hei', 'sans-serif'],
    monoFallback: ['DejaVu Sans Mono'],
  );

  // 当前运行环境对应的声明。Web 优先，其余按 [TargetPlatform] 穷举。 见 docs/openspec/changes/theme/design.md
  static AppPlatformFonts get current =>
      kIsWeb ? web : of(defaultTargetPlatform);

  static AppPlatformFonts of(TargetPlatform platform) => switch (platform) {
    TargetPlatform.windows => _windows,
    TargetPlatform.macOS => _macOS,
    TargetPlatform.iOS => _iOS,
    TargetPlatform.android => _android,
    TargetPlatform.linux => _linux,
    TargetPlatform.fuchsia => _android,
  };

  // 把本平台的族与回退链铺到整套字阶上。 见 docs/openspec/changes/theme/design.md
  TextTheme applyTo(TextTheme text) => text.apply(
    fontFamily: uiFamily,
    fontFamilyFallback: cjkFallback.isEmpty ? null : cjkFallback,
  );
}
