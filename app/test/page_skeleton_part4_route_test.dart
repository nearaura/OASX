import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/tasks/task_config_view.dart';

void main() {
  test('task config route metadata names the page', () {
    expect(TaskConfigView.path, 'instances/:instanceId/taskconfigview');
    final meta = TaskConfigView.routeMeta[MainDestination.metaKey]!;
    expect(meta.id, 'taskconfig');
    expect(meta.label, 'taskConfigTitle');
    expect(meta.title, 'taskConfigTitle');
  });
}
