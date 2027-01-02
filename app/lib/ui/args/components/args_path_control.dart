import 'package:exui/exui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/common/args_value_picker_button.dart';
import 'package:oasx/ui/common/app_overlay.dart';

typedef ArgsPathPicker = Future<String?> Function({required bool directory});

class ArgsPathControl extends StatefulWidget {
  const ArgsPathControl({
    super.key,
    required this.field,
    required this.value,
    required this.onChanged,
    required this.enabled,
    this.pickPath = kIsWeb ? null : _pickNativePath,
  });

  final ArgsFieldSchema field;
  final Object? value;
  final ValueChanged<Object?> onChanged;
  final bool enabled;
  final ArgsPathPicker? pickPath;

  @override
  State<ArgsPathControl> createState() => _ArgsPathControlState();
}

class _ArgsPathControlState extends State<ArgsPathControl> {
  bool _choosing = false;

  bool get _directory => widget.field.input == 'path';
  String get _label =>
      (_directory ? 'argsBrowseDirectory' : 'argsBrowseFile').tr();

  bool _canApply(ArgsFieldKey key) =>
      mounted && widget.enabled && widget.field.key == key;

  Future<void> _open() async {
    if (_choosing) return;
    final fieldKey = widget.field.key;
    _choosing = true;
    try {
      final selected = await _choosePath(fieldKey);
      if (selected != null && _canApply(fieldKey) && selected != widget.value) {
        widget.onChanged(selected);
      }
    } finally {
      _choosing = false;
    }
  }

  Future<String?> _choosePath(ArgsFieldKey fieldKey) async {
    final picker = widget.pickPath;
    if (picker != null) {
      try {
        return await picker(directory: _directory);
      } catch (error) {
        if (error is! Exception && error is! UnsupportedError) rethrow;
      }
    }
    if (!_canApply(fieldKey)) return null;
    return showAppDialog<String>(
      context: context,
      builder: (_) => _ArgsManualPathDialog(
        title: _label,
        initialValue: widget.value?.toString() ?? '',
        pickerUnavailable: picker != null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.value?.toString() ?? '';
    return Semantics(
      hint: path.isEmpty || !widget.enabled ? null : _label,
      child: ArgsValuePickerButton(
        label: path.isEmpty ? _label : path,
        onPressed: widget.enabled ? _open : null,
      ),
    );
  }
}

class _ArgsManualPathDialog extends StatefulWidget {
  const _ArgsManualPathDialog({
    required this.title,
    required this.initialValue,
    required this.pickerUnavailable,
  });

  final String title;
  final String initialValue;
  final bool pickerUnavailable;

  @override
  State<_ArgsManualPathDialog> createState() => _ArgsManualPathDialogState();
}

class _ArgsManualPathDialogState extends State<_ArgsManualPathDialog> {
  late String _path = widget.initialValue;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child:
        [
          Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
          if (widget.pickerUnavailable) Text('argsPathPickerUnavailable'.tr()),
          TextFormField(
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            initialValue: _path,
            decoration: InputDecoration(labelText: 'argsPathInput'.tr()),
            onChanged: (value) => _path = value,
            onFieldSubmitted: (value) => Navigator.pop(context, value),
          ),
          OverflowBar(
            alignment: MainAxisAlignment.end,
            spacing: 8,
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('commonCancel'.tr()),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, _path),
                child: Text('commonConfirm'.tr()),
              ),
            ],
          ),
        ].column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
        ),
  );
}

Future<String?> _pickNativePath({required bool directory}) async {
  if (directory) return FilePicker.getDirectoryPath();
  final file = await FilePicker.pickFile();
  if (file == null) return null;
  return file.path ?? (throw const FormatException('No local file path'));
}
