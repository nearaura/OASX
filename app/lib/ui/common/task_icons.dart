import 'package:flutter/widgets.dart';
import 'package:oasx/state/tasks/tasks_state.dart';
import 'package:oasx/ui/themes/app_icons.dart';

class SubmenuTaskIconSpec {
  const SubmenuTaskIconSpec({
    required this.id,
    required this.icon,
    required this.nativeAsset,
  });

  final String id;
  final IconData icon;
  final String nativeAsset;
}

const submenuTaskIconSpecs = <SubmenuTaskIconSpec>[
  SubmenuTaskIconSpec(
    id: 'Orochi',
    icon: AppIcons.riskWarning,
    nativeAsset: 'AreaBoss.png',
  ),
  SubmenuTaskIconSpec(
    id: 'SoulsTidy',
    icon: AppIcons.configure,
    nativeAsset: 'SixRealms.png',
  ),
  SubmenuTaskIconSpec(
    id: 'Sougenbi',
    icon: AppIcons.highPower,
    nativeAsset: 'GlobalGame.png',
  ),
  SubmenuTaskIconSpec(
    id: 'FallenSun',
    icon: AppIcons.calendar,
    nativeAsset: 'EvoZone.png',
  ),
  SubmenuTaskIconSpec(
    id: 'EternitySea',
    icon: AppIcons.tavern,
    nativeAsset: 'Tako.png',
  ),
  SubmenuTaskIconSpec(
    id: 'TrueOrochi',
    icon: AppIcons.riskWarning,
    nativeAsset: 'AreaBoss.png',
  ),
  SubmenuTaskIconSpec(
    id: 'OrochiMoans',
    icon: AppIcons.replay,
    nativeAsset: 'GlobalGame.png',
  ),
  SubmenuTaskIconSpec(
    id: 'SixRealms',
    icon: AppIcons.plan,
    nativeAsset: 'SixRealms.png',
  ),
  SubmenuTaskIconSpec(
    id: 'OtherWorldTwilight',
    icon: AppIcons.calendar,
    nativeAsset: 'GlobalGame.png',
  ),
  SubmenuTaskIconSpec(
    id: 'DemonEncounter',
    icon: AppIcons.warning,
    nativeAsset: 'AreaBoss.png',
  ),
  SubmenuTaskIconSpec(
    id: 'MetaDemon',
    icon: AppIcons.highPower,
    nativeAsset: 'GlobalGame.png',
  ),
  SubmenuTaskIconSpec(
    id: 'EvoZone',
    icon: AppIcons.unlocks,
    nativeAsset: 'EvoZone.png',
  ),
  SubmenuTaskIconSpec(
    id: 'GoryouRealm',
    icon: AppIcons.verified,
    nativeAsset: 'SixRealms.png',
  ),
  SubmenuTaskIconSpec(
    id: 'AreaBoss',
    icon: AppIcons.riskWarning,
    nativeAsset: 'AreaBoss.png',
  ),
  SubmenuTaskIconSpec(
    id: 'GoldYoukai',
    icon: AppIcons.balance,
    nativeAsset: 'FindJade.png',
  ),
  SubmenuTaskIconSpec(
    id: 'ExperienceYoukai',
    icon: AppIcons.balance,
    nativeAsset: 'FindJade.png',
  ),
  SubmenuTaskIconSpec(
    id: 'Nian',
    icon: AppIcons.riskWarning,
    nativeAsset: 'FrogBoss.png',
  ),
  SubmenuTaskIconSpec(
    id: 'Tako',
    icon: AppIcons.tavern,
    nativeAsset: 'Tako.png',
  ),
  SubmenuTaskIconSpec(
    id: 'FrogBoss',
    icon: AppIcons.riskWarning,
    nativeAsset: 'FrogBoss.png',
  ),
  SubmenuTaskIconSpec(
    id: 'TalismanPass',
    icon: AppIcons.badgeEarned,
    nativeAsset: 'AutoCheckinBigGod.png',
  ),
  SubmenuTaskIconSpec(
    id: 'Pets',
    icon: AppIcons.pet,
    nativeAsset: 'FloatParade.png',
  ),
  SubmenuTaskIconSpec(
    id: 'Delegation',
    icon: AppIcons.team,
    nativeAsset: 'Delegation.png',
  ),
  SubmenuTaskIconSpec(
    id: 'WantedQuests',
    icon: AppIcons.document,
    nativeAsset: 'HeroTest.png',
  ),
  SubmenuTaskIconSpec(
    id: 'AutoCheckinBigGod',
    icon: AppIcons.today,
    nativeAsset: 'AutoCheckinBigGod.png',
  ),
  SubmenuTaskIconSpec(
    id: 'DailyTrifles',
    icon: AppIcons.today,
    nativeAsset: 'DailyTrifles.png',
  ),
  SubmenuTaskIconSpec(
    id: 'WeeklyTrifles',
    icon: AppIcons.lastWeek,
    nativeAsset: 'AutoCheckinBigGod.png',
  ),
  SubmenuTaskIconSpec(
    id: 'BondlingFairyland',
    icon: AppIcons.team,
    nativeAsset: 'Delegation.png',
  ),
  SubmenuTaskIconSpec(
    id: 'Exploration',
    icon: AppIcons.plan,
    nativeAsset: 'Exploration.png',
  ),
  SubmenuTaskIconSpec(
    id: 'Hyakkiyakou',
    icon: AppIcons.highPower,
    nativeAsset: 'GlobalGame.png',
  ),
  SubmenuTaskIconSpec(
    id: 'HeroTest',
    icon: AppIcons.school,
    nativeAsset: 'HeroTest.png',
  ),
  SubmenuTaskIconSpec(
    id: 'FindJade',
    icon: AppIcons.balance,
    nativeAsset: 'FindJade.png',
  ),
  SubmenuTaskIconSpec(
    id: 'MemoryScrolls',
    icon: AppIcons.article,
    nativeAsset: 'HeroTest.png',
  ),
  SubmenuTaskIconSpec(
    id: 'Secret',
    icon: AppIcons.important,
    nativeAsset: 'MysteryShop.png',
  ),
  SubmenuTaskIconSpec(
    id: 'KekkaiUtilize',
    icon: AppIcons.folder,
    nativeAsset: 'AreaBoss.png',
  ),
  SubmenuTaskIconSpec(
    id: 'RealmRaid',
    icon: AppIcons.highPower,
    nativeAsset: 'AreaBoss.png',
  ),
  SubmenuTaskIconSpec(
    id: 'KekkaiActivation',
    icon: AppIcons.verified,
    nativeAsset: 'SixRealms.png',
  ),
  SubmenuTaskIconSpec(
    id: 'RyouToppa',
    icon: AppIcons.highPower,
    nativeAsset: 'AreaBoss.png',
  ),
  SubmenuTaskIconSpec(
    id: 'Dokan',
    icon: AppIcons.team,
    nativeAsset: 'Delegation.png',
  ),
  SubmenuTaskIconSpec(
    id: 'CollectiveMissions',
    icon: AppIcons.team,
    nativeAsset: 'Delegation.png',
  ),
  SubmenuTaskIconSpec(
    id: 'AbyssShadows',
    icon: AppIcons.highPower,
    nativeAsset: 'GlobalGame.png',
  ),
  SubmenuTaskIconSpec(
    id: 'GuildBanquet',
    icon: AppIcons.team,
    nativeAsset: 'Delegation.png',
  ),
  SubmenuTaskIconSpec(
    id: 'DemonRetreat',
    icon: AppIcons.replay,
    nativeAsset: 'AreaBoss.png',
  ),
  SubmenuTaskIconSpec(
    id: 'GuildActivityMonitor',
    icon: AppIcons.team,
    nativeAsset: 'Delegation.png',
  ),
  SubmenuTaskIconSpec(
    id: 'Hunt',
    icon: AppIcons.riskWarning,
    nativeAsset: 'AreaBoss.png',
  ),
  SubmenuTaskIconSpec(
    id: 'RichMan',
    icon: AppIcons.balance,
    nativeAsset: 'FindJade.png',
  ),
  SubmenuTaskIconSpec(
    id: 'MysteryShop',
    icon: AppIcons.balance,
    nativeAsset: 'MysteryShop.png',
  ),
  SubmenuTaskIconSpec(id: 'Duel', icon: AppIcons.team, nativeAsset: 'Duel.png'),
  SubmenuTaskIconSpec(
    id: 'Quiz',
    icon: AppIcons.question,
    nativeAsset: 'BudokaiTournament.png',
  ),
  SubmenuTaskIconSpec(
    id: 'BudokaiTournament',
    icon: AppIcons.badgeEarned,
    nativeAsset: 'BudokaiTournament.png',
  ),
  SubmenuTaskIconSpec(
    id: 'ActivityShikigami',
    icon: AppIcons.plugin,
    nativeAsset: 'Delegation.png',
  ),
  SubmenuTaskIconSpec(
    id: 'FloatParade',
    icon: AppIcons.pet,
    nativeAsset: 'FloatParade.png',
  ),
  SubmenuTaskIconSpec(
    id: 'KittyShop',
    icon: AppIcons.balance,
    nativeAsset: 'MysteryShop.png',
  ),
  SubmenuTaskIconSpec(
    id: 'DyeTrials',
    icon: AppIcons.color,
    nativeAsset: 'EvoZone.png',
  ),
  SubmenuTaskIconSpec(
    id: 'Script',
    icon: AppIcons.code,
    nativeAsset: 'Script.png',
  ),
  SubmenuTaskIconSpec(
    id: 'Restart',
    icon: AppIcons.replay,
    nativeAsset: 'Restart.png',
  ),
  SubmenuTaskIconSpec(
    id: 'GlobalGame',
    icon: AppIcons.playVideo,
    nativeAsset: 'GlobalGame.png',
  ),
];

