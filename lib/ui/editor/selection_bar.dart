// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:material_ui/material_ui.dart';

import '../../logic/canvas_controller.dart';
import '../../logic/math_sheet.dart';
import '../../logic/pen_presets.dart';
import '../../models/stroke.dart';
import '../../services/ocr_service.dart';
import '../theme/inklus_colors.dart';
import '../theme/tokens.dart';
import '../widgets/controller_selector.dart';
import '../widgets/dialogs.dart';
import '../study/math/math_sheet_screen.dart' show mathResultText;
import 'anchored_popover.dart';
import 'tool_popovers.dart';
import '../../l10n/l10n.dart';

/// Barra flotante de acciones para la selección del lazo (o para pegar).
///
/// Aparece junto a la selección (encima, o debajo si no cabe) y la sigue al
/// moverla; para pegar, arriba del lienzo. Ocupa todo el lienzo pero solo
/// recibe toques en la propia barra.
class SelectionBar extends StatelessWidget {
  const SelectionBar({
    super.key,
    required this.canvas,
    required this.presets,
    required this.onMessage,
    this.onGraphText,
  });

  final CanvasController canvas;
  final PenPresetsController presets;
  final ValueChanged<String> onMessage;

  /// Graficar lo escrito a mano (null = módulo de matemáticas apagado).
  final ValueChanged<String>? onGraphText;

  @override
  Widget build(BuildContext context) {
    return ControllerSelector<CanvasController, (int, int, bool, ToolType)>(
      listenable: canvas,
      selector: (c) =>
          (c.selectionCount, c.selectedStrokes.length, c.hasClipboard, c.tool),
      builder: (context, state) {
        final (count, strokeCount, hasClipboard, tool) = state;
        final pasteOnly =
            count == 0 &&
            hasClipboard &&
            (tool == ToolType.lasso || tool == ToolType.select);
        final visible = count > 0 || pasteOnly;
        return CustomSingleChildLayout(
          delegate: _BesideSelection(canvas),
          child: AnimatedSwitcher(
          duration: Motion.fast,
          child: !visible
              ? const SizedBox.shrink()
              : Material(
                  key: ValueKey(pasteOnly),
                  color: context.colors.surfaceContainerHigh,
                  elevation: Elevations.bar,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(Radii.pill),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.sm),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: pasteOnly
                          ? [
                              _Action(
                                icon: Icons.content_paste,
                                label: context.l10n.selPaste,
                                onTap: canvas.pasteStrokes,
                              ),
                            ]
                          : _selectionActions(context, count, strokeCount > 0),
                    ),
                  ),
                ),
          ),
        );
      },
    );
  }

  /// A la vista, lo de siempre; lo demás, en ⋮ y con su nombre.
  /// [hasStrokes]: color, grosor, figura y texto solo aplican a trazos.
  List<Widget> _selectionActions(BuildContext context, int count, bool hasStrokes) {
    final l = context.l10n;
    MenuItemButton item(IconData icon, String label, VoidCallback onTap, {bool close = true}) => MenuItemButton(
          leadingIcon: Icon(icon),
          closeOnActivate: close,
          onPressed: onTap,
          child: Text(label),
        );
    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.sm),
        child: Text('$count', style: context.text.labelLarge),
      ),
      _Action(icon: Icons.content_cut, label: l.selCut, onTap: canvas.cutSelectedStrokes),
      _Action(
        icon: Icons.copy,
        label: l.selCopy,
        onTap: () {
          canvas.copySelectedStrokes();
          onMessage(l.selCopied);
        },
      ),
      _Action(icon: Icons.copy_all_outlined, label: l.libDuplicate, onTap: canvas.duplicateSelectedStrokes),
      if (hasStrokes)
        Builder(
          builder: (anchor) => _Action(
            icon: Icons.palette_outlined,
            label: l.createColor,
            onTap: () => showAnchoredPopover<void>(
              context: context,
              anchorContext: anchor,
              builder: (_) => ColorGrid(canvas: canvas, presets: presets, onPick: canvas.recolorSelection),
            ),
          ),
        ),
      _Action(
        icon: Icons.delete_outline,
        label: l.libDelete,
        color: context.inklus.danger,
        onTap: canvas.deleteSelectedStrokes,
      ),
      MenuAnchor(
        menuChildren: [
          if (hasStrokes) ...[
            item(Icons.category_outlined, l.selStraighten, () {
              if (canvas.straightenSelection() == 0) onMessage(l.selStraightenNone);
            }),
            item(Icons.add, l.selThicker, () => canvas.scaleSelectionThickness(1.25), close: false),
            item(Icons.remove, l.selThinner, () => canvas.scaleSelectionThickness(0.8), close: false),
            if (OcrService.isSupported) ...[
              item(Icons.title, l.selToText, () => _convertToText(context)),
              if (onGraphText != null) ...[
                item(Icons.calculate_outlined, l.selCalculate, () => _calculate(context)),
                item(Icons.functions, l.selGraph, () => _graph(context)),
              ],
            ],
            const Divider(),
          ],
          item(Icons.style_outlined, canvas.hasPendingFlashcard ? l.cardSetBack : l.cardCreate,
              () => _flashcard(context)),
          item(Icons.link, l.selLink, () => _link(context)),
          item(Icons.close, l.selDeselect, canvas.clearLassoSelection),
        ],
        builder: (context, menu, _) => _Action(
          icon: Icons.more_vert,
          label: l.selMore,
          onTap: () => menu.isOpen ? menu.close() : menu.open(),
        ),
      ),
    ];
  }

  /// Tarjeta: la primera selección es la pregunta; luego se elige si la
  /// respuesta es otra zona (segunda selección) o no hace falta.
  Future<void> _flashcard(BuildContext context) async {
    if (canvas.flashcardFromSelection()) {
      onMessage(context.l10n.cardCreated);
      return;
    }
    final withBack = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(d.l10n.cardCreate),
        content: Text(d.l10n.cardAskBack),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: Text(d.l10n.cardNoBack)),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(d.l10n.cardPickBack)),
        ],
      ),
    );
    if (!context.mounted) return;
    if (withBack == true) {
      onMessage(context.l10n.cardPickBackHint);
    } else if (withBack == false) {
      canvas.finishFlashcardWithoutBack();
      onMessage(context.l10n.cardCreated);
    } else {
      canvas.cancelPendingFlashcard();
    }
  }

  /// Enlaza la selección con una página (número); vacío = quitar el enlace.
  Future<void> _link(BuildContext context) async {
    final text = await showTextPrompt(
      context,
      title: context.l10n.selLinkTitle(canvas.pageCount),
      hint: context.l10n.selLinkHint,
    );
    if (text == null) return;
    final n = int.tryParse(text.trim());
    canvas.linkSelectionTo(n == null ? null : n - 1);
  }

  /// Reconoce la fórmula escrita y la abre en el editor de gráficas.
  Future<void> _graph(BuildContext context) async {
    final l10n = context.l10n;
    try {
      final result = await OcrService.recognizeStrokes(canvas.selectedStrokes, sheetSize: canvas.sheetSize);
      if (!context.mounted) return;
      if (result.isEmpty) {
        onMessage(l10n.selNoText);
        return;
      }
      onGraphText!(result.text.replaceAll('\n', '; '));
    } catch (e) {
      onMessage(l10n.selRecognizeFailed('$e'));
    }
  }

  /// Reconoce la operación escrita, la resuelve y escribe el resultado a la
  /// derecha de la selección (se deshace como cualquier texto).
  Future<void> _calculate(BuildContext context) async {
    final l10n = context.l10n;
    try {
      final result = await OcrService.recognizeStrokes(canvas.selectedStrokes, sheetSize: canvas.sheetSize);
      if (!context.mounted) return;
      if (result.isEmpty) {
        onMessage(l10n.selNoText);
        return;
      }
      // La escritura reconocida se puede corregir antes de calcular.
      final text = await showTextPrompt(
        context,
        title: l10n.selCalculate,
        initialValue: result.text.replaceAll('\n', ' ').replaceAll(RegExp(r'\s*=\s*$'), ''),
        confirmLabel: l10n.selCalculate,
      );
      if (text == null || !context.mounted) return;
      final r = MathSheetEngine().line(text);
      final shown = mathResultText(l10n, r);
      if (r.kind == MathLineKind.error) {
        onMessage(shown);
        return;
      }
      final box = canvas.selectionBoundsAll;
      canvas.addTextItem(Offset(box.right + 16, box.center.dy - 16));
      final item = canvas.page.textItems.last;
      canvas.updateTextItem(item.copyWith(text: r.approx == null ? shown : '$shown ≈ ${r.approx}'));
      canvas.commitEditingText();
    } catch (e) {
      onMessage(l10n.selRecognizeFailed('$e'));
    }
  }

  Future<void> _convertToText(BuildContext context) async {
    final l10n = context.l10n;
    try {
      final result = await OcrService.recognizeStrokes(
        canvas.selectedStrokes,
        sheetSize: canvas.sheetSize,
      );
      if (!context.mounted) return;
      if (result.isEmpty) {
        onMessage(context.l10n.selNoText);
        return;
      }
      // Permitir corregir antes de sustituir la escritura.
      final text = await showTextPrompt(
        context,
        title: context.l10n.selToText,
        initialValue: result.text,
        confirmLabel: context.l10n.selConvert,
        multiline: true,
      );
      if (text != null) canvas.convertSelectionToText(text);
    } catch (e) {
      onMessage(l10n.selRecognizeFailed('$e'));
    }
  }
}

