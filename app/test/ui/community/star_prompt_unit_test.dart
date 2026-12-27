import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/community/star_prompt_dialog.dart';

void main() {
  test('标题在中点附近断行，不让「啦~」单独一行', () {
    expect(balanceTitle('不知火已经在 OASX 里陪你半个小时啦~'), '不知火已经在 OASX\n里陪你半个小时啦~');
    expect(
      balanceTitle(
        'Shiranui has kept you company in OASX for half an hour now~',
      ),
      contains('\n'),
    );
    expect(balanceTitle('短'), '短');
    expect(balanceTitle('已经\n断行'), '已经\n断行');
  });
}
