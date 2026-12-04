// SPDX-License-Identifier: GPL-3.0-or-later
//
// Álgebra simbólica pequeña sobre los [Expr] de math_expr.dart: simplificar,
// expandir, derivar, integrar y resolver ecuaciones, más aritmética exacta
// (fracciones y enteros grandes). Lógica pura, sin Flutter.
//
// Integrar: se prueban reglas (tabla, polinomios, fracciones racionales,
// partes, sustitución) y TODO resultado se comprueba derivándolo
// numéricamente en varios puntos; si no cuadra, no se da por bueno. Así una
// regla incompleta nunca muestra una respuesta falsa: como mucho no sabe.
import 'dart:math' as math;

import 'math_expr.dart';

// ------------------------------------------------------------------ básicos

const zero = Expr.number(0);
const one = Expr.number(1);
Expr numE(double v) => Expr.number(v);
Expr varE(String name) => Expr.variable(name);
Expr callE(String name, Expr arg) => _call(name, arg);

bool _isNum(Expr e, [double? v]) => e.op == Op.number && (v == null || e.value == v);
bool _isInt(double v) => v.isFinite && v == v.roundToDouble();

bool freeOf(Expr e, String v) => !e.nodes.any((n) => n.op == Op.variable && n.name == v);

/// Nombres de función de math_expr con un único nombre por función.
const _canonical = {
  'sen': 'sin', 'tg': 'tan', 'cotg': 'cot', 'ctg': 'cot', 'cosec': 'csc', //
  'arcsin': 'asin', 'arcsen': 'asin', 'arccos': 'acos', 'arctan': 'atan', 'arctg': 'atan',
  'arccot': 'acot', 'arccotg': 'acot', 'arcsec': 'asec', 'arccsc': 'acsc',
  'arsinh': 'asinh', 'arcosh': 'acosh', 'artanh': 'atanh', 'lg': 'log', 'sgn': 'sign',
};

/// Clave de igualdad estructural (para agrupar términos y factores).
String keyOf(Expr e) {
  final b = StringBuffer();
  void w(Expr e) {
    b.write('${e.op.index}');
    if (e.op == Op.number) b.write('#${e.value}');
    if (e.name.isNotEmpty) b.write(':${e.name}');
    if (e.order != 0) b.write('^${e.order}');
    if (e.args.isNotEmpty) {
      b.write('(');
      for (final a in e.args) {
        w(a);
        b.write(',');
      }
      b.write(')');
    }
  }

  w(e);
  return b.toString();
}

bool same(Expr a, Expr b) => keyOf(a) == keyOf(b);

// ------------------------------------------------------ constructores listos

Expr neg(Expr a) => switch (a.op) {
      Op.number => Expr.number(-a.value),
      Op.neg => a.args[0],
      _ => Expr(Op.neg, args: [a]),
    };

Expr add(Expr a, Expr b) {
  if (_isNum(a, 0)) return b;
  if (_isNum(b, 0)) return a;
  if (a.op == Op.number && b.op == Op.number) return Expr.number(a.value + b.value);
  if (b.op == Op.neg) return sub(a, b.args[0]);
  if (b.op == Op.number && b.value < 0) return sub(a, Expr.number(-b.value));
  return Expr(Op.add, args: [a, b]);
}

Expr sub(Expr a, Expr b) {
  if (_isNum(b, 0)) return a;
  if (_isNum(a, 0)) return neg(b);
  if (a.op == Op.number && b.op == Op.number) return Expr.number(a.value - b.value);
  if (same(a, b)) return zero;
  if (b.op == Op.neg) return add(a, b.args[0]);
  return Expr(Op.sub, args: [a, b]);
}

Expr mul(Expr a, Expr b) {
  if (_isNum(a, 0) || _isNum(b, 0)) return zero;
  if (_isNum(a, 1)) return b;
  if (_isNum(b, 1)) return a;
  if (a.op == Op.number && b.op == Op.number) return Expr.number(a.value * b.value);
  if (_isNum(a, -1)) return neg(b);
  if (_isNum(b, -1)) return neg(a);
  if (b.op == Op.number) return mul(b, a);
  if (a.op == Op.neg) return neg(mul(a.args[0], b));
  if (b.op == Op.neg) return neg(mul(a, b.args[0]));
  return Expr(Op.mul, args: [a, b]);
}

Expr div(Expr a, Expr b) {
  if (_isNum(a, 0) && !_isNum(b, 0)) return zero;
  if (_isNum(b, 1)) return a;
  if (a.op == Op.number && b.op == Op.number && b.value != 0) return Expr.number(a.value / b.value);
  if (a.op == Op.neg) return neg(div(a.args[0], b));
  if (b.op == Op.neg) return neg(div(a, b.args[0]));
  if (same(a, b)) return one;
  return Expr(Op.div, args: [a, b]);
}

Expr pow(Expr a, Expr b) {
  if (_isNum(b, 0)) return one;
  if (_isNum(b, 1)) return a;
  if (_isNum(a, 1)) return one;
  if (a.op == Op.number && b.op == Op.number) {
    final r = math.pow(a.value, b.value).toDouble();
    if (r.isFinite && (_isInt(r) || _isInt(b.value))) return Expr.number(r);
  }
  // (u^a)^b = u^(ab) si b es entero.
  if (a.op == Op.pow && a.args[1].op == Op.number && b.op == Op.number && _isInt(b.value)) {
    return pow(a.args[0], Expr.number(a.args[1].value * b.value));
  }
  if (a.op == Op.constant && a.name == 'e') return _call('exp', b);
  return Expr(Op.pow, args: [a, b]);
}

Expr _call(String name, Expr x) {
  name = _canonical[name] ?? name;
  if (x.op == Op.number) {
    final v = x.value;
    switch (name) {
      case 'sin' || 'tan' || 'asin' || 'atan' || 'sinh' || 'tanh' when v == 0:
        return zero;
      case 'cos' || 'cosh' || 'exp' when v == 0:
        return one;
      case 'ln' || 'log' when v == 1:
        return zero;
      case 'sqrt' when v >= 0 && _isInt(math.sqrt(v)):
        return Expr.number(math.sqrt(v));
      case 'abs':
        return Expr.number(v.abs());
    }
  }
  if (name == 'ln' && x.op == Op.constant && x.name == 'e') return one;
  if (name == 'ln' && x.op == Op.call && x.name == 'exp') return x.args[0];
  if (name == 'exp' && x.op == Op.call && x.name == 'ln') return x.args[0];
  if (name == 'cos' && x.op == Op.neg) return _call('cos', x.args[0]);
  if (name == 'sin' && x.op == Op.neg) return neg(_call('sin', x.args[0]));
  return Expr(Op.call, name: name, args: [x]);
}

/// Reconstruye [e] con los constructores de arriba (que pliegan lo obvio).
Expr _rebuild(Expr e, List<Expr> a) => switch (e.op) {
      Op.neg => neg(a[0]),
      Op.add => add(a[0], a[1]),
      Op.sub => sub(a[0], a[1]),
      Op.mul => mul(a[0], a[1]),
      Op.div => div(a[0], a[1]),
      Op.pow => pow(a[0], a[1]),
      Op.abs => _call('abs', a[0]),
      Op.call when a.length == 1 => _call(e.name, a[0]),
      // log en base: log_b(x) = ln x / ln b. root(n, x) = x^(1/n).
      Op.call when e.name == 'log' => div(_call('ln', a[1]), _call('ln', a[0])),
      Op.call when e.name == 'root' || e.name == 'nthroot' => pow(a[1], div(one, a[0])),
      Op.factorial when a[0].op == Op.number && _isInt(a[0].value) && a[0].value >= 0 && a[0].value <= 170 =>
        Expr.number(_fact(a[0].value.toInt())),
      _ => Expr(e.op, value: e.value, name: e.name, args: a, order: e.order),
    };

double _fact(int n) {
  var r = 1.0;
  for (var k = 2; k <= n; k++) {
    r *= k;
  }
  return r;
}

