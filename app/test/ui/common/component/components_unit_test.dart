import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/common/component/read_list_status.dart';

void main() {
  group('ReadListStatus', () {
    test('current 不补字，其余按状态补一小段', () {
      expect(readListHeading('已加载', ReadListStatus.current), '已加载');
      expect(readListHeading('已加载', ReadListStatus.updating), '已加载 · 更新中');
      expect(readListStatusText(ReadListStatus.offline), '离线');
      expect(readListStatusText(ReadListStatus.failed), '刷新失败');
    });
  });
}
