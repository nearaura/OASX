Map<String, Object?> argsSetAction({
  required String task,
  required String group,
  required String arg,
  required Object? value,
}) {
  return {
    'op': 'set',
    'task': task,
    'group': group,
    'arg': arg,
    'value': value,
  };
}

Map<String, Object?> argsResetFieldAction({
  required String task,
  required String group,
  required String arg,
}) {
  return {'op': 'reset', 'task': task, 'group': group, 'arg': arg};
}

Map<String, Object?> argsResetGroupAction({
  required String task,
  required String group,
}) {
  return {'op': 'group_reset', 'task': task, 'group': group};
}