const _nativeTemplateAssets = <String, String>{
  'restart': 'Restart.png',
  'patrol': 'AreaBoss.png',
  'bounty': 'HeroTest.png',
  'cat': 'FloatParade.png',
  'daily': 'DailyTrifles.png',
  'realm': 'SixRealms.png',
  'realmGift': 'Delegation.png',
  'encounter': 'AreaBoss.png',
  'hunt': 'AreaBoss.png',
  'breakthrough': 'SixRealms.png',
  'guild': 'Delegation.png',
  'explore': 'Exploration.png',
  'dispatch': 'Delegation.png',
};

String taskGroupNativeAsset() => 'assets/icons/submenu/native/Group.png';

String? taskTemplateNativeAsset(String templateId) {
  final filename = _nativeTemplateAssets[templateId];
  return filename == null ? null : 'assets/icons/submenu/native/$filename';
}

String taskModuleNativeAsset(String moduleId) {
  final spec = submenuTaskIconSpecs.firstWhere((spec) => spec.id == moduleId);
  return 'assets/icons/submenu/native/${spec.nativeAsset}';
}

IconData taskModuleFallbackIcon(String moduleId) {
  for (final spec in submenuTaskIconSpecs) {
    if (spec.id == moduleId) return spec.icon;
  }
  return AppIcons.jobs;
}

