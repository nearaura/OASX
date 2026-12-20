# 任务：品牌标志

> 勾选规则：任务完成即打勾。平台验证没跑的写「未运行」并附当轮命令输出，不写「无环境」。造型与生成链是前置决策，未定前不要动组件代码。

## 1. 前置决策

- [ ] 1.1 定造型来源：沿用现有 `app/assets/images/Icon-app.png` 的图形（需补矢量母版），或按 `docs/research/logo-analysis-dsh-go.md` 重画。产出 `assets/brand/` 母版文件。
- [ ] 1.2 选生成链：A（母版 → 生成 Dart 常量 + `--check`）或 B（手写常量 + 图标比对脚本）。结论写进 design.md §4。
- [ ] 1.3 若选 A：实现 `app/tool/make_brand_mark.dart`，输出 `brand_glyph.g.dart`（路径、包围盒、`aspect`、`visualCentre`）；`--check` 模式不写文件只比对。

## 2. 组件

- [ ] 2.1 `app/lib/ui/brand/brand_glyph.dart`：几何常量与 `aspect` / `visualCentre` / `opticalShift(size)`；不得手写与生成物重复的数字。
- [ ] 2.2 `app/lib/ui/brand/brand_mark.dart`：`BrandMark(size, variant, color)`，`variant` 未指定时才读 `Theme.brightness`。
- [ ] 2.3 四个变体的 paint：浅色底彩色、深色底彩色、单色、`tile`；变体之间只改 paint，不改路径。
- [ ] 2.4 `Semantics(image: true, label: 'OASX')`；装饰用法提供关闭语义的开关。
- [ ] 2.5 标志不随文字缩放（`textScaler` 不影响自身尺寸）。

## 3. 与启动器图标一致

- [ ] 3.1 从同一母版导出六端图标（Windows、macOS、Linux、Android、iOS、Web），提交说明列出改动文件。
- [ ] 3.2 图标与母版一致性的检查：方案 A 用 `--check`；方案 B 用 `tool/check_brand_icons.dart` 比对清单。

## 4. 使用位置

- [ ] 4.1 关于/版本信息页接入（标志 + 名称）。
- [ ] 4.2 空态如需使用，先更新 proposal.md 的登记表再接入。
- [ ] 4.3 启动等待屏接入记在 `root-gate` 变更里，本变更只登记接口约束（显式变体、无异步）。`docs/research/root-gate-analysis.md` §5.1 是背景。

## 5. 守卫与验证

- [ ] 5.1 `app/test/ui/brand/`：`aspect`/`visualCentre` 与生成物一致；四变体可构造可绘制；`opticalShift` 方向正确。
- [ ] 5.2 `app/test/arch/`：`ui/brand/**` 不得 import `store/`、`state/`、`ui/settings`、`ui/home`。
- [ ] 5.3 CI 汇总门加：`dart run tool/make_brand_mark.dart --check`（或方案 B 的比对）与 `flutter test test/ui/brand test/arch`。
- [ ] 5.4 六端目视：清晰度、光学居中、深色底表现。每端记录结果；拿不到设备的写「未运行」并附 `flutter devices` 输出。
- [ ] 5.5 `cd app && dart format lib/ui/brand test/ui/brand && flutter analyze && flutter test`。
