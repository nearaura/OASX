# 第三方声明

## dsh-go 主题实现

OASX 的主题模型、状态、主题库存储和渲染代码移植自 [dsh-go](https://github.com/ccch1mneyyy/dsh-go)，作者 [ccch1mneyyy](https://github.com/ccch1mneyyy) 及项目贡献者。本地迁移基准为提交 `3b9fbbbb5`。OASX 修改了命名、平台接口和页面接入。

dsh-go 移植代码沿用 [AGPL-3.0](docs/licenses/AGPL-3.0.txt)。带有 MIT 文件头的主题代码保留 `Copyright (c) 2026 CikeSeven` 及 MIT 许可。OASX 使用自己的品牌名称和页面布局。上游其他声明见 [dsh-go 的第三方声明](https://github.com/ccch1mneyyy/dsh-go/blob/main/THIRD_PARTY_NOTICES.md)。

## dsh-go 通用组件

`app/lib/ui/common/component/` 下的 31 个通用组件移植自 [dsh-go](https://github.com/ccch1mneyyy/dsh-go) 的 `app/lib/ui/common/`（本地迁移基准为提交 `3b9fbbbb5`），作者 [ccch1mneyyy](https://github.com/ccch1mneyyy) 及项目贡献者。OASX 去掉了业务域耦合（settings 域 `SettingSpot`、`SheetDragHolds`、`AskAiTopic` 等），改用入参/回调，样式写成 exui 链式。

移植代码沿用 [AGPL-3.0](docs/licenses/AGPL-3.0.txt)，逐文件保留 SPDX 头。其中 `sheet_navigator.dart`、`overscroll_forwarder.dart`、`status_dot.dart` 上游自带 MIT 文件头，保留 `Copyright (c) 2026 CikeSeven` 及下列 MIT 许可。上游其他声明见 [dsh-go 的第三方声明](https://github.com/ccch1mneyyy/dsh-go/blob/main/THIRD_PARTY_NOTICES.md)。

## dsh-go 日志脱敏

`app/lib/logs/log_redaction.dart` 和相关测试移植自 [dsh-go](https://github.com/ccch1mneyyy/dsh-go) 的 diagnostics 代码（提交 `3b9fbbbb5`），沿用 [AGPL-3.0](docs/licenses/AGPL-3.0.txt)。其中凭据扫描器来自 DeepSeek Harness，Copyright (c) 2026 DeepSeek，适用下列 MIT 许可。OASX 去掉了 Flutter 渲染和显示遮挡逻辑。

## 翻译查找链设计参考

`app/lib/l10n/translation_map.dart` 中"精确 locale → 裸语言码 → fallback → key 本身"的查找链，以及 `convertCnToUsMap` 的英文兜底策略，设计上参考了 [GetX](https://pub.dev/packages/get) 的 `Translations` / `.tr` 和老 OASX 的 `config/translation/i18n.dart`。OASX 未复制其源码，而是用 Riverpod 与自有数据结构 `Map<Locale, Map<String, String>>` 独立实现，并增加了上下文复合 key 与 OTA 动态下发。GetX Copyright (c) 2019 Jonny Borges，适用下列 MIT 许可。

## 字体及图标

- `OasxIcons.ttf` 及 Dart 字形映射包含来自 Phosphor Icons 2.1.1 的图标轮廓。Copyright (c) 2023 Phosphor Icons。适用下列 MIT 许可。
- `JetBrainsMono-*.ttf` 使用 [SIL Open Font License 1.1](docs/licenses/JetBrainsMono-OFL.txt)。Copyright 2020 The JetBrains Mono Project Authors。
- `Lato-Regular.ttf`、`Lato-Bold.ttf` 使用 [SIL Open Font License 1.1](docs/licenses/Lato-OFL.txt)。Copyright 2010-2014 by tyPoland Lukasz Dziedzic。

## MIT License

```text
Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
