// SPDX-FileCopyrightText: 2026 CikeSeven
// SPDX-License-Identifier: MIT
// See THIRD_PARTY_NOTICES.md.

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';

import 'package:oasx/ui/themes/platform_fonts.dart';

// 字体规范:**系统无衬线负责一切文字,等宽只给代码**。## 为什么不打包中文字体、也不用衬线标题 - 思源黑体 / 宋体单字重 10–20 MB,APK 已经背着 Linux 运行时,不能再加; - 国产 ROM(MIUI/HyperOS、ColorOS、OriginOS、HarmonyOS)把系统字体换成了 MiSans、OPPO Sans、vivo Sans、HarmonyOS Sans,质量都很好,而且自带配套的 拉丁字形 —— 跟着系统走就是最协调的; - 这些 ROM 普遍**没有** Noto Serif CJK,衬线标题在它们上面会变成 "拉丁是衬线、中文是黑体"的拼盘。所以标题用无衬线 + 字号 / 颜色分层。## 字重只用两档 AOSP / Pixel 只带 Noto Sans CJK **Regular** 一个字重,w500 会被就近映射回 Regular,w600+ 走合成加粗。所以层级只靠 400 / 600 两档 + 字号 + 颜色, 不要指望 500 和 400 在中文上看得出区别。大号展示字用 300(在有多字重的 系统上更轻盈,没有时退回 400,不影响阅读)。## 等宽 JetBrains Mono(OFL,Regular + Medium + Bold 约 0.8 MB)。Android 的 `monospace` 在不同机型上是 Droid Sans Mono / Cutive Mono,观感参差,代码 是这个 App 的主要内容之一,值得打包。缺失时回退系统等宽。## 汉字字形 中日韩统一码同一个码位在不同地区字形不同(如「直」「写」)。务必在 `MaterialApp` 里声明 `supportedLocales: [Locale('zh', 'CN'), ...]` 并接入 `GlobalMaterialLocalizations`,否则在非中文系统语言下会取到日文字形。 见 docs/openspec/changes/theme/design.md
abstract final class AppType {
  // 无衬线族：随包 Lato（Regular 400／Bold 700），中文由平台回退链补齐。 见 docs/openspec/changes/theme/design.md$8.2
  static const String sansFamily = AppPlatformFonts.uiFamilyLato;

  // 打包的等宽族名(pubspec `fonts:` 里的 family)。 见 docs/openspec/changes/theme/design.md
  static const monoFamily = 'JetBrainsMono';

  // Source operators remain separate glyphs (<=, !=, ->), not programming ligatures. This changes shaping only, never the text copied or selected. 见 docs/openspec/changes/theme/design.md
  static const monoFeatures = [
    FontFeature.disable('calt'),
    FontFeature.disable('liga'),
  ];

  // 等宽回退:平台等宽 → 中文(代码注释里的中文落到系统黑体)。 见 docs/openspec/changes/theme/design.md$6.3
  static List<String> get monoFallback => AppPlatformFonts.current.monoFallback;

  // 排版令牌：caption 11／small 12／body 14／title 16／headline 20／pageTitle 24／hero 28／display 36；字重只有 400／700。主题与组件只能引用这些值，不得另写字号。 见 docs/openspec/changes/theme/design.md$8.1
  static const double fontSizeCaption = 11;
  static const double fontSizeSmall = 12;
  static const double fontSizeBody = 14;
  static const double fontSizeTitle = 16;
  static const double fontSizeHeadline = 20;
  static const double fontSizePageTitle = 24;
  static const double fontSizeHero = 28;
  static const double fontSizeDisplay = 36;
  static final Set<double> fontSizes = {
    fontSizeCaption,
    fontSizeSmall,
    fontSizeBody,
    fontSizeTitle,
    fontSizeHeadline,
    fontSizePageTitle,
    fontSizeHero,
    fontSizeDisplay,
  };
  static const FontWeight weightRegular = FontWeight.w400;
  static const FontWeight weightBold = FontWeight.w700;
  static final Set<FontWeight> weights = {weightRegular, weightBold};

  // 只有两档字重：500 及以下归 400，600 及以上归 700。中文字体普遍缺中间档，统一到两档才能在各端得到相同的层级关系 design.md。未指定的字重保持 null 以继续继承。 见 docs/openspec/changes/theme/design.md
  static FontWeight? snapWeight(FontWeight? weight) {
    if (weight == null) return null;
    return weight.index <= FontWeight.w500.index
        ? FontWeight.w400
        : FontWeight.w700;
  }

  static TextStyle twoTier(TextStyle style) {
    final snapped = snapWeight(style.fontWeight);
    return snapped == null || snapped == style.fontWeight
        ? style
        : style.copyWith(fontWeight: snapped);
  }

