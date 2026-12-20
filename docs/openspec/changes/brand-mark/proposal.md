# 品牌标志（BrandMark）

## Why

OASX 目前只有位图应用图标 `app/assets/images/Icon-app.png` 和各平台启动图标，代码里没有可复用的品牌标志组件。三个位置在等它：

- **启动门的等待态**需要“一屏一个 logo”：纯绘制，不依赖存储、主题与网络，否则就违反 `app-start` 的「首帧只等必要项」（见 [启动门分析](../../../research/root-gate-analysis.md) §5.1）。
- **关于、版本、空态**等位置需要同一套标志，不能各画一份。
- **启动器图标、应用内标志、将来的 Web favicon** 必须来自同一份几何，否则会慢慢漂移。

dsh-go 的工程形态值得借鉴：`brand_glyph.g.dart` 由 `tool/make_brand_mark.py` 从 `assets/brand/` 母版生成矢量路径，与启动器图标共用同一网格，`BrandMark` / `BrandLockup` 只消费生成物。本变更只取“矢量路径 + 变体 + 光学居中”的结构；造型画成什么样不在本变更内拍板（见 design.md 开放问题）。

## What Changes

- 新增 `BrandMark` 组件：彩色（明/暗）、单色、启动器 `tile` 三种形态，几何来自同一份矢量路径。
- 定义光学居中语义：按 ink 的质心对齐，而不是包围盒中心（`aspect`、`visualCentre`、`opticalShift`）。
- 登记允许使用标志的位置；新位置须先写入本文，再进代码。
- 定义与启动器图标的一致性约束，以及可自动校验的方式。
- 不引入位图 logo，不在启动路径解码图片，不做品牌动画。

## Capabilities

### New Capabilities

- `brand-mark`：品牌标志的几何、变体、尺寸语义、使用位置与质量守卫。

### Modified Capabilities

- 无。启动等待屏属于启动门（`root-gate`），本域只提供标志组件与约束，不接管启动判定。

## Impact

- 新增 `app/lib/ui/brand/`：组件、变体与几何常量。
- `app/assets/` 或 `app/lib/ui/brand/` 增加矢量母版/生成物；若采用生成链，`app/tool/` 增加脚本。
- 不改启动链路、不改路由、不改平台图标文件；接入等待屏是启动门变更里的事。
- 验收按 `docs/architecture.md` 的验证矩阵，六端至少各看一次标志的清晰度与光学居中。