/// Sustituye variables (no las ligadas por integrales, sumas o límites).
Expr substitute(Expr e, Map<String, Expr> values) {
  if (values.isEmpty) return e;
  switch (e.op) {
    case Op.variable:
      return values[e.name] ?? e;
    case Op.integral || Op.limit || Op.series when e.name.isNotEmpty && values.containsKey(e.name):
      final inner = {...values}..remove(e.name);
      final bodyAt = e.op == Op.series ? 2 : 0;
      return Expr(e.op, name: e.name, order: e.order, args: [
        for (var k = 0; k < e.args.length; k++) substitute(e.args[k], k == bodyAt ? inner : values),
      ]);
    default:
      if (e.args.isEmpty) return e;
      return Expr(e.op, value: e.value, name: e.name, order: e.order, args: [
        for (final a in e.args) substitute(a, values),
      ]);
  }
}

/// Reemplaza cada aparición de la subexpresión [what] por [by].
Expr replaceSub(Expr e, Expr what, Expr by) {
  final k = keyOf(what);
  Expr go(Expr e) {
    if (keyOf(e) == k) return by;
    if (e.args.isEmpty) return e;
    return Expr(e.op, value: e.value, name: e.name, order: e.order, args: [for (final a in e.args) go(a)]);
  }

  return go(e);
}

// -------------------------------------------------------------- simplificar

/// Producto en forma normal: coeficiente · Π base^exponente.
class _Product {
  _Product(this.coef, this.factors);
  double coef;
  final Map<String, (Expr, double)> factors;
}

_Product _product(Expr e) {
  final p = _Product(1, {});
  void put(Expr base, double exp) {
    final k = keyOf(base);
    final old = p.factors[k];
    final sum = (old?.$2 ?? 0) + exp;
    if (sum.abs() < 1e-12) {
      p.factors.remove(k);
    } else {
      p.factors[k] = (base, sum);
    }
  }

  void collect(Expr e, double exp) {
    switch (e.op) {
      case Op.number when _isInt(exp) || (e.value > 0 && _isInt(math.pow(e.value, exp).toDouble())):
        p.coef *= math.pow(e.value, exp).toDouble();
      case Op.neg when _isInt(exp):
        if (exp.toInt().isOdd) p.coef = -p.coef;
        collect(e.args[0], exp);
      case Op.mul:
        collect(e.args[0], exp);
        collect(e.args[1], exp);
      case Op.div:
        collect(e.args[0], exp);
        collect(e.args[1], -exp);
      case Op.pow when e.args[1].op == Op.number && (_isInt(exp) || _isInt(e.args[1].value)):
        collect(e.args[0], exp * e.args[1].value);
      case Op.call when e.name == 'sqrt':
        collect(e.args[0], exp * 0.5);
      default:
        put(e, exp);
    }
  }

  collect(e, 1);
  return p;
}

int _rank(Expr e) => switch (e.op) {
      Op.variable => 0,
      Op.constant => 1,
      Op.add || Op.sub => 2,
      Op.pow => 3,
      _ => 4,
    };

Expr _buildProduct(double coef, Iterable<(Expr, double)> factors) {
  final list = factors.toList()
    ..sort((a, b) {
      final r = _rank(a.$1).compareTo(_rank(b.$1));
      return r != 0 ? r : keyOf(a.$1).compareTo(keyOf(b.$1));
    });
  Expr num = one, den = one;
  for (final (base, exp) in list) {
    if (exp > 0) {
      num = mul(num, pow(base, Expr.number(exp)));
    } else {
      den = mul(den, pow(base, Expr.number(-exp)));
    }
  }
  return div(mul(Expr.number(coef), num), den);
}

/// Suma en forma normal: agrupa términos semejantes.
Expr _normalSum(Expr e, String? main) {
  final terms = <String, (Expr, double)>{};
  final order = <String>[];
  void collect(Expr e, double sign) {
    switch (e.op) {
      case Op.add:
        collect(e.args[0], sign);
        collect(e.args[1], sign);
      case Op.sub:
        collect(e.args[0], sign);
        collect(e.args[1], -sign);
      case Op.neg:
        collect(e.args[0], -sign);
      default:
        final p = _product(e);
        final rest = _buildProduct(1, p.factors.values);
        final k = keyOf(rest);
        final old = terms[k];
        if (old == null) order.add(k);
        terms[k] = (rest, (old?.$2 ?? 0) + sign * p.coef);
    }
  }

  collect(e, 1);
  double degree(Expr t) {
    if (main == null) return 0;
    if (t.op == Op.number) return -1;
    var d = 0.0;
    for (final (base, exp) in _product(t).factors.values) {
      if (base.op == Op.variable && base.name == main) d += exp;
    }
    return d == 0 && !freeOf(t, main) ? 0.5 : d;
  }

  final list = [
    for (final k in order)
      if (terms[k]!.$2.abs() > 1e-12) terms[k]!,
  ]..sort((a, b) => degree(b.$1).compareTo(degree(a.$1)));
  Expr out = zero;
  for (final (rest, c) in list) {
    final t = mul(Expr.number(c.abs()), rest);
    final normal = t.op == Op.mul || t.op == Op.div ? _buildProduct(c.abs(), _product(rest).factors.values) : t;
    out = _isNum(out, 0) ? (c < 0 ? neg(normal) : normal) : (c < 0 ? sub(out, normal) : add(out, normal));
  }
  return out;
}

/// Variable principal de [e] para ordenar términos: x, o la primera.
String? mainVariable(Expr e) {
  final vs = freeVariables(e, const {});
  if (vs.isEmpty) return null;
  if (vs.contains('x')) return 'x';
  return (vs.toList()..sort()).first;
}

/// Simplifica: pliega números, cancela factores y agrupa términos semejantes.
Expr simplify(Expr e, [String? main]) {
  main ??= mainVariable(e);
  Expr go(Expr e) {
    if (e.args.isEmpty) return e;
    final r = _rebuild(e, [for (final a in e.args) go(a)]);
    switch (r.op) {
      case Op.add || Op.sub || Op.neg:
        return _normalSum(r, main);
      case Op.mul || Op.div || Op.pow:
        final p = _product(r);
        return _buildProduct(p.coef, p.factors.values);
      default:
        return r;
    }
  }

  // Dos pasadas: la segunda agrupa lo que la primera dejó a la vista.
  return go(go(e));
}

/// Expande productos y potencias enteras de sumas.
Expr expand(Expr e) {
  Expr go(Expr e) {
    if (e.args.isEmpty) return e;
    final a = [for (final x in e.args) go(x)];
    if (e.op == Op.mul) return _distribute(a[0], a[1]);
    if (e.op == Op.div && _isSum(a[0])) {
      return _terms(a[0]).map((t) => div(t.$1, a[1])).fold<Expr>(zero, (s, t) => add(s, t));
    }
    if (e.op == Op.pow && a[1].op == Op.number && _isInt(a[1].value) && a[1].value > 1 && a[1].value <= 12 && _isSum(a[0])) {
      var r = a[0];
      for (var k = 1; k < a[1].value; k++) {
        r = simplify(_distribute(r, a[0]));
      }
      return r;
    }
    if (e.op == Op.neg && _isSum(a[0])) return _distribute(const Expr.number(-1), a[0]);
    return _rebuild(e, a);
  }

  return simplify(go(simplify(e)));
}

bool _isSum(Expr e) => e.op == Op.add || e.op == Op.sub;

/// Términos de una suma con su signo ya dentro.
List<(Expr, int)> _terms(Expr e) {
  final out = <(Expr, int)>[];
  void go(Expr e, int s) {
    switch (e.op) {
      case Op.add:
        go(e.args[0], s);
        go(e.args[1], s);
      case Op.sub:
        go(e.args[0], s);
        go(e.args[1], -s);
      case Op.neg:
        go(e.args[0], -s);
      default:
        out.add((s < 0 ? neg(e) : e, s));
    }
  }

  go(e, 1);
  return out;
}

Expr _distribute(Expr a, Expr b) {
  final ta = _isSum(a) || a.op == Op.neg ? _terms(a).map((t) => t.$1) : [a];
  final tb = _isSum(b) || b.op == Op.neg ? _terms(b).map((t) => t.$1) : [b];
  Expr out = zero;
  for (final x in ta) {
    for (final y in tb) {
      out = add(out, mul(x, y));
    }
  }
  return out;
}

// ------------------------------------------------------------------ derivar

class SymbolicException implements Exception {
  const SymbolicException(this.reason);
  final String reason;
  @override
  String toString() => 'SymbolicException($reason)';
}

/// Derivada de [e] respecto de [v] (simplificada).
Expr derive(Expr e, String v) => simplify(_d(simplify(e), v), v);

