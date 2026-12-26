# 子菜单图标要求

## 范围

本文件定义设置 → 外观中的“子菜单图标样式”，包括设置命名、图标类型、任务图标映射和样式展示要求。此选择器只控制二级菜单树行、任务分组和任务实例的左侧图标。一级菜单图标不受它影响。设备头部图、在线状态点、右侧展开／折叠和进入指示、底部任务配置与占位按钮也不受它影响。

## 设置名称与选项

设置标题使用“子菜单图标样式”。原有 `AppIconStyle` 应改为能表达范围的 `SubmenuIconStyle`，设置状态字段统一使用 `submenuIconStyle`。原有独立 `showSubmenuIcons` 布尔开关并入枚举，不再提供第二个控制入口。

选项顺序固定如下：

1. **无**：不显示树行左侧图标，释放图标槽和图标与标签之间的间距。右侧展开、折叠和进入指示仍显示。
2. **原生**：显示与任务对应、经人工核对的阴阳师客户端原生任务图标。任务分组使用游戏客户端的卷轴图标 `Group.png`。
3. **线框**：显示适合该节点语义的线框图标。
4. **半饱满**：显示适合该节点语义的半饱满图标。
5. **饱满**：显示适合该节点语义的饱满图标。

后三种样式沿用当前样式选择器的预览表达方式。图标绘制必须按任务语义逐项选择；不能只把少数通用图标按字重或填充规则机械变体后套到所有任务上。一个任务在原生、线框、半饱满和饱满四种有图标模式下都需要有明确映射。

旧偏好迁移规则为：`showSubmenuIcons == false` 映射到“无”；开启时按旧 `iconStyle` 将 `regular`、`semiBold`、`fill` 分别映射到“线框”、“半饱满”、“饱满”。新设置保存后只写新的 `submenuIconStyle` 字段。

## 图标语义

- 子菜单中的一级分组节点在线框、半饱满和饱满三种样式中使用文件夹类图标，保持文件夹语义，不再使用类似日志或笔记的图标；“原生”样式改用游戏客户端的卷轴资源 `assets/icons/submenu/native/Group.png`。
- 任务实例节点根据实际任务语义分别选择图标。所有任务的线框、半饱满和饱满版本都需要逐项审查，避免多个不相关任务因缺少设计而落到同一个通用“任务”图标。
- “原生”使用任务专属客户端图标。缺少已确认的原生图时，映射表要明确记录待确认或经用户确认的上级系统替代项，不得把未经核验的候选图当作已批准素材。
- 对新任务或尚无专属设计的图标，统一使用 `AppIcons.jobs`（清单图标）作为唯一通用兜底。兜底只用于缺少明确语义匹配的条目，不得因此跳过专属图标评估；不同节点当前都用兜底时，映射表仍分别列出并标明原因。分组节点在线框、半饱满和饱满样式下使用文件夹类图标，原生样式使用 `Group.png`，所有样式都不使用任务图标兜底。
- 设备图、设置按钮和一级菜单沿用各自现有资源和语义，不参与任务图标映射。

## 图标确定与变更流程

每次新增任务或变更图标都按以下步骤完成，避免数据、样式和展示页只更新其中一处：

1. **确认任务语义**：查看任务模块名、用途和所属分组，先找可表达该玩法的专属图标。原生素材从候选中逐张核对图像内容和来源路径；未核对素材不标为已批准。
2. **选择映射**：选用专属语义图标。没有合适图形时指定统一 `AppIcons.jobs` 兜底，并记录兜底原因。选中映射前依次核对原生、线框、半饱满、饱满呈现。
3. **登记资产**：将通过核对的原生图放入 `app/assets/icons/submenu/native/`，维护资源声明和本表的仓库路径。按稳定任务 ID 登记四种有图标模式，未确认的项目标成待审。
4. **更新展示页**：「主页 → 组件 → 子菜单」必须展示全部任务图标，不只展示精选样例。页面按“无、原生、线框、半饱满、饱满”分区，每个图标有任务名和稳定 ID；“无”展示无图标效果，其他四档展示全部 56 项。展示页同时列出分组文件夹图标、原生分组卷轴图和统一兜底图标。条目多时使用可滚动的分组或网格，不删减图标项目。设置页的五档卡片使用可换行布局，卡片宽度保持 104 dp，窄屏自动换行。每张卡片单独拥有 hover 和 pressed 蒙版，不能由父级或整组共享一个蒙版。原生卡片至少展示三张不同语义的本地 PNG，不能只用一张样例图。
5. **添加守卫并验证**：测试核对 56 个任务都有映射、每种适用样式能解析、原生资源路径存在、展示页条目数等于任务清单数，且任务 ID 唯一。新任务加入任务数据后，若没有这些映射和展示条目，守卫应失败。运行 `flutter test test/ui/submenu test/state/tasks_state_test.dart` 与 `flutter analyze`。
6. **用户审图反馈**：先让用户从完整展示页审查。用户反馈某项不合适后，只修正该任务映射及其预览，保留反馈结论作为后续同类图标的选择依据。

