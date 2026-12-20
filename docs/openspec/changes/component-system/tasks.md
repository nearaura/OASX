# Tasks

## 1. 文档（本变更）

- [x] 1.1 调研 dsh-Go `app/lib/ui/common/`（46 文件）与 `app/lib/ui/`（41 个业务域 + `common`）的组件与文档注释，产出 `catalog/common-components.md`、`catalog/business-components.md`
- [x] 1.2 核对 OASX 已完成的主题层（`app/lib/themes/`、`app/lib/ui/themes/`、`theme` 变更）与现有 `ui/common/` 入口（`app_overlay.dart`、`feedback.dart`、`surfaces/`、`layout/`、`navigator/`），在 design.md 写明合并规则
- [x] 1.3 写 `proposal.md`、`design.md`、`specs/common-components/spec.md`、本文件；docs 校验以人工对照 OpenSpec 结构为准（环境未安装 `openspec` CLI）
- [x] 1.4 对齐已合入的 `style-system`（PR #14，exui 版）：`app` 以 path 依赖 `packages/exui`（`package:exui/exui.dart`），`ui/common/style/` 只保留 `style_gap.dart`（`WidgetGapStyle` 等）/ `style_animation.dart`（`StyleAnimation` 等）两处缺口适配；`packages/style_lints` 的 `prefer_exui_chain`、`app/test/arch/style_boundary_test.dart`、`app/test/ui/common/style/` 等价测试、映射表 `style-system/styled-widget-mapping.md`；`app_overlay.dart`、`feedback.dart`、`surfaces/`、`navigator/` 已迁为 exui 链式写法。已写入 design.md §6、spec 与 catalog
- [x] 1.5 决定通用组件统放 `ui/common/component/` 子目录（`ui/common/` 根层入口/外壳/导航/写法层保持原位），写入 proposal、design §4/§5、spec 与 catalog；盘点基准（合计 46）：并入现有 2、迁入 31、复用 2（`pressable` / `ui_trace` 用 `ui/themes/interaction/`）、不迁 2（`app_sheet` / `sheet_dismissal`）、延后 9
- [x] 1.6 新增 `component-gallery` capability：home 下六个分类展示页、逐组件状态陈列、全量覆盖表（`design.md` §11.1）、主题切换联动；写入 design.md §11 与 `specs/component-gallery/spec.md`

## 2. 通用组件落地（全部迁入 `ui/common/component/`，不以业务消费为前提；按已合入的 exui 样式系统编写）

