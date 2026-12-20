# 设计：品牌标志

## 1. 结构

沿用 dsh-go 已验证的三层，不引入新概念：

| 概念 | 含义 | 约束 |
|---|---|---|
| 几何 | 一组矢量路径 + 包围盒 | 只在生成物或常量文件里定义一次 |
| `aspect` | 宽 / 高 | 常量，调用方不得自己算 |
| `visualCentre` | ink 质心在包围盒内的比例坐标 | 由母版计算，手改即失效 |
| `opticalShift(size)` | 把视觉中心对齐到容器中心所需的位移 | 派生值，不单独维护 |
| 变体 | 明/暗/单色/tile | 同一几何，不同 paint |

dsh-go 的实现可直接对照：`BrandMark`、`BrandLockup`、`brand_glyph.g.dart`、`tool/make_brand_mark.py`（`D:\Project\dsh-Go\app\lib\ui\shell\brand_mark.dart`）。

## 2. 变体与取色

- 彩色变体分浅色底、深色底两套渐变，不靠反相或透明度模拟。
- 单色变体只接受一个 `Color`，用于页脚、海报卡这类需要压低存在感的位置。
- `tile` 变体带底板，用于启动器一致性与「关于」页；它与平台图标的区别只是导出方式。
- **显式优先**：组件接受 `variant` 参数；只有未指定时才读 `Theme.brightness`。启动等待态必须显式传，因为首帧时主题可能还没加载（`app-start` 的「首帧只等必要项」）。

## 3. 落点与依赖

- 组件放在 `app/lib/ui/brand/`，与 `ui/themes/` 分开：主题决定颜色，品牌决定形状，二者不应互相 import。
- 依赖只允许 Flutter SDK 与 `ui/brand/` 内部；MUST NOT import `store/`、`state/`、`l10n/`。品牌名是不翻译的常量 `OASX`。
- 不是 `ui/` 下任何页面的反向依赖：页面 import 它，它不 import 页面。

## 4. 生成链：手写常量还是母版生成

两条路，先选一条并写进 tasks：

| 方案 | 做法 | 适用 |
|---|---|---|
| **A. 生成物**（dsh-go 形） | `assets/brand/*.svg` 母版 → `tool/make_brand_mark.dart` → `brand_glyph.g.dart`；生成器带 `--check` | 图形还会改、需要与启动器图标同源 |
| **B. 手写常量** | 直接维护 Dart 路径常量 + 一个 `--check` 脚本比对图标导出 | 图形已定稿、只此一份 |

判据：如果短期内还会调整造型，选 A；如果造型确定且不打算再动，选 B，避免为一次性生成引入脚本。**默认建议 A**，理由是启动器图标导出本来就需要一份可复核的几何来源。

无论哪条，`aspect` 与 `visualCentre` 都必须是计算值或生成值，不允许手写数字后无人校验。

## 5. 与启动器图标一致

- 各平台图标（`app/ios/.../AppIcon.appiconset`、`app/android/.../mipmap-*`、`app/windows/runner/resources`、`app/web/icons`、`app/macos/...`）从同一母版导出。
- 应用内 `tile` 变体的底板圆角与导出图标保持一致；改一处必须同步另一处。
- 守卫方式：生成器 `--check` 比较「母版哈希 → 已提交图标清单」；没有生成器时，用一条测试固定「图标文件的修改时间/哈希」与「几何常量」的对应关系不现实，改为提交说明里列出同步文件，并在 review 清单里检查。

## 6. 与启动门的边界

本域只提供组件与约束，**不实现等待屏**。等待屏的显示与离开条件属于 `root-gate`：

- 本域保证：首帧可画、无异步依赖、可显式指定变体。
- 启动门保证：什么时候画它、什么时候离开（由判定结果决定，不能等某个 provider 的 `loaded`）。

这样 `root-gate` 的实现可以换、可以删，标志本身不受影响。

## 7. 代码质量管理体系

按仓库要求单列。本域没有生成物之外的运行时代码，所以守卫集中在几何与依赖方向：

- **格式与静态检查**：`cd app && dart format --output=none --set-exit-if-changed lib/ui/brand test/ui/brand`；`cd app && flutter analyze`。
- **单元测试**（`app/test/ui/brand/`）：
  - `aspect`、`visualCentre` 与生成物一致（从生成文件读，不写死第二份）；
  - 四个变体都能构造并绘制，不抛异常；
  - `opticalShift` 的方向和量级正确（构图中心对称性）。
- **架构守卫**（`app/test/arch/`）：`ui/brand/**` 不得 import `store/`、`state/`、`ui/settings`、`ui/home` 等业务目录；一条正则规则的测试即可。
- **生成物守卫**：采用方案 A 时，`dart run tool/make_brand_mark.dart --check` 进 CI 汇总门；方案 B 时用 `dart run tool/check_brand_icons.dart` 比对图标清单。
- **CI 挂载**：`flutter analyze` + `flutter test` + 上面的 `--check`，在现有汇总门里加一行。
- **验证矩阵**：六端各看一次（Windows、macOS、Linux、Android、iOS、Web），检查清晰度、光学居中、深色底表现。拿不到设备的平台写「未运行」并附 `flutter devices` 输出。

## 8. 开放问题

1. **造型**：沿用现有 `Icon-app.png` 的图形（需要矢量母版），还是按 `docs/research/logo-analysis-dsh-go.md` 的结论重画？本变更不阻塞造型定稿，但方案 A 需要母版文件才能生成。
2. **动画**：品牌启动画面的「图标落位 + 字标浮现 + 光扫」是否要做？本域先只交付静态标志，动画另起变更。
3. **字标**：`BrandLockup`（标志 + 文字）是否本期就要？dsh-go 用了它；OASX 目前没有使用位置。
4. **主题令牌**：标志颜色是否要读主题（强调色）或固定？倾向固定——品牌色不应随用户换色而变。

## 9. 风险

| 风险 | 处理 |
|---|---|
| 造型未定导致生成链空转 | 先用占位几何跑通组件与守卫，造型定稿只换母版与生成物 |
| 应用内标志与启动器图标漂移 | 生成器 `--check` + review 清单 |
| 等待屏把标志做成异步（比如用 `Image.asset`） | 架构守卫 + 「无位图解码」测试 |
| 四个变体各自手改产生不一致 | 变体只允许改 paint，不允许改路径；测试从同一生成物读几何 |
| 标志随文字缩放变形 | 组件内部固定 `textScaler: noScaling` 语义（只影响自身，不影响旁文） |