## 原生素材和仓库资源

批准素材会统一复制到 `app/assets/icons/submenu/native/`，运行时只从仓库资源目录加载图片。当前目录共 56 张 PNG，包含当前生效的任务图、已备妥待切换的专属图和分组卷轴图 `Group.png`；全部按最大边 80×80 保存，保留 RGBA 透明底。新增批准素材时只需把文件放入该目录、登记到本表并补资源守卫。

任务图片和替代关系由本文件表格维护。原生模式的图片必须解析到 `assets/icons/submenu/native/` 下的仓库文件。分组节点另用 `Group.png`，来自客户端 `icon/currency/icon_huaniaojuanjuanzhou.png`（源图 164×160 RGBA，等比缩至 80×78），按 18×18 等比显示。

已替换内容的生效文件：
- `Restart.png`：来自客户端 `ui_new/new_yaoguaitan_sjssmj/icon/btn_sjmj_shuaxinqiehuan.png`（52×52 RGBA，蓝色圆形双向箭头），替换原先误用的设置齿轮。
- `AutoCheckinBigGod.png`：来自客户端 `ui_new/activity_h5_common/bg/btn_dashen.png`（66×66 RGBA，「大神」签到按钮），与 `WeeklyTrifles.png` 不再重复。
- `Tako.png`：由 580×580 等比缩至 80×80。

## 全量任务映射清单

清单依据当前 56 个 OAS 任务模块。已列出仓库内原生图片或替代文件，并为线框、半饱满和饱满样式提出语义初选，供你逐项查看和反馈。

