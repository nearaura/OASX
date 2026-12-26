import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/tasks/tasks_state.dart';
import 'package:oasx/ui/common/app_overlay.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';

class TaskSchemeDraft {
  const TaskSchemeDraft({required this.name, required this.typeId});

  final String name;
  final String typeId;
}

class TaskInstanceDraft {
  const TaskInstanceDraft({required this.templateId, required this.name});

  final String templateId;
  final String name;
}

String suggestTaskGroupName(TasksInstanceState state, String schemeId) {
  final scheme = state.schemeById(schemeId);
  final existing = scheme == null
      ? const <String>[]
      : scheme.groups.map((group) => group.name.tr());
  return _unique(existing, 'taskGroupNew'.tr());
}

String _unique(Iterable<String> existing, String base) {
  final taken = existing.toSet();
  if (!taken.contains(base)) return base;
  var index = 2;
  while (taken.contains('$base $index')) {
    index++;
  }
  return '$base $index';
}

Future<TaskSchemeDraft?> showTaskSchemeDialog(
  BuildContext context, {
  required TasksInstanceState state,
  DisplayScheme? initial,
  required String titleKey,
  required String confirmKey,
}) => showAppDialog<TaskSchemeDraft>(
  context: context,
  builder: (_) => _TaskSchemeDialog(
    state: state,
    initial: initial,
    titleKey: titleKey,
    confirmKey: confirmKey,
  ),
);

class _TaskSchemeDialog extends StatefulWidget {
  const _TaskSchemeDialog({
    required this.state,
    required this.initial,
    required this.titleKey,
    required this.confirmKey,
  });

  final TasksInstanceState state;
  final DisplayScheme? initial;
  final String titleKey;
  final String confirmKey;

  @override
  State<_TaskSchemeDialog> createState() => _TaskSchemeDialogState();
}

class _TaskSchemeDialogState extends State<_TaskSchemeDialog> {
  late final TextEditingController _name;
  late String _typeId;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _name = TextEditingController(
      text: initial == null
          ? _unique(
              widget.state.schemes.map((scheme) => scheme.name.tr()),
              'taskSchemeNew'.tr(),
            )
          : initial.name.tr(),
    );
    _typeId = initial?.typeId ?? widget.state.schemeTypes.first.id;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = _name.text.trim();
    final error = name.isEmpty ? 'taskConfigNameRequired'.tr() : null;
    final typeField = DropdownButtonFormField<String>(
      initialValue: _typeId,
      decoration: InputDecoration(labelText: 'taskConfigSchemeType'.tr()),
      items: [
        for (final type in widget.state.schemeTypes)
          DropdownMenuItem(value: type.id, child: Text(type.labelKey.tr())),
      ],
      onChanged: widget.initial == null
          ? (value) {
              if (value != null) setState(() => _typeId = value);
            }
          : null,
    );
    return _TaskDialogFrame(
      title: widget.titleKey.tr(),
      content: [
        TextField(
          key: const ValueKey('task-scheme-name'),
          controller: _name,
          autofocus: true,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'taskConfigSchemeName'.tr(),
            hintText: 'taskConfigSchemeNameHint'.tr(),
            errorText: error,
          ),
        ),
        12.0.gapVertical,
        typeField,
      ].column(crossAxisAlignment: CrossAxisAlignment.stretch),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('commonCancel'.tr()),
        ),
        FilledButton(
          onPressed: name.isEmpty
              ? null
              : () =>
                    Navigator.of(context)
                        .pop(TaskSchemeDraft(name: name, typeId: _typeId)),
          child: Text(widget.confirmKey.tr()),
        ),
      ],
    );
  }
}

Future<String?> showTaskNameDialog(
  BuildContext context, {
  required String titleKey,
  required String labelKey,
  required String hintKey,
  required String confirmKey,
  required String initialValue,
}) => showAppDialog<String>(
  context: context,
  builder: (_) => _TaskNameDialog(
    titleKey: titleKey,
    labelKey: labelKey,
    hintKey: hintKey,
    confirmKey: confirmKey,
    initialValue: initialValue,
  ),
);

class _TaskNameDialog extends StatefulWidget {
  const _TaskNameDialog({
    required this.titleKey,
    required this.labelKey,
    required this.hintKey,
    required this.confirmKey,
    required this.initialValue,
  });

  final String titleKey;
  final String labelKey;
  final String hintKey;
  final String confirmKey;
  final String initialValue;

  @override
  State<_TaskNameDialog> createState() => _TaskNameDialogState();
}