Expr _d(Expr e, String v) {
  if (freeOf(e, v)) return zero;
  final a = e.args;
  switch (e.op) {
    case Op.variable:
      return e.name == v ? one : zero;
    case Op.neg:
      return neg(_d(a[0], v));
    case Op.add:
      return add(_d(a[0], v), _d(a[1], v));
    case Op.sub:
      return sub(_d(a[0], v), _d(a[1], v));
    case Op.mul:
      return add(mul(_d(a[0], v), a[1]), mul(a[0], _d(a[1], v)));
    case Op.div:
      return div(sub(mul(_d(a[0], v), a[1]), mul(a[0], _d(a[1], v))), pow(a[1], numE(2)));
    case Op.pow:
      final base = a[0], ex = a[1];
      if (freeOf(ex, v)) return mul(mul(ex, pow(base, sub(ex, one))), _d(base, v));
      if (freeOf(base, v)) return mul(mul(e, _call('ln', base)), _d(ex, v));
      // u^w = e^(w ln u)
      return mul(e, add(mul(_d(ex, v), _call('ln', base)), div(mul(ex, _d(base, v)), base)));
    case Op.abs:
      return mul(div(a[0], _call('abs', a[0])), _d(a[0], v));
    case Op.call when a.length == 1:
      final u = a[0];
      final du = _d(u, v);
      final outer = switch (e.name) {
        'sin' => _call('cos', u),
        'cos' => neg(_call('sin', u)),
        'tan' => pow(_call('cos', u), numE(-2)),
        'cot' => neg(pow(_call('sin', u), numE(-2))),
        'sec' => mul(_call('sec', u), _call('tan', u)),
        'csc' => neg(mul(_call('csc', u), _call('cot', u))),
        'asin' => pow(sub(one, pow(u, numE(2))), numE(-0.5)),
        'acos' => neg(pow(sub(one, pow(u, numE(2))), numE(-0.5))),
        'atan' => div(one, add(one, pow(u, numE(2)))),
        'acot' => neg(div(one, add(one, pow(u, numE(2))))),
        'sinh' => _call('cosh', u),
        'cosh' => _call('sinh', u),
        'tanh' => pow(_call('cosh', u), numE(-2)),
        'asinh' => pow(add(pow(u, numE(2)), one), numE(-0.5)),
        'acosh' => pow(sub(pow(u, numE(2)), one), numE(-0.5)),
        'atanh' => div(one, sub(one, pow(u, numE(2)))),
        'exp' => _call('exp', u),
        'ln' => div(one, u),
        'log' => div(one, mul(u, _call('ln', numE(10)))),
        'lb' => div(one, mul(u, _call('ln', numE(2)))),
        'sqrt' => div(one, mul(numE(2), _call('sqrt', u))),
        'cbrt' => div(one, mul(numE(3), pow(u, numE(2 / 3)))),
        'abs' => div(u, _call('abs', u)),
        _ => throw SymbolicException('d ${e.name}'),
      };
      return mul(outer, du);
    case Op.call:
      return _d(_rebuild(e, a), v);
    default:
      throw SymbolicException('d ${e.op.name}');
  }
}

// ------------------------------------------------------------------ evaluar

/// Valor de [e] con [vars] (NaN si no se puede).
double evaluate(Expr e, [Map<String, double> vars = const {}]) {
  try {
    final p = Program(const {});
    final f = p.compile(e);
    vars.forEach(p.set);
    p.refuel();
    return f(p.env);
  } on FormatException {
    return double.nan;
  }
}

/// [e] compilada como función de [v] (otras variables, a [others]).
double Function(double) compileIn(Expr e, String v, [Map<String, double> others = const {}]) {
  final p = Program(const {});
  final f = p.compile(e, variable: v);
  final slot = p.slot(v);
  others.forEach(p.set);
  return (x) {
    p.env[slot] = x;
    p.refuel();
    return f(p.env);
  };
}

/// ∫ f de [a] a [b] por Simpson adaptativo (preciso para funciones suaves).
double integrateNumeric(double Function(double) f, double a, double b) {
  var budget = 200000;
  double simpson(double a, double b, double fa, double fm, double fb) => (b - a) / 6 * (fa + 4 * fm + fb);
  double go(double a, double b, double fa, double fm, double fb, double whole, double tol, int depth) {
    final m = (a + b) / 2, lm = (a + m) / 2, rm = (m + b) / 2;
    final flm = f(lm), frm = f(rm);
    budget -= 2;
    final left = simpson(a, m, fa, flm, fm), right = simpson(m, b, fm, frm, fb);
    final diff = left + right - whole;
    if (depth <= 0 || budget <= 0 || diff.abs() <= 15 * tol) return left + right + diff / 15;
    return go(a, m, fa, flm, fm, left, tol / 2, depth - 1) + go(m, b, fm, frm, fb, right, tol / 2, depth - 1);
  }

  final fa = f(a), fb = f(b), fm = f((a + b) / 2);
  return go(a, b, fa, fm, fb, simpson(a, b, fa, fm, fb), 1e-12, 48);
}

/// Valores de prueba para las variables que no son [v].
Map<String, double> _probeValues(Iterable<Expr> es, String v) {
  const probes = [1.37, 0.71, 2.13, 1.91, 0.53];
  final names = {for (final e in es) ...freeVariables(e, const {})}..remove(v);
  var k = 0;
  return {for (final n in (names.toList()..sort())) n: probes[k++ % probes.length]};
}

/// ¿[big] derivada respecto de [v] da [f]? Comprobación numérica.
bool verifyAntiderivative(Expr f, Expr big, String v) {
  try {
    final others = _probeValues([f, big], v);
    final fn = compileIn(f, v, others), bigFn = compileIn(big, v, others);
    const xs = [-2.71, -1.33, -0.62, 0.37, 0.93, 1.71, 2.29, 3.17, 4.43, 0.11];
    var checked = 0;
    for (final x in xs) {
      final y = fn(x);
      final h = 1e-4 * math.max(1, x.abs());
      final d = (bigFn(x + h) - bigFn(x - h)) / (2 * h);
      if (!y.isFinite || !d.isFinite || y.abs() > 1e6) continue;
      if ((d - y).abs() > 1e-4 * math.max(1, y.abs())) return false;
      checked++;
    }
    return checked >= 3;
  } on Object {
    return false;
  }
}

// ----------------------------------------------------------------- integrar

/// Primitiva de [f] respecto de [v] (sin la constante), o null si no se
/// encuentra una forma cerrada. Siempre comprobada.
Expr? antiderivative(Expr f, String v) {
  final s = simplify(f, v);
  Expr? r;
  try {
    r = _int(s, v, 0);
  } on SymbolicException {
    r = null;
  }
  if (r == null) return null;
  final out = simplify(r, v);
  return verifyAntiderivative(s, out, v) ? out : null;
}

const _t = 'ŧ';

Expr? _int(Expr f, String v, int depth) {
  if (depth > 5) return null;
  if (freeOf(f, v)) return mul(f, varE(v));
  switch (f.op) {
    case Op.add:
      final a = _int(f.args[0], v, depth), b = a == null ? null : _int(f.args[1], v, depth);
      return b == null ? null : add(a!, b);
    case Op.sub:
      final a = _int(f.args[0], v, depth), b = a == null ? null : _int(f.args[1], v, depth);
      return b == null ? null : sub(a!, b);
    case Op.neg:
      final a = _int(f.args[0], v, depth);
      return a == null ? null : neg(a);
    default:
  }
  // Factores constantes fuera.
  final p = _product(f);
  final constant = [for (final x in p.factors.values) if (freeOf(x.$1, v)) x];
  if (p.coef != 1 || constant.isNotEmpty) {
    final rest = _buildProduct(1, p.factors.values.where((x) => !freeOf(x.$1, v)));
    final k = _buildProduct(p.coef, constant);
    if (!_isNum(k, 1)) {
      final r = _int(rest, v, depth);
      return r == null ? null : mul(k, r);
    }
  }
  return _polynomial(f, v) ??
      _table(f, v) ??
      _rational(f, v) ??
      _byParts(f, v, depth) ??
      _substitution(f, v, depth) ??
      _afterExpanding(f, v, depth);
}