/// Coloca la barra junto a la selección. Se recoloca con cada cambio del
/// lienzo (solo layout: no reconstruye la barra).
class _BesideSelection extends SingleChildLayoutDelegate {
  _BesideSelection(this.canvas) : super(relayout: canvas);

  final CanvasController canvas;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size child) {
    const gap = Spacing.md;
    final maxX = size.width - child.width - Spacing.sm;
    final maxY = size.height - child.height - gap;
    if (!canvas.hasLassoSelection) return Offset((size.width - child.width) / 2, gap);
    final h = canvas.selectionHandles;
    final frame = Rect.fromPoints(canvas.worldToViewport(h.frame.topLeft, size), canvas.worldToViewport(h.frame.bottomRight, size));
    // Por encima del asa de girar; si no cabe, debajo del asa de escalar.
    final above = canvas.worldToViewport(h.rotate, size).dy - h.radius * canvas.scale - gap - child.height;
    final below = frame.bottom + h.radius * canvas.scale + gap;
    final y = above >= gap ? above : (below <= maxY ? below : gap);
    return Offset(
      (frame.center.dx - child.width / 2).clamp(Spacing.sm, maxX < Spacing.sm ? Spacing.sm : maxX),
      y.clamp(gap, maxY < gap ? gap : maxY),
    );
  }

  @override
  bool shouldRelayout(_BesideSelection old) => old.canvas != canvas;
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onTap,
    icon: Icon(icon, size: 22, color: color ?? context.colors.onSurface),
  );
}
