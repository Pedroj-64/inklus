// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:math' as math;
import 'dart:ui';

import '../models/graph_spec.dart';
import 'math_expr.dart';

/// Por qué una expresión no se dibuja.
enum PlotIssue {
  /// No se entiende lo escrito.
  unreadable,

  /// Es de tres dimensiones (z = f(x, y)): aquí solo se dibuja el plano.
  threeD,
}

/// Lo que se dibuja de una expresión, en coordenadas de la gráfica.
class PlotCurve {
  PlotCurve(this.exprIndex, this.color);

  final int exprIndex;
  final int color;

  /// Tramos continuos de la curva (se cortan en asíntotas y huecos).
  final List<List<Offset>> polylines = [];

  /// Segmentos sueltos (curvas implícitas: circunferencias, cónicas…).
  final List<(Offset, Offset)> segments = [];

  /// Celdas que cumplen una desigualdad (se sombrean).
  final List<Rect> region = [];

  /// Si es una desigualdad estricta, la frontera va discontinua.
  bool dashed = false;
}

/// Resultado de calcular una gráfica.
class PlotResult {
  PlotResult(this.curves, this.issues, this.parameters);

  final List<PlotCurve> curves;

  /// Un problema por expresión (null = se dibuja).
  final List<PlotIssue?> issues;

  /// Letras libres que se ajustan con deslizadores, en orden.
  final List<String> parameters;
}

/// Calcula lo que se dibuja de [spec] en su ventana. Puro: los tests lo usan
/// sin pantalla. [samples] es la resolución horizontal de las curvas.
PlotResult plotGraph(GraphSpec spec, {int samples = 480, int grid = 96}) {
  final texts = [for (final e in spec.exprs) e.text.trim()];
  // Primera lectura: qué nombres de función hay para que otras los llamen.
  final first = [for (final t in texts) t.isEmpty ? null : parseRelation(t)];
  final callable = <String>{
    for (final r in first)
      if (r != null && r.kind == RelationKind.explicit && r.name != null) r.name!,
  };
  final relations = [
    for (final t in texts) t.isEmpty ? null : parseRelation(t, functions: callable),
  ];
  final definitions = <String, FunctionDef>{
    for (final r in relations)
      if (r != null && r.kind == RelationKind.explicit && r.name != null)
        r.name!: FunctionDef(r.inputs, r.expr),
  };
  final program = Program(definitions);
  final issues = <PlotIssue?>[];
  final compiled = <(Relation, Compiled, int, int)?>[];
  final params = <String>{};
  for (final r in relations) {
    if (r == null) {
      issues.add(texts[issues.length].isEmpty ? null : PlotIssue.unreadable);
      compiled.add(null);
      continue;
    }
    if (r.kind == RelationKind.explicit && (r.inputs.length > 1 || r.output == 'z')) {
      issues.add(PlotIssue.threeD);
      compiled.add(null);
      continue;
    }
    try {
      final variable = switch (r.kind) {
        RelationKind.explicit => r.inputs.first,
        RelationKind.inverse => 'y',
        RelationKind.implicit => 'x',
      };
      final f = program.compile(r.expr, variable: variable);
      final other = r.kind == RelationKind.implicit ? program.slot('y') : -1;
      compiled.add((r, f, program.slot(variable), other));
      final free = freeVariables(r.expr, const {});
      params.addAll(switch (r.kind) {
        RelationKind.explicit => free.difference(r.inputs.toSet()),
        _ => r.parameters(),
      });
      issues.add(null);
    } on FormatException {
      issues.add(PlotIssue.unreadable);
      compiled.add(null);
    }
  }
  params.removeAll(const {'x', 'y', 'z'});
  final parameters = params.toList()..sort();
  for (final p in parameters) {
    program.set(p, spec.params[p] ?? 1);
  }

  final curves = <PlotCurve>[];
  final w = spec.xMax - spec.xMin, h = spec.yMax - spec.yMin;
  for (var k = 0; k < compiled.length; k++) {
    final c = compiled[k];
    if (c == null) continue;
    final (r, f, slot, otherSlot) = c;
    final curve = PlotCurve(k, spec.exprs[k].color)..dashed = r.strict;
    double eval(double v) {
      program.refuel(200000);
      program.env[slot] = v;
      return f(program.env);
    }

    switch (r.kind) {
      case RelationKind.explicit:
      case RelationKind.inverse:
        final sideways = r.kind == RelationKind.inverse;
        final lo = sideways ? spec.yMin : spec.xMin;
        final span = sideways ? h : w;
        final range = sideways ? w : h;
        var line = <Offset>[];
        double? prev;
        double prevT = lo;
        for (var i = 0; i <= samples; i++) {
          final t = lo + span * i / samples;
          final v = eval(t);
          // Asíntota: cambia de signo y en medio el valor se dispara (en una
          // curva continua, el punto medio queda entre los extremos).
          var jump = false;
          if (prev != null && v.isFinite && (prev < 0) != (v < 0)) {
            final mid = eval((prevT + t) / 2);
            jump = !mid.isFinite || mid.abs() > math.max(prev.abs(), v.abs());
          }
          prevT = t;
          if (!v.isFinite || jump) {
            if (line.length > 1) curve.polylines.add(line);
            line = [];
            prev = v.isFinite ? v : null;
            if (!v.isFinite) continue;
          }
          // Se recorta muy por fuera de la ventana para no dibujar al infinito.
          final clamped = v.clamp(
              (sideways ? spec.xMin : spec.yMin) - range * 2,
              (sideways ? spec.xMax : spec.yMax) + range * 2);
          line.add(sideways ? Offset(clamped, t) : Offset(t, clamped));
          prev = v;
        }
        if (line.length > 1) curve.polylines.add(line);
        if (r.isInequality) {
          // Sombrear: compara la variable de salida con la curva.
          final cols = grid, rows = (grid * h / w).round().clamp(8, grid * 2);
          final cw = w / cols, ch = h / rows;
          for (var i = 0; i < cols; i++) {
            final x = spec.xMin + cw * (i + .5);
            for (var j = 0; j < rows; j++) {
              final y = spec.yMin + ch * (j + .5);
              final v = eval(sideways ? y : x);
              if (!v.isFinite) continue;
              final lhs = sideways ? x : y;
              if (_holds(r.comparison, lhs - v)) {
                curve.region.add(Rect.fromLTWH(spec.xMin + cw * i, spec.yMin + ch * j, cw, ch));
              }
            }
          }
        }
      case RelationKind.implicit:
        final cols = grid * 2, rows = (cols * h / w).round().clamp(16, cols * 2);
        final cw = w / cols, ch = h / rows;
        // Valores en los vértices de la rejilla.
        final values = List.generate(cols + 1, (_) => List<double>.filled(rows + 1, double.nan));
        for (var i = 0; i <= cols; i++) {
          for (var j = 0; j <= rows; j++) {
            program.refuel(200000);
            program.env[slot] = spec.xMin + cw * i;
            program.env[otherSlot] = spec.yMin + ch * j;
            values[i][j] = f(program.env);
          }
        }
        for (var i = 0; i < cols; i++) {
          for (var j = 0; j < rows; j++) {
            final x0 = spec.xMin + cw * i, y0 = spec.yMin + ch * j;
            final a = values[i][j], b = values[i + 1][j], cc = values[i + 1][j + 1], d = values[i][j + 1];
            if (r.isInequality) {
              final m = (a + b + cc + d) / 4;
              if (m.isFinite && _holds(r.comparison, m)) {
                curve.region.add(Rect.fromLTWH(x0, y0, cw, ch));
              }
            }
            _march(curve.segments, x0, y0, cw, ch, a, b, cc, d, range: (h + w));
          }
        }
    }
    curves.add(curve);
  }
  return PlotResult(curves, issues, parameters);
}