Expr? _afterExpanding(Expr f, String v, int depth) {
  final e = expand(f);
  if (same(e, f) || !_isSum(e)) return null;
  return _int(e, v, depth + 1);
}

/// Polinomio de Laurent en [v] (exponente → coeficiente), o null.
Map<int, double>? laurent(Expr e, String v) {
  Map<int, double>? go(Expr e) {
    switch (e.op) {
      case Op.number:
        return {0: e.value};
      case Op.variable:
        return e.name == v ? {1: 1} : null;
      case Op.neg:
        final a = go(e.args[0]);
        return a?.map((k, c) => MapEntry(k, -c));
      case Op.add || Op.sub:
        final a = go(e.args[0]), b = go(e.args[1]);
        if (a == null || b == null) return null;
        final s = e.op == Op.add ? 1 : -1;
        final out = {...a};
        b.forEach((k, c) => out[k] = (out[k] ?? 0) + s * c);
        return out..removeWhere((_, c) => c.abs() < 1e-14);
      case Op.mul:
        final a = go(e.args[0]), b = go(e.args[1]);
        if (a == null || b == null || a.length * b.length > 400) return null;
        return _polyMul(a, b);
      case Op.div:
        final a = go(e.args[0]), b = go(e.args[1]);
        if (a == null || b == null || b.length != 1) return null;
        final (k, c) = (b.keys.first, b.values.first);
        if (c == 0) return null;
        return {for (final x in a.entries) x.key - k: x.value / c};
      case Op.pow:
        final ex = e.args[1];
        if (ex.op != Op.number || !_isInt(ex.value) || ex.value.abs() > 30) return null;
        final a = go(e.args[0]);
        if (a == null) return null;
        final n = ex.value.toInt();
        if (n < 0) {
          if (a.length != 1) return null;
          final (k, c) = (a.keys.first, a.values.first);
          return {k * n: math.pow(c, n).toDouble()};
        }
        var r = <int, double>{0: 1};
        for (var i = 0; i < n; i++) {
          r = _polyMul(r, a);
          if (r.length > 60) return null;
        }
        return r;
      default:
        return null;
    }
  }

  return go(e);
}

Map<int, double> _polyMul(Map<int, double> a, Map<int, double> b) {
  final out = <int, double>{};
  a.forEach((i, x) => b.forEach((j, y) => out[i + j] = (out[i + j] ?? 0) + x * y));
  return out..removeWhere((_, c) => c.abs() < 1e-14);
}

Expr polyToExpr(Map<int, double> p, String v) {
  final keys = p.keys.toList()..sort((a, b) => b.compareTo(a));
  Expr out = zero;
  for (final k in keys) {
    final term = mul(numE(p[k]!), pow(varE(v), numE(k.toDouble())));
    out = add(out, term);
  }
  return simplify(out, v);
}

Expr? _polynomial(Expr f, String v) {
  final p = laurent(f, v);
  if (p == null) return null;
  Expr out = zero;
  for (final MapEntry(key: k, value: c) in p.entries) {
    out = add(
      out,
      k == -1
          ? mul(numE(c), _call('ln', _call('abs', varE(v))))
          : mul(numE(c / (k + 1)), pow(varE(v), numE(k + 1.0))),
    );
  }
  return out;
}

/// (a, b) si [u] = a·v + b con a ≠ 0.
(double, double)? _linear(Expr u, String v) {
  final p = laurent(u, v);
  if (p == null || p.keys.any((k) => k < 0 || k > 1) || (p[1] ?? 0) == 0) return null;
  return (p[1]!, p[0] ?? 0);
}

/// Integrales de tabla con argumento lineal.
Expr? _table(Expr f, String v) {
  // 1/√u llega como división: se lee como potencia.
  final pr = _product(f);
  if (pr.coef == 1 && pr.factors.length == 1 && pr.factors.values.first.$2 != 1) {
    final (b, e) = pr.factors.values.first;
    f = Expr(Op.pow, args: [b, numE(e)]);
  }
  if (f.op == Op.call && f.args.length == 1) {
    final u = f.args[0];
    final lin = _linear(u, v);
    if (lin == null) return null;
    Expr c(String n) => _call(n, u);
    final big = switch (f.name) {
      'sin' => neg(c('cos')),
      'cos' => c('sin'),
      'tan' => neg(_call('ln', _call('abs', c('cos')))),
      'cot' => _call('ln', _call('abs', c('sin'))),
      'sec' => _call('ln', _call('abs', add(c('sec'), c('tan')))),
      'csc' => neg(_call('ln', _call('abs', add(c('csc'), c('cot'))))),
      'exp' => c('exp'),
      'sinh' => c('cosh'),
      'cosh' => c('sinh'),
      'tanh' => _call('ln', c('cosh')),
      'ln' => sub(mul(u, c('ln')), u),
      'log' => div(sub(mul(u, c('ln')), u), _call('ln', numE(10))),
      'sqrt' => mul(numE(2 / 3), pow(u, numE(1.5))),
      'cbrt' => mul(numE(3 / 4), pow(u, numE(4 / 3))),
      'asin' => add(mul(u, c('asin')), _call('sqrt', sub(one, pow(u, numE(2))))),
      'acos' => sub(mul(u, c('acos')), _call('sqrt', sub(one, pow(u, numE(2))))),
      'atan' => sub(mul(u, c('atan')), div(_call('ln', add(one, pow(u, numE(2)))), numE(2))),
      'abs' => div(mul(u, c('abs')), numE(2)),
      _ => null,
    };
    return big == null ? null : div(big, numE(lin.$1));
  }
  if (f.op == Op.pow) {
    final base = f.args[0], ex = f.args[1];
    if (freeOf(ex, v)) {
      final lin = _linear(base, v);
      if (lin != null) {
        if (_isNum(ex, -1)) return div(_call('ln', _call('abs', base)), numE(lin.$1));
        return div(pow(base, add(ex, one)), mul(numE(lin.$1), add(ex, one)));
      }
      // Potencias de funciones trigonométricas.
      if (base.op == Op.call && ex.op == Op.number) {
        final u = base.args[0];
        final l = _linear(u, v);
        if (l != null) {
          final a = numE(l.$1);
          Expr c(String n, [Expr? x]) => _call(n, x ?? u);
          final big = switch ((base.name, ex.value)) {
            ('cos', -2) || ('sec', 2) => c('tan'),
            ('sin', -2) || ('csc', 2) => neg(c('cot')),
            ('cosh', -2) => c('tanh'),
            ('sin', 2) => sub(div(u, numE(2)), div(c('sin', mul(numE(2), u)), numE(4))),
            ('cos', 2) => add(div(u, numE(2)), div(c('sin', mul(numE(2), u)), numE(4))),
            ('tan', 2) => sub(c('tan'), u),
            ('cos', -1) => _call('ln', _call('abs', add(c('sec'), c('tan')))),
            ('sin', -1) => neg(_call('ln', _call('abs', add(c('csc'), c('cot'))))),
            _ => null,
          };
          if (big != null) return div(big, a);
        }
      }
      // (c ± k·x²)^(-1/2)
      if (_isNum(ex, -0.5)) {
        final q = laurent(base, v);
        if (q != null && q.keys.every((k) => k == 0 || k == 2) && q.containsKey(2) && q.containsKey(0)) {
          final c = q[0]!, k = q[2]!;
          final x = varE(v);
          if (c > 0 && k < 0) {
            return div(_call('asin', mul(x, numE(math.sqrt(-k / c)))), numE(math.sqrt(-k)));
          }
          if (k > 0) {
            return div(
                _call('ln', _call('abs', add(mul(numE(math.sqrt(k)), x), _call('sqrt', base)))), numE(math.sqrt(k)));
          }
        }
      }
    }
    if (freeOf(base, v)) {
      final lin = _linear(ex, v);
      if (lin != null) return div(f, mul(numE(lin.$1), _call('ln', base)));
    }
  }
  return null;
}

