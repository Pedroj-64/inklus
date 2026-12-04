// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../models/doc_body.dart';
import '../../../models/text_item.dart' show TextRun, adjustRunsForEdit, runAt;
import '../../../models/text_layout.dart' show textFontFamily;

/// Campo de texto de un bloque del documento.
///
/// El texto del campo empieza por un carácter invisible ([sentinel]) que el
/// usuario no puede ver ni dejar atrás con el cursor: cuando lo borra es que
/// pulsó Retroceso al principio del bloque (los teclados en pantalla no
/// avisan de eso de otra forma) y el editor une el bloque con el anterior.
class BlockController extends TextEditingController {
  BlockController(this.block, {required this.onEdited, required this.onBackspaceAtStart})
      : super(text: sentinel + block.text) {
    super.value = value.copyWith(
        selection: TextSelection.collapsed(offset: text.length));
  }

  static const sentinel = '​';

  DocBlock block;

  /// El texto del bloque cambió (ya está volcado en [block]).
  final VoidCallback onEdited;
  final VoidCallback onBackspaceAtStart;

  /// Estilo base del bloque (lo pone la vista, que conoce el tema).
  TextStyle baseStyle = const TextStyle();

  bool _syncing = false;

  /// Selección en coordenadas del bloque (sin el centinela).
  TextSelection get blockSelection {
    final s = selection;
    if (!s.isValid) return TextSelection.collapsed(offset: block.text.length);
    int b(int o) => (o - 1).clamp(0, block.text.length);
    return TextSelection(baseOffset: b(s.baseOffset), extentOffset: b(s.extentOffset));
  }

  /// Vuelve a cargar el texto del bloque (tras un cambio hecho fuera del
  /// campo: unir, partir, deshacer…) y pone el cursor en [caret].
  void syncFromBlock({int? caret, TextSelection? select}) {
    _syncing = true;
    final c = (caret ?? block.text.length).clamp(0, block.text.length);
    value = TextEditingValue(
      text: sentinel + block.text,
      selection: select != null
          ? TextSelection(baseOffset: select.baseOffset + 1, extentOffset: select.extentOffset + 1)
          : TextSelection.collapsed(offset: c + 1),
    );
    _syncing = false;
  }

  /// Repinta sin cambiar el texto (cambió el formato).
  void refresh() => notifyListeners();

  @override
  set value(TextEditingValue v) {
    if (_syncing) {
      super.value = v;
      return;
    }
    if (!v.text.startsWith(sentinel)) {
      if (v.text == block.text) {
        // Se borró solo el centinela: Retroceso al principio.
        scheduleMicrotask(onBackspaceAtStart);
        return;
      }
      // Se reemplazó todo (seleccionar todo + escribir): se repone.
      v = TextEditingValue(
        text: sentinel + v.text,
        selection: v.selection.isValid
            ? TextSelection(
                baseOffset: v.selection.baseOffset + 1,
                extentOffset: v.selection.extentOffset + 1)
            : TextSelection.collapsed(offset: v.text.length + 1),
      );
    }
    var sel = v.selection;
    if (sel.isValid && (sel.baseOffset < 1 || sel.extentOffset < 1)) {
      sel = TextSelection(
        baseOffset: sel.baseOffset < 1 ? 1 : sel.baseOffset,
        extentOffset: sel.extentOffset < 1 ? 1 : sel.extentOffset,
      );
      v = v.copyWith(selection: sel);
    }
    final newText = v.text.substring(1);
    if (newText == block.text) {
      super.value = v;
      return;
    }
    block.runs = adjustRunsForEdit(block.runs, block.text, newText);
    block.text = newText;
    super.value = v;
    onEdited();
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final base = (style ?? const TextStyle()).merge(baseStyle);
    final text = this.text.startsWith(sentinel) ? this.text.substring(1) : this.text;
    return TextSpan(style: base, children: [
      const TextSpan(text: sentinel),
      ...docRunSpans(text, block.runs, base),
    ]);
  }
}

/// Tramos con formato de [text] sobre [base] (los comparten el campo y la
/// vista sin editar).
/// Color de los enlaces del documento (contenido, como el de la tinta).
const kDocLinkColor = Color(0xFF1A63D6);

