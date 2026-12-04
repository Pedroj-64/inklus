import 'package:flutter_test/flutter_test.dart';
import 'package:inklus/logic/math_expr.dart';
import 'package:inklus/logic/math_sheet.dart';
import 'package:inklus/logic/symbolic.dart';

String _one(String line, [List<String> before = const []]) {
  final e = MathSheetEngine();
  final rs = e.run([...before, line]);
  final r = rs.last;
  return r.kind == MathLineKind.error ? 'error:${r.error!.name}' : r.text;
}

Expr _p(String s) => parseRelation(s)!.expr;

void main() {
  group('aritmética', () {
    test('básico y exacto', () {
      expect(_one('2 + 3*4'), '14');
      expect(_one('7 × 8'), '56');
      expect(_one('1/3 + 1/6'), '1/2');
      expect(_one('0.1 + 0.2'), '3/10');
      expect(_one('2^100'), '1267650600228229401496703205376');
      expect(_one('25!'), '15511210043330985984000000');
      expect(_one('10 ÷ 4'), '5/2');
      expect(_one('15% * 200'), '30');
      expect(_one('-3 - 4'), '−7');
    });

    test('funciones y reconocimiento', () {
      expect(_one('sqrt(16)'), '4');
      expect(_one('sqrt(8)'), '2√2');
      expect(_one('sin(pi/2)'), '1');
      expect(_one('acos(0)'), 'π/2');
      expect(_one('ln(e^3)'), '3');
      expect(_one('1/0'), 'error:undefined');
      expect(_one('sqrt(-1)'), 'error:undefined');
    });

    test('variables y funciones', () {
      expect(_one('a*b', ['a = 3', 'b = 1/2']), '3/2');
      expect(_one('f(3)', ['f(x) = x^2 + 1']), '10');
      expect(_one("f'(x)", ['f(x) = x^3']), '3x²');
      expect(_one('g(2)', ['f(x) = 2x', 'g(x) = f(x) + 1']), '5');
      expect(_one('y + 1', ['y = 2x']), '2x + 1');
    });
  });

  group('cálculo', () {
    test('derivadas', () {
      expect(_one('derivar(x^3 + sin(x))'), '3x² + cos(x)');
      expect(_one('diff(x^2 * e^x)'), contains('e^x'));
      expect(_one('d/dx(ln(x))'), anyOf('1/x', 'x^(-1)'));
      expect(_one('derivada de x^4'), '4x³');
    });

    test('integrales indefinidas comprobadas', () {
      final cases = [
        'x^2', '3x^2 + 2x + 1', '1/x', 'sin(x)', 'cos(3x)', 'e^(2x)', 'x*e^x', 'x^2*sin(x)', 'ln(x)',
        'x*e^(x^2)', 'sin(x)*cos(x)', '2x/(x^2+1)', '1/(x^2+1)', '1/(x^2-1)', 'x*sqrt(x^2+1)', 'tan(x)',
        'sec(x)^2', '1/sqrt(1-x^2)', 'e^x*sin(x)', 'x*ln(x)', 'sqrt(x)', '(x+1)^3', '1/(x^2+2x+5)',
        'cos(x)^2', 'ln(x)/x', 'x/(x+1)', '2^x', 'atan(x)', '1/(x^3-x)',
      ];
      for (final c in cases) {
        final f = _p(c);
        final big = antiderivative(f, 'x');
        expect(big, isNotNull, reason: 'sin primitiva: $c');
        expect(verifyAntiderivative(f, big!, 'x'), isTrue, reason: c);
      }
      expect(_one('integrar(x^2)'), 'x³/3 + C');
      expect(_one('int(e^(x^2))'), 'error:noClosedForm');
    });

    test('integrales definidas, límites y sumas', () {
      expect(_one('int(x^2, 0, 3)'), '9');
      expect(_one('int(sin(x), 0, pi)'), '2');
      expect(_one('int(x^2, 0, 1)'), '1/3');
      expect(_one('int(e^(-x^2), -10, 10)'), startsWith('1.7724538'));
      expect(_one('lim(sin(x)/x, 0)'), '1');
      expect(_one('sum(k, 1, 100, k)'), '5050');
    });
  });

  group('álgebra', () {
    test('ecuaciones', () {
      expect(_one('2x + 3 = 7'), 'x = 2');
      expect(_one('x^2 = 4'), 'x = −2,   x = 2');
      expect(_one('x^2 - 2 = 0'), 'x = −√2,   x = √2');
      expect(_one('x^2 + 1 = 0'), 'x = −i,   x = i');
      expect(_one('x^3 - 6x^2 + 11x - 6 = 0'), 'x = 1,   x = 2,   x = 3');
      expect(_one('resolver(x + y = 3, x - y = 1)'), 'x = 2,   y = 1');
      expect(_one('resolver(a*x + b = 0, x)'), 'x = −b/a');
      expect(_one('cos(x) = x'), startsWith('x = 0.739085'));
      expect(_one('x + 1 = x'), 'error:noSolution');
      expect(_one('2 + 2 = 4'), 'true');
      expect(_one('3 > 5'), 'false');
    });

    test('simplificar, expandir, factorizar', () {
      expect(_one('expandir((x+1)^2)'), 'x² + 2x + 1');
      expect(_one('simplificar(x + x + 3x)'), '5x');
      expect(_one('simplificar(x^2/x)'), 'x');
      expect(_one('factorizar(x^2 - 5x + 6)'), anyOf('(x − 2)·(x − 3)', '(x − 3)·(x − 2)'));
    });
  });

  test('formato', () {
    expect(formatNumber(0.5), '1/2');
    expect(formatDecimal(1 / 3), '0.3333333333');
    expect(formatDecimal(6.02e23), '6.02 × 10²³');
    expect(MathSheetEngine.prepare('x²+x³'), 'x^(2)+x^(3)');
  });
}
