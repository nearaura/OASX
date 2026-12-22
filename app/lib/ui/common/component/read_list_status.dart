// SPDX-FileCopyrightText: 2026 CikeSeven 及 dsh-go 贡献者
// SPDX-License-Identifier: AGPL-3.0
// 迁入自 dsh-go 的 ui/common/read_list_status.dart，见 THIRD_PARTY_NOTICES.md。

import 'package:oasx/l10n/l10n.dart';

// 保留列表在刷新时的状态。dsh-go 把它放在 `state/read_list_cache.dart`， OASX 侧没有那层缓存，枚举随组件定义，调用方自行映射。 见 docs/openspec/changes/component-system/design.md
enum ReadListStatus { current, updating, offline, failed }

// A quiet label in an existing heading/subtitle; no progress animation and no extra row that would push a retained list down during refresh. 见 docs/openspec/changes/component-system/design.md
String readListStatusText(ReadListStatus status) => switch (status) {
  ReadListStatus.current => '',
  ReadListStatus.updating => 'readListUpdating'.tr(),
  ReadListStatus.offline => 'readListOffline'.tr(),
  ReadListStatus.failed => 'readListFailed'.tr(),
};

String readListHeading(String heading, ReadListStatus status) =>
    status == ReadListStatus.current
    ? heading
    : '$heading · ${readListStatusText(status)}';
