// SPDX-FileCopyrightText: 2026 CikeSeven 及 dsh-go 贡献者
// SPDX-License-Identifier: AGPL-3.0
// 迁入自 dsh-go 的 ui/common/third_party_licenses.dart，内容按 OASX 重写； 见 THIRD_PARTY_NOTICES.md
// 见 THIRD_PARTY_NOTICES.md。

import 'package:flutter/foundation.dart';

// 把随包发布的第三方代码、字体和图标登记进 [LicenseRegistry],让 `showLicensePage` 列出来。在 `main()` 里于 `runApp` 之前调用一次。 pub 依赖自己的 LICENSE 由 Flutter 构建时汇总进 NOTICES,这里只登记 那些不在 pub 包里的内容:迁入的源码、字体、字形轮廓。 [os] 仅为与 dsh-go 的调用点保持同一签名(其 HarmonyOS 分支已删);OASX 的 许可清单与平台无关,这个参数不再参与判断。 见 docs/openspec/changes/component-system/design.md
void registerThirdPartyLicenses({String? os}) {
  LicenseRegistry.addLicense(
    () =>
        Stream<LicenseEntry>.fromIterable([..._copiedCode, ..._fontsAndIcons]),
  );
}

// Copied or adapted into the source. 见 docs/openspec/changes/component-system/design.md
const _copiedCode = <LicenseEntry>[
  LicenseEntryWithLineBreaks(['dsh-go'], _dshGoNotice),
  LicenseEntryWithLineBreaks(['DeepSeek Harness'], _dshMit),
  LicenseEntryWithLineBreaks(['GetX'], _getxMit),
];

// Fonts and glyph outlines. 见 docs/openspec/changes/component-system/design.md
const _fontsAndIcons = <LicenseEntry>[
  LicenseEntryWithLineBreaks(['Phosphor Icons'], _phosphorMit),
  LicenseEntryWithLineBreaks(['JetBrains Mono'], _jetBrainsMonoOfl),
];

const _dshGoNotice = '''
OASX's theme model, state, theme library storage, rendering code, log redaction code,
and the components under ui/common/component/ are ported from dsh-go:

  https://github.com/ccch1mneyyy/dsh-go

Author ccch1mneyyy and project contributors; local migration baseline is commit 3b9fbbbb5.
Ported code remains under the GNU Affero General Public License v3.0, Copyright (c) 2026
CikeSeven and dsh-go contributors. The full license text is provided in the repository:
docs/licenses/AGPL-3.0.txt.
Ported files with an MIT header retain their original MIT license.

OASX changed naming, platform interfaces and page integration; see the upstream notices at
https://github.com/ccch1mneyyy/dsh-go/blob/main/THIRD_PARTY_NOTICES.md
''';

const _dshMit = '''
Copyright (c) 2026 DeepSeek

$_mitTerms''';

const _getxMit = '''
Copyright (c) 2019 Jonny Borges

$_mitTerms''';

const _phosphorMit = '''
Copyright (c) 2023 Phosphor Icons

$_mitTerms''';

const _jetBrainsMonoOfl = '''
Copyright 2020 The JetBrains Mono Project Authors (https://github.com/JetBrains/JetBrainsMono)

This Font Software is licensed under the SIL Open Font License, Version 1.1.
Full license text is provided in the repository: docs/licenses/JetBrainsMono-OFL.txt
''';

// The MIT terms; each MIT entry puts its own copyright line above them. 见 THIRD_PARTY_NOTICES.md
const _mitTerms = '''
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
''';
