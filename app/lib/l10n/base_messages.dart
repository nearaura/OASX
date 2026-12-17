import 'dart:ui';

/// 随应用发布的基础翻译表。
///
/// 所有语言的 key 集合必须完全一致，由 `test/l10n/base_key_parity_test.dart`
/// 守卫；新增内置词条时不允许只写一种语言。见
/// `docs/openspec/changes/dynamic-l10n/specs/dynamic-l10n/spec.md`
/// 「内置基础翻译表必须所有语言 key 对齐」。
final baseMessages = <Locale, Map<String, String>>{
  const Locale('zh', 'CN'): {
    'phoneAccentMist': '雾蓝',
    'phoneAccentDaiqing': '黛青',
    'phoneAccentDusk': '暮紫',
    'phoneAccentTurquoise': '松石',
    'phoneAccentAmber': '琥珀',
    'phoneAccentGraphite': '石墨',
    'phoneAccentCustom': '自定义',
    'stateWallpaper': '壁纸取色',
    'starPromptTitleHalf': '不知火已经在 OASX 里陪你半个小时啦~',
    'starPromptTitleOne': '不知火已经在 OASX 里陪你一个小时啦~',
    'starPromptTitleHours': '不知火已经在 OASX 里陪你 {hours} 个小时啦~',
    'starPromptBody':
        'OAS 是 OASX 连接的免费开源脚本项目。如果它让你的体验更好了一点，'
        '拜托去 GitHub 给 OAS 点个 Star 支持一下，这对不知火是很大的鼓励！',
    'starPromptPlea': '拜托你啦~ 这真的很重要！！',
    'starPromptBody2':
        '看来你挺喜欢这里嘛！去 GitHub 给 OAS 点个 Star 只要几秒钟，'
        '却能让更多人发现 OAS，不知火也会更有干劲！',
    'starPromptPlea2': '就差你这一颗星星啦~',
    'starPromptBody3':
        'OAS 是免费开源的，大家的 Star 能让更多人看到它。如果它帮到了你，'
        '就去 GitHub 给 OAS 点颗星星吧，不知火会很开心！',
    'starPromptPlea3': '不知火眼巴巴地等着呢~',
    'starPromptBody4':
        '这么久了，不知火一直都在。如果通过 OASX 使用 OAS 已经成了你的日常，'
        '去 GitHub 给 OAS 点个 Star，就是对 OAS 作者的一份支持。',
    'starPromptPlea4': '求求你啦，就点一下下~',
    'starPromptBody5':
        '这是不知火最后一次问你啦。不管点不点，不知火都会一直陪着你。'
        '要是愿意的话，就去 GitHub 给 OAS 点个 Star，让不知火开心一下吧！',
    'starPromptPlea5': '最后一次，拜托啦！',
    'starPromptStar': '去 GitHub 给 OAS 点 Star',
    'starPromptDone': '已经给 OAS 点过啦',
    'starPromptLater': '下次再说',
    'starPromptSettingsRow': '给 OAS 点个 star',
    'starPromptUrlCopied': '没打开浏览器，仓库地址已复制到剪贴板',
  },
  const Locale('en', 'US'): {
    'phoneAccentMist': 'Mist',
    'phoneAccentDaiqing': 'Teal',
    'phoneAccentDusk': 'Dusk',
    'phoneAccentTurquoise': 'Aqua',
    'phoneAccentAmber': 'Amber',
    'phoneAccentGraphite': 'Slate',
    'phoneAccentCustom': 'Custom',
    'stateWallpaper': 'Wallpaper',
    'starPromptTitleHalf':
        'Shiranui has kept you company in OASX for half an hour now~',
    'starPromptTitleOne':
        'Shiranui has kept you company in OASX for an hour now~',
    'starPromptTitleHours':
        'Shiranui has kept you company in OASX for {hours} hours now~',
    'starPromptBody':
        'OAS is the free and open-source automation project that OASX '
        'connects to. If it’s made your experience a little better, please '
        'give OAS a Star on GitHub — it means so much to Shiranui!',
    'starPromptPlea': 'Pretty please~ It really matters!!',
    'starPromptBody2':
        'Looks like you like it here! Giving OAS a Star on GitHub takes a few '
        'seconds, helps more people find OAS, and keeps Shiranui going!',
    'starPromptPlea2': 'Just one star from you~',
    'starPromptBody3':
        'OAS is free and open source, and your Stars help more people discover '
        'it. If it’s helped you, would you give OAS a Star on GitHub? It would '
        'make Shiranui happy!',
    'starPromptPlea3': 'Shiranui is waiting here with hopeful eyes~',
    'starPromptBody4':
        'Shiranui has been here all along. If using OAS through OASX has '
        'become part of your day, giving OAS a Star on GitHub is a lovely way '
        'to support its author.',
    'starPromptPlea4': 'Pretty please, just one tap~',
    'starPromptBody5':
        'This is the last time Shiranui will ask. Star or not, Shiranui will '
        'stay with you all the same. If you’d like, giving OAS a Star on '
        'GitHub would make Shiranui very happy!',
    'starPromptPlea5': 'Last time, pretty please!',
    'starPromptStar': 'Star OAS on GitHub',
    'starPromptDone': 'Already starred OAS',
    'starPromptLater': 'Maybe later',
    'starPromptSettingsRow': 'Star OAS on GitHub',
    'starPromptUrlCopied': 'Couldn’t open the browser — repository link copied',
  },
};

/// 语言表回退终点。中文优先，和老实现的 `fallbackLocale = zh_CN` 一致。
const fallbackLocale = Locale('zh', 'CN');
