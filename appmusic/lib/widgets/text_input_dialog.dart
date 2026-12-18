import 'package:flutter/material.dart';

import '../theme/music_play_theme.dart';

Future<String?> showTextInputDialog(
  BuildContext context, {
  required String title,
  required String label,
  String initialValue = '',
  String confirmLabel = 'Salvar',
  String? hintText,
  String? helperText,
  bool allowEmpty = false,
  TextInputType keyboardType = TextInputType.text,
}) => showDialog<String>(
  context: context,
  builder: (dialogContext) => _TextInputDialog(
    title: title,
    label: label,
    initialValue: initialValue,
    confirmLabel: confirmLabel,
    hintText: hintText,
    helperText: helperText,
    allowEmpty: allowEmpty,
    keyboardType: keyboardType,
  ),
);

Future<({String name, String handle})?> showProfileEditDialog(
  BuildContext context, {
  required String currentName,
  required String currentHandle,
}) => showDialog<({String name, String handle})>(
  context: context,
  builder: (dialogContext) => _ProfileEditDialog(
    currentName: currentName,
    currentHandle: currentHandle,
  ),
);

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.label,
    required this.initialValue,
    required this.confirmLabel,
    required this.allowEmpty,
    required this.keyboardType,
    this.hintText,
    this.helperText,
  });

  final String title;
  final String label;
  final String initialValue;
  final String confirmLabel;
  final String? hintText;
  final String? helperText;
  final bool allowEmpty;
  final TextInputType keyboardType;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final TextEditingController _controller;
  String? _validationError;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _safePop([String? result]) {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.of(context).pop(result);
  }

  void _submit() {
    if (_closed) return;
    final trimmed = _controller.text.trim();
    if (!widget.allowEmpty && trimmed.isEmpty) {
      setState(() => _validationError = 'Informe um valor válido.');
      return;
    }
    _safePop(trimmed);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.title,
      style: const TextStyle(fontWeight: FontWeight.w700),
    ),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.helperText != null) ...[
          Text(
            widget.helperText!,
            style: const TextStyle(
              fontSize: 13,
              color: MusicPlayColors.textMuted,
            ),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _controller,
          autofocus: true,
          keyboardType: widget.keyboardType,
          textCapitalization: widget.keyboardType == TextInputType.url
              ? TextCapitalization.none
              : TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hintText,
            errorText: _validationError,
          ),
          onChanged: (_) {
            if (_validationError != null) {
              setState(() => _validationError = null);
            }
          },
          onSubmitted: (_) => _submit(),
        ),
      ],
    ),
    actions: [
      if (widget.allowEmpty)
        TextButton(
          onPressed: () => _safePop(''),
          child: const Text('Limpar'),
        ),
      TextButton(
        onPressed: _safePop,
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _submit,
        child: Text(widget.confirmLabel),
      ),
    ],
  );
}

class _ProfileEditDialog extends StatefulWidget {
  const _ProfileEditDialog({
    required this.currentName,
    required this.currentHandle,
  });

  final String currentName;
  final String currentHandle;

  @override
  State<_ProfileEditDialog> createState() => _ProfileEditDialogState();
}

class _ProfileEditDialogState extends State<_ProfileEditDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _handleController;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.currentName);
    _handleController = TextEditingController(text: widget.currentHandle);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _handleController.dispose();
    super.dispose();
  }

  void _safePop([({String name, String handle})? result]) {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.of(context).pop(result);
  }

  void _submit() {
    if (_closed) return;
    final name = _nameController.text.trim();
    final handle = _handleController.text.trim();
    _safePop((
      name: name.isEmpty ? widget.currentName : name,
      handle: handle.isEmpty ? widget.currentHandle : handle,
    ));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text(
      'Editar perfil',
      style: TextStyle(fontWeight: FontWeight.w700),
    ),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _nameController,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Seu nome',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _handleController,
          decoration: const InputDecoration(
            labelText: 'Usuário (@)',
            prefixIcon: Icon(Icons.alternate_email_rounded),
          ),
          onSubmitted: (_) => _submit(),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: _safePop,
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _submit,
        child: const Text('Salvar'),
      ),
    ],
  );
}