bool _holds(String comparison, double diff) => switch (comparison) {
      '<' => diff < 0,
      '<=' => diff <= 0,
      '>' => diff > 0,
      '>=' => diff >= 0,
      _ => false,
    };

/// Cuadrado de marcha: los cortes con cero de la celda (a=abajo-izq.,
/// b=abajo-der., c=arriba-der., d=arriba-izq.) unidos en segmentos.
void _march(List<(Offset, Offset)> out, double x0, double y0, double cw, double ch, double a,
    double b, double c, double d, {required double range}) {
  if (!(a.isFinite && b.isFinite && c.isFinite && d.isFinite)) return;
  // Un salto enorme de signo (polo, como 1/x) no es una curva.
  final big = [a, b, c, d].map((v) => v.abs()).reduce(math.max);
  if (big > 1e6) return;
  Offset lerp(Offset p, Offset q, double vp, double vq) {
    final t = vp / (vp - vq);
    return Offset(p.dx + (q.dx - p.dx) * t, p.dy + (q.dy - p.dy) * t);
  }

  final pa = Offset(x0, y0), pb = Offset(x0 + cw, y0), pc = Offset(x0 + cw, y0 + ch), pd = Offset(x0, y0 + ch);
  final cuts = <Offset>[
    if ((a > 0) != (b > 0)) lerp(pa, pb, a, b),
    if ((b > 0) != (c > 0)) lerp(pb, pc, b, c),
    if ((c > 0) != (d > 0)) lerp(pc, pd, c, d),
    if ((d > 0) != (a > 0)) lerp(pd, pa, d, a),
  ];
  if (cuts.length == 2) {
    out.add((cuts[0], cuts[1]));
  } else if (cuts.length == 4) {
    out
      ..add((cuts[0], cuts[1]))
      ..add((cuts[2], cuts[3]));
  }
}

/// Paso "bonito" de la cuadrícula (1, 2 o 5 por potencia de 10) para que
/// haya unas [target] divisiones en [span].
double niceStep(double span, {int target = 10}) {
  if (!(span > 0) || !span.isFinite) return 1;
  final raw = span / target;
  final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  final n = raw / mag;
  final step = n < 1.5 ? 1 : (n < 3.5 ? 2 : (n < 7.5 ? 5 : 10));
  return step * mag;
}

/// Evalúa una expresión sin variables (calculadora). Null si no se puede.
double? evaluateConstant(String text) {
  final r = parseRelation(text);
  if (r == null || r.kind != RelationKind.explicit) return null;
  if (freeVariables(r.expr, const {}).isNotEmpty) return null;
  try {
    final p = Program(const {});
    final f = p.compile(r.expr);
    p.refuel();
    final v = f(p.env);
    return v.isFinite ? v : null;
  } on FormatException {
    return null;
  }
}