/// Fracciones de polinomios: división y fracciones simples.
Expr? _rational(Expr f, String v) {
  final p = _product(f);
  Map<int, double> num = {0: p.coef}, den = {0: 1};
  for (final (base, exp) in p.factors.values) {
    if (!_isInt(exp)) return null;
    final b = laurent(base, v);
    if (b == null || b.keys.any((k) => k < 0)) return null;
    for (var i = 0; i < exp.abs(); i++) {
      if (exp > 0) {
        num = _polyMul(num, b);
      } else {
        den = _polyMul(den, b);
      }
    }
  }
  final dd = den.keys.fold(0, math.max);
  if (dd == 0) return null;
  final (quot, rem) = _polyDiv(num, den);
  final x = varE(v);
  Expr out = quot.isEmpty ? zero : _polynomial(polyToExpr(quot, v), v)!;
  if (rem.isEmpty) return out;
  if (dd == 1) {
    // c / (a x + b)
    final c = rem[0] ?? 0, a = den[1]!;
    return add(out, mul(numE(c / a), _call('ln', _call('abs', polyToExpr(den, v)))));
  }
  if (dd == 2) {
    final a = den[2]!, b = den[1] ?? 0, c = den[0] ?? 0;
    final m = rem[1] ?? 0, n = rem[0] ?? 0;
    final q = polyToExpr(den, v);
    // m x + n = (m / 2a)(2a x + b) + (n − m b / 2a)
    out = add(out, mul(numE(m / (2 * a)), _call('ln', _call('abs', q))));
    final k = n - m * b / (2 * a);
    if (k.abs() < 1e-14) return out;
    final disc = b * b - 4 * a * c;
    final lin = add(mul(numE(2 * a), x), numE(b));
    if (disc < -1e-12) {
      final s = math.sqrt(-disc);
      return add(out, mul(numE(2 * k / s), _call('atan', div(lin, numE(s)))));
    }
    if (disc.abs() <= 1e-12) return add(out, neg(div(numE(2 * k), lin)));
    final s = math.sqrt(disc);
    final r1 = (-b + s) / (2 * a), r2 = (-b - s) / (2 * a);
    return add(
        out,
        mul(numE(k / (a * (r1 - r2))),
            _call('ln', _call('abs', div(sub(x, numE(r1)), sub(x, numE(r2)))))));
  }
  // Grado mayor: fracciones simples si todas las raíces son reales y simples.
  final roots = polyRoots(den);
  if (roots.length != dd || roots.any((r) => r.$2.abs() > 1e-9)) return null;
  final real = roots.map((r) => r.$1).toList()..sort();
  for (var i = 1; i < real.length; i++) {
    if ((real[i] - real[i - 1]).abs() < 1e-7) return null;
  }
  final dDen = {for (final e in den.entries) if (e.key > 0) e.key - 1: e.key * e.value};
  for (final r in real) {
    final c = _polyEval(rem, r) / _polyEval(dDen, r);
    out = add(out, mul(numE(c), _call('ln', _call('abs', sub(x, numE(r))))));
  }
  return out;
}

double _polyEval(Map<int, double> p, double x) =>
    p.entries.fold(0.0, (s, e) => s + e.value * math.pow(x, e.key));

(Map<int, double>, Map<int, double>) _polyDiv(Map<int, double> n, Map<int, double> d) {
  final rem = {...n};
  final quot = <int, double>{};
  final dd = d.keys.fold(0, math.max), lead = d[dd]!;
  while (true) {
    rem.removeWhere((_, c) => c.abs() < 1e-12);
    if (rem.isEmpty) break;
    final rd = rem.keys.fold(0, math.max);
    if (rd < dd) break;
    final c = rem[rd]! / lead;
    quot[rd - dd] = c;
    d.forEach((k, x) => rem[k + rd - dd] = (rem[k + rd - dd] ?? 0) - c * x);
    rem.remove(rd);
  }
  return (quot, rem);
}

/// Integración por partes: polinomio · (exp, sin, cos, a^x…) o
/// polinomio · (ln, atan, asin) de un argumento lineal; y e^u · sin/cos.
Expr? _byParts(Expr f, String v, int depth) {
  final p = _product(f);
  if (p.factors.length < 2 && !(p.factors.length == 1 && p.factors.values.first.$2 == 1)) return null;
  Expr? poly;
  Expr? other;
  final factors = p.factors.values.toList();
  // e^(a x + b)·sin(c x + d)
  if (factors.length == 2 && factors.every((x) => x.$2 == 1 && x.$1.op == Op.call)) {
    final ex = factors.where((x) => x.$1.name == 'exp').firstOrNull?.$1;
    final tr = factors.where((x) => x.$1.name == 'sin' || x.$1.name == 'cos').firstOrNull?.$1;
    if (ex != null && tr != null) {
      final l1 = _linear(ex.args[0], v), l2 = _linear(tr.args[0], v);
      if (l1 != null && l2 != null) {
        final a = l1.$1, b = l2.$1;
        final s = _call('sin', tr.args[0]), c = _call('cos', tr.args[0]);
        final inner = tr.name == 'sin'
            ? sub(mul(numE(a), s), mul(numE(b), c))
            : add(mul(numE(a), c), mul(numE(b), s));
        return mul(numE(p.coef / (a * a + b * b)), mul(ex, inner));
      }
    }
  }
  for (final (base, exp) in factors) {
    final asPoly = laurent(pow(base, numE(exp)), v);
    if (asPoly != null && asPoly.keys.every((k) => k >= 0)) {
      poly = poly == null ? pow(base, numE(exp)) : mul(poly, pow(base, numE(exp)));
    } else if (other == null && exp == 1) {
      other = base;
    } else {
      return null;
    }
  }
  if (poly == null || other == null) return null;
  poly = mul(numE(p.coef), poly);
  final pp = laurent(poly, v)!;
  final degree = pp.keys.fold(0, math.max);
  if (degree > 8) return null;
  final otherLinear = other.op == Op.call && other.args.length == 1 ? _linear(other.args[0], v) : null;
  final isExpLike = (other.op == Op.call &&
          const {'exp', 'sin', 'cos', 'sinh', 'cosh'}.contains(other.name) &&
          otherLinear != null) ||
      (other.op == Op.pow && freeOf(other.args[0], v) && _linear(other.args[1], v) != null);
  if (isExpLike) {
    // Tabular: Σ (−1)^k P^(k) G_(k+1)
    Expr out = zero;
    Expr dP = poly;
    Expr? g = other;
    var sign = 1;
    for (var k = 0; k <= degree; k++) {
      g = _int(g!, v, depth + 1);
      if (g == null) return null;
      g = simplify(g, v);
      out = add(out, mul(numE(sign.toDouble()), mul(dP, g)));
      dP = derive(dP, v);
      sign = -sign;
    }
    return out;
  }
  if (other.op == Op.call && const {'ln', 'log', 'atan', 'asin', 'acos'}.contains(other.name) && otherLinear != null) {
    // ∫P·L = Q·L − ∫Q·L'
    final q = _polynomial(poly, v);
    if (q == null) return null;
    final rest = _int(simplify(mul(q, _d(other, v)), v), v, depth + 1);
    return rest == null ? null : sub(mul(q, other), rest);
  }
  return null;
}

/// Sustitución u = g(x): prueba cada subexpresión como u.
Expr? _substitution(Expr f, String v, int depth) {
  final seen = <String>{};
  final candidates = <Expr>[];
  for (final n in f.nodes) {
    final cs = <Expr>[
      if (n.op == Op.call || n.op == Op.pow) n,
      if (n.op == Op.call || n.op == Op.pow) n.args[0],
    ];
    for (final c in cs) {
      if (freeOf(c, v) || _linear(c, v) != null || c.op == Op.variable) continue;
      if (seen.add(keyOf(c))) candidates.add(c);
    }
  }
  for (final p in _product(f).factors.values) {
    if (p.$2 < 0 && !freeOf(p.$1, v) && _linear(p.$1, v) == null && seen.add(keyOf(p.$1))) candidates.add(p.$1);
  }
  for (final u in candidates.take(12)) {
    final du = derive(u, v);
    if (_isNum(du, 0)) continue;
    final h = simplify(div(f, du), v);
    final ht = simplify(replaceSub(h, u, varE(_t)), _t);
    if (!freeOf(ht, v)) continue;
    final g = _int(ht, _t, depth + 1);
    if (g != null) return replaceSub(g, varE(_t), u);
  }
  return null;
}

// ----------------------------------------------------------------- resolver

/// Una raíz: [re] + [im]·i, y su forma exacta si se conoce.
class Root {
  const Root(this.re, [this.im = 0, this.exact]);
  final double re, im;
  final Expr? exact;
  bool get isReal => im.abs() < 1e-9;
}