class _TaskNameDialogState extends State<_TaskNameDialog> {
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final name = _name.text.trim();
    final error = name.isEmpty ? 'taskConfigNameRequired'.tr() : null;
    return _TaskDialogFrame(
      title: widget.titleKey.tr(),
      content: TextField(
        key: const ValueKey('task-name-input'),
        controller: _name,
        autofocus: true,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: widget.labelKey.tr(),
          hintText: widget.hintKey.tr(),
          errorText: error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('commonCancel'.tr()),
        ),
        FilledButton(
          onPressed: name.isEmpty ? null : _submit,
          child: Text(widget.confirmKey.tr()),
        ),
      ],
    );
  }
}

Future<TaskInstanceDraft?> showTaskInstanceDialog(
  BuildContext context, {
  required TasksInstanceState state,
}) => showAppDialog<TaskInstanceDraft>(
  context: context,
  builder: (_) => _TaskInstanceDialog(state: state),
);

class _TaskInstanceDialog extends StatefulWidget {
  const _TaskInstanceDialog({required this.state});

  final TasksInstanceState state;

  @override
  State<_TaskInstanceDialog> createState() => _TaskInstanceDialogState();
}

class _TaskInstanceDialogState extends State<_TaskInstanceDialog> {
  late String _templateId;
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    _templateId = widget.state.templates.first.id;
    _name = TextEditingController(
      text: _suggestName(widget.state, _templateId),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _suggestName(TasksInstanceState state, String templateId) {
    const base = 'new';
    if (!state.instanceNameExists(templateId: templateId, name: base)) {
      return base;
    }
    var index = 2;
    while (state.instanceNameExists(
      templateId: templateId,
      name: '$base$index',
    )) {
      index++;
    }
    return '$base$index';
  }

  void _selectTemplate(String? value) {
    if (value == null) return;
    final previous = _suggestName(widget.state, _templateId);
    final current = _name.text.trim();
    setState(() {
      _templateId = value;
      if (current.isEmpty || current == previous) {
        _name.text = _suggestName(widget.state, value);
        _name.selection = TextSelection.collapsed(offset: _name.text.length);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final name = _name.text.trim();
    final error = name.isEmpty
        ? 'taskConfigNameRequired'.tr()
        : widget.state.instanceNameExists(templateId: _templateId, name: name)
        ? 'taskConfigDuplicateInstanceName'.tr()
        : null;
    return _TaskDialogFrame(
      title: 'taskConfigAddInstance'.tr(),
      content: [
        DropdownButtonFormField<String>(
          initialValue: _templateId,
          decoration: InputDecoration(labelText: 'taskConfigTemplate'.tr()),
          items: [
            for (final template in widget.state.templates)
              DropdownMenuItem(
                value: template.id,
                child: Text(template.labelKey.tr()),
              ),
          ],
          onChanged: _selectTemplate,
        ),
        12.0.gapVertical,
        TextField(
          key: const ValueKey('task-instance-name-input'),
          controller: _name,
          autofocus: true,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'taskConfigInstanceName'.tr(),
            hintText: 'taskConfigInstanceNameHint'.tr(),
            errorText: error,
          ),
        ),
      ].column(crossAxisAlignment: CrossAxisAlignment.stretch),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('commonCancel'.tr()),
        ),
        FilledButton(
          onPressed: error == null
              ? () => Navigator.of(context)
                    .pop(TaskInstanceDraft(templateId: _templateId, name: name))
              : null,
          child: Text('commonCreate'.tr()),
        ),
      ],
    );
  }
}

Future<bool> showTaskDeleteDialog(
  BuildContext context, {
  required String title,
  required String body,
  List<String> risks = const [],
  String confirmKey = 'commonDelete',
}) async {
  final colors = OasxColors.of(context);
  final result = await showAppDialog<bool>(
    context: context,
    builder: (context) => _TaskDialogFrame(
      title: title,
      content: [
        Text(body),
        if (risks.isNotEmpty) 12.0.gapVertical,
        for (final risk in risks)
          [
                Icon(AppIcons.warning, size: 16, color: colors.warning),
                6.0.gapHorizontal,
                Text(risk).expandedFlex(),
              ]
              .row(crossAxisAlignment: CrossAxisAlignment.start)
              .paddingOnly(bottom: 6),
      ].column(crossAxisAlignment: CrossAxisAlignment.start),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text('commonCancel'.tr()),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.danger,
            foregroundColor: colors.onDanger,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmKey.tr()),
        ),
      ],
    ),
  );
  return result ?? false;
}

class _TaskDialogFrame extends StatelessWidget {
  const _TaskDialogFrame({
    required this.title,
    required this.content,
    required this.actions,
  });

  final String title;
  final Widget content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      child:
          [
            Text(title, style: theme.textTheme.titleLarge),
            12.0.gapVertical,
            content,
            20.0.gapVertical,
            actions.toWrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
            ),
          ].column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
          ),
    ).constrainedBox(constraints: const BoxConstraints(maxWidth: 420));
  }
}
