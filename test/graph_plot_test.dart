// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:flutter_test/flutter_test.dart';
import 'package:inklus/logic/graph_plot.dart';
import 'package:inklus/models/graph_spec.dart';

void main() {
  test('una parábola se dibuja y pasa por el origen', () {
    final r = plotGraph(GraphSpec(exprs: [GraphExpr('y = x^2')]), samples: 200);
    expect(r.issues, [null]);
    final pts = r.curves.single.polylines.expand((l) => l).toList();
    final near = pts.where((p) => p.dx.abs() < 0.11).toList();
    expect(near.any((p) => p.dy.abs() < 0.02), isTrue);
  });

  test('1/x se corta en la asíntota', () {
    final r = plotGraph(GraphSpec(exprs: [GraphExpr('f(x) = 1/x')]), samples: 201);
    expect(r.curves.single.polylines.length, greaterThanOrEqualTo(2));
  });

  test('circunferencia implícita y parámetros', () {
    final r = plotGraph(GraphSpec(exprs: [GraphExpr('x^2 + y^2 = a^2')], params: {'a': 3}));
    expect(r.parameters, ['a']);
    final segs = r.curves.single.segments;
    expect(segs, isNotEmpty);
    for (final (p, _) in segs) {
      expect((p.distance - 3).abs(), lessThan(0.2));
    }
  });

  test('desigualdad sombrea una región', () {
    final r = plotGraph(GraphSpec(exprs: [GraphExpr('y < x')]));
    expect(r.curves.single.region, isNotEmpty);
    expect(r.curves.single.dashed, isTrue);
  });

  test('funciones con nombre se llaman entre sí; lo ilegible se avisa', () {
    final r = plotGraph(GraphSpec(exprs: [
      GraphExpr('f(x) = sin(x)'),
      GraphExpr('g(x) = 2 f(x)'),
      GraphExpr('y = )('),
      GraphExpr('z = x + y'),
    ]));
    expect(r.issues, [null, null, PlotIssue.unreadable, PlotIssue.threeD]);
  });

  test('calculadora y paso de la cuadrícula', () {
    expect(evaluateConstant('2 + 3*4'), 14);
    expect(evaluateConstant('sqrt(16)'), 4);
    expect(evaluateConstant('x + 1'), isNull);
    expect(niceStep(20), 2);
    expect(niceStep(7), 0.5);
  });

  test('la gráfica se guarda y se lee igual', () {
    final s = GraphSpec(exprs: [GraphExpr('y = a x', color: 0xFF000000)], params: {'a': 2}, xMin: -1, xMax: 1);
    final back = GraphSpec.fromJson(s.toJson());
    expect(back.exprs.single.text, 'y = a x');
    expect(back.params['a'], 2);
    expect(back.xMin, -1);
  });
}
