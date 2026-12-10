// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:async';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/inklus_colors.dart';
import '../theme/tokens.dart';

/// Diálogos reutilizables (antes había varias copias casi idénticas, y
/// ninguna liberaba su TextEditingController).

/// Pide un texto al usuario. Devuelve null si se cancela.
///
/// [secondaryLabel]/[secondaryValue]: botón izquierdo alternativo (p. ej.
/// "Sin contraseña" → ''), en lugar de "Cancelar" → null.
Future<String?> showTextPrompt(
  BuildContext context, {
  required String title,
  String? hint,
  String initialValue = '',
  bool obscure = false,
  String? confirmLabel,
  String? cancelLabel,
  String? secondaryLabel,
  String? secondaryValue,
  bool multiline = false,
  TextInputType? keyboardType,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _TextPromptDialog(
      title: title,
      hint: hint,
      initialValue: initialValue,
      obscure: obscure,
      confirmLabel: confirmLabel ?? context.l10n.commonOk,
      cancelLabel: secondaryLabel ?? cancelLabel ?? context.l10n.commonCancel,
      cancelValue: secondaryLabel != null ? secondaryValue : null,
      multiline: multiline,
      keyboardType: keyboardType,
    ),
  );
}

class _TextPromptDialog extends StatefulWidget {
  const _TextPromptDialog({
    required this.title,
    required this.hint,
    required this.initialValue,
    required this.obscure,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.cancelValue,
    this.multiline = false,
    this.keyboardType,
  });

  final String title;
  final String? hint;
  final String initialValue;
  final bool obscure;
  final String confirmLabel;
  final String cancelLabel;
  final String? cancelValue;
  final bool multiline;
  final TextInputType? keyboardType;

  @override
  State<_TextPromptDialog> createState() => _TextPromptDialogState();
}

class _TextPromptDialogState extends State<_TextPromptDialog> {
  late final TextEditingController _text =
      TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _text,
        autofocus: true,
        obscureText: widget.obscure,
        decoration: InputDecoration(hintText: widget.hint),
        keyboardType: widget.keyboardType,
        maxLines: widget.multiline ? null : 1,
        minLines: widget.multiline ? 2 : 1,
        onSubmitted: widget.multiline ? null : (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, widget.cancelValue),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _text.text),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// Pide confirmación. Con [destructive] el botón usa el color de peligro
/// del tema (borrar, vaciar…). Devuelve true solo si se confirma.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String? confirmLabel,
  String? cancelLabel,
  bool destructive = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelLabel ?? context.l10n.commonCancel),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: context.inklus.danger,
                  foregroundColor: context.colors.onError,
                )
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel ?? context.l10n.commonOk),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Muestra un indicador de progreso modal mientras corre [task] y lo cierra
/// al terminar (también si falla; el error se propaga al llamador).
///
/// [status] muestra el avance bajo el indicador; [onCancel], un botón para
/// dejarlo (la tarea debe terminar por su cuenta al avisarle).
Future<T> runWithLoading<T>(
  BuildContext context,
  Future<T> Function() task, {
  ValueListenable<String>? status,
  VoidCallback? onCancel,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  unawaited(showDialog<void>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (_) => PopScope(
      canPop: false,
      child: status == null
          ? const Center(child: CircularProgressIndicator())
          : AlertDialog(
              content: Row(
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(width: Spacing.lg),
                  Expanded(
                    child: ValueListenableBuilder<String>(
                      valueListenable: status,
                      builder: (_, text, _) => Text(text),
                    ),
                  ),
                ],
              ),
              actions: [
                if (onCancel != null)
                  TextButton(onPressed: onCancel, child: Text(context.l10n.commonCancel)),
              ],
            ),
    ),
  ));
  try {
    return await task();
  } finally {
    navigator.pop();
  }
}

/// Aviso breve (snackbar) único de la app: reemplaza el anterior si lo hay.
void showSnack(
  BuildContext context,
  String message, {
  SnackBarAction? action,
  Duration? duration,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      action: action,
      duration: duration ?? const Duration(seconds: 4),
    ));
}