enum SolveStatus {
  /// Raíces encontradas (puede ser la lista vacía si no hay reales).
  solved,

  /// Toda x vale (identidad).
  identity,

  /// No hay ninguna solución.
  none,

  /// Ecuación no polinómica: raíces numéricas en [-searchLimit, searchLimit].
  numeric,
}

class SolveResult {
  const SolveResult(this.status, [this.roots = const []]);
  final SolveStatus status;
  final List<Root> roots;
  static const searchLimit = 100.0;
}

/// Resuelve [f] = 0 respecto de [v].
SolveResult solve(Expr f, String v) {
  final s = simplify(f, v);
  var p = laurent(expand(s), v);
  if (p != null) {
    final low = p.keys.fold(0, math.min);
    if (low < 0) p = {for (final e in p.entries) e.key - low: e.value};
    final roots = _solvePoly(p);
    if (roots == null) {
      return SolveResult(p.isEmpty ? SolveStatus.identity : SolveStatus.none);
    }
    // Quitar raíces que no cumplen la original (x = 0 de multiplicar por x^k).
    final fn = compileIn(s, v);
    final ok = [
      for (final r in roots)
        if (!r.isReal || fn(r.re).abs() < 1e-6 * math.max(1, r.re.abs())) r,
    ];
    return SolveResult(SolveStatus.solved, ok);
  }
  // Numérico.
  final fn = compileIn(s, v);
  const lim = SolveResult.searchLimit;
  const n = 8000;
  final found = <double>[];
  var px = -lim, py = fn(px);
  for (var k = 1; k <= n; k++) {
    final x = -lim + 2 * lim * k / n, y = fn(x);
    if (py.isFinite && y.isFinite) {
      if (py == 0) {
        found.add(px);
      } else if (py.sign != y.sign) {
        final r = _bisect(fn, px, x);
        // Un salto (tan, 1/x) no es raíz.
        if (r != null && fn(r).abs() < 1e-6) found.add(r);
      }
    }
    px = x;
    py = y;
  }
  final roots = <Root>[];
  for (final r in found) {
    if (roots.every((o) => (o.re - r).abs() > 1e-6)) roots.add(Root(_clean(r)));
  }
  return SolveResult(SolveStatus.numeric, roots);
}

double _clean(double x) {
  final r = x.roundToDouble();
  return (x - r).abs() < 1e-9 ? r : x;
}

double? _bisect(double Function(double) f, double a, double b) {
  var fa = f(a);
  for (var k = 0; k < 100; k++) {
    final m = (a + b) / 2, fm = f(m);
    if (!fm.isFinite) return null;
    if (fm == 0 || (b - a).abs() < 1e-14) return m;
    if (fa.sign == fm.sign) {
      a = m;
      fa = fm;
    } else {
      b = m;
    }
  }
  return (a + b) / 2;
}

/// Raíces de un polinomio; null si es constante.
List<Root>? _solvePoly(Map<int, double> p) {
  p = {...p}..removeWhere((_, c) => c.abs() < 1e-14);
  if (p.isEmpty) return null;
  final deg = p.keys.fold(0, math.max);
  if (deg == 0) return null;
  final roots = <Root>[];
  // Raíz 0 de multiplicidad = menor exponente.
  final low = p.keys.fold(deg, math.min);
  if (low > 0) {
    roots.add(const Root(0, 0, zero));
    p = {for (final e in p.entries) e.key - low: e.value};
  }
  var d = deg - low;
  // Raíces racionales (coeficientes enteros tras escalar).
  final ints = _integerCoefficients(p);
  if (ints != null && d > 2) {
    for (final r in _rationalRoots(ints)) {
      if (d <= 2) break;
      if (_polyEval(p, r).abs() < 1e-9) {
        roots.add(Root(r, 0, numE(r)));
        p = _polyDiv(p, {1: 1, 0: -r}).$1;
        d--;
      }
    }
  }
  if (d == 1) {
    final r = -(p[0] ?? 0) / p[1]!;
    roots.add(Root(r, 0, numE(r)));
  } else if (d == 2) {
    roots.addAll(_quadratic(p[2]!, p[1] ?? 0, p[0] ?? 0));
  } else if (d > 2) {
    for (final (re, im) in polyRoots(p)) {
      roots.add(Root(_clean(re), im.abs() < 1e-9 ? 0 : im));
    }
  }
  return roots;
}

List<Root> _quadratic(double a, double b, double c) {
  final disc = b * b - 4 * a * c;
  final mid = -b / (2 * a);
  if (disc.abs() < 1e-14) return [Root(mid, 0, numE(mid))];
  final s = math.sqrt(disc.abs()) / (2 * a).abs();
  // Forma exacta: mid ± k·√m (con coeficientes enteros).
  Expr? surd;
  final ints = _integerCoefficients({2: a, 1: b, 0: c});
  if (ints != null) {
    final (ai, bi, ci) = (ints[2]!, ints[1] ?? BigInt.zero, ints[0] ?? BigInt.zero);
    final di = bi * bi - BigInt.from(4) * ai * ci;
    final (k, m) = _splitSquare(di.abs());
    // √disc / 2a = k √m / 2a
    final kk = k.toDouble() / (2 * ai.toDouble()).abs();
    surd = m == BigInt.one ? numE(kk) : mul(numE(kk), _call('sqrt', numE(m.toDouble())));
  }
  if (disc > 0) {
    return [
      Root(mid - s, 0, surd == null ? null : sub(numE(mid), surd)),
      Root(mid + s, 0, surd == null ? null : add(numE(mid), surd)),
    ];
  }
  return [Root(mid, -s), Root(mid, s)];
}

/// n = k²·m con m libre de cuadrados.
(BigInt, BigInt) _splitSquare(BigInt n) {
  var k = BigInt.one, m = n;
  for (var f = BigInt.two; f * f <= m && f < BigInt.from(100000); f += BigInt.one) {
    final f2 = f * f;
    while (m % f2 == BigInt.zero) {
      m ~/= f2;
      k *= f;
    }
  }
  return (k, m);
}

Map<int, BigInt>? _integerCoefficients(Map<int, double> p) {
  var scale = BigInt.one;
  for (final c in p.values) {
    final r = Rational.approximate(c);
    if (r == null) return null;
    scale = _lcm(scale, r.den);
  }
  final out = <int, BigInt>{};
  for (final e in p.entries) {
    final r = Rational.approximate(e.value)!;
    out[e.key] = r.num * (scale ~/ r.den);
  }
  return out;
}

BigInt _lcm(BigInt a, BigInt b) => a ~/ a.gcd(b) * b;

Iterable<double> _rationalRoots(Map<int, BigInt> p) sync* {
  final deg = p.keys.fold(0, math.max);
  final lead = p[deg]!.abs(), last = (p[0] ?? BigInt.zero).abs();
  if (last == BigInt.zero || lead.bitLength > 40 || last.bitLength > 40) return;
  List<int> divisors(BigInt n) {
    final v = n.toInt();
    return [for (var d = 1; d <= v && d <= 10000; d++) if (v % d == 0) d];
  }

  for (final q in divisors(lead)) {
    for (final pp in divisors(last)) {
      yield pp / q;
      yield -pp / q;
    }
  }
}

/// Todas las raíces (re, im) de un polinomio (Durand–Kerner).
List<(double, double)> polyRoots(Map<int, double> p) {
  final deg = p.keys.fold(0, math.max);
  if (deg < 1) return const [];
  final a = List<double>.generate(deg + 1, (k) => (p[k] ?? 0) / p[deg]!);
  var re = List<double>.generate(deg, (k) => math.cos(0.4 + 2 * math.pi * k / deg) * 1.1);
  var im = List<double>.generate(deg, (k) => math.sin(0.4 + 2 * math.pi * k / deg) * 1.1);
  for (var it = 0; it < 500; it++) {
    var change = 0.0;
    final nr = [...re], ni = [...im];
    for (var i = 0; i < deg; i++) {
      // valor del polinomio en z_i (Horner complejo)
      var vr = 1.0, vi = 0.0;
      for (var k = deg - 1; k >= 0; k--) {
        final t = vr * re[i] - vi * im[i] + a[k];
        vi = vr * im[i] + vi * re[i];
        vr = t;
      }
      var dr = 1.0, di = 0.0;
      for (var j = 0; j < deg; j++) {
        if (j == i) continue;
        final xr = re[i] - re[j], xi = im[i] - im[j];
        final t = dr * xr - di * xi;
        di = dr * xi + di * xr;
        dr = t;
      }
      final den = dr * dr + di * di;
      if (den == 0) continue;
      final qr = (vr * dr + vi * di) / den, qi = (vi * dr - vr * di) / den;
      nr[i] = re[i] - qr;
      ni[i] = im[i] - qi;
      change = math.max(change, qr.abs() + qi.abs());
    }
    re = nr;
    im = ni;
    if (change < 1e-14) break;
  }
  return [for (var i = 0; i < deg; i++) (re[i], im[i])];
}

