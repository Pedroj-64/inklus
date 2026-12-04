// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../logic/graph_plot.dart';
import '../../../models/graph_spec.dart';

/// Colores con que se pinta una gráfica (los da el tema o, al exportar, el
/// papel claro).
class GraphColors {
  const GraphColors({required this.background, required this.grid, required this.axis, required this.label});

  final Color background;
  final Color grid;
  final Color axis;
  final Color label;

  /// Papel claro: para imágenes que se pegan en una página.
  static const paper = GraphColors(
    background: Color(0xFFFFFFFF),
    grid: Color(0xFFE3E6EA),
    axis: Color(0xFF495057),
    label: Color(0xFF6B7280),
  );

  factory GraphColors.of(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return GraphColors(
      background: c.surface,
      grid: c.outlineVariant.withValues(alpha: 0.6),
      axis: c.onSurfaceVariant,
      label: c.onSurfaceVariant,
    );
  }
}

/// Pinta [plot] de [spec] en [rect]. Lo comparten la vista, el editor y la
/// imagen que se inserta en una página (lo que ves = lo que se pega).
void paintGraph(Canvas canvas, Rect rect, GraphSpec spec, PlotResult plot, GraphColors colors,
    {double strokeWidth = 2.5}) {
  canvas.save();
  canvas.clipRect(rect);
  canvas.drawRect(rect, Paint()..color = colors.background);
  final sx = rect.width / (spec.xMax - spec.xMin);
  final sy = rect.height / (spec.yMax - spec.yMin);
  Offset map(Offset p) => Offset(rect.left + (p.dx - spec.xMin) * sx, rect.bottom - (p.dy - spec.yMin) * sy);

  // Cuadrícula y números.
  final stepX = niceStep(spec.xMax - spec.xMin, target: (rect.width / 80).clamp(3, 16).round());
  final stepY = niceStep(spec.yMax - spec.yMin, target: (rect.height / 60).clamp(3, 16).round());
  final gridPaint = Paint()
    ..color = colors.grid
    ..strokeWidth = 1;
  final axisPaint = Paint()
    ..color = colors.axis
    ..strokeWidth = 1.5;
  final x0 = map(Offset.zero);
  final labelStyle = TextStyle(color: colors.label, fontSize: 11);
  void label(String text, Offset at, {bool alignRight = false}) {
    final tp = TextPainter(text: TextSpan(text: text, style: labelStyle), textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(canvas, alignRight ? at - Offset(tp.width, 0) : at);
  }

  String fmt(double v) {
    if (v.abs() < 1e-9) return '0';
    final s = v.abs() >= 1000 || v.abs() < 0.01 ? v.toStringAsExponential(0) : v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2);
    return s.replaceAll(RegExp(r'\.?0+$'), '').replaceAll('-', '−');
  }

  final axisY = x0.dy.clamp(rect.top + 2, rect.bottom - 16);
  final axisX = x0.dx.clamp(rect.left + 2, rect.right - 2);
  for (var x = (spec.xMin / stepX).ceil() * stepX; x <= spec.xMax; x += stepX) {
    final px = map(Offset(x, 0)).dx;
    if (spec.grid) canvas.drawLine(Offset(px, rect.top), Offset(px, rect.bottom), gridPaint);
    if (x.abs() > stepX / 2) label(fmt(x), Offset(px + 3, axisY + 2));
  }
  for (var y = (spec.yMin / stepY).ceil() * stepY; y <= spec.yMax; y += stepY) {
    final py = map(Offset(0, y)).dy;
    if (spec.grid) canvas.drawLine(Offset(rect.left, py), Offset(rect.right, py), gridPaint);
    if (y.abs() > stepY / 2) label(fmt(y), Offset(axisX - 4, py - 14), alignRight: axisX > rect.left + 30);
  }
  canvas.drawLine(Offset(rect.left, x0.dy), Offset(rect.right, x0.dy), axisPaint);
  canvas.drawLine(Offset(x0.dx, rect.top), Offset(x0.dx, rect.bottom), axisPaint);

  // Regiones, luego curvas encima.
  for (final c in plot.curves) {
    if (c.region.isEmpty) continue;
    final fill = Paint()..color = Color(c.color).withValues(alpha: 0.16);
    final path = Path();
    for (final r in c.region) {
      path.addRect(Rect.fromPoints(map(r.topLeft), map(r.bottomRight)).inflate(0.3));
    }
    canvas.drawPath(path, fill);
  }
  for (final c in plot.curves) {
    final paint = Paint()
      ..color = Color(c.color)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    for (final line in c.polylines) {
      final first = map(line.first);
      path.moveTo(first.dx, first.dy);
      for (final p in line.skip(1)) {
        final q = map(p);
        path.lineTo(q.dx, q.dy);
      }
    }
    for (final (a, b) in c.segments) {
      final p = map(a), q = map(b);
      path
        ..moveTo(p.dx, p.dy)
        ..lineTo(q.dx, q.dy);
    }
    if (c.dashed) {
      for (final m in path.computeMetrics()) {
        for (var d = 0.0; d < m.length; d += 12) {
          canvas.drawPath(m.extractPath(d, math.min(d + 7, m.length)), paint);
        }
      }
    } else {
      canvas.drawPath(path, paint);
    }
  }
  canvas.restore();
}

/// PNG de la gráfica sobre papel claro (para pegarla en una página).
Future<Uint8List> renderGraphPng(GraphSpec spec, {double width = 900, double height = 600}) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  final rect = Rect.fromLTWH(0, 0, width, height);
  final plot = plotGraph(spec, samples: 900, grid: 140);
  paintGraph(canvas, rect, spec, plot, GraphColors.paper, strokeWidth: 3.5);
  // Fórmulas en la esquina, para que la imagen se entienda sola.
  var y = 10.0;
  for (final e in spec.exprs) {
    if (e.text.trim().isEmpty) continue;
    final tp = TextPainter(
      text: TextSpan(
          text: e.text,
          style: TextStyle(color: Color(e.color), fontSize: 22, fontWeight: FontWeight.w600)),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width - 24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(8, y - 2, tp.width + 16, tp.height + 4), const Radius.circular(6)),
      Paint()..color = const Color(0xE6FFFFFF),
    );
    tp.paint(canvas, Offset(16, y));
    y += tp.height + 8;
  }
  final image = await rec.endRecording().toImage(width.round(), height.round());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

/// Gráfica de solo lectura (en un documento). El cálculo se cachea mientras
/// la especificación no cambie.
class GraphView extends StatefulWidget {
  const GraphView({super.key, required this.spec, this.height = 300});

  final GraphSpec spec;
  final double height;

  @override
  State<GraphView> createState() => _GraphViewState();
}

class _GraphViewState extends State<GraphView> {
  String? _key;
  PlotResult? _plot;

  PlotResult get plot {
    final key = widget.spec.toJson().toString();
    if (key != _key) {
      _key = key;
      _plot = plotGraph(widget.spec);
    }
    return _plot!;
  }

  @override
  Widget build(BuildContext context) {
    final colors = GraphColors.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: widget.height,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: GraphPainter(widget.spec, plot, colors),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class GraphPainter extends CustomPainter {
  GraphPainter(this.spec, this.plot, this.colors);

  final GraphSpec spec;
  final PlotResult plot;
  final GraphColors colors;

  @override
  void paint(Canvas canvas, Size size) => paintGraph(canvas, Offset.zero & size, spec, plot, colors);

  @override
  bool shouldRepaint(GraphPainter old) => old.plot != plot || old.colors.background != colors.background;
}