  // 把两档规则铺到整套字阶。Material 2021 的 15 个样式都会经过这里。 见 docs/openspec/changes/theme/design.md
  static TextTheme twoTierTheme(TextTheme text) => TextTheme(
    displayLarge: twoTier(text.displayLarge ?? const TextStyle()),
    displayMedium: twoTier(text.displayMedium ?? const TextStyle()),
    displaySmall: twoTier(text.displaySmall ?? const TextStyle()),
    headlineLarge: twoTier(text.headlineLarge ?? const TextStyle()),
    headlineMedium: twoTier(text.headlineMedium ?? const TextStyle()),
    headlineSmall: twoTier(text.headlineSmall ?? const TextStyle()),
    titleLarge: twoTier(text.titleLarge ?? const TextStyle()),
    titleMedium: twoTier(text.titleMedium ?? const TextStyle()),
    titleSmall: twoTier(text.titleSmall ?? const TextStyle()),
    bodyLarge: twoTier(text.bodyLarge ?? const TextStyle()),
    bodyMedium: twoTier(text.bodyMedium ?? const TextStyle()),
    bodySmall: twoTier(text.bodySmall ?? const TextStyle()),
    labelLarge: twoTier(text.labelLarge ?? const TextStyle()),
    labelMedium: twoTier(text.labelMedium ?? const TextStyle()),
    labelSmall: twoTier(text.labelSmall ?? const TextStyle()),
  );

  // [t] with every style's glyph locale set to [locale] (null: unchanged). The English UI passes zh_CN so Chinese content keeps Chinese shapes. 见 docs/openspec/changes/theme/design.md
  static TextTheme withGlyphLocale(TextTheme t, Locale? locale) {
    if (locale == null) return t;
    final s = TextStyle(locale: locale);
    return t.merge(
      TextTheme(
        displayLarge: s,
        displayMedium: s,
        displaySmall: s,
        headlineLarge: s,
        headlineMedium: s,
        headlineSmall: s,
        titleLarge: s,
        titleMedium: s,
        titleSmall: s,
        bodyLarge: s,
        bodyMedium: s,
        bodySmall: s,
        labelLarge: s,
        labelMedium: s,
        labelSmall: s,
      ),
    );
  }

  // ThemeData merges Material's tracking in under [textTheme]. It's made for Roboto and reads loose in San Francisco and PingFang, so iOS sets its own: none, and a little less on big titles, as the system's own type does. 见 docs/openspec/changes/theme/design.md
  static TextTheme tracked(TextTheme t) {
    if (defaultTargetPlatform != TargetPlatform.iOS) return t;
    const none = TextStyle(letterSpacing: 0);
    const tight = TextStyle(letterSpacing: -0.2);
    return t.merge(
      const TextTheme(
        displayLarge: tight,
        displayMedium: tight,
        displaySmall: tight,
        headlineLarge: tight,
        headlineMedium: tight,
        headlineSmall: tight,
        titleLarge: tight,
        titleMedium: none,
        titleSmall: none,
        bodyLarge: none,
        bodyMedium: none,
        bodySmall: none,
        labelLarge: none,
        labelMedium: none,
        labelSmall: none,
      ),
    );
  }

  // 等宽样式统一出口 —— 业务代码禁止再写 fontFamily 字面量。 见 docs/openspec/changes/theme/design.md
  static TextStyle mono({
    double size = 13,
    FontWeight? weight,
    Color? color,
    double height = 1.55,
  }) {
    return TextStyle(
      fontFamily: monoFamily,
      fontFeatures: monoFeatures,
      fontFamilyFallback: monoFallback,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      leadingDistribution: TextLeadingDistribution.even,
    );
  }

  // 工具 / 终端输出正文。 见 docs/openspec/changes/theme/design.md
  static TextStyle monoSmall({Color? color}) =>
      mono(size: 12, color: color, height: 1.5);

  // 数摘要、命令行、路径 chip、diff 统计。 见 docs/openspec/changes/theme/design.md
  static TextStyle monoLabel({Color? color, FontWeight? weight}) =>
      mono(size: 12, color: color, weight: weight, height: 1.35);

  // 聊天正文(用户气泡与助手正文同源,流式 → 渲染完成不跳字号)。[scale] / [height] 来自用户设置(建议 scale 0.85–1.3,height 1.5–1.9); 主题本身不依赖任何状态。 见 docs/openspec/changes/theme/design.md
  static TextStyle chatBody(
    BuildContext context, {
    double scale = 1,
    double? height,
    Color? color,
  }) {
    final base = Theme.of(context).textTheme.bodyLarge ?? textTheme.bodyLarge!;
    return base.copyWith(
      fontSize: (base.fontSize ?? fontSizeTitle) * scale,
      height: height ?? base.height,
      color: color,
    );
  }

  // 欢迎语 / 空状态大字:大而轻,不靠粗。 见 docs/openspec/changes/theme/design.md
  static TextStyle display({double size = fontSizeHero, Color? color}) =>
      TextStyle(
        fontFamily: sansFamily,
        fontSize: size,
        fontWeight: weightRegular,
        height: 1.25,
        color: color,
        leadingDistribution: TextLeadingDistribution.even,
      );