/// Sistema de ecuaciones lineales Σ fᵢ = 0 en [vars]; null si no es lineal o
/// no tiene solución única.
Map<String, double>? solveLinearSystem(List<Expr> fs, List<String> vars) {
  final n = vars.length;
  if (fs.length != n || n == 0 || n > 10) return null;
  final m = <List<double>>[];
  for (final f in fs) {
    final base = {for (final v in vars) v: 0.0};
    final f0 = evaluate(f, base);
    if (!f0.isFinite) return null;
    final row = <double>[];
    for (final v in vars) {
      row.add(evaluate(f, {...base, v: 1}) - f0);
    }
    // ¿Es lineal? Prueba en un punto cualquiera.
    final probe = {for (var k = 0; k < n; k++) vars[k]: 0.37 + 1.13 * k};
    final expected = f0 + [for (var k = 0; k < n; k++) row[k] * probe[vars[k]]!].fold(0.0, (a, b) => a + b);
    if ((evaluate(f, probe) - expected).abs() > 1e-9 * math.max(1, expected.abs())) return null;
    m.add([...row, -f0]);
  }
  for (var c = 0; c < n; c++) {
    var piv = c;
    for (var r = c + 1; r < n; r++) {
      if (m[r][c].abs() > m[piv][c].abs()) piv = r;
    }
    if (m[piv][c].abs() < 1e-12) return null;
    final t = m[c];
    m[c] = m[piv];
    m[piv] = t;
    for (var r = 0; r < n; r++) {
      if (r == c) continue;
      final k = m[r][c] / m[c][c];
      for (var j = c; j <= n; j++) {
        m[r][j] -= k * m[c][j];
      }
    }
  }
  return {for (var k = 0; k < n; k++) vars[k]: _clean(m[k][n] / m[k][k])};
}

/// Factoriza un polinomio en factores lineales racionales (y el resto).
Expr? factorPolynomial(Expr e, String v) {
  var p = laurent(expand(e), v);
  if (p == null || p.keys.any((k) => k < 0)) return null;
  final deg = p.keys.fold(0, math.max);
  if (deg < 2) return null;
  final ints = _integerCoefficients(p);
  if (ints == null) return null;
  final factors = <(double, int)>[];
  // x^k
  final low = p.keys.fold(deg, math.min);
  if (low > 0) {
    factors.add((0, low));
    p = {for (final e in p.entries) e.key - low: e.value};
  }
  final candidates = _rationalRoots(_integerCoefficients(p)!).toSet();
  for (final r in candidates) {
    var mult = 0;
    while (p!.keys.fold(0, math.max) > 0 && _polyEval(p, r).abs() < 1e-9) {
      p = _polyDiv(p, {1: 1, 0: -r}).$1;
      mult++;
    }
    if (mult > 0) factors.add((r, mult));
  }
  if (factors.isEmpty) return null;
  final x = varE(v);
  // Coeficiente principal y el resto sin raíces racionales.
  final restDeg = p!.keys.fold(0, math.max);
  Expr out = restDeg == 0 ? numE(p[0]!) : polyToExpr(p, v);
  for (final (r, mult) in factors) {
    final lin = r == 0 ? x : sub(x, numE(r));
    // (x − p/q) → (q x − p) para quedar con enteros.
    final q = r == 0 ? null : Rational.approximate(r);
    Expr f = lin;
    if (q != null && q.den != BigInt.one) {
      f = sub(mul(numE(q.den.toDouble()), x), numE(q.num.toDouble()));
      out = div(out, numE(math.pow(q.den.toDouble(), mult).toDouble()));
    }
    out = mul(out, mult == 1 ? f : Expr(Op.pow, args: [f, numE(mult.toDouble())]));
  }
  return out;
}

// --------------------------------------------------------- aritmética exacta

/// Fracción exacta con enteros de cualquier tamaño.
class Rational {
  Rational._(this.num, this.den);
  factory Rational(BigInt n, [BigInt? d]) {
    d ??= BigInt.one;
    if (d == BigInt.zero) throw const SymbolicException('div0');
    if (d.isNegative) {
      n = -n;
      d = -d;
    }
    final g = n.gcd(d);
    return g > BigInt.one ? Rational._(n ~/ g, d ~/ g) : Rational._(n, d);
  }
  factory Rational.int(int v) => Rational(BigInt.from(v));

  final BigInt num, den;

  bool get isInteger => den == BigInt.one;

  /// p/q con q ≤ [maxDen] a menos de 1e-12 relativo de [v], o null.
  static Rational? approximate(double v, {int maxDen = 10000}) {
    if (!v.isFinite || v.abs() > 1e15) return null;
    if (_isInt(v)) return Rational(BigInt.from(v));
    // Fracciones continuas.
    var h0 = 0, h1 = 1, k0 = 1, k1 = 0;
    var x = v;
    for (var i = 0; i < 40; i++) {
      final a = x.floor();
      final h2 = a * h1 + h0, k2 = a * k1 + k0;
      if (k2 > maxDen) break;
      (h0, h1, k0, k1) = (h1, h2, k1, k2);
      if ((v - h1 / k1).abs() <= 1e-12 * math.max(1, v.abs())) return Rational(BigInt.from(h1), BigInt.from(k1));
      final frac = x - a;
      if (frac.abs() < 1e-15) break;
      x = 1 / frac;
    }
    return null;
  }

  /// Desde un literal decimal (0.1 → 1/10).
  static Rational? fromDouble(double v) {
    if (!v.isFinite) return null;
    if (_isInt(v) && v.abs() < 9e15) return Rational(BigInt.from(v));
    final s = v.toString();
    final m = RegExp(r'^(-?)(\d+)(?:\.(\d+))?(?:e([+-]?\d+))?$').firstMatch(s);
    if (m == null) return null;
    final digits = m[2]! + (m[3] ?? '');
    // Un resultado de cálculo numérico (no un número escrito) no es exacto.
    if (digits.replaceFirst(RegExp('^0+'), '').length > 14) return null;
    var exp = -(m[3]?.length ?? 0) + int.parse(m[4] ?? '0');
    var n = BigInt.parse(digits);
    if (m[1] == '-') n = -n;
    if (exp.abs() > 400) return null;
    return exp >= 0 ? Rational(n * BigInt.from(10).pow(exp)) : Rational(n, BigInt.from(10).pow(-exp));
  }

  Rational operator +(Rational o) => Rational(num * o.den + o.num * den, den * o.den);
  Rational operator -(Rational o) => Rational(num * o.den - o.num * den, den * o.den);
  Rational operator *(Rational o) => Rational(num * o.num, den * o.den);
  Rational operator /(Rational o) => Rational(num * o.den, den * o.num);
  Rational operator -() => Rational._(-num, den);

  double toDouble() => num / den;

  @override
  String toString() => isInteger ? '$num' : '$num/$den';
}

