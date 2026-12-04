// SPDX-License-Identifier: GPL-3.0-or-later
//
// Motor de la hoja matemática: evalúa las líneas en orden, como una libreta.
//   2 + 3·4            → 14
//   1/3 + 1/6          → 1/2          (exacto)
//   30!                → 265252859812191058636308480000000
//   a = 5              → guarda a
//   f(x) = x² + 1      → define f; luego f(3) → 10
//   derivar(x³ + sin x)  → 3x² + cos(x)
//   integrar(x·e^x)    → x·e^x − e^x + C
//   int(x², 0, 3)      → 9
//   2x + 3 = 7         → x = 2
//   resolver(x + y = 3, x − y = 1)  → x = 2, y = 1
//   factorizar(x² − 5x + 6)         → (x − 2)(x − 3)
// Lógica pura y testeada; la UI solo pinta [MathLineResult].
import 'math_expr.dart';
import 'symbolic.dart';

enum MathLineKind {
  empty,

  /// Texto libre: empieza por `#` o `//`.
  comment,

  /// Un número (exacto o aproximado).
  value,

  /// Una expresión con variables libres (simplificada, derivada…).
  expression,

  /// `a = …`: la variable queda definida.
  assignment,

  /// `f(x) = …`: la función queda definida.
  function,

  /// Raíces de una ecuación o solución de un sistema.
  solutions,

  /// Comprobación verdadera/falsa (`2 + 2 = 4`, `3 > 2`).
  truth,
  error,
}

enum MathError {
  /// No se entiende lo escrito.
  parse,

  /// Se entiende, pero no se sabe hacer (p. ej. inecuaciones con variables).
  unsupported,

  /// La integral no tiene una forma cerrada que se sepa hallar.
  noClosedForm,

  /// No está definido (división por cero, raíz de negativo…).
  undefined,

  /// Ecuación con más de una incógnita.
  tooManyUnknowns,

  /// Ecuación sin solución.
  noSolution,

  /// Toda x es solución.
  identity,
}

class MathLineResult {
  const MathLineResult(this.kind, {this.text = '', this.approx, this.error, this.name, this.numericRange = false});
  const MathLineResult.error(MathError this.error)
      : kind = MathLineKind.error,
        text = '',
        approx = null,
        name = null,
        numericRange = false;

  final MathLineKind kind;

  /// Lo que se muestra: el valor, la expresión, "x = 2, x = −2"…
  final String text;

  /// Valor decimal si [text] es exacto y no es entero.
  final String? approx;
  final MathError? error;

  /// Variable o función definida (asignaciones y funciones), o la incógnita.
  final String? name;

  /// Las raíces se buscaron numéricamente en [−100, 100].
  final bool numericRange;

  /// Si la línea se puede graficar (tiene x o es una función de una variable).
  bool get isPlain => kind == MathLineKind.value || kind == MathLineKind.expression;
}

class _Def {
  const _Def(this.inputs, this.body);
  final List<String> inputs;
  final Expr body;
}

class MathSheetEngine {
  final _vars = <String, Expr>{};
  final _fns = <String, _Def>{};

  /// Lo definido hasta ahora, para graficar una línea con sus funciones.
  Map<String, Expr> get variables => Map.unmodifiable(_vars);

  /// Evalúa todas las líneas en orden.
  List<MathLineResult> run(List<String> lines) {
    _vars.clear();
    _fns.clear();
    return [for (final l in lines) line(l)];
  }

  static final _command = RegExp(
      r'^(resolver|solve|simplificar|simplify|expandir|expand|factorizar|factor|aprox|approx|n)\s*\((.*)\)$',
      caseSensitive: false);

  /// Una línea (con lo definido por las anteriores).
  MathLineResult line(String raw) {
    final text = prepare(raw);
    if (text.isEmpty) return const MathLineResult(MathLineKind.empty);
    if (text.startsWith('#') || text.startsWith('//')) return const MathLineResult(MathLineKind.comment);
    try {
      final cmd = _command.firstMatch(text);
      if (cmd != null) return _runCommand(cmd[1]!.toLowerCase(), cmd[2]!);
      return _statement(text);
    } on SymbolicException catch (e) {
      return MathLineResult.error(switch (e.reason) {
        'div0' => MathError.undefined,
        'noClosedForm' => MathError.noClosedForm,
        _ => MathError.unsupported,
      });
    } on FormatException {
      return const MathLineResult.error(MathError.parse);
    }
  }

