import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/common/component/fluid_bits.dart';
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

  group('RollingCount', () {
    test('数字解析支持百分比和封顶值', () {
      expect(rollingCountValue('100%'), 100);
      expect(rollingCountValue('90%'), 90);
      expect(rollingCountValue('99+'), 100);
      expect(rollingCountValue('每秒 1 帧'), isNull);
    });
  });
}
