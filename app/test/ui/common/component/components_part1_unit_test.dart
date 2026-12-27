import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/common/feedback.dart';

void main() {
  group('feedback duration', () {
    test('按字数加时，落在 1–2 秒之间', () {
      expect(feedbackDurationFor('好'), feedbackDuration);
      expect(feedbackDurationFor('已保存'), const Duration(milliseconds: 1000));
      expect(
        feedbackDurationFor('这是一句明显更长的提示，用来验证按字数加时不会超过上限'),
        feedbackDurationMax,
      );
      expect(
        feedbackDurationFor('操作已完成，可以继续下一步') > feedbackDurationFor('操作完成'),
        isTrue,
      );
    });
  });
}