- [x] 2.0 迁入 dsh-Go 嵌套样式时按 `style-system/styled-widget-mapping.md` 改成 exui 链式写法；`prefer_exui_chain` 支持范围外的参数组合保留原生并在映射表登记缺口；exui 缺口（`animate` 作用域、手势组合、`TextSpan` 等）用 `ui/common/style/` 的 `StyleAnimation` / `WidgetGapStyle` 薄适配或修 `packages/exui`，先补适配/等价测试（`app/test/ui/common/style/`）/映射表/lint 条件，再在组件中使用
- [x] 2.1 弹层外壳组：`component/sheet_navigator.dart`、`component/sheet_title_bar.dart`；`showAppDialog` 只补 dsh-Go 的弹层语义（barrier、灵动档形态），`showAppSheet` 实现与签名不动；`app_sheet` / `sheet_dismissal` **不迁**
- [x] 2.2 反馈与提示组：`component/undo_notice_window.dart`、`component/discard_guard.dart`（去掉 `SheetDragHolds`）、`component/empty_view.dart`、`component/progress_halo.dart`、`component/read_list_status.dart`（状态枚举由 OASX 定义）、`component/smooth_size.dart`；`brief_notice` 语义并入 `feedback.dart`：加可选 `action` 与 `700ms + 30ms/字`（CJK 按 2 字，钳 1–2s）时长，撤销窗口接 `undo_notice_window`
- [x] 2.3 状态与选择组：`component/status_dot.dart`、`component/status_chip.dart`、`component/capsule_chip.dart`、`component/segmented_pill.dart`（去掉 `fx/gooey`）、`component/search_capsule.dart`、`component/breadcrumb_row.dart`
- [x] 2.4 行与列表组：`component/list_page_row.dart`（去掉 settings 域 `SettingSpot`）、`component/row_marks.dart`、`component/tile_grid.dart`、`component/overview_card.dart`、`component/page_hero.dart`
- [x] 2.5 风险组：`component/risk_notice.dart`
- [x] 2.6 布局与动效组：`component/bleed.dart`、`component/edge_fade.dart`、`component/scroll_edge_fade.dart`、`component/overscroll_forwarder.dart`、`component/side_insets.dart`（删 `import 'dart:io'` 与 `Platform.operatingSystem == 'ohos'` 分支）、`component/expand_reveal.dart`、`component/fade_in.dart`、`component/fluid_bits.dart`、`component/keyboard_motion.dart`
- [x] 2.7 图形与系统组：`component/display_image.dart`；`component/third_party_licenses.dart` 按 OASX 依赖与 `THIRD_PARTY_NOTICES.md` 重写内容（删 HAP / WebRTC / `assets/licenses` 分支与 `import 'dart:io'`，OS 判断用 `defaultTargetPlatform` 或 `os` 入参），在 `main()` 调一次
- [x] 2.8 补 `app/test/ui/common/` 组件测试（样式等价测试在 `app/test/ui/common/style/`）；整体验证 `cd app && dart format --output=none --set-exit-if-changed lib test && flutter test test/arch && flutter test test/ui/common/style && flutter analyze --no-fatal-infos && flutter test`，实际结果写进 PR 正文；若改动 `ui/common/style/`、`packages/exui` 或 `packages/style_lints`，按 `style-system` 验证矩阵补跑对应包检查
- [x] 2.9 复用与延后项：`pressable` / `ui_trace` 直接用 `ui/themes/interaction/` 的现有实现，不新建文件；延后项不建占位：`ask_ai`、`feature_tile`（含 `feature_tile_shapes.g.dart`）、`field_paste`、`streaming_cursor`、`think_glyph`、`typing_indicator`、`tool_glyph`、`usage_privacy_notice`，分别在 ai-chat / ai-assistant / 功能目录 / 剪贴板通道 / 隐私文案落地时迁入并更新目录
- [x] 2.10 每迁完一组同步 `catalog/common-components.md` 的处置与落点列（spec 的「调整组件处置」场景）；迁入文件逐文件保留 SPDX，并在 `THIRD_PARTY_NOTICES.md` 增记本次迁入项与基准提交
- [x] 2.11 更新 `docs/architecture.md` §2.2「界面目录」：`ui/common/component/`（通用组件）、`ui/themes/interaction/`（复用）、`ui/home/component_gallery/`（展示页）三处落点，并在 §9 文档索引补本变更目录

## 3. 业务域（不在本变更实现）

- [ ] 3.1 各业务域实现页面与专用组件时对照 `catalog/business-components.md`；按 `style-system` 的 exui 链式写法写界面代码（范围外保留原生并在映射表登记）；跨域共用组件按 design.md §3 上提到 `ui/common/component/`，不跨域 import

## 4. 组件展示页（component-gallery，design.md §11）

- [x] 4.1 在 `app/lib/ui/home/component_gallery/` 建分组容器与六个分类页的菜单入口：六个分类页各自 `@RoutePage(meta: {...MainDestination})` 注册，在 `menu_data.dart` 的 home 二级菜单加「组件」分组、六项直接指向各分类页（不设单页入口），跑 build_runner 重新生成 `app_router.gr.dart`；建 `component_showcase_section.dart`（`ComponentShowcaseSection` / `ComponentStateRow`）
- [x] 4.2 建 `component_theme_bar.dart`（`ComponentThemeBar`）：外观模式与配色切换走 `settingsProvider.notifier.setThemeMode` / `appearanceProvider.notifier.selectPreset` + `ThemeRevealHost.run`，不自建主题状态
- [x] 4.3 按 `design.md` §11.1 覆盖表建六个分类页并逐项陈列：基础（状态/胶囊/分段/面包屑/搜索）、行与列表（行/卡片/标记/磁贴/概览/页头/列表状态文字）、反馈与提示（空态/进度环/尺寸过渡/轻提示与撤销/弹层入口与标题栏/弹层内页栈/放弃修改）、布局（折叠/淡入/高亮溢出/边缘淡出/嵌套滚动/安全区/键盘内边距）、动效与图形（按压/六件灵动动效/图片显示）、风险与系统（风险确认/静默开关/许可页入口/UI 追踪）；状态用组件自身入参表达，受控组件由页面本地 `setState` 持有
- [x] 4.4 验证：§11.1 覆盖表逐项对账（31 个迁入组件 + 2 个复用组件 + 3 类现有入口都有归属页）；切到深色与换配色后各页组件随主题重绘、无残留旧色；展示页不被 `ui/common/` 反向 import、不进组件目录；Widget 测试放 `app/test/ui/home/component_gallery/`，验证分类展示、覆盖表与主题切换联动，实际结果写进 PR 正文