/// Fondo del texto comentado y subrayado del que lleva nota al pie.
const kDocCommentColor = Color(0x55FFB300);
const kDocNoteColor = Color(0xFF7E57C2);

List<InlineSpan> docRunSpans(String text, List<TextRun> runs, TextStyle base) {
  final cuts = <int>{0, text.length};
  for (final r in runs) {
    if (r.start < text.length) cuts.add(r.start);
    if (r.end < text.length) cuts.add(r.end);
  }
  final points = cuts.where((c) => c >= 0 && c <= text.length).toList()..sort();
  final out = <InlineSpan>[];
  for (var i = 0; i + 1 < points.length; i++) {
    final a = points[i], b = points[i + 1];
    final r = runAt(runs, a);
    var style = base;
    if (!r.isBlank) {
      final under = (r.underline ?? false) || r.link != null;
      // Texto con nota al pie o comentario: subrayado de puntos si no lleva otro.
      final marked = !under && (r.note != null || r.comment != null);
      final strike = r.strike ?? false;
      final color = r.color != null ? Color(r.color!) : (r.link != null ? kDocLinkColor : base.color);
      final size = (r.size ?? base.fontSize ?? 16) * (r.script != null ? 0.7 : 1);
      style = base.copyWith(
        color: color,
        fontSize: size,
        // Con la fuente que lo admite, sube o baja el glifo; si no, queda
        // más pequeño (Word/PDF sí lo desplazan al exportar).
        fontFeatures: switch (r.script) {
          'sup' => const [FontFeature.superscripts()],
          'sub' => const [FontFeature.subscripts()],
          _ => base.fontFeatures,
        },
        fontWeight: r.bold == true ? FontWeight.w700 : base.fontWeight,
        fontStyle: r.italic == true ? FontStyle.italic : base.fontStyle,
        decoration: TextDecoration.combine([
          if (base.decoration != null) base.decoration!,
          if (under || marked) TextDecoration.underline,
          if (strike) TextDecoration.lineThrough,
        ]),
        decorationColor: marked ? (r.note != null ? kDocNoteColor : kDocCommentColor.withValues(alpha: 1)) : color,
        decorationStyle: marked
            ? TextDecorationStyle.dotted
            : switch (r.underlineStyle) {
                'double' => TextDecorationStyle.double,
                'wavy' => TextDecorationStyle.wavy,
                'dotted' => TextDecorationStyle.dotted,
                'dashed' => TextDecorationStyle.dashed,
                _ => null,
              },
        decorationThickness: marked ? 2 : null,
        backgroundColor: r.highlight != null
            ? Color(r.highlight!)
            : (r.comment != null ? kDocCommentColor : null),
        fontFamily: r.font != null ? textFontFamily(r.font!) : base.fontFamily,
      );
    }
    out.add(TextSpan(text: text.substring(a, b), style: style));
  }
  return out;
}

/// Estilo base de cada tipo de bloque, sobre el cuerpo del documento.
TextStyle blockStyle(DocBlock b, TextStyle body, ColorScheme colors) {
  final size = body.fontSize ?? 16;
  return switch (b.type) {
    BlockType.h1 => body.copyWith(fontSize: size * 2, fontWeight: FontWeight.w700, height: 1.25),
    BlockType.h2 => body.copyWith(fontSize: size * 1.55, fontWeight: FontWeight.w700, height: 1.3),
    BlockType.h3 => body.copyWith(fontSize: size * 1.25, fontWeight: FontWeight.w600, height: 1.35),
    BlockType.quote => body.copyWith(fontStyle: FontStyle.italic, color: colors.onSurfaceVariant),
    BlockType.code => body.copyWith(fontFamily: 'SourceCodePro', fontSize: size * 0.9, height: 1.45),
    BlockType.todo when b.checked => body.copyWith(
        decoration: TextDecoration.lineThrough,
        color: colors.onSurfaceVariant,
        decorationColor: colors.onSurfaceVariant),
    _ => body,
  }.copyWith(height: b.lineHeight);
}
