import 'dart:convert';

const themeSections = [
  'palette',
  'surfaces',
  'typography',
  'shapes',
  'components',
  'emptyState',
];

enum SurfacePreset { glass, paper, flat, outlined }

class ThemePack {
  ThemePack._(this.id, this.name, this.sections);

  final String id;
  final String name;
  final Map<String, Map<String, Object?>> sections;

  Map<String, Object?> section(String key) => sections[key] ?? const {};

  factory ThemePack.parse(
    Map<String, Object?> json, {
    Map<String, ThemePack> builtIns = const {},
  }) {
    final unknown = json.keys.toSet().difference({
      'schema',
      'id',
      'name',
      'extends',
      ...themeSections,
    });
    if (unknown.isNotEmpty) throw FormatException('未知主题字段：${unknown.first}');
    if (json['schema'] != 1) throw const FormatException('主题 schema 必须是 1');
    final id = json['id'];
    final name = json['name'];
    if (id is! String ||
        id.length > 40 ||
        !RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(id)) {
      throw const FormatException('主题 id 必须是 1–40 位小写字母、数字或连字符');
    }
    if (name is! String || name.trim().isEmpty || name.length > 120) {
      throw const FormatException('主题名称必须为 1–120 字');
    }
    final parent = json['extends'];
    if (parent != null &&
        (parent is! String || !builtIns.containsKey(parent))) {
      throw const FormatException('只能继承内置主题');
    }
    final sections = <String, Map<String, Object?>>{};
    for (final key in themeSections) {
      final raw = json[key];
      if (raw != null && raw is! Map<String, Object?>) {
        throw FormatException('$key 必须是对象');
      }
      final base = parent == null
          ? <String, Object?>{}
          : builtIns[parent]!.section(key);
      if (raw is Map<String, Object?>) _validate(raw, _fields[key]!, key);
      final merged = json.containsKey(key) && raw == null
          ? <String, Object?>{}
          : _merge(base, raw as Map<String, Object?>? ?? const {});
      _validate(merged, _fields[key]!, key);
      sections[key] = _freeze(merged);
    }
    final hero = sections['emptyState']!;
    if (hero['heroStyle'] == 'customImage' && hero['heroImage'] == null) {
      throw const FormatException('自定义主视觉缺少 heroImage');
    }
    if ({'glyph', 'seal'}.contains(hero['heroStyle']) &&
        hero['heroGlyph'] == null) {
      throw const FormatException('文字主视觉缺少 heroGlyph');
    }
    return ThemePack._(id, name.trim(), Map.unmodifiable(sections));
  }

  Map<String, Object?> toJson() => {
    'schema': 1,
    'id': id,
    'name': name,
    ...sections,
  };

  Set<String> get imageAssets => {
    for (final (section, field) in [
      ('surfaces', 'backdropImage'),
      ('components', 'userAvatar'),
      ('components', 'assistantAvatar'),
      ('emptyState', 'heroImage'),
    ])
      if (this.section(section)[field] case final String value) value,
  };

  Set<String> get fontAssets => {
    for (final key in ['uiFont', 'readingFont', 'headingFont', 'codeFont'])
      if (section('typography')[key] case final String font)
        if (!_fontRoles.contains(font)) font,
  };
}

Map<String, Object?> _merge(
  Map<String, Object?> base,
  Map<String, Object?> over,
) {
  final result = {...base};
  for (final entry in over.entries) {
    if (entry.value == null) {
      result.remove(entry.key);
    } else if (entry.value is Map<String, Object?> &&
        result[entry.key] is Map<String, Object?>) {
      result[entry.key] = _merge(
        result[entry.key] as Map<String, Object?>,
        entry.value as Map<String, Object?>,
      );
    } else {
      result[entry.key] = entry.value;
    }
  }
  return result;
}

Map<String, Object?> _freeze(Map<String, Object?> map) => Map.unmodifiable({
  for (final e in map.entries)
    e.key: e.value is Map<String, Object?>
        ? _freeze(e.value as Map<String, Object?>)
        : e.value,
});

