// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../logic/graph_plot.dart' show niceStep;
import '../../../logic/sheet_formula.dart';
import '../../../models/sheet_body.dart';

/// Datos de un gráfico leídos de su rango: etiquetas (primera columna) y una
/// serie por cada columna siguiente. Si la primera fila no son números, son
/// los nombres de las series.
class ChartData {
  ChartData(this.labels, this.series, this.names);
  final List<String> labels;
  final List<List<double>> series;
  final List<String> names;

  static ChartData read(SheetEngine engine, String range) {
    final r = parseRange(range);
    if (r == null) return ChartData(const [], const [], const []);
    final ((r0, c0), (r1, c1)) = r;
    bool isNum(int row, int col) => engine.valueAt(row, col) is NumberValue;
    final header = c1 > c0 && !List.generate(c1 - c0, (k) => isNum(r0, c0 + 1 + k)).any((x) => x);
    final firstRow = header ? r0 + 1 : r0;
    final labelCol = c1 > c0;
    final labels = <String>[
      for (var row = firstRow; row <= r1; row++) labelCol ? engine.display(row, c0) : '${row + 1}',
    ];
    final seriesCols = labelCol ? [for (var c = c0 + 1; c <= c1; c++) c] : [c0];
    return ChartData(
      labels,
      [
        for (final c in seriesCols)
          [
            for (var row = firstRow; row <= r1; row++)
              switch (engine.valueAt(row, c)) {
                NumberValue(:final value) => value,
                _ => 0,
              },
          ],
      ],
      [for (final c in seriesCols) header ? engine.display(r0, c) : columnName(c)],
    );
  }
}

const kChartColors = [
  Color(0xFF3B6FF6),
  Color(0xFFE8590C),
  Color(0xFF2F9E44),
  Color(0xFF7048E8),
  Color(0xFFD6336C),
  Color(0xFF0CA678),
  Color(0xFFF5A623),
  Color(0xFF495057),
];

class SheetChartPainter extends CustomPainter {
  SheetChartPainter(this.data, this.type, {required this.text, required this.grid, this.font});

  final ChartData data;
  final ChartType type;
  final Color text;
  final Color grid;

  /// Estilo base del tema (fuente de la app).
  final TextStyle? font;

  @override
  void paint(Canvas canvas, Size size) {
    if (data.series.isEmpty || data.labels.isEmpty) return;
    final style = (font ?? const TextStyle()).copyWith(color: text, fontSize: 12);
    TextPainter tp(String s, {double? max}) =>
        TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr, maxLines: 1, ellipsis: '…')
          ..layout(maxWidth: max ?? 80);

    if (type == ChartType.pie) {
      final values = data.series.first.map((v) => math.max(v, 0.0)).toList();
      final total = values.fold(0.0, (s, v) => s + v);
      if (total <= 0) return;
      final legendW = math.min(140.0, size.width * 0.4);
      final r = math.min(size.width - legendW - 16, size.height) / 2 - 4;
      final center = Offset(r + 4, size.height / 2);
      var a = -math.pi / 2;
      for (var i = 0; i < values.length; i++) {
        final sweep = values[i] / total * math.pi * 2;
        canvas.drawArc(Rect.fromCircle(center: center, radius: r), a, sweep, true,
            Paint()..color = kChartColors[i % kChartColors.length]);
        a += sweep;
      }
      var y = 4.0;
      for (var i = 0; i < data.labels.length && y < size.height - 14; i++) {
        canvas.drawCircle(Offset(center.dx + r + 18, y + 7), 5, Paint()..color = kChartColors[i % kChartColors.length]);
        final pct = (values[i] / total * 100).toStringAsFixed(0);
        tp('${data.labels[i]} · $pct%', max: legendW).paint(canvas, Offset(center.dx + r + 28, y));
        y += 18;
      }
      return;
    }

    final all = data.series.expand((s) => s).toList();
    var lo = math.min(0.0, all.reduce(math.min));
    var hi = math.max(0.0, all.reduce(math.max));
    if (hi == lo) hi = lo + 1;
    final step = niceStep(hi - lo, target: 5);
    lo = (lo / step).floor() * step;
    hi = (hi / step).ceil() * step;
    const left = 44.0, bottom = 22.0, top = 8.0;
    final legend = data.series.length > 1 ? 18.0 : 0.0;
    final plot = Rect.fromLTRB(left, top + legend, size.width - 8, size.height - bottom);
    double yOf(double v) => plot.bottom - (v - lo) / (hi - lo) * plot.height;
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var v = lo; v <= hi + step / 2; v += step) {
      final y = yOf(v);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
      final t = tp(formatNumber(double.parse(v.toStringAsPrecision(8))), max: left - 6);
      t.paint(canvas, Offset(left - 6 - t.width, y - t.height / 2));
    }
    final n = data.labels.length;
    final slot = plot.width / n;
    final labelEvery = (n * 50 / plot.width).ceil().clamp(1, n);
    for (var i = 0; i < n; i += labelEvery) {
      final t = tp(data.labels[i], max: slot * labelEvery - 2);
      t.paint(canvas, Offset(plot.left + slot * (i + .5) - t.width / 2, plot.bottom + 4));
    }
    for (var s = 0; s < data.series.length; s++) {
      final color = kChartColors[s % kChartColors.length];
      final values = data.series[s];
      if (type == ChartType.bar) {
        final bw = slot * 0.8 / data.series.length;
        for (var i = 0; i < n; i++) {
          final x = plot.left + slot * i + slot * 0.1 + bw * s;
          final y0 = yOf(0), y1 = yOf(values[i]);
          canvas.drawRRect(
            RRect.fromRectAndCorners(Rect.fromLTRB(x, math.min(y0, y1), x + bw - 1, math.max(y0, y1)),
                topLeft: const Radius.circular(3), topRight: const Radius.circular(3)),
            Paint()..color = color,
          );
        }
      } else {
        final path = Path();
        for (var i = 0; i < n; i++) {
          final p = Offset(plot.left + slot * (i + .5), yOf(values[i]));
          i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
          canvas.drawCircle(p, 3, Paint()..color = color);
        }
        canvas.drawPath(
            path,
            Paint()
              ..color = color
              ..strokeWidth = 2.5
              ..style = PaintingStyle.stroke);
      }
      if (legend > 0) {
        final x = left + s * 110.0;
        canvas.drawCircle(Offset(x + 5, 9), 5, Paint()..color = color);
        tp(data.names[s], max: 96).paint(canvas, Offset(x + 14, 2));
      }
    }
    canvas.drawLine(Offset(plot.left, yOf(0)), Offset(plot.right, yOf(0)),
        Paint()
          ..color = text
          ..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(SheetChartPainter old) => true;
}