| 任务模块 | assets/icons/submenu/native 文件 | 线框图标概念 | 半饱满图标概念 | 饱满图标概念 | 状态 |
| --- | --- | --- | --- | --- | --- |
| Orochi | `AreaBoss.png` | 灵魂／珠串 | 灵魂／珠串 | 灵魂／珠串 | 初选，替代图 |
| SoulsTidy | `SixRealms.png` | 筛选／整理 | 筛选／整理 | 筛选／整理 | 初选，替代图 |
| Sougenbi | `GlobalGame.png` | 鬼火／火焰 | 鬼火／火焰 | 鬼火／火焰 | 初选，替代图 |
| FallenSun | `EvoZone.png` | 日落／太阳 | 日落／太阳 | 日落／太阳 | 初选，替代图 |
| EternitySea | `Tako.png` | 海浪／水滴 | 海浪／水滴 | 海浪／水滴 | 初选，替代图 |
| TrueOrochi | `AreaBoss.png` | 大蛇 | 大蛇 | 大蛇 | 初选，替代图 |
| OrochiMoans | `GlobalGame.png` | 蛇／回环 | 蛇／回环 | 蛇／回环 | 初选，替代图 |
| SixRealms | `SixRealms.png` | 六角／轮回 | 六角／轮回 | 六角／轮回 | 初选，原生图 |
| OtherWorldTwilight | `GlobalGame.png` | 黄昏／日月 | 黄昏／日月 | 黄昏／日月 | 初选，替代图 |
| DemonEncounter | `AreaBoss.png` | 妖怪／面具 | 妖怪／面具 | 妖怪／面具 | 初选，替代图 |
| MetaDemon | `GlobalGame.png` | 妖怪／变化 | 妖怪／变化 | 妖怪／变化 | 初选，替代图 |
| EvoZone | `EvoZone.png` | 觉醒／绽放 | 觉醒／绽放 | 觉醒／绽放 | 初选，原生图 |
| GoryouRealm | `SixRealms.png` | 御灵／灵兽 | 御灵／灵兽 | 御灵／灵兽 | 初选，替代图 |
| AreaBoss | `AreaBoss.png` | 鬼王／头目 | 鬼王／头目 | 鬼王／头目 | 初选，原生图 |
| GoldYoukai | `FindJade.png` | 金币 | 金币 | 金币 | 初选，替代图 |
| ExperienceYoukai | `FindJade.png` | 经验／勾玉 | 经验／勾玉 | 经验／勾玉 | 初选，替代图 |
| Nian | `FrogBoss.png` | 年兽 | 年兽 | 年兽 | 初选，替代图 |
| Tako | `Tako.png` | 章鱼 | 章鱼 | 章鱼 | 初选，原生图 |
| FrogBoss | `FrogBoss.png` | 青蛙瓷器 | 青蛙瓷器 | 青蛙瓷器 | 初选，原生图 |
| TalismanPass | `AutoCheckinBigGod.png` | 花合战／通行证 | 花合战／通行证 | 花合战／通行证 | 初选，替代图 |
| Pets | `FloatParade.png` | 宠物／爪印 | 宠物／爪印 | 宠物／爪印 | 初选，替代图 |
| Delegation | `Delegation.png` | 式神／委派 | 式神／委派 | 式神／委派 | 初选，原生图 |
| WantedQuests | `HeroTest.png` | 悬赏／卷轴 | 悬赏／卷轴 | 悬赏／卷轴 | 初选，替代图 |
| AutoCheckinBigGod | `AutoCheckinBigGod.png` | 日历／签到 | 日历／签到 | 日历／签到 | 初选，原生图 |
| DailyTrifles | `DailyTrifles.png` | 每日／礼物 | 每日／礼物 | 每日／礼物 | 初选，原生图 |
| WeeklyTrifles | `AutoCheckinBigGod.png` | 周历／循环 | 周历／循环 | 周历／循环 | 初选，替代图 |
| BondlingFairyland | `Delegation.png` | 羁绊／连接 | 羁绊／连接 | 羁绊／连接 | 初选，替代图 |
| Exploration | `Exploration.png` | 指南针／地图 | 指南针／地图 | 指南针／地图 | 初选，原生图 |
| Hyakkiyakou | `GlobalGame.png` | 百鬼／面具 | 百鬼／面具 | 百鬼／面具 | 初选，替代图 |
| HeroTest | `HeroTest.png` | 英雄／试炼靶标 | 英雄／试炼靶标 | 英雄／试炼靶标 | 初选，原生图 |
| FindJade | `FindJade.png` | 勾玉／宝石 | 勾玉／宝石 | 勾玉／宝石 | 初选，原生图 |
| MemoryScrolls | `HeroTest.png` | 卷轴／记忆 | 卷轴／记忆 | 卷轴／记忆 | 初选，替代图 |
| Secret | `MysteryShop.png` | 秘闻／卷轴 | 秘闻／卷轴 | 秘闻／卷轴 | 初选，替代图 |
| KekkaiUtilize | `AreaBoss.png` | 结界／方格 | 结界／方格 | 结界／方格 | 初选，替代图 |
| RealmRaid | `AreaBoss.png` | 结界／突破 | 结界／突破 | 结界／突破 | 初选，替代图 |
| KekkaiActivation | `SixRealms.png` | 结界／卡片 | 结界／卡片 | 结界／卡片 | 初选，替代图 |
| RyouToppa | `AreaBoss.png` | 结界／攻击 | 结界／攻击 | 结界／攻击 | 初选，替代图 |
| Dokan | `Delegation.png` | 阴阳寮／道馆 | 阴阳寮／道馆 | 阴阳寮／道馆 | 初选，替代图 |
| CollectiveMissions | `Delegation.png` | 阴阳寮／协作 | 阴阳寮／协作 | 阴阳寮／协作 | 初选，替代图 |
| AbyssShadows | `GlobalGame.png` | 深渊／暗影 | 深渊／暗影 | 深渊／暗影 | 初选，替代图 |
| GuildBanquet | `Delegation.png` | 阴阳寮／宴会 | 阴阳寮／宴会 | 阴阳寮／宴会 | 初选，替代图 |
| DemonRetreat | `AreaBoss.png` | 退治／妖怪 | 退治／妖怪 | 退治／妖怪 | 初选，替代图 |
| GuildActivityMonitor | `Delegation.png` | 阴阳寮／活动 | 阴阳寮／活动 | 阴阳寮／活动 | 初选，替代图 |
| Hunt | `AreaBoss.png` | 狩猎／爪痕 | 狩猎／爪痕 | 狩猎／爪痕 | 初选，替代图 |
| RichMan | `FindJade.png` | 富豪／金币袋 | 富豪／金币袋 | 富豪／金币袋 | 初选，替代图 |
| MysteryShop | `MysteryShop.png` | 商店／货架 | 商店／货架 | 商店／货架 | 初选，原生图 |
| Duel | `Duel.png` | 对决／交叉武器 | 对决／交叉武器 | 对决／交叉武器 | 初选，原生图 |
| Quiz | `BudokaiTournament.png` | 问号／答题 | 问号／答题 | 问号／答题 | 初选，替代图 |
| BudokaiTournament | `BudokaiTournament.png` | 武道／奖杯 | 武道／奖杯 | 武道／奖杯 | 初选，原生图 |
| ActivityShikigami | `Delegation.png` | 式神／卡牌 | 式神／卡牌 | 式神／卡牌 | 初选，替代图 |
| FloatParade | `FloatParade.png` | 花车／游行 | 花车／游行 | 花车／游行 | 初选，原生图 |
| KittyShop | `MysteryShop.png` | 招财猫 | 招财猫 | 招财猫 | 初选，替代图 |
| DyeTrials | `EvoZone.png` | 画笔／调色 | 画笔／调色 | 画笔／调色 | 初选，替代图 |
| Script | `Script.png` | 脚本／代码方块 | 脚本／代码方块 | 脚本／代码方块 | 初选，原生图 |
| Restart | `Restart.png` | 循环／重启 | 循环／重启 | 循环／重启 | 初选，原生图 |
| GlobalGame | `GlobalGame.png` | 游戏手柄 | 游戏手柄 | 游戏手柄 | 初选，原生图 |