IconData taskTemplateIcon(TaskTemplateIcon icon) => switch (icon) {
  TaskTemplateIcon.play => AppIcons.play,
  TaskTemplateIcon.replay => AppIcons.replay,
  TaskTemplateIcon.jobs => AppIcons.jobs,
  TaskTemplateIcon.riskWarning => AppIcons.riskWarning,
  TaskTemplateIcon.configure => AppIcons.configure,
  TaskTemplateIcon.plugin => AppIcons.plugin,
  TaskTemplateIcon.pluginInventory => AppIcons.pluginInventory,
  TaskTemplateIcon.sidebar => AppIcons.sidebar,
  TaskTemplateIcon.menu => AppIcons.menu,
  TaskTemplateIcon.refresh => AppIcons.refresh,
};

IconData taskDeviceIcon(TaskDeviceType type) => switch (type) {
  TaskDeviceType.emulator => AppIcons.computer,
  TaskDeviceType.phone => AppIcons.thisPhone,
};

String? taskDeviceAsset(TaskDeviceBrand brand) => switch (brand) {
  TaskDeviceBrand.mumu => 'assets/icons/mumu-32.png',
  TaskDeviceBrand.onmyoji => 'assets/icons/onmyoji-32.png',
  TaskDeviceBrand.ldplayer => 'assets/icons/ldplayer.png',
  TaskDeviceBrand.unset => null,
};
