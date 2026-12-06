import 'package:flutter_riverpod/flutter_riverpod.dart';

final showStatusTagProvider = NotifierProvider<ShowStatusTag, bool>(
  ShowStatusTag.new,
);

class ShowStatusTag extends Notifier<bool> {
  @override
  bool build() => true;

  void setVisible(bool visible) => state = visible;
}