  /// Arreglos de escritura: superíndices, %, coma decimal entre cifras.
  static String prepare(String raw) {
    var s = raw.trim();
    const sup = {'⁰': '0', '¹': '1', '²': '2', '³': '3', '⁴': '4', '⁵': '5', '⁶': '6', '⁷': '7', '⁸': '8', '⁹': '9', '⁻': '-'};
    s = s.replaceAllMapped(RegExp('[⁰¹²³⁴⁵⁶⁷⁸⁹⁻]+'), (m) => '^(${m[0]!.split('').map((c) => sup[c]).join()})');
    s = s.replaceAllMapped(RegExp(r'(\d+(?:\.\d+)?)\s*%'), (m) => '(${m[1]}/100)');
    s = s.replaceAll('∛', 'cbrt');
    // "integral de x^2" / "derivada de …"
    s = s.replaceFirstMapped(
        RegExp(r'^(integral|integrar|derivada|derivar)\s+de\s+(.+)$', caseSensitive: false),
        (m) => '${m[1]!.toLowerCase().startsWith('i') ? 'int' : 'diff'}(${m[2]})');
    return s;
  }

  Relation _parse(String s) {
    final r = parseRelation(s, functions: _fns.keys.toSet());
    if (r == null) throw const FormatException('parse');
    return r;
  }

  Expr _parseExpr(String s) {
    final r = _parse(s);
    if (r.comparison != '=' || r.kind != RelationKind.explicit || r.output != null || r.name != null) {
      throw const FormatException('not an expression');
    }
    return r.expr;
  }

  MathLineResult _statement(String text) {
    final r = _parse(text);
    // f(x) = …
    if (r.name != null && r.output == null && r.left == null && r.comparison == '=' && text.contains('=')) {
      final body = _resolve(r.expr, bound: r.inputs.toSet());
      _fns[r.name!] = _Def(r.inputs, body);
      return MathLineResult(MathLineKind.function,
          name: '${r.name}(${r.inputs.join(', ')})', text: exprText(simplify(body)));
    }
    // a = …
    if (r.comparison == '=' && r.left != null && r.left!.op == Op.variable && r.output != null) {
      final value = _resolve(r.right);
      _vars[r.output!] = value;
      final shown = _show(value);
      return MathLineResult(MathLineKind.assignment, name: exprText(r.left!), text: shown.text, approx: shown.approx);
    }
    if (r.left != null) {
      final raw = _resolve(Expr(Op.sub, args: [r.left!, r.right]));
      final f = simplify(raw);
      final free = freeVariables(f, const {});
      if (free.isEmpty) {
        final v = evaluate(f);
        if (v.isNaN) return const MathLineResult.error(MathError.undefined);
        // x + 1 = x: había incógnita pero se cancela.
        if (r.comparison == '=' && freeVariables(raw, const {}).isNotEmpty) {
          return MathLineResult.error(_holds('=', v) ? MathError.identity : MathError.noSolution);
        }
        return MathLineResult(MathLineKind.truth, text: '${_holds(r.comparison, v)}');
      }
      if (r.comparison != '=') return const MathLineResult.error(MathError.unsupported);
      if (free.length > 1) return const MathLineResult.error(MathError.tooManyUnknowns);
      return _solveFor(f, free.first);
    }
    return _show(_resolve(r.expr));
  }

  static bool _holds(String cmp, double diff) {
    const eps = 1e-9;
    return switch (cmp) {
      '<' => diff < -eps,
      '<=' => diff <= eps,
      '>' => diff > eps,
      '>=' => diff >= -eps,
      _ => diff.abs() <= eps * 10,
    };
  }

  MathLineResult _solveFor(Expr f, String v) {
    final res = solve(f, v);
    switch (res.status) {
      case SolveStatus.identity:
        return const MathLineResult.error(MathError.identity);
      case SolveStatus.none:
        return const MathLineResult.error(MathError.noSolution);
      case SolveStatus.solved || SolveStatus.numeric:
        if (res.roots.isEmpty) return const MathLineResult.error(MathError.noSolution);
        final parts = <String>[];
        final approx = <String>[];
        for (final r in res.roots) {
          if (r.isReal) {
            final exact = r.exact == null ? null : exprText(simplify(r.exact!));
            final pretty = exact ?? recognize(r.re) ?? formatNumber(r.re);
            parts.add('$v = $pretty');
            if (pretty != formatDecimal(r.re)) approx.add(formatDecimal(r.re));
          } else {
            final im = _imag(r.im.abs());
            parts.add(r.re.abs() < 1e-12
                ? '$v = ${r.im < 0 ? '−' : ''}$im'
                : '$v = ${formatNumber(r.re)} ${r.im < 0 ? '−' : '+'} $im');
          }
        }
        return MathLineResult(MathLineKind.solutions,
            name: v,
            text: parts.join(',   '),
            approx: approx.isEmpty ? null : approx.join(',   '),
            numericRange: res.status == SolveStatus.numeric);
    }
  }

