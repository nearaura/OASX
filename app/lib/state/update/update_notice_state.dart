import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/update/update_notice.dart';

final updateNoticePortProvider = Provider<UpdateNoticePort>(
  (ref) => const NoopUpdateNoticePort(),
);

final class NoopUpdateNoticePort implements UpdateNoticePort {
  const NoopUpdateNoticePort();

  @override
  Future<void> publish(AppUpdateNoticeEvent event) async {}
}