表中“初选，待审”表示先按任务语义提出概念供完整展示页审图；它不是已批准的图标结论。上表为 `app/lib/ui/common/task_icons.dart` 当前生效的映射，运行时只读取其中 18 张图。

### 已备妥待接入的专属图

`native/` 中另有以下 37 张任务图已按 ≤80×80 备妥，但尚未切进 `task_icons.dart`，当前仍沿用上表的替代图：`AbyssShadows.png`、`ActivityShikigami.png`、`BondlingFairyland.png`、`CollectiveMissions.png`、`DemonRetreat.png`、`Dokan.png`、`DyeTrials.png`、`EternitySea.png`、`ExperienceYoukai.png`、`FallenSun.png`、`GoldYoukai.png`、`GoryouRealm.png`、`GuildActivityMonitor.png`、`GuildBanquet.png`、`Hunt.png`、`Hyakkiyakou.png`、`KekkaiActivation.png`、`KekkaiUtilize.png`、`KittyShop.png`、`MemoryScrolls.png`、`MetaDemon.png`、`Orochi.png`、`OtherWorldTwilight.png`、`Quiz.png`、`RealmRaid.png`、`RichMan.png`、`Secret.png`、`Sougenbi.png`、`TalismanPass.png`、`TrueOrochi.png`、`WantedQuests.png`、`WeeklyTrifles.png`、`KekkaiZ1_redmat.png`、`KekkaiZ2_swirl.png`、`RealmRaid_RyouToppa.png`、`RyouToppa.png`、`overview.png`（末五张为备用图，未绑定到具体任务）。

其中最近按任务语义选定的四张与一张大蛇徽章来源如下：
- `MetaDemon.png` ← `icon/currency/icon_chaoguiwangrongyu.png`（超鬼王荣誉章）
- `AbyssShadows.png` ← `icon/guildbuff/icon_dgbuff1.png`（道馆突破徽章，沿用近似结论）
- `ActivityShikigami.png` ← `icon/store/icon_spjmm_pata_1.png`（当期爬塔券，150×150 缩至 80×80）
- `DyeTrials.png` ← `icon/icon_ransesx_xzr.png`（「染」字蝶翼徽章，86×86 缩至 80×80）
- `TrueOrochi.png` ← `icon/currency/icon_dashehuizhang4.png`（大蛇头徽章，234×234 缩至 80×80）

待处理项：`Script.png` 目前仍是误用的设置齿轮（`ui_new/skin_shop/icon/btn_shezhi.png`），需另选；`KekkaiActivation.png` 与 `KekkaiZ2_swirl.png`、`KekkaiUtilize.png` 与 `KekkaiZ1_redmat.png`、`RealmRaid.png` 与 `RealmRaid_RyouToppa.png` 与 `RyouToppa.png` 内容重复，是否去重待定。

## 验收

- 外观设置中只显示一个“子菜单图标样式”选择器，五个选项顺序固定为“无、原生、线框、半饱满、饱满”。
- 从旧偏好迁移后保留原线框、半饱满、饱满选择；原关闭状态迁移为“无”。
- 每个任务和分组在四种有图标模式下有唯一且语义合适的明确映射。一级分组图标在“原生”模式下是 `Group.png`，在线框、半饱满、饱满模式下是文件夹类图标。
- 无法给出合理专属图标时统一使用 `AppIcons.jobs`，表中记录兜底原因。
- 原生资产能从应用包内目录加载，未确认映射不能进入已完成状态。
- “无”只隐藏左侧节点图标。所有屏宽的展开、折叠和进入指示仍为 14 dp 并保持可见。
- 主页 → 组件 → 子菜单的展示页完整呈现全部 56 个任务在五种选项下的结果，以及分组和兜底图标。一级菜单样式保持不变。