  // 字标「DSH」:无衬线粗体 + 轻微字距。 见 docs/openspec/changes/theme/design.md
  static TextStyle wordmark({double size = fontSizeHeadline, Color? color}) =>
      TextStyle(
        fontFamily: sansFamily,
        fontSize: size,
        fontWeight: weightBold,
        letterSpacing: 0.6,
        height: 1.2,
        color: color,
      );

  // 分区小标题(「最近会话」「引擎」):小字号 + 字距,替代粗分割线。 见 docs/openspec/changes/theme/design.md
  static TextStyle eyebrow({Color? color}) => TextStyle(
    fontFamily: sansFamily,
    fontSize: fontSizeSmall,
    fontWeight: weightBold,
    letterSpacing: 0.8,
    height: 1.35,
    color: color,
    leadingDistribution: TextLeadingDistribution.even,
  );

  // 等宽数字(计时器、token 计数、百分比),防止数字跳动导致宽度抖。 见 docs/openspec/changes/theme/design.md
  static TextStyle tabular(TextStyle style) =>
      style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static const _even = TextLeadingDistribution.even;

  // 角色字阶由令牌派生：display 36，hero 28，pageTitle 24，headline 20，title 16，body/label 14／12，labelSmall 为 11 小字档。行高与字距沿用老 OASX 的 Material 2021 值，字重统一 400（旧版常规观感）。 见 docs/openspec/changes/theme/design.md$8.1
  static const _display = TextStyle(
    fontSize: fontSizeDisplay,
    fontWeight: weightRegular,
    height: 1.22,
    leadingDistribution: _even,
  );
  static const _hero = TextStyle(
    fontSize: fontSizeHero,
    fontWeight: weightRegular,
    height: 1.29,
    leadingDistribution: _even,
  );
  static const _pageTitle = TextStyle(
    fontSize: fontSizePageTitle,
    fontWeight: weightRegular,
    height: 1.33,
    leadingDistribution: _even,
  );
  static const _headline = TextStyle(
    fontSize: fontSizeHeadline,
    fontWeight: weightRegular,
    height: 1.35,
    leadingDistribution: _even,
  );
  static const _titleLg = TextStyle(
    fontSize: fontSizeTitle,
    fontWeight: weightRegular,
    height: 1.5,
    letterSpacing: 0.15,
    leadingDistribution: _even,
  );
  static const _titleSm = TextStyle(
    fontSize: fontSizeBody,
    fontWeight: weightRegular,
    height: 1.43,
    letterSpacing: 0.1,
    leadingDistribution: _even,
  );
  static const _bodyLg = TextStyle(
    fontSize: fontSizeTitle,
    fontWeight: weightRegular,
    height: 1.5,
    letterSpacing: 0.5,
    leadingDistribution: _even,
  );
  static const _bodyMd = TextStyle(
    fontSize: fontSizeBody,
    fontWeight: weightRegular,
    height: 1.43,
    letterSpacing: 0.25,
    leadingDistribution: _even,
  );
  static const _bodySm = TextStyle(
    fontSize: fontSizeSmall,
    fontWeight: weightRegular,
    height: 1.33,
    letterSpacing: 0.4,
    leadingDistribution: _even,
  );
  static const _labelLg = TextStyle(
    fontSize: fontSizeBody,
    fontWeight: weightRegular,
    height: 1.43,
    letterSpacing: 0.1,
    leadingDistribution: _even,
  );
  static const _labelMd = TextStyle(
    fontSize: fontSizeSmall,
    fontWeight: weightRegular,
    height: 1.33,
    letterSpacing: 0.5,
    leadingDistribution: _even,
  );
  static const _labelSm = TextStyle(
    fontSize: fontSizeCaption,
    fontWeight: weightRegular,
    height: 1.45,
    letterSpacing: 0.5,
    leadingDistribution: _even,
  );

  // 唯一角色字阶（令牌 -> 主题 -> 组件）。| 角色 | 令牌 / 字号 | |---|---| | displayLarge | display 36 | | displayMedium／displaySmall／headlineLarge | hero 28 | | headlineMedium | pageTitle 24 | | headlineSmall／titleLarge | headline 20 | | titleMedium／bodyLarge | title 16 | | titleSmall／bodyMedium／labelLarge | body 14 | | bodySmall／labelMedium | small 12 | | labelSmall | caption 11 |。 见 docs/openspec/changes/theme/design.md$8.1
  static const textTheme = TextTheme(
    displayLarge: _display,
    displayMedium: _hero,
    displaySmall: _hero,
    headlineLarge: _hero,
    headlineMedium: _pageTitle,
    headlineSmall: _headline,
    titleLarge: _headline,
    titleMedium: _titleLg,
    titleSmall: _titleSm,
    bodyLarge: _bodyLg,
    bodyMedium: _bodyMd,
    bodySmall: _bodySm,
    labelLarge: _labelLg,
    labelMedium: _labelMd,
    labelSmall: _labelSm,
  );
}
