import 'dart:convert';

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/args/args_operation_result.dart';
import 'package:oasx/ui/args/common/args_validation_message.dart';
import 'package:oasx/ui/common/app_overlay.dart';

Future<bool?> showArgsGroupImportDialog({
  required BuildContext context,
  required String title,
  required Future<ArgsOperationResult> Function(Map<String, Object?>) onImport,
}) => showAppDialog<bool>(
  context: context,
  builder: (_) => _ArgsGroupImportDialog(title: title, onImport: onImport),
);

class _ArgsGroupImportDialog extends StatefulWidget {
  const _ArgsGroupImportDialog({required this.title, required this.onImport});

  final String title;
  final Future<ArgsOperationResult> Function(Map<String, Object?>) onImport;

  @override
  State<_ArgsGroupImportDialog> createState() => _ArgsGroupImportDialogState();
}

class _ArgsGroupImportDialogState extends State<_ArgsGroupImportDialog> {
  String _text = '';
  String? _error;
  bool _submitting = false;

  Future<void> _submit() async {
    final Object? decoded;
    try {
      decoded = jsonDecode(_text);
    } on FormatException {
      setState(() => _error = 'argsGroupImportInvalidJson'.tr());
      return;
    }
    if (decoded is! Map<String, dynamic> || decoded.isEmpty) {
      setState(() => _error = 'argsGroupImportInvalidJson'.tr());
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final result = await widget.onImport(decoded);
    if (!mounted) return;
    if (result.ok) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _submitting = false;
      final error = result.error;
      _error = error == null
          ? 'argsGroupImportFailed'.tr()
          : argsValidationErrorMessage(error);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_submitting,
      child: SingleChildScrollView(
        child:
            [
              Text(widget.title, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 16),
              TextField(
                autofocus: true,
                minLines: 4,
                maxLines: 7,
                readOnly: _submitting,
                autocorrect: false,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  labelText: 'JSON',
                  hintText: 'argsGroupImportHint'.tr(),
                  errorText: _error,
                  errorMaxLines: 2,
                  alignLabelWithHint: true,
                ),
                onChanged: (text) => setState(() {
                  _text = text;
                  _error = null;
                }),
              ),
              const SizedBox(height: 16),
              OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: _submitting
                        ? null
                        : () => Navigator.pop(context),
                    child: Text('commonCancel'.tr()),
                  ),
                  FilledButton(
                    onPressed: _submitting || _text.trim().isEmpty
                        ? null
                        : _submit,
                    child: Text('commonConfirm'.tr()),
                  ),
                ],
              ),
            ].column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
            ),
      ),
    );
  }
}