/// Valor exacto de [e] si solo tiene números, + − × ÷, potencias enteras y
/// factoriales; null si no.
Rational? exactValue(Expr e) {
  const maxBits = 40000;
  Rational? go(Expr e) {
    final a = e.args;
    switch (e.op) {
      case Op.number:
        // Los coeficientes que salen del álgebra son dobles (1/3 → 0.333…).
        return Rational.approximate(e.value) ?? Rational.fromDouble(e.value);
      case Op.neg:
        final x = go(a[0]);
        return x == null ? null : -x;
      case Op.add || Op.sub || Op.mul || Op.div:
        final x = go(a[0]), y = x == null ? null : go(a[1]);
        if (y == null) return null;
        if (e.op == Op.div && y.num == BigInt.zero) throw const SymbolicException('div0');
        final r = switch (e.op) { Op.add => x! + y, Op.sub => x! - y, Op.mul => x! * y, _ => x! / y };
        return r.num.bitLength + r.den.bitLength > maxBits ? null : r;
      case Op.pow:
        final x = go(a[0]), y = x == null ? null : go(a[1]);
        if (y == null || !y.isInteger || y.num.abs() > BigInt.from(100000)) return null;
        final n = y.num.toInt();
        if ((x!.num.bitLength + x.den.bitLength) * n.abs() > maxBits) return null;
        if (x.num == BigInt.zero && n < 0) throw const SymbolicException('div0');
        final r = Rational(x.num.pow(n.abs()), x.den.pow(n.abs()));
        return n < 0 ? Rational(r.den, r.num) : r;
      case Op.factorial:
        final x = go(a[0]);
        if (x == null || !x.isInteger || x.num.isNegative || x.num > BigInt.from(3000)) return null;
        var r = BigInt.one;
        for (var k = 2; k <= x.num.toInt(); k++) {
          r *= BigInt.from(k);
        }
        return Rational(r);
      default:
        return null;
    }
  }

  return go(e);
}

// ------------------------------------------------------------------ mostrar

const _sup = {'0': '⁰', '1': '¹', '2': '²', '3': '³', '4': '⁴', '5': '⁵', '6': '⁶', '7': '⁷', '8': '⁸', '9': '⁹', '-': '⁻'};

/// Número para mostrar: entero, fracción, o decimal con 10 cifras.
String formatNumber(double v, {bool fractions = true}) {
  if (v.isNaN) return '?';
  if (v.isInfinite) return v > 0 ? '∞' : '−∞';
  if (_isInt(v) && v.abs() < 1e15) return _minus(v.toInt().toString());
  if (fractions) {
    final r = Rational.approximate(v, maxDen: 1000);
    if (r != null) return _minus(r.toString());
  }
  return formatDecimal(v);
}

String formatDecimal(double v) {
  if (v == 0) return '0';
  if (_isInt(v) && v.abs() < 1e15) return _minus(v.toInt().toString());
  final a = v.abs();
  if (a >= 1e12 || a < 1e-6) {
    final s = v.toStringAsExponential(9);
    final m = RegExp(r'^(-?[\d.]+?)0*e([+-])(\d+)$').firstMatch(s);
    if (m == null) return s;
    var mant = m[1]!;
    if (mant.endsWith('.')) mant = mant.substring(0, mant.length - 1);
    final exp = '${m[2] == '-' ? '-' : ''}${m[3]}'.split('').map((c) => _sup[c]).join();
    return _minus('$mant × 10$exp');
  }
  var s = v.toStringAsPrecision(10);
  if (s.contains('.')) s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  return _minus(s);
}

String _minus(String s) => s.startsWith('-') ? '−${s.substring(1)}' : s;

/// Forma "bonita" de un número que parece exacto: fracción, múltiplo de π
/// o raíz. Null si no se reconoce.
String? recognize(double v) {
  if (!v.isFinite || _isInt(v)) return null;
  final r = Rational.approximate(v, maxDen: 1000);
  if (r != null) return _minus(r.toString());
  final pi = Rational.approximate(v / math.pi, maxDen: 24);
  if (pi != null) {
    final n = pi.num, d = pi.den;
    final top = n == BigInt.one ? 'π' : (n == -BigInt.one ? '-π' : '$nπ');
    return _minus(d == BigInt.one ? top : '$top/$d');
  }
  // v = √(p/q) = k√m / q con p·q = k²·m.
  final sq = Rational.approximate(v * v, maxDen: 100);
  if (sq != null && sq.num < BigInt.from(10000)) {
    final (k, m) = _splitSquare(sq.num * sq.den);
    if (m > BigInt.one) {
      final c = Rational(k, sq.den);
      final txt = '${c.num == BigInt.one ? '' : c.num}√$m${c.isInteger ? '' : '/${c.den}'}';
      return v < 0 ? '−$txt' : txt;
    }
  }
  return null;
}

int _prec(Expr e) => switch (e.op) {
      Op.add || Op.sub => 1,
      Op.mul || Op.div => 2,
      Op.neg => 2,
      Op.pow => 4,
      Op.number => e.value < 0 ? 2 : (Rational.approximate(e.value, maxDen: 1000)?.isInteger ?? true) ? 5 : 2,
      _ => 5,
    };

/// Texto de [e] para mostrar (y que el analizador vuelve a entender).
String exprText(Expr e) {
  String paren(Expr x, int p) => _prec(x) < p ? '(${exprText(x)})' : exprText(x);
  final a = e.args;
  switch (e.op) {
    case Op.number:
      return formatNumber(e.value);
    case Op.variable:
      return e.name.replaceAllMapped(RegExp(r'_(\d)'), (m) => '₀₁₂₃₄₅₆₇₈₉'[int.parse(m[1]!)]);
    case Op.constant:
      return switch (e.name) { 'pi' => 'π', 'inf' => '∞', _ => e.name };
    case Op.neg:
      return '−${paren(a[0], 2)}';
    case Op.add:
      return '${exprText(a[0])} + ${paren(a[1], 2)}';
    case Op.sub:
      return '${exprText(a[0])} − ${paren(a[1], 2)}';
    case Op.mul:
      final left = a[0], right = a[1];
      if (left.op == Op.number) {
        final r = Rational.approximate(left.value, maxDen: 1000);
        if (r != null && !r.isInteger) {
          final top = r.num.abs() == BigInt.one ? paren(right, 2) : '${r.num.abs()}${_juxt(right)}';
          return '${r.num.isNegative ? '−' : ''}$top/${r.den}';
        }
        return '${formatNumber(left.value)}${_juxt(right)}';
      }
      return '${paren(left, 2)}·${paren(right, 3)}';
    case Op.div:
      return '${paren(a[0], 2)}/${paren(a[1], 3)}';
    case Op.pow:
      final base = a[0], ex = a[1];
      if (_isNum(ex, 0.5)) return '√${_rootArg(base)}';
      final b = base.op == Op.number || base.op == Op.neg || _prec(base) < 5 ? '(${exprText(base)})' : exprText(base);
      if (ex.op == Op.number && _isInt(ex.value) && ex.value > 0 && ex.value < 1000) {
        return '$b${ex.value.toInt().toString().split('').map((c) => _sup[c]).join()}';
      }
      final r = ex.op == Op.number ? Rational.approximate(ex.value, maxDen: 100) : null;
      if (r != null) return '$b^($r)';
      return '$b^${paren(ex, 5)}';
    case Op.abs:
      return '|${exprText(a[0])}|';
    case Op.factorial:
      return '${paren(a[0], 5)}!';
    case Op.call when e.name == 'sqrt':
      return '√${_rootArg(a[0])}';
    case Op.call when e.name == 'abs':
      return '|${exprText(a[0])}|';
    case Op.call when e.name == 'exp':
      final x = a[0];
      return x.op == Op.variable || (x.op == Op.number && x.value >= 0) ? 'e^${exprText(x)}' : 'e^(${exprText(x)})';
    case Op.call:
      return '${e.name}(${a.map(exprText).join(', ')})';
    case Op.user:
      return '${e.name}${"'" * e.order}(${a.map(exprText).join(', ')})';
    case Op.derivative:
      return 'd/d${e.name.isEmpty ? 'x' : e.name}(${exprText(a[0])})';
    case Op.integral:
      return a.length < 3
          ? '∫(${exprText(a[0])})'
          : '∫(${exprText(a[0])}, ${e.name.isEmpty ? '' : '${e.name}, '}${exprText(a[1])}, ${exprText(a[2])})';
    case Op.limit:
      return 'lim(${exprText(a[0])}, ${e.name}→${exprText(a[1])})';
    case Op.series:
      return '${e.order == 0 ? 'sum' : 'prod'}(${e.name}, ${a.map(exprText).join(', ')})';
  }
}

String _rootArg(Expr x) => x.op == Op.variable || (x.op == Op.number && x.value >= 0) ? exprText(x) : '(${exprText(x)})';

/// Lo que va detrás de un coeficiente numérico: "2x", "2sin(x)", "2(x + 1)".
String _juxt(Expr e) {
  final t = exprText(e);
  if (e.op == Op.number) return '·$t';
  if (_prec(e) < 3) return '($t)';
  return t;
}
