// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:math' show sqrt2;

import 'package:material_ui/material_ui.dart' hide Page;

import '../../constants.dart';
import '../../l10n/l10n.dart';
import '../../models/page.dart';
import '../../models/template.dart';
import '../canvas/world_painter.dart';
import '../theme/inklus_colors.dart';
import '../theme/tokens.dart';

/// Papeles que se pueden elegir, del más usado al más específico. **Única
/// lista**: la comparten crear cuaderno, nueva nota y la plantilla de página.
const kPapers = [
  TemplateType.blank,
  TemplateType.ruled,
  TemplateType.grid,
  TemplateType.dots,
  TemplateType.sheet,
  TemplateType.cornell,
  TemplateType.todo,
  TemplateType.weekly,
  TemplateType.monthly,
  TemplateType.planner,
  TemplateType.habit,
  TemplateType.music,
  TemplateType.millimeter,
  TemplateType.storyboard,
];

String paperName(AppLocalizations l, TemplateType t) => switch (t) {
      TemplateType.blank => l.createTplBlank,
      TemplateType.ruled => l.createTplRuled,
      TemplateType.grid => l.createTplGrid,
      TemplateType.dots => l.createTplDots,
      TemplateType.music => l.createTplMusic,
      TemplateType.cornell => l.createTplCornell,
      TemplateType.weekly => l.createTplWeekly,
      TemplateType.monthly => l.createTplMonthly,
      TemplateType.todo => l.createTplTodo,
      TemplateType.storyboard => l.createTplStoryboard,
      TemplateType.millimeter => l.createTplMillimeter,
      TemplateType.planner => l.createTplPlanner,
      TemplateType.habit => l.createTplHabit,
      _ => l.createTplSheet,
    };

/// La plantilla de [type] tal como la crea la app: los patrones pueden ser
/// lienzo infinito ([infinite]); las hojas con estructura siempre son fijas.
PageTemplate paperTemplate(TemplateType type, {required bool infinite}) => PageTemplate(
      type: type,
      infiniteFill: type == TemplateType.blank || (infinite && PageTemplate.supportsInfiniteToggle(type)),
    );

/// Un trozo del papel de verdad (el mismo pintor que el lienzo).
class PaperPreview extends StatelessWidget {
  const PaperPreview(this.type, {super.key});

  final TemplateType type;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _PaperPainter(type), size: Size.infinite);
}

class _PaperPainter extends CustomPainter {
  const _PaperPainter(this.type);

  final TemplateType type;

  @override
  void paint(Canvas canvas, Size size) {
    if (type == TemplateType.sheet) {
      // Una hoja suelta sobre la mesa: se distingue del lienzo en blanco.
      final r = Rect.fromCenter(
          center: size.center(Offset.zero), width: size.width * 0.66, height: size.width * 0.66 * sqrt2);
      canvas
        ..drawRect(Offset.zero & size, Paint()..color = kDeskColorLight)
        ..drawRect(r.shift(const Offset(2, 3)), Paint()..color = Colors.black26)
        ..drawRect(r, Paint()..color = kPaperColorLight);
      return;
    }
    final page = Page.blank()..template = PageTemplate(type: type);
    final sheet = page.template.sheetSize;
    // Las hojas con estructura se ven enteras; los patrones, de cerca.
    final whole = kStructuredTemplates.contains(type);
    final scale = size.width / (whole ? sheet.width : 420);
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = kPaperColorLight)
      ..scale(scale)
      ..translate(size.width / scale / 2, whole ? sheet.height / 2 : size.height / scale / 2);
    if (type != TemplateType.blank) {
      paintWorld(
        canvas,
        visibleWorldRect:
            Rect.fromCenter(center: Offset.zero, width: size.width / scale, height: size.height / scale),
        page: page,
        sheetSize: sheet,
        imageCache: const {},
        viewScale: scale,
        paintDesk: false,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PaperPainter old) => old.type != type;
}

/// Tarjeta seleccionable: contenido arriba y nombre debajo.
class PickTile extends StatelessWidget {
  const PickTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
    this.width = 84,
    this.height = 104,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: InkWell(
          onTap: onTap,
          borderRadius: Radii.mdAll,
          child: SizedBox(
            width: width,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: Motion.fast,
                  height: height,
                  foregroundDecoration: BoxDecoration(
                    borderRadius: Radii.mdAll,
                    border: Border.all(
                      color: selected ? context.colors.primary : context.colors.outlineVariant,
                      width: selected ? 3 : 1,
                    ),
                  ),
                  child: ClipRRect(borderRadius: Radii.mdAll, child: SizedBox.expand(child: child)),
                ),
                const SizedBox(height: Spacing.xs),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: selected ? context.inklus.marker : null,
                    borderRadius: Radii.smAll,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.xs, vertical: Spacing.xxs),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.labelMedium?.copyWith(color: selected ? context.inklus.onMarker : null),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

/// Todos los papeles, con su dibujo.
class PaperPicker extends StatelessWidget {
  const PaperPicker({super.key, required this.selected, required this.onSelect, this.trailing = const []});

  final TemplateType selected;
  final ValueChanged<TemplateType> onSelect;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: Spacing.md,
        runSpacing: Spacing.md,
        children: [
          for (final t in kPapers)
            PickTile(
              label: paperName(context.l10n, t),
              selected: t == selected,
              onTap: () => onSelect(t),
              child: PaperPreview(t),
            ),
          ...trailing,
        ],
      );
}