  static String _imag(double v) {
    final t = recognize(v) ?? formatNumber(v);
    return t == '1' ? 'i' : '${t}i';
  }

  MathLineResult _runCommand(String cmd, String inner) {
    switch (cmd) {
      case 'resolver' || 'solve':
        final parts = _splitTop(inner);
        final fs = <Expr>[];
        String? wanted;
        for (final p in parts) {
          if (!p.contains(RegExp('[=<>]'))) {
            final r = parseRelation(p);
            if (r != null && r.expr.op == Op.variable && parts.length > 1) {
              wanted = r.expr.name;
              continue;
            }
          }
          final r = _parse(p.contains('=') ? p : '$p = 0');
          if (r.comparison != '=') return const MathLineResult.error(MathError.unsupported);
          final left = r.left ?? Expr.variable(r.output ?? 'y');
          fs.add(simplify(_resolve(Expr(Op.sub, args: [left, r.right]))));
        }
        if (fs.isEmpty) throw const FormatException('empty');
        final vars = {for (final f in fs) ...freeVariables(f, const {})}.toList()..sort();
        if (fs.length == 1) {
          final v = wanted ?? (vars.contains('x') ? 'x' : (vars.length == 1 ? vars.first : null));
          if (v == null) return MathLineResult.error(vars.isEmpty ? MathError.unsupported : MathError.tooManyUnknowns);
          if (vars.length > 1) {
            // Despejar v en una ecuación lineal en v: a·v + b = 0.
            final a = simplify(derive(fs.first, v));
            if (!freeOf(a, v)) return const MathLineResult.error(MathError.tooManyUnknowns);
            final b = simplify(substitute(fs.first, {v: zero}));
            return MathLineResult(MathLineKind.solutions, name: v, text: '$v = ${exprText(simplify(neg(div(b, a))))}');
          }
          return _solveFor(fs.first, v);
        }
        final sol = solveLinearSystem(fs, vars);
        if (sol == null) return const MathLineResult.error(MathError.unsupported);
        return MathLineResult(MathLineKind.solutions,
            text: [for (final e in sol.entries) '${e.key} = ${formatNumber(e.value)}'].join(',   '));
      case 'simplificar' || 'simplify':
        return _show(_resolve(_parseExpr(inner)));
      case 'expandir' || 'expand':
        return _show(expand(_resolve(_parseExpr(inner))));
      case 'factorizar' || 'factor':
        final e = _resolve(_parseExpr(inner));
        final v = mainVariable(e);
        final f = v == null ? null : factorPolynomial(e, v);
        if (f == null) return _show(e);
        return MathLineResult(MathLineKind.expression, text: exprText(f));
      default: // aprox / n
        final e = _resolve(_parseExpr(inner));
        if (freeVariables(e, const {}).isNotEmpty) return _show(e);
        final v = evaluate(e);
        return v.isNaN
            ? const MathLineResult.error(MathError.undefined)
            : MathLineResult(MathLineKind.value, text: formatDecimal(v));
    }
  }

  /// Parte por comas fuera de paréntesis.
  static List<String> _splitTop(String s) {
    final out = <String>[];
    var depth = 0, from = 0;
    for (var k = 0; k < s.length; k++) {
      final c = s[k];
      if (c == '(') depth++;
      if (c == ')') depth--;
      if ((c == ',' || c == ';') && depth == 0) {
        out.add(s.substring(from, k).trim());
        from = k + 1;
      }
    }
    out.add(s.substring(from).trim());
    return out.where((p) => p.isNotEmpty).toList();
  }

  /// Resultado de una expresión ya resuelta.
  MathLineResult _show(Expr e) {
    final s = simplify(e);
    if (freeVariables(s, const {}).isNotEmpty) {
      return MathLineResult(MathLineKind.expression,
          text: exprText(s) + (_indefinite ? ' + C' : ''));
    }
    final exact = exactValue(e);
    if (exact != null) {
      return MathLineResult(MathLineKind.value,
          text: exact.toString().replaceFirst('-', '−'),
          approx: exact.isInteger ? null : formatDecimal(exact.toDouble()));
    }
    final v = evaluate(s);
    if (v.isNaN) return const MathLineResult.error(MathError.undefined);
    final pretty = recognize(v);
    return MathLineResult(MathLineKind.value, text: pretty ?? formatDecimal(v), approx: pretty == null ? null : formatDecimal(v));
  }

