import 'dart:async';

import 'package:oas_platform/oas_platform.dart';

import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/notices/notice.dart';
import 'package:oasx/notices/notice_sink.dart';

final class NoticeSinkAdapter implements NoticeSink {
  NoticeSinkAdapter({SystemNotificationClient? client})
    : _client = client ?? SystemNotificationClient();

  final SystemNotificationClient _client;
  @override
  Stream<String> get taps => _client.taps.map((tap) => tap.id);

  @override
  Future<String?> initialize() async => (await _client.initialize())?.id;

  @override
  Future<bool> isPermissionGranted() => _client.isPermissionGranted();

  @override
  Future<bool> requestPermission() => _client.requestPermission();

  @override
  Future<void> show(Notice notice) => _client.show(
    SystemNotificationRequest(
      id: notice.identity,
      title: 'noticeSystemTitle'.tr(),
      body: 'noticeSystemBody'.tr(),
    ),
  );

  @override
  Future<void> cancel(Notice notice) => _client.cancel(notice.identity);

  @override
  Future<void> dispose() => _client.dispose();
}
