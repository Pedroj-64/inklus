// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../models/stroke.dart';
import '../theme/inklus_colors.dart';

/// Lo que hace que Inklus parezca una libreta y no un panel: títulos a mano
/// subrayados con marcatextos, papel cuadriculado y plumas de verdad.

/// Título escrito a mano con una pasada de marcatextos debajo.
class HandTitle extends StatelessWidget {
  const HandTitle(this.text, {super.key, this.style, this.textAlign});

  final String text;

  /// Por defecto `headlineMedium` (ya es la letra manuscrita del tema).
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _MarkerPainter(context.inklus.marker.withValues(alpha: context.isDark ? 0.4 : 0.85)),
        child: Padding(
          padding: const EdgeInsets.only(right: 10),
          child: Text(
            text,
            style: style ?? context.text.headlineMedium,
            textAlign: textAlign,
            textWidthBasis: TextWidthBasis.longestLine, // el subrayado mide lo que el texto
          ),
        ),
      );
}

class _MarkerPainter extends CustomPainter {
  const _MarkerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Alto fijo: el subrayado es de un marcatextos, no crece con el título.
    final h = min(13.0, size.height * 0.3);
    final y = size.height - h - 2;
    final w = size.width;
    canvas.drawPath(
      Path()
        ..moveTo(-5, y + h * 0.35)
        ..quadraticBezierTo(w * 0.4, y - h * 0.12, w + 2, y + h * 0.05)
        ..lineTo(w - 3, y + h * 0.85)
        ..quadraticBezierTo(w * 0.5, y + h * 0.75, -2, y + h * 1.1)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_MarkerPainter old) => old.color != color;
}

/// Papel cuadriculado de fondo.
class GraphPaper extends StatelessWidget {
  const GraphPaper({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: context.colors.surface),
          RepaintBoundary(
            child: CustomPaint(
              painter: _GridPainter(context.colors.primary.withValues(alpha: context.isDark ? 0.10 : 0.09)),
            ),
          ),
          child,
        ],
      );
}

class _GridPainter extends CustomPainter {
  const _GridPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const step = 24.0;
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (var y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.color != color;
}

/// Pluma dibujada, de pie y con la punta hacia arriba, como en un estuche:
/// la forma dice qué herramienta es y la tinta, su color.
class PenPainter extends CustomPainter {
  const PenPainter({required this.tool, required this.ink, required this.size, required this.raised});

  final ToolType tool;
  final Color ink;

  /// Grosor del trazo: la banda de color crece con él.
  final double size;

  /// La que se está usando sobresale.
  final bool raised;

  // Cuerpo de las plumas: son objetos, no interfaz (igual en claro y oscuro).
  static const _barrel = Color(0xFFF4F6FF);
  static const _shade = Color(0xFFC9D2F0);
  static const _wood = Color(0xFFF0C99A);
  static const _metal = Color(0xFFD5DBEA);

  @override
  void paint(Canvas canvas, Size s) {
    final wide = tool == ToolType.highlighter || tool == ToolType.marker;
    final half = wide ? 10.0 : 7.5;
    final cx = s.width / 2;
    final tip = raised ? 4.0 : 13.0;
    final neck = tip + (wide ? 11 : 16);
    canvas.save();
    canvas.clipRect(Offset.zero & s);

    final inkPaint = Paint()..color = ink.withValues(alpha: 1);
    // Filo claro: una tinta negra o azul se distingue sobre la barra oscura.
    final edge = Paint()
      ..color = _barrel
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;
    void part(Path path, Paint fill) => canvas.drawPath(path, fill);
    Path cone(double topHalf, double top, double bottomHalf, double bottom) => Path()
      ..moveTo(cx - topHalf, top)
      ..lineTo(cx + topHalf, top)
      ..lineTo(cx + bottomHalf, bottom)
      ..lineTo(cx - bottomHalf, bottom)
      ..close();

    switch (tool) {
      case ToolType.highlighter || ToolType.marker: // punta biselada
        final chisel = Path()
          ..moveTo(cx - 5, tip + 5)
          ..lineTo(cx + 5, tip)
          ..lineTo(cx + 5, neck)
          ..lineTo(cx - 5, neck)
          ..close();
        canvas.drawPath(chisel, edge);
        part(chisel, inkPaint);
      case ToolType.pencil: // madera y mina
        part(cone(1.5, tip, half, neck), Paint()..color = _wood);
        part(cone(0.8, tip, 3.2, tip + 6), inkPaint);
      case ToolType.calligraphy: // plumilla con ranura
        final nib = Path()
          ..moveTo(cx, tip)
          ..quadraticBezierTo(cx + 7, tip + 8, cx + 5, neck)
          ..lineTo(cx - 5, neck)
          ..quadraticBezierTo(cx - 7, tip + 8, cx, tip)
          ..close();
        canvas.drawPath(nib, edge);
        part(nib, inkPaint);
        canvas.drawLine(Offset(cx, tip + 2), Offset(cx, tip + 10), Paint()..color = _barrel);
      case ToolType.brush: // cerdas
        final hair = Path()
          ..moveTo(cx + 1, tip)
          ..quadraticBezierTo(cx + 8, tip + 10, cx + 5, neck)
          ..lineTo(cx - 5, neck)
          ..quadraticBezierTo(cx - 6, tip + 9, cx + 1, tip)
          ..close();
        canvas.drawPath(hair, edge);
        part(hair, inkPaint);
      default: // bolígrafo: cono metálico y bola de tinta
        part(cone(2, tip + 4, half - 1, neck), Paint()..color = _metal);
        canvas.drawCircle(Offset(cx, tip + 3), 3, edge);
        canvas.drawCircle(Offset(cx, tip + 3), 3, inkPaint);
    }

    final body = Rect.fromLTRB(cx - half, neck, cx + half, s.height);
    canvas.drawRect(body, Paint()..color = tool == ToolType.pencil ? ink.withValues(alpha: 1) : _barrel);
    canvas.drawRect(
      Rect.fromLTRB(cx + half * 0.35, neck, cx + half, s.height),
      Paint()..color = tool == ToolType.pencil ? Colors.white24 : _shade,
    );
    if (tool == ToolType.pencil) canvas.drawRect(body, edge..strokeWidth = 1);
    canvas.drawRect(Rect.fromLTWH(cx - half, neck + 4, half * 2, (3 + size * 0.35).clamp(4.0, 9.0)), inkPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PenPainter old) =>
      old.tool != tool || old.ink != ink || old.size != size || old.raised != raised;
}