  /// La última expresión resuelta era una integral indefinida (lleva "+ C").
  bool _indefinite = false;

  /// Funciones del usuario expandidas, derivadas e integrales resueltas y
  /// variables sustituidas.
  Expr _resolve(Expr e, {Set<String> bound = const {}}) {
    _indefinite = e.op == Op.integral && e.args.length < 3;
    final values = {
      for (final x in _vars.entries)
        if (!bound.contains(x.key)) x.key: x.value,
    };
    return _calc(e, values);
  }

  String _defaultVar(Expr body) {
    final free = freeVariables(body, const {});
    if (free.contains('x') || free.isEmpty) return 'x';
    return free.length == 1 ? free.first : (free.toList()..sort()).first;
  }

  Expr _calc(Expr e, Map<String, Expr> values) {
    switch (e.op) {
      case Op.variable:
        return values[e.name] ?? e;
      case Op.user:
        final def = _fns[e.name];
        if (def == null) throw const FormatException('unknown function');
        var body = def.body;
        for (var k = 0; k < e.order; k++) {
          body = derive(body, def.inputs.first);
        }
        final args = [for (final a in e.args) _calc(a, values)];
        return substitute(body, {for (var k = 0; k < def.inputs.length && k < args.length; k++) def.inputs[k]: args[k]});
      case Op.derivative:
        final body = _calc(e.args[0], _without(values, e.name));
        final v = e.name.isEmpty ? _defaultVar(body) : e.name;
        return substitute(derive(body, v), values);
      case Op.integral when e.args.length < 3:
        final body = _calc(e.args[0], _without(values, e.name));
        final v = e.name.isEmpty ? _defaultVar(body) : e.name;
        final big = antiderivative(body, v);
        if (big == null) throw const SymbolicException('noClosedForm');
        return substitute(big, values);
      case Op.integral:
        final body = _calc(e.args[0], _without(values, e.name));
        final v = e.name.isEmpty ? _defaultVar(body) : e.name;
        final lo = _calc(e.args[1], values), hi = _calc(e.args[2], values);
        final big = antiderivative(body, v);
        final finite = !_isInfinite(lo) && !_isInfinite(hi);
        if (big != null && finite) {
          Expr at(Expr x) => substitute(big, {v: x});
          final r = sub(at(hi), at(lo));
          // Si la primitiva tiene un salto en medio (1/x en [−1, 1]) el
          // resultado no vale: se calcula numéricamente.
          if (_continuousOn(big, v, lo, hi)) return r;
        }
        final a = evaluate(lo), b = evaluate(hi);
        if (a.isFinite && b.isFinite && freeVariables(body, {v}).isEmpty) {
          try {
            final r = integrateNumeric(compileIn(body, v), a, b);
            if (r.isFinite) return numE(r);
          } on FormatException {
            // Lo intenta el evaluador numérico de abajo.
          }
        }
        return Expr(Op.integral, name: v, args: [body, lo, hi]);
      case Op.limit || Op.series:
        final inner = _without(values, e.name);
        final bodyAt = e.op == Op.series ? 2 : 0;
        return Expr(e.op, name: e.name.isEmpty ? 'x' : e.name, order: e.order, args: [
          for (var k = 0; k < e.args.length; k++) _calc(e.args[k], k == bodyAt ? inner : values),
        ]);
      default:
        if (e.args.isEmpty) return e;
        return Expr(e.op, value: e.value, name: e.name, order: e.order, args: [
          for (final a in e.args) _calc(a, values),
        ]);
    }
  }

  static bool _isInfinite(Expr e) => e.nodes.any((n) => n.op == Op.constant && n.name == 'inf');

  static bool _continuousOn(Expr big, String v, Expr lo, Expr hi) {
    final a = evaluate(lo), b = evaluate(hi);
    if (!a.isFinite || !b.isFinite) return freeVariables(lo, const {}).isNotEmpty || freeVariables(hi, const {}).isNotEmpty;
    final f = compileIn(big, v);
    const n = 64;
    var prev = f(a);
    if (!prev.isFinite) return false;
    for (var k = 1; k <= n; k++) {
      final y = f(a + (b - a) * k / n);
      if (!y.isFinite) return false;
      prev = y;
    }
    return prev.isFinite;
  }

  static Map<String, Expr> _without(Map<String, Expr> m, String name) =>
      name.isEmpty || !m.containsKey(name) ? m : ({...m}..remove(name));
}