const _fontRoles = {'system', 'serif', 'mono', 'JetBrainsMono', 'monospace'};
final _assetName = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,79}$');
bool safeAssetName(String name) =>
    _assetName.hasMatch(name) && !name.contains('..');

void _validate(
  Map<String, Object?> values,
  Map<String, Object> schema,
  String path,
) {
  for (final e in values.entries) {
    final rule = schema[e.key];
    final value = e.value;
    final field = '$path.${e.key}';
    if (rule == null) throw FormatException('未知主题字段：$field');
    if (value == null) continue;
    bool valid;
    if (rule == 'color') {
      valid =
          value is String &&
          RegExp(r'^#(?:[a-fA-F0-9]{6}|[a-fA-F0-9]{8})$').hasMatch(value);
    } else if (rule == 'image') {
      valid =
          value is String &&
          safeAssetName(value) &&
          RegExp(r'\.(png|webp|gif)$', caseSensitive: false).hasMatch(value);
    } else if (rule == 'font') {
      valid =
          value is String &&
          (_fontRoles.contains(value) ||
              (safeAssetName(value) &&
                  RegExp(
                    r'\.(ttf|otf)$',
                    caseSensitive: false,
                  ).hasMatch(value)));
    } else if (rule == 'bool') {
      valid = value is bool;
    } else if (rule is (num, num)) {
      valid =
          value is num &&
          value.isFinite &&
          value >= rule.$1 &&
          value <= rule.$2;
    } else if (rule is Set<String>) {
      valid = value is String && rule.contains(value);
    } else if (rule is int) {
      valid =
          value is String && value.trim().isNotEmpty && value.length <= rule;
    } else if (rule is Map<String, Object>) {
      valid = value is Map<String, Object?>;
      if (valid) _validate(value, rule, field);
    } else {
      valid = false;
    }
    if (e.key == 'headingWeight' && value is num) {
      valid = valid && value % 100 == 0;
    }
    if (!valid) throw FormatException('主题字段无效：$field');
  }
}

