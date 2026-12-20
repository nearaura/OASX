# Proposal

## Why

OASX 的 `app/lib` 重建后，主题层已随 `theme` 变更落地（`app/lib/themes/` 与 `app/lib/ui/themes/`，含色板、材质、动效、图标与背景渲染），但通用组件层仍只有弹层入口、轻提示、外壳与导航等少量文件。各业务域若各自重写弹层骨架、列表行、空态、状态胶囊和动效包装，既会重复 dsh-Go 已解决的问题，也会绕开主题令牌与动画档位。

dsh-Go 把通用组件集中在 `app/lib/ui/common/`：46 个文件、约 60 个公开组件类及配套入口函数/枚举/mixin，覆盖弹层与提示、行与列表、状态与反馈、布局与动效、图形与系统注册；业务组件按域分布在 `app/lib/ui/<域>/`（41 个业务域，另加 `common` 通用目录）。本变更先把 OASX 的组件系统定下来：明确分层、组件形态与依赖边界，并把 dsh-Go 的通用组件目录和业务组件清单整理进我们的文档，作为后续迁入与各域实现的依据。

## What Changes

- 建立组件系统分层：`ui/themes/`（已完成的主题与令牌）→ `ui/common/`（通用组件）→ `ui/<域>/`（业务组件）；不新增组件基类、注册表或框架。
- 通用组件集中放在 `ui/common/component/` 子目录：`ui/common/` 根下现有的 `app_overlay.dart`、`feedback.dart`、`layout/`、`navigator/`、`surfaces/`、`style/` 保持原位，迁入的 31 个组件文件全部进 `component/`，不与其混合。31 个组件全部迁入，不以业务域是否使用为前提；展示页即其验收面。
- 盘点口径固定为 46 个源文件：**并入现有入口 2**（`app_dialog`、`brief_notice`）、**迁入 `component/` 31**、**复用现有实现 2**（`pressable`、`ui_trace` 已在 `ui/themes/interaction/`，不复制）、**不迁、沿用 OASX 2**（`app_sheet`、`sheet_dismissal`：弹层机制用现有 `showAppSheet`）、**延后 9**（依赖未落地的业务域）。
- 新增 component-gallery capability：在 home 下建六个分类展示页，按 `design.md` §11.1 的覆盖表**全量陈列**全部迁入组件、2 个复用组件（`Pressable`、`UiTrace`）与 `ui/common/` 现有唯一入口（`showFeedback`、`showAppDialog`/`showAppSheet`/`showAppMenu`、`LiquidSurface`/`ThemeSurface`），逐组件列出可用状态，并提供外观模式与配色的切换入口；切换主题后展示页与组件一起重绘。任何组件若没有归属分类页，视为未完成。
- 约定组件形态：一切能显示的界面单元都算组件（页面、弹层、卡片、行、图标、动效绘制）；普通组件以不可变 Widget 类或顶层构建函数提供，弹层/提示/确认只有 `show*`/`confirm*` 函数入口。
- 把 dsh-Go `ui/common/` 的 46 个文件逐项登记到 `catalog/common-components.md`：组件、含义、OASX 落点与处置（并入现有入口 / 迁入 / 复用现有实现 / 不迁沿用现有 / 延后）。
- 把 dsh-Go `ui/` 的 41 个业务域（`ui/` 共 42 个子目录，含 `common`）及其公开组件登记到 `catalog/business-components.md`：每域职责、组件清单与含义，作为各业务域实现时的参照。
- 已有 OASX 入口不重复造：`ui/common/app_overlay.dart` 的 `showAppDialog` / `showAppSheet` / `showAppMenu` 与 `feedback.dart` 的 `showFeedback` 保持唯一入口；dsh-Go 的对应实现并入这些入口，弹层机制（`app_sheet` 的 route/拖拽持有、`sheet_dismissal`）不采用。
- 明确不做声明式组件：不迁 `chat/dsh_ui/`（dsh-ui 围栏、genui 方言、节点模型）、`plugins/view/` 插件视图 JSON 组件树，也不做 `ui_config` 声明式界面覆盖。
- 通用组件（以及各业务域组件）的样式写法遵循已合入的 `style-system`：以本地 `packages/exui`（exui 1.0.11 + 定点修正，经 `package:exui/exui.dart` 导入）为链式扩展基础，覆盖面见 `docs/openspec/changes/style-system/styled-widget-mapping.md`；exui 缺口由 `ui/common/style/` 的 `style_gap.dart`、`style_animation.dart` 做薄适配。`prefer_exui_chain` lint、`app/test/arch/style_boundary_test.dart`、`app/test/ui/common/style/` 等价测试是既定约束；支持范围内的原生构造用链式写法，范围外可保留原生。

## Capabilities

### New Capabilities

- `common-components`：通用组件的形态、分层与依赖方向、目录与迁移处置、主题/动效接入及业务组件边界。
- `component-gallery`：home 下的分类组件展示页、逐组件状态陈列、主题切换联动与展示页的依赖边界。

### Modified Capabilities

无。

## Impact

文档落在 `docs/openspec/changes/component-system/`。代码落点是 `app/lib/ui/common/component/`（迁入的通用组件）与各 `app/lib/ui/<域>/`（业务组件）；展示页落在 `app/lib/ui/home/`（新增分类页，挂现有路由与侧边菜单）。依赖 `app/lib/ui/themes/` 的主题令牌，并按已合入的 `style-system` 用 `package:exui/exui.dart` 的链式写法表达界面样式（缺口用 `ui/common/style/` 薄适配；约束来自 `packages/style_lints` 的 `prefer_exui_chain`、`app/test/arch/style_boundary_test.dart` 与 `app/test/ui/common/style/` 等价测试）。现有 `ui/common/` 根下的 `app_overlay.dart`、`feedback.dart`、`layout/`、`navigator/`、`surfaces/`、`style/` 保持原位，在需要时扩展，不另起第二套；其中 `app_overlay.dart`、`feedback.dart`、`surfaces/` 等已迁成 exui 链式写法，组件迁入时沿用。主题层（`theme` 变更）不重做；业务页面与状态层（除展示页为陈列而读取的 `settingsProvider` / `appearanceProvider` 外）不在本变更内。展示页切换主题须走现有设置入口，不在展示页内自建主题状态。复制 dsh-Go 源码时逐文件保留 SPDX 与版权声明，并在 `THIRD_PARTY_NOTICES.md` 登记（dsh-Go 仓库为 AGPL-3.0，部分文件带 MIT 头）。