// light / dark 下可逐项覆盖的颜色令牌。没写的由 seed 与材质预设推导。
const _colorFields = {
  'backdropTop': 'color', // 页面背景渐变的上端
  'backdropBottom': 'color', // 背景渐变的下端
  'glowPrimary': 'color', // 背景主光晕
  'glowSecondary': 'color', // 背景次光晕
  'patternInk': 'color', // 程序化纹理的墨色
  'surface': 'color', // 页面底色
  'onSurface': 'color', // 正文文字
  'onSurfaceVariant': 'color', // 次要文字
  'textTertiary': 'color', // 三级小字：时间、标签
  'outline': 'color', // 描边
  'outlineVariant': 'color', // 分隔线、浅描边
  'primary': 'color', // 主色
  'onPrimary': 'color', // 主色上的文字
  'primaryContainer': 'color', // 主色的浅色容器
  'onPrimaryContainer': 'color', // 浅色容器上的文字
  'cardFill': 'color', // 卡片填充
  'chromeFill': 'color', // 顶栏与输入条这一层
  'sheetFill': 'color', // 底部弹层填充
  'hairline': 'color', // 上述表面的高光描边
  'userBubble': 'color', // 用户气泡底色
  'onUserBubble': 'color', // 用户气泡文字
  'userBubbleBorder': 'color', // 用户气泡描边
  'assistantBubble': 'color', // 助手卡片底色
  'onAssistantBubble': 'color', // 助手卡片文字
  'assistantBorder': 'color', // 助手卡片描边
  'rule': 'color', // 强调引线：竖线、标题小竖条
  'link': 'color', // 回复里的链接
  'heading': 'color', // 回复里的标题
  'inlineCodeBg': 'color', // 行内代码底色
  'inlineCodeFg': 'color', // 行内代码文字
  'codeWellBg': 'color', // 代码块底色
  'codeWellHeader': 'color', // 代码块标题条
  'codeWellFg': 'color', // 代码块文字
  'codeWellBorder': 'color', // 代码块描边
  'syntaxKeyword': 'color', // 高亮：关键字、内置字面量
  'syntaxString': 'color', // 高亮：字符串、正则
  'syntaxNumber': 'color', // 高亮：数字
  'syntaxComment': 'color', // 高亮：注释
  'syntaxFunction': 'color', // 高亮：函数名、方法名
  'syntaxType': 'color', // 高亮：类型名、类名
  'composerFill': 'color', // 输入框底色
  'composerBorder': 'color', // 输入框描边
  'sendButton': 'color', // 发送键底色
  'onSendButton': 'color', // 发送键图标色
  'success': 'color', // 状态色：成功
  'warning': 'color', // 状态色：警告
  'danger': 'color', // 状态色：危险
  'info': 'color', // 状态色：信息
};
const _localized = {'zh': 120, 'en': 120};
// 字段表：键 → 校验规则。规则取值：'color' / 'image' / 'font' / 'bool' /
// (最小, 最大) 数值区间 / 枚举集合 / 字符串长度上限 / 嵌套 Map。
const _fields = <String, Map<String, Object>>{
  'palette': {
    'seed': 'color', // 主色种子，浅色各级强调色由它推导
    'seedDark': 'color', // 深色模式主色，缺省时由 seed 推导
    'tintHue': (0, 360), // 中性色（背景、文字、分隔线）偏向的色相
    'tintChroma': (0, 2), // 中性色彩度倍率，0 为纯灰
    'glowOpacity': (0, 1), // 背景光晕强度，0 为无光晕
    'light': _colorFields, // 浅色模式逐项覆盖
    'dark': _colorFields, // 深色模式逐项覆盖
  },
  'surfaces': {
    'preset': {'glass', 'paper', 'flat', 'outlined'}, // 材质：毛玻璃 / 纸面 / 平面 / 线框
    'chromeBlur': (0, 40), // 顶栏与输入条这一层的模糊强度
    'sheetBlur': (0, 40), // 底部弹层的模糊强度
    'cardOpacity': (0, 1), // 卡片填充的不透明度
    'pillOpacity': (0, 1), // 小胶囊填充的不透明度
    'hairlineWidth': (0, 3), // 各层描边粗细
    'rimOpacity': (0, 1), // 玻璃高光边的强度
    'shadowOpacity': (0, 1), // 阴影强度，0 为无阴影
    'backdropImage': 'image', // 背景图片文件名
    'backdropOpacity': (0, 1), // 背景图不透明度
    'backdropRepeat': 'bool', // true 为平铺，false 为铺满
    'backdropAlign': {'center', 'top', 'bottom'}, // 铺满时裁掉哪一端
    'backdropBlur': (0, 40), // 背景图模糊强度
    'backdropAnimate': 'bool', // false 时动图只显示第一帧
    'pattern': {'none', 'dots', 'grid', 'lines', 'diagonal', 'grain'}, // 程序化纹理
    'patternOpacity': (0, 1), // 纹理不透明度
    'patternScale': (0.5, 3), // 纹理间距倍率
    'glowLayout': {'corners', 'top', 'bottom', 'center'}, // 两团光晕的位置
  },
  'typography': {
    'uiFont': 'font', // 界面字体角色
    'readingFont': 'font', // 阅读字体角色
    'headingFont': 'font', // 标题字体角色
    'codeFont': 'font', // 代码字体角色
    'readingScale': (0.85, 1.25), // 阅读字号倍率
    'readingLineHeight': (1.2, 2), // 阅读行高
    'readingLetterSpacing': (-0.5, 2), // 阅读字距
    'headingScale': (0.85, 1.35), // 标题字号倍率
    'headingLetterSpacing': (-1, 4), // 标题字距
    'headingWeight': (300, 900), // 标题字重
    'codeScale': (0.85, 1.2), // 代码字号倍率
  },
  'shapes': {
    'cornerScale': (0, 1.6), // 全局圆角倍率，0 为直角
    'cornerStyle': {'squircle', 'round', 'bevel'}, // 角型：超椭圆 / 圆角 / 切角
    'bubbleCorners': {'uniform', 'tail', 'leaf'}, // 气泡四角：等大 / 右下收角 / 对角收角
    'bubbleRadius': (0, 36), // 用户气泡圆角
    'cardRadius': (0, 36), // 卡片、建议卡圆角
    'codeRadius': (0, 36), // 代码块圆角
    'composerRadius': (0, 36), // 输入框圆角
    'bubblePadH': (10, 24), // 气泡左右内边距
    'bubblePadV': (6, 16), // 气泡上下内边距
    'borderWidth': (0, 2.5), // 气泡与卡片的描边粗细
    'turnGap': (12, 40), // 两轮对话之间的间距
    'inTurnGap': (4, 20), // 同一轮内各块之间的间距
    'gutter': (10, 28), // 页面左右留白
  },
  'components': {
    'headerStyle': {
      'glass',
      'ghost',
      'outlined',
      'minimal',
    }, // 顶栏：玻璃 / 无底 / 线框 / 极简
    'headerTitleFont': {'ui', 'heading', 'code'}, // 顶栏标题用哪个字体角色
    'composerStyle': {
      'floatingGlass',
      'solidPaper',
      'outlined',
    }, // 输入条：悬浮玻璃 / 实心 / 线框
    'composerHint': _localized, // 输入框占位提示
    'sendButtonStyle': {
      'primary',
      'ink',
      'tonal',
      'outlined',
    }, // 发送键：主色 / 深墨 / 柔和 / 描边
    'sendButtonShape': {'circle', 'squircle', 'square'}, // 发送键形状
    'userBubbleStyle': {'soft', 'outlined', 'accent', 'minimal'}, // 用户气泡样式
    'userLabel': _localized, // 用户气泡上方的小标签
    'userAvatar': 'image', // 用户头像图片文件名
    'assistantStyle': {
      'plain',
      'card',
      'leftRule',
      'quote',
    }, // 助手回复：无框 / 卡片 / 左引线 / 引线加底
    'assistantLabel': _localized, // 助手回复上方的小标签
    'assistantAvatar': 'image', // 助手头像图片文件名
    'useReadingFontForReply': 'bool', // 回复正文是否用阅读字体
    'headingStyle': {
      'plain',
      'accent',
      'underline',
      'marker',
    }, // 回复标题：原样 / 主色 / 下划线 / 左竖条
    'bulletStyle': {'dot', 'dash', 'diamond', 'arrow', 'square'}, // 无序列表的项目符号
    'turnDivider': {'none', 'hairline', 'dashed', 'dots'}, // 轮次之间的分隔线
    'suggestionCardStyle': {'glass', 'paper', 'outlined', 'minimal'}, // 建议卡样式
    'codeBlockStyle': {'well', 'outlined', 'card'}, // 代码块：凹槽 / 线框 / 卡片
    'codeHeaderStyle': {'bar', 'plain'}, // 代码块标题条：填色 / 只留语言名
  },
  'emptyState': {
    'layout': {'centered', 'editorial', 'compact'}, // 版式：居中 / 杂志式 / 紧凑
    'heroStyle': {
      'badge',
      'customImage',
      'hidden',
      'glyph',
      'seal',
    }, // 主视觉：徽章 / 图片 / 不显示 / 文字 / 印章
    'heroImage': 'image', // 自定义主视觉图片文件名
    'heroGlyph': 4, // 文字或印章的内容，1–4 字
    'heroScale': (0.6, 2), // 主视觉大小倍率
    'greeting': _localized, // 替换按时间变化的问候语
    'subtitle': _localized, // 已连接时替换副标题
    'useReadingFontForGreeting': 'bool', // 问候语是否用阅读字体
    'showConnectedSubtitle': 'bool', // 已连接时是否显示副标题
    'suggestionsDisplay': {'expanded', 'collapsible', 'grid'}, // 建议卡的展示方式
  },
};

String encodeTheme(ThemePack pack) => jsonEncode(pack.toJson());
