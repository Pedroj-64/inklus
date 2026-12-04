// SPDX-License-Identifier: GPL-3.0-or-later
//
// Analizador y evaluador de expresiones matemáticas tomado del fork
// AgentKosticka/inklus (GPL-3.0-or-later, https://github.com/AgentKosticka/inklus,
// lib/logic/math_expr.dart, v2.5.1). Cambios propios: integrales indefinidas
// (`int(x^2)`, que solo resuelve la hoja matemática) y nombres en español
// (`derivar`, `integrar`, `limite`).
import 'dart:math' as math;
import 'dart:typed_data';

/// What a node of a parsed expression is.
enum Op {
  number,
  variable,

  /// `pi`, `e`, `i`, `inf`.
  constant,
  neg,
  add,
  sub,
  mul,
  div,
  pow,
  abs,
  factorial,

  /// A built-in function ([Expr.name]) of [Expr.args]. `log` with two arguments is base, value;
  /// `root` is index, value.
  call,

  /// A function of the same graph ([Expr.name]), derived [Expr.order] times.
  user,

  /// d/d[Expr.name] of the one argument. An empty name is the variable of the function.
  derivative,

  /// The integral of args[0] d[Expr.name] from args[1] to args[2]; with args[0] alone, the
  /// indefinite integral (only the math sheet works it out: it does not compile).
  integral,

  /// The limit of args[0] as [Expr.name] goes to args[1]; [Expr.order] is the side (-1, 0, 1).
  limit,

  /// Sum ([Expr.order] 0) or product (1) of args[2] for [Expr.name] from args[0] to args[1].
  series,
}

/// A node of a parsed expression. Immutable; evaluated by [Program] and typeset by the graph.
class Expr {
  final Op op;
  final double value;
  final String name;
  final List<Expr> args;
  final int order;

  /// Where in the typed text this was written (numbers, letters and the names of functions
  /// only), or -1: lets a cursor in the text be shown in the typeset formula.
  final int start, end;
  const Expr(
    this.op, {
    this.value = 0,
    this.name = '',
    this.args = const [],
    this.order = 0,
    this.start = -1,
    this.end = -1,
  });
  const Expr.number(this.value, {this.start = -1, this.end = -1})
    : op = Op.number,
      name = '',
      args = const [],
      order = 0;
  const Expr.variable(this.name, {this.start = -1, this.end = -1})
    : op = Op.variable,
      value = 0,
      args = const [],
      order = 0;

  /// Every node below and including this one.
  Iterable<Expr> get nodes sync* {
    yield this;
    for (final a in args) {
      yield* a.nodes;
    }
  }
}

/// How the two sides of a statement relate.
enum RelationKind {
  /// `output = f(inputs)`: one value for every input. The fast, usual case.
  explicit,

  /// `x = g(y)`: a curve read sideways, a vertical line when g is a number.
  inverse,

  /// Anything else in x and y, as `F(x, y) ⋚ 0`: circles, and regions between curves.
  implicit,
}

/// One line as the user typed it, understood: `f1(x) = 2x`, `y ≤ x²`, `x = -1`, `x² + y² = 4`.
class Relation {
  /// The name given in front (`f1` of `f1(x) = …`), or null.
  final String? name;

  /// The variables the function is of. `[x]` unless a header says otherwise.
  final List<String> inputs;

  /// What the function gives: `y`, `z`, or null when it is written as `f(x)`.
  final String? output;

  /// `=`, `<`, `<=`, `>` or `>=`, read as "output (or the left side) op expression".
  final String comparison;
  final RelationKind kind;

  /// Explicit and inverse: the right side. Implicit: left minus right.
  final Expr expr;

  /// Both sides as typed, for showing the statement.
  final Expr? left;
  final Expr right;
  const Relation({
    this.name,
    required this.inputs,
    this.output,
    this.comparison = '=',
    required this.kind,
    required this.expr,
    this.left,
    required this.right,
  });

  bool get isInequality => comparison != '=';
  bool get strict => comparison == '<' || comparison == '>';

  /// Letters that are neither a variable of this statement nor a constant: its parameters.
  Set<String> parameters({bool threeD = false}) {
    final bound = switch (kind) {
      RelationKind.implicit => const {'x', 'y'},
      RelationKind.inverse => const {'y'},
      // On a plane a function has one variable; a second one named in its header is a number
      // to set until the graph is a view of space.
      RelationKind.explicit => threeD ? {...inputs, if (inputs.length == 1) 'y'} : {inputs.first},
    };
    return freeVariables(expr, const {}).difference(bound);
  }

  bool get usesComplex => expr.nodes.any(
    (n) =>
        (n.op == Op.constant && n.name == 'i') ||
        (n.op == Op.call && const {'re', 'im', 'arg', 'conj'}.contains(n.name)),
  );
}

/// Variables of [e] that nothing inside it binds.
Set<String> freeVariables(Expr e, Set<String> bound) {
  switch (e.op) {
    case Op.variable:
      return bound.contains(e.name) ? const {} : {e.name};
    case Op.integral when e.args.length < 3:
      return freeVariables(e.args[0], bound);
    case Op.integral:
      return {
        ...freeVariables(e.args[0], e.name.isEmpty ? bound : {...bound, e.name}),
        ...freeVariables(e.args[1], bound),
        ...freeVariables(e.args[2], bound),
      };
    case Op.limit:
      return {
        ...freeVariables(e.args[0], e.name.isEmpty ? bound : {...bound, e.name}),
        ...freeVariables(e.args[1], bound),
      };
    case Op.series:
      return {
        ...freeVariables(e.args[0], bound),
        ...freeVariables(e.args[1], bound),
        ...freeVariables(e.args[2], {...bound, e.name}),
      };
    default:
      return {for (final a in e.args) ...freeVariables(a, bound)};
  }
}

double _sign(double v) => v > 0 ? 1 : (v < 0 ? -1 : (v.isNaN ? double.nan : 0));
double _log10(double v) => math.log(v) / math.ln10;
double _sinh(double v) => (math.exp(v) - math.exp(-v)) / 2;
double _cosh(double v) => (math.exp(v) + math.exp(-v)) / 2;
double _tanh(double v) {
  if (v > 20) return 1;
  if (v < -20) return -1;
  final a = math.exp(v), b = math.exp(-v);
  return (a - b) / (a + b);
}

/// A power the way school writes it: a negative base has a real root when the exponent is a
/// fraction with an odd denominator, so `x^(1/3)` and `x^(2/3)` are drawn left of zero too.
double realPow(double base, double exponent) {
  if (base >= 0 || base.isNaN || exponent.isNaN || exponent == exponent.roundToDouble()) {
    return math.pow(base, exponent).toDouble();
  }
  for (var q = 3; q <= 31; q += 2) {
    final p = exponent * q;
    final whole = p.roundToDouble();
    if ((p - whole).abs() < 1e-9 * math.max(1, p.abs())) {
      final size = math.pow(-base, exponent).toDouble();
      return whole.toInt().isOdd ? -size : size;
    }
  }
  return double.nan;
}

double _root(double index, double v) {
  if (index == 0 || index.isNaN) return double.nan;
  return realPow(v, 1 / index);
}

double _factorial(double v) {
  if (v < 0 || v > 170 || v != v.roundToDouble()) return double.nan;
  var r = 1.0;
  for (var k = 2; k <= v; k++) {
    r *= k;
  }
  return r;
}

/// Built-in functions of one real number.
final unaryFunctions = <String, double Function(double)>{
  'sin': math.sin,
  'sen': math.sin,
  'cos': math.cos,
  'tan': math.tan,
  'tg': math.tan,
  'cot': (v) => 1 / math.tan(v),
  'cotg': (v) => 1 / math.tan(v),
  'ctg': (v) => 1 / math.tan(v),
  'sec': (v) => 1 / math.cos(v),
  'csc': (v) => 1 / math.sin(v),
  'cosec': (v) => 1 / math.sin(v),
  'asin': math.asin,
  'arcsin': math.asin,
  'arcsen': math.asin,
  'acos': math.acos,
  'arccos': math.acos,
  'atan': math.atan,
  'arctan': math.atan,
  'arctg': math.atan,
  'acot': (v) => math.pi / 2 - math.atan(v),
  'arccot': (v) => math.pi / 2 - math.atan(v),
  'arccotg': (v) => math.pi / 2 - math.atan(v),
  'asec': (v) => math.acos(1 / v),
  'arcsec': (v) => math.acos(1 / v),
  'acsc': (v) => math.asin(1 / v),
  'arccsc': (v) => math.asin(1 / v),
  'sinh': _sinh,
  'cosh': _cosh,
  'tanh': _tanh,
  'coth': (v) => 1 / _tanh(v),
  'sech': (v) => 1 / _cosh(v),
  'csch': (v) => 1 / _sinh(v),
  'asinh': (v) => v < 0 ? -math.log(-v + math.sqrt(v * v + 1)) : math.log(v + math.sqrt(v * v + 1)),
  'arsinh': (v) => v < 0 ? -math.log(-v + math.sqrt(v * v + 1)) : math.log(v + math.sqrt(v * v + 1)),
  'acosh': (v) => math.log(v + math.sqrt(v * v - 1)),
  'arcosh': (v) => math.log(v + math.sqrt(v * v - 1)),
  'atanh': (v) => 0.5 * math.log((1 + v) / (1 - v)),
  'artanh': (v) => 0.5 * math.log((1 + v) / (1 - v)),
  'sqrt': math.sqrt,
  'cbrt': (v) => _sign(v) * math.pow(v.abs(), 1 / 3).toDouble(),
  'abs': (v) => v.abs(),
  'ln': math.log,
  'log': _log10,
  'lg': _log10,
  'lb': (v) => math.log(v) / math.ln2,
  'exp': math.exp,
  'floor': (v) => v.isFinite ? v.floorToDouble() : double.nan,
  'ceil': (v) => v.isFinite ? v.ceilToDouble() : double.nan,
  'round': (v) => v.isFinite ? v.roundToDouble() : double.nan,
  'sign': _sign,
  'sgn': _sign,
  // Of a real number; the complex path has its own.
  're': (v) => v,
  'im': (v) => v.isNaN ? v : 0,
  'conj': (v) => v,
  'arg': (v) => v.isNaN ? v : (v < 0 ? math.pi : 0),
};

/// Built-in functions of two real numbers.
final binaryFunctions = <String, double Function(double, double)>{
  'min': math.min,
  'max': math.max,
  'mod': (a, b) => b == 0 ? double.nan : a - b * (a / b).floorToDouble(),
  'root': _root,
  'nthroot': _root,
  'atan2': math.atan2,
};

const _calculus = {'int', 'integral', 'integrar', 'lim', 'limite', 'diff', 'deriv', 'derivar', 'sum', 'prod'};
const _constants = {'pi', 'inf', 'e', 'i'};

/// The names that are followed by what they are of, in brackets: `sqrt(…)`, `max(…, …)`.
final Set<String> bracketedNames = {...unaryFunctions.keys, ...binaryFunctions.keys, ..._calculus};

/// Longest first, so `sinh` is not read as `sin` times `h`.
final _names = [...unaryFunctions.keys, ...binaryFunctions.keys, ..._calculus, ..._constants]
  ..sort((a, b) => b.length.compareTo(a.length));

const _signs = {
  '×': '*', '·': '*', '⋅': '*', '∙': '*', '÷': '/',
  '−': '-', '–': '-', '—': '-', 'π': 'pi', '√': 'sqrt', '∞': 'inf', '∫': 'int',
  '²': '^2', '³': '^3', '**': '^', '≤': '<=', '≥': '>=', '=<': '<=', '=>': '>=',
  '→': '->', '′': "'", '’': "'", '‘': "'", '`': "'",
  '₀': '_0', '₁': '_1', '₂': '_2', '₃': '_3', '₄': '_4',
  '₅': '_5', '₆': '_6', '₇': '_7', '₈': '_8', '₉': '_9',
  '∑': 'sum', '∏': 'prod', 'límite': 'limite',
  // Greek letters by name, for keyboards that do not have them.
  'alpha': 'α', 'beta': 'β', 'gamma': 'γ', 'delta': 'δ', 'epsilon': 'ε', 'theta': 'θ',
  'lambda': 'λ', 'sigma': 'σ', 'omega': 'ω', 'phi': 'φ', 'rho': 'ρ', 'tau': 'τ',
};

final _longestSign = _signs.keys.map((k) => k.length).reduce(math.max);

/// The typed signs people and keyboards use, as the plain ones the parser knows, and for every
/// character of the result the place in [source] it came from.
(String, List<int>) _normalise(String source) {
  final lower = source.toLowerCase();
  // Lowering a few letters changes their length; then places cannot be followed.
  final text = lower.length == source.length ? lower : source;
  final out = StringBuffer();
  final origin = <int>[];
  var k = 0;
  while (k < text.length) {
    // The longest sign or name that begins here: "theta" before "eta" would be.
    String? put;
    var taken = 1;
    for (var length = math.min(_longestSign, text.length - k); length >= 1 && put == null; length--) {
      put = _signs[text.substring(k, k + length)];
      if (put != null) taken = length;
    }
    put ??= text[k];
    out.write(put);
    for (var n = 0; n < put.length; n++) {
      origin.add(k);
    }
    k += taken;
  }
  final whole = out.toString();
  final from = whole.length - whole.trimLeft().length;
  final trimmed = whole.trim();
  return (trimmed, origin.sublist(from, from + trimmed.length));
}

final _header = RegExp(r'^([a-z])_?(\d{0,2})\s*\(\s*([a-zα-ω])\s*(?:[,;]\s*([a-zα-ω])\s*)?\)$');
final _label = RegExp(r'^([a-z])_?(\d{0,2})\s*(?:\(\s*([a-zα-ω])\s*(?:[,;]\s*([a-zα-ω])\s*)?\))?$');
final _letter = RegExp(r'^[a-zα-ορ-ω]$');

/// Stands where something is still missing in a formula that is being typed.
const placeholder = '□';

/// [text] completed just enough to be shown as a formula while it is being typed: a place to be
/// filled in after a sign that still waits for something (`1/`, `x^`, `sqrt`), and the brackets
/// that are still open closed. Null when it cannot be read even so.
///
/// What is added comes after the end of [text], so every place in [text] keeps its meaning.
Relation? parseForDisplay(String text, {Set<String> functions = const {}}) {
  if (text.trim().isEmpty) return null;
  final whole = parseRelation(text, functions: functions);
  if (whole != null) return whole;
  // Brackets with nothing in them yet (`abs()` just after its name was typed), and a power or a
  // division that has nothing in front of it (`^` typed first), get a place to be filled in.
  // That lies inside the text, so what was read is moved back to where it was typed.
  final cuts = <int>[];
  final filled = StringBuffer();
  for (var k = 0; k < text.length; k++) {
    final ch = text[k];
    if (ch == '^' || ch == '/') {
      final before = filled.isEmpty ? '' : filled.toString()[filled.length - 1];
      if (before.isEmpty || '+-*/^(=<>,'.contains(before)) {
        cuts.add(filled.length);
        filled.write(placeholder);
      }
    }
    filled.write(ch);
    if (ch == '(' && k + 1 < text.length && text[k + 1] == ')') {
      cuts.add(filled.length);
      filled.write(placeholder);
    }
  }
  if (cuts.isNotEmpty) {
    final relation = parseForDisplay(filled.toString(), functions: functions);
    if (relation == null) return null;
    int back(int at) {
      if (at < 0) return at;
      var shift = 0;
      // Every place added in front of [at] pushed it one further.
      for (final cut in cuts) {
        if (at > cut) shift++;
      }
      return at - shift;
    }

    Expr moved(Expr e) => Expr(
      e.op,
      value: e.value,
      name: e.name,
      args: [for (final a in e.args) moved(a)],
      order: e.order,
      start: back(e.start),
      end: back(e.end),
    );
    final left = relation.left;
    return Relation(
      name: relation.name,
      inputs: relation.inputs,
      output: relation.output,
      comparison: relation.comparison,
      kind: relation.kind,
      expr: moved(relation.expr),
      left: left == null ? null : moved(left),
      right: moved(relation.right),
    );
  }
  var open = 0, bars = 0;
  for (final ch in text.split('')) {
    if (ch == '(') open++;
    if (ch == ')' && open > 0) open--;
    if (ch == '|') bars++;
  }
  final closing = '${bars.isOdd ? '|' : ''}${')' * open}';
  for (final fill in ['', placeholder, '($placeholder)', '$placeholder,$placeholder', '$placeholder,$placeholder,$placeholder']) {
    final relation = parseRelation('$text$fill$closing', functions: functions);
    if (relation != null) return relation;
  }
  return null;
}

/// The longest text a statement may have; what is stored in a file is cut to this before parsing.
const maxStatementLength = 160;

/// Reads one statement. [functions] are the names of the other functions of the graph, which it
/// may call (`g(x) = f(x) + 1`, `f'(x)`). Null when the text is not understood: nothing is
/// guessed.
Relation? parseRelation(String source, {Set<String> functions = const {}}) {
  if (source.length > maxStatementLength) return null;
  try {
    final (text, origin) = _normalise(source);
    return _parseRelation(text, functions, origin);
  } on FormatException {
    return null;
  }
}

Relation _parseRelation(String text, Set<String> functions, List<int> origin) {
  var s = text;
  // Where [s] begins in [text].
  var base = 0;
  String? name;
  var inputs = <String>[];
  // "f(x): y = 2x" names the function in front; any other colon divides.
  final colon = s.indexOf(':');
  if (colon > 0) {
    final label = _label.firstMatch(s.substring(0, colon).trim());
    final rest = s.substring(colon + 1);
    if (label != null && rest.contains(RegExp('[=<>]'))) {
      name = '${label[1]}${label[2]}';
      inputs = [?label[3], ?label[4]];
      base = colon + 1 + (rest.length - rest.trimLeft().length);
      s = rest.trim();
    }
  }
  s = s.replaceAll(':', '/');

  // The one comparison outside every bracket splits the statement.
  var depth = 0, at = -1, width = 0;
  for (var k = 0; k < s.length; k++) {
    final ch = s[k];
    if (ch == '(') depth++;
    if (ch == ')') depth--;
    if (depth != 0 || !'=<>'.contains(ch)) continue;
    if (at >= 0) throw const FormatException('two comparisons');
    at = k;
    width = k + 1 < s.length && s[k + 1] == '=' && ch != '=' ? 2 : 1;
    k += width - 1;
  }
  // A side of the statement: [from] is where it begins in [s], before its own blanks are cut.
  Expr parse(String side, [int from = 0]) => _Parser(
    side.trim(),
    functions,
    origin,
    base + from + (side.length - side.trimLeft().length),
  ).parse();
  if (at < 0) {
    final e = parse(s);
    return Relation(
      name: name,
      inputs: inputs.isEmpty ? const ['x'] : inputs,
      kind: RelationKind.explicit,
      expr: e,
      right: e,
    );
  }
  var comparison = s.substring(at, at + width);
  var leftText = s.substring(0, at), rightText = s.substring(at + width);
  final rightFrom = at + width;
  const flipped = {'=': '=', '<': '>', '>': '<', '<=': '>=', '>=': '<='};

  final header = _header.firstMatch(leftText.trim());
  if (header != null && name == null && !_names.contains('${header[1]}')) {
    final e = parse(rightText, rightFrom);
    return Relation(
      name: '${header[1]}${header[2]}',
      inputs: [header[3]!, ?header[4]],
      comparison: comparison,
      kind: RelationKind.explicit,
      expr: e,
      right: e,
    );
  }
  var left = parse(leftText), right = parse(rightText, rightFrom);
  bool alone(Expr side, Expr other) =>
      side.op == Op.variable &&
      _letter.hasMatch(side.name) &&
      !freeVariables(other, const {}).contains(side.name);
  // "2x < y" says the same as "y > 2x".
  if (!alone(left, right) && alone(right, left)) {
    (left, right) = (right, left);
    comparison = flipped[comparison]!;
  }
  if (alone(left, right)) {
    final v = left.name;
    if (v == 'x' && !inputs.contains('x') && inputs.isEmpty) {
      return Relation(
        name: name,
        inputs: const ['y'],
        output: 'x',
        comparison: comparison,
        kind: RelationKind.inverse,
        expr: right,
        left: left,
        right: right,
      );
    }
    final free = freeVariables(right, const {});
    return Relation(
      name: name,
      inputs: inputs.isNotEmpty
          ? inputs
          : (v == 'z' && free.contains('y') ? const ['x', 'y'] : const ['x']),
      output: v,
      comparison: comparison,
      kind: RelationKind.explicit,
      expr: right,
      left: left,
      right: right,
    );
  }
  return Relation(
    name: name,
    inputs: const ['x'],
    comparison: comparison,
    kind: RelationKind.implicit,
    expr: Expr(Op.sub, args: [left, right]),
    left: left,
    right: right,
  );
}

class _Parser {
  _Parser(this.s, this.functions, [this.origin = const [], this.offset = 0])
    : _userNames = functions.toList()..sort((a, b) => b.length.compareTo(a.length));

  final String s;
  final Set<String> functions;
  final List<String> _userNames;
  int i = 0;

  /// For every character of the whole statement the place it has in what was typed, and where
  /// [s] begins in the statement.
  final List<int> origin;
  final int offset;

  /// The place in the typed text of the character at [k] of [s]; of its end with [after].
  int place(int k, {bool after = false}) {
    final at = offset + (after ? k - 1 : k);
    if (at < 0 || at >= origin.length) return -1;
    return origin[at] + (after ? 1 : 0);
  }

  /// Brackets and bars deeper than this are refused: nothing a person writes, and files are not
  /// trusted.
  static const _maxDepth = 40;
  int depth = 0;

  /// How many bare letters stand side by side up to [_runEnd].
  int _run = 0, _runEnd = -1;

  /// Open `|…|` pairs: inside one, a bar closes it instead of opening the next.
  int bars = 0;

  /// Whether a comma separates arguments here (`max(1, 2)`) or is a decimal comma (`0,5x`).
  final separating = <bool>[false];

  Never fail() => throw FormatException('at $i', s);

  void space() {
    while (i < s.length && s.codeUnitAt(i) <= 32) {
      i++;
    }
  }

  bool eat(String sign) {
    space();
    if (!s.startsWith(sign, i)) return false;
    i += sign.length;
    return true;
  }

  static bool _digit(int c) => c >= 48 && c <= 57;
  /// A letter a variable can be: a to z, and the small Greek letters (π is the number).
  static bool _isLetter(int c) => (c >= 97 && c <= 122) || (c >= 0x3b1 && c <= 0x3c9 && c != 0x3c0);
  bool digitAt(int at) => at < s.length && _digit(s.codeUnitAt(at));
  bool letterAt(int at) => at < s.length && _isLetter(s.codeUnitAt(at));

  Expr parse() {
    final e = expression();
    space();
    if (i != s.length) fail();
    return e;
  }

  /// A `+` or `-` right before a closing bracket: the side of a limit, not an operation.
  bool sideAhead() {
    space();
    if (i >= s.length || (s[i] != '+' && s[i] != '-')) return false;
    var k = i + 1;
    while (k < s.length && s.codeUnitAt(k) <= 32) {
      k++;
    }
    return k < s.length && s[k] == ')';
  }

  Expr expression() {
    var left = term();
    while (true) {
      if (sideAhead()) return left;
      if (eat('+')) {
        left = Expr(Op.add, args: [left, term()]);
      } else if (eat('-')) {
        left = Expr(Op.sub, args: [left, term()]);
      } else {
        return left;
      }
    }
  }

  /// Something a factor can start with, so `2x`, `x(x+1)` and `3 sin x` multiply.
  bool factorAhead() {
    space();
    if (i >= s.length) return false;
    final c = s.codeUnitAt(i);
    return _digit(c) ||
        _isLetter(c) ||
        s[i] == '(' ||
        (s[i] == '.' && digitAt(i + 1)) ||
        (s[i] == '|' && bars == 0);
  }

  Expr term() {
    var left = unary();
    while (true) {
      if (eat('*')) {
        left = Expr(Op.mul, args: [left, unary()]);
      } else if (eat('/')) {
        left = Expr(Op.div, args: [left, unary()]);
      } else if (factorAhead()) {
        left = Expr(Op.mul, args: [left, power()]);
      } else {
        return left;
      }
    }
  }

  Expr unary() {
    if (sideAhead()) fail();
    if (eat('-')) return Expr(Op.neg, args: [unary()]);
    if (eat('+')) return unary();
    return power();
  }

  Expr power() {
    var base = primary();
    while (eat('!')) {
      base = Expr(Op.factorial, args: [base]);
    }
    if (!eat('^')) return base;
    // Right to left, and the exponent may carry its own sign: 2^-x, x^2^3.
    return Expr(Op.pow, args: [base, unary()]);
  }

  /// What a pair of brackets holds; [commas] says whether a comma separates arguments in it.
  T bracketed<T>(bool commas, T Function() inside) {
    if (++depth > _maxDepth) fail();
    separating.add(commas);
    final saved = bars;
    bars = 0;
    final result = inside();
    if (!eat(')')) fail();
    bars = saved;
    separating.removeLast();
    depth--;
    return result;
  }

  bool separator() => eat(',') || eat(';');

  Expr primary() {
    space();
    if (i >= s.length) fail();
    final c = s.codeUnitAt(i);
    if (_digit(c) || s[i] == '.') return number();
    if (eat('(')) return bracketed(false, expression);
    if (s[i] == '|' && bars == 0) {
      i++;
      bars++;
      if (++depth > _maxDepth) fail();
      final inner = expression();
      if (!eat('|')) fail();
      bars--;
      depth--;
      return Expr(Op.abs, args: [inner]);
    }
    if (_isLetter(c)) return name();
    // A place still to be filled in, shown while a formula is being typed.
    if (s[i] == placeholder) {
      i++;
      return Expr.variable(placeholder, start: place(i - 1), end: place(i, after: true));
    }
    fail();
  }

  Expr number() {
    final start = i;
    while (digitAt(i)) {
      i++;
    }
    final comma = i < s.length && s[i] == ',' && !separating.last;
    if (i < s.length && (s[i] == '.' || comma) && digitAt(i + 1)) {
      i++;
      while (digitAt(i)) {
        i++;
      }
    }
    final value = double.tryParse(s.substring(start, i).replaceFirst(',', '.'));
    if (value == null) fail();
    return Expr.number(value, start: place(start), end: place(i, after: true));
  }

  /// The argument of a function: what its brackets hold, or without brackets the next factor
  /// (`sin x`, `cos x^2`).
  Expr argument() {
    space();
    if (i < s.length && s[i] == '^') fail();
    if (i < s.length && s[i] == '(') return primary();
    return unary();
  }

  Expr name() {
    final first = i;
    // d/dx …
    if (s.startsWith('d/d', i) && letterAt(i + 3) && !letterAt(i + 4)) {
      final v = s[i + 3];
      i += 4;
      return Expr(Op.derivative, name: v, args: [argument()]);
    }
    // Another function of the graph, possibly derived: f(x), g'(2x).
    for (final user in _userNames) {
      if (!s.startsWith(user, i)) continue;
      var k = i + user.length, primes = 0;
      while (k < s.length && s[k] == "'") {
        primes++;
        k++;
      }
      while (k < s.length && s.codeUnitAt(k) <= 32) {
        k++;
      }
      if (k >= s.length || s[k] != '(' || primes > 3) continue;
      i = k + 1;
      final args = bracketed(true, () {
        final list = [expression()];
        while (separator()) {
          list.add(expression());
        }
        return list;
      });
      return Expr(
        Op.user,
        name: user,
        args: args,
        order: primes,
        start: place(first),
        end: place(first + user.length + primes, after: true),
      );
    }
    final word = _names.firstWhere((n) => s.startsWith(n, i), orElse: () => '');
    if (word.isEmpty) {
      // A letter of its own: the variable or a parameter, with a number below it if wanted (a_1).
      // Three bare letters in a row are a word that is not known, not a product.
      _run = i == _runEnd ? _run + 1 : 1;
      if (_run >= 3) fail();
      var id = s[i++];
      _runEnd = i;
      if (i + 1 < s.length && s[i] == '_' && digitAt(i + 1)) {
        id += s[i + 1];
        i += 2;
      }
      return Expr.variable(id, start: place(first), end: place(i, after: true));
    }
    i += word.length;
    final from = place(first), to = place(i, after: true);
    if (_constants.contains(word)) return Expr(Op.constant, name: word, start: from, end: to);
    if (_calculus.contains(word)) return calculus(word);
    if (binaryFunctions.containsKey(word)) {
      if (!eat('(')) fail();
      return bracketed(true, () {
        final a = expression();
        if (!separator()) fail();
        return Expr(Op.call, name: word, args: [a, expression()], start: from, end: to);
      });
    }
    // log_2(x), log_a x, log_(x+1)(x): the base sits below the name.
    if (word == 'log' && i < s.length && s[i] == '_') {
      i++;
      final Expr base;
      if (digitAt(i)) {
        base = number();
      } else if (letterAt(i)) {
        base = Expr.variable(s[i++]);
      } else if (eat('(')) {
        base = bracketed(false, expression);
      } else {
        fail();
      }
      return Expr(Op.call, name: 'log', args: [base, argument()], start: from, end: to);
    }
    return Expr(Op.call, name: word, args: [argument()], start: from, end: to);
  }

  /// A single letter standing as an argument: the variable something is done over.
  String? bareVariable(Expr e) =>
      e.op == Op.variable && e.name.length == 1 ? e.name : null;

  Expr calculus(String word) {
    if (!eat('(')) fail();
    return bracketed(true, () {
      switch (word) {
        case 'diff' || 'deriv' || 'derivar':
          final body = expression();
          var v = '';
          if (separator()) v = bareVariable(expression()) ?? fail();
          return Expr(Op.derivative, name: v, args: [body]);
        case 'int' || 'integral' || 'integrar':
          final body = expression();
          // int(f) o int(f, t): indefinida.
          if (!separator()) return Expr(Op.integral, args: [body]);
          var a = expression();
          if (!separator()) return Expr(Op.integral, name: bareVariable(a) ?? fail(), args: [body]);
          var b = expression();
          var v = '';
          if (separator()) {
            // int(body, t, from, to)
            v = bareVariable(a) ?? fail();
            a = b;
            b = expression();
          }
          return Expr(Op.integral, name: v, args: [body, a, b]);
        case 'lim' || 'limite':
          final body = expression();
          if (!separator()) fail();
          var v = '';
          space();
          final arrow = RegExp(r'([a-z])\s*->').matchAsPrefix(s, i);
          if (arrow != null) {
            v = arrow[1]!;
            i = arrow.end;
          }
          var at = expression();
          if (arrow == null && separator()) {
            v = bareVariable(at) ?? fail();
            at = expression();
          }
          final side = eat('+') ? 1 : (eat('-') ? -1 : 0);
          return Expr(Op.limit, name: v, args: [body, at], order: side);
        default:
          // sum(k, 1, 10, k^2)
          final v = bareVariable(expression()) ?? fail();
          if (!separator()) fail();
          final a = expression();
          if (!separator()) fail();
          final b = expression();
          if (!separator()) fail();
          return Expr(Op.series, name: v, args: [a, b, expression()], order: word == 'sum' ? 0 : 1);
      }
    });
  }
}

/// A compiled expression: reads its variables from the slots of an environment.
typedef Compiled = double Function(Float64List env);

/// A function of the graph that others may call.
class FunctionDef {
  final List<String> inputs;
  final Expr body;
  const FunctionDef(this.inputs, this.body);
}

/// Gauss–Legendre nodes and weights (5 points) on [-1, 1].
const _glNodes = [0.0, 0.5384693101056831, -0.5384693101056831, 0.906179845938664, -0.906179845938664];
const _glWeights = [
  0.5688888888888889,
  0.47862867049936647,
  0.47862867049936647,
  0.23692688505618908,
  0.23692688505618908,
];

/// Everything a graph evaluates, compiled once against one environment: the functions share
/// their parameters, and may call each other.
class Program {
  Program(this.definitions);

  final Map<String, FunctionDef> definitions;
  final _slots = <String, int>{};

  /// Values of every variable and parameter, by slot. Grown as slots are handed out.
  Float64List env = Float64List(16);

  int slot(String name) {
    final index = _slots.putIfAbsent(name, () => _slots.length);
    if (index >= env.length) {
      env = Float64List(env.length * 2)..setAll(0, env);
    }
    return index;
  }

  /// Sets the parameter or variable [name]; ignored when nothing compiled uses it.
  void set(String name, double value) {
    final index = _slots[name];
    if (index != null) env[index] = value;
  }

  // Compiled closures capture `this` and read [env] each time, so growing it is safe.
  final _calling = <String>[];
  final _renames = <Map<String, int>>[];

  /// How much more work sums, integrals, limits and derivatives may do before they give up and
  /// answer NaN. Whoever evaluates sets it first ([refuel]): something typed, or read from a
  /// file, must not be able to stall the page (three sums inside each other are billions of
  /// steps for every point of a curve).
  int fuel = plotFuel;
  static const plotFuel = 3000000;
  void refuel([int amount = plotFuel]) => fuel = amount;

  /// Calculus inside calculus multiplies the work; deeper than this is refused.
  static const _maxNesting = 3;
  int _nesting = 0;

  int _resolve(String name) {
    for (var k = _renames.length - 1; k >= 0; k--) {
      final index = _renames[k][name];
      if (index != null) return index;
    }
    return slot(name);
  }

  /// Compiles [e]; [variable] is what "the variable" means where none is named (`diff(x^2)`).
  /// Throws [FormatException] for a function that calls itself or is not there.
  Compiled compile(Expr e, {String variable = 'x'}) {
    final a = e.args;
    Compiled arg(int k) => compile(a[k], variable: variable);
    switch (e.op) {
      case Op.number:
        final v = e.value;
        return (_) => v;
      case Op.variable:
        final index = _resolve(e.name);
        return (_) => env[index];
      case Op.constant:
        final v = switch (e.name) {
          'pi' => math.pi,
          'e' => math.e,
          'inf' => double.infinity,
          _ => double.nan,
        };
        return (_) => v;
      case Op.neg:
        final x = arg(0);
        return (_) => -x(env);
      case Op.add:
        final x = arg(0), y = arg(1);
        return (_) => x(env) + y(env);
      case Op.sub:
        final x = arg(0), y = arg(1);
        return (_) => x(env) - y(env);
      case Op.mul:
        final x = arg(0), y = arg(1);
        return (_) => x(env) * y(env);
      case Op.div:
        final x = arg(0), y = arg(1);
        return (_) => x(env) / y(env);
      case Op.pow:
        final x = arg(0), y = arg(1);
        return (_) => realPow(x(env), y(env));
      case Op.abs:
        final x = arg(0);
        return (_) => x(env).abs();
      case Op.factorial:
        final x = arg(0);
        return (_) => _factorial(x(env));
      case Op.call:
        if (a.length == 2) {
          final x = arg(0), y = arg(1);
          if (e.name == 'log') {
            return (_) {
              final base = x(env);
              return base <= 0 || base == 1 ? double.nan : math.log(y(env)) / math.log(base);
            };
          }
          final f = binaryFunctions[e.name];
          if (f == null) throw FormatException('unknown ${e.name}');
          return (_) => f(x(env), y(env));
        }
        final f = unaryFunctions[e.name];
        if (f == null) throw FormatException('unknown ${e.name}');
        final x = arg(0);
        return (_) => f(x(env));
      case Op.user:
        return _call(e, variable);
      case Op.derivative:
        return _nested(() {
          final index = _resolve(e.name.isEmpty ? variable : e.name);
          return _derivative(arg(0), index);
        });
      case Op.integral:
        if (a.length < 3) throw const FormatException('indefinite integral');
        return _nested(() {
          final lo = arg(1), hi = arg(2);
          final v = e.name.isEmpty ? variable : e.name;
          // The variable inside is its own: int(x^2, 0, x) integrates up to the outer x.
          final index = slot('∫${_slots.length}');
          _renames.add({v: index});
          final Compiled body;
          try {
            body = compile(a[0], variable: v);
          } finally {
            _renames.removeLast();
          }
          return (_) => _integrate(body, index, lo(env), hi(env));
        });
      case Op.limit:
        return _nested(() {
          final at = arg(1);
          final v = e.name.isEmpty ? variable : e.name;
          final index = slot('→${_slots.length}');
          _renames.add({v: index});
          final Compiled body;
          try {
            body = compile(a[0], variable: v);
          } finally {
            _renames.removeLast();
          }
          final side = e.order;
          return (_) => _limit(body, index, at(env), side);
        });
      case Op.series:
        return _nested(() {
          final lo = arg(0), hi = arg(1);
          final index = slot('Σ${_slots.length}');
          _renames.add({e.name: index});
          final Compiled body;
          try {
            body = compile(a[2], variable: variable);
          } finally {
            _renames.removeLast();
          }
          final product = e.order == 1;
          return (_) {
            final from = lo(env), to = hi(env);
            if (!from.isFinite || !to.isFinite || to - from > 2000) return double.nan;
            var total = product ? 1.0 : 0.0;
            for (var k = from.ceilToDouble(); k <= to; k++) {
              if (--fuel < 0) return double.nan;
              env[index] = k;
              final v = body(env);
              total = product ? total * v : total + v;
            }
            return total;
          };
        });
    }
  }

  Compiled _nested(Compiled Function() build) {
    if (++_nesting > _maxNesting) throw const FormatException('nested too deep');
    try {
      return build();
    } finally {
      _nesting--;
    }
  }

  Compiled _call(Expr e, String variable) {
    final def = definitions[e.name];
    if (def == null || def.inputs.length < e.args.length || e.args.isEmpty) {
      throw FormatException('unknown ${e.name}');
    }
    if (_calling.contains(e.name) || _calling.length > 12) {
      throw FormatException('${e.name} calls itself');
    }
    final args = [for (final a in e.args) compile(a, variable: variable)];
    // The called function sees its own variables, whatever the caller's are named.
    final own = [for (var k = 0; k < args.length; k++) slot('${e.name}·$k')];
    _calling.add(e.name);
    _renames.add({for (var k = 0; k < own.length; k++) def.inputs[k]: own[k]});
    Compiled body;
    try {
      body = compile(def.body, variable: def.inputs.first);
      for (var k = 0; k < e.order; k++) {
        body = _derivative(body, own.first);
      }
    } finally {
      _renames.removeLast();
      _calling.removeLast();
    }
    if (args.length == 1) {
      final x = args[0], index = own[0];
      return (_) {
        final v = x(env), kept = env[index];
        env[index] = v;
        final result = body(env);
        env[index] = kept;
        return result;
      };
    }
    final x = args[0], y = args[1], ix = own[0], iy = own[1];
    return (_) {
      final vx = x(env), vy = y(env), kx = env[ix], ky = env[iy];
      env[ix] = vx;
      env[iy] = vy;
      final result = body(env);
      env[ix] = kx;
      env[iy] = ky;
      return result;
    };
  }

  /// The derivative of [f] along the slot [index].
  Compiled derivativeOf(Compiled f, int index) => _derivative(f, index);

  /// The integral of [f] along the slot [index] from [lo] to [hi].
  double integrate(Compiled f, int index, double lo, double hi) {
    final kept = env[index];
    final result = _integrate(f, index, lo, hi);
    env[index] = kept;
    return result;
  }

  /// The slope of [f] along the slot [index], from five points around where it stands.
  Compiled _derivative(Compiled f, int index) => (_) {
    final x = env[index];
    if (!x.isFinite || (fuel -= 4) < 0) return double.nan;
    final h = 1e-3 * math.max(1.0, x.abs());
    env[index] = x + 2 * h;
    final a = f(env);
    env[index] = x + h;
    final b = f(env);
    env[index] = x - h;
    final c = f(env);
    env[index] = x - 2 * h;
    final d = f(env);
    env[index] = x;
    return (-a + 8 * b - 8 * c + d) / (12 * h);
  };

  double _integrate(Compiled f, int index, double lo, double hi) {
    if (!lo.isFinite || !hi.isFinite || (fuel -= 80) < 0) return double.nan;
    if (lo == hi) return 0;
    const pieces = 16;
    final width = (hi - lo) / pieces;
    var total = 0.0;
    for (var k = 0; k < pieces; k++) {
      final mid = lo + (k + 0.5) * width;
      for (var n = 0; n < 5; n++) {
        env[index] = mid + _glNodes[n] * width / 2;
        total += _glWeights[n] * f(env);
      }
    }
    return total * width / 2;
  }

  double _limit(Compiled f, int index, double at, int side) {
    if (at.isNaN || (fuel -= 12) < 0) return double.nan;
    double from(double direction) {
      // Closer and closer; the last two steps have to agree.
      var previous = double.nan, last = double.nan;
      for (var k = 2; k <= 7; k++) {
        final step = math.pow(10.0, -k).toDouble();
        env[index] = at.isInfinite
            ? at.sign * math.pow(10.0, k + 1)
            : at + direction * step * math.max(1.0, at.abs());
        previous = last;
        last = f(env);
      }
      if (last.isNaN || previous.isNaN) return double.nan;
      if (last.isInfinite) return last;
      // Still running away: it has no finite limit.
      if (last.abs() > 1e5 && last.abs() > previous.abs() * 2) {
        return last.sign * double.infinity;
      }
      return (last - previous).abs() <= 1e-4 * math.max(1.0, last.abs()) ? last : double.nan;
    }

    if (at.isInfinite) return from(1);
    if (side != 0) return from(side.toDouble());
    final l = from(-1), r = from(1);
    if (l.isNaN || r.isNaN) return double.nan;
    if (l.isInfinite || r.isInfinite) return l == r ? l : double.nan;
    return (l - r).abs() <= 1e-3 * math.max(1.0, l.abs()) ? (l + r) / 2 : double.nan;
  }

  // ---------------------------------------------------------------- complex numbers

  /// Compiles [e] over the complex numbers and gives the real value where the result is real.
  /// Used only for statements that mention `i`, `Re`, `Im`, `arg` or `conj`.
  Compiled compileComplex(Expr e, {String variable = 'x'}) {
    final f = _complex(e, variable);
    return (_) {
      final (re, im) = f();
      return im.abs() <= 1e-9 * math.max(1.0, re.abs()) ? re : double.nan;
    };
  }

  static bool _mentionsComplex(Expr e) => e.nodes.any(
    (n) =>
        (n.op == Op.constant && n.name == 'i') ||
        (n.op == Op.call && const {'re', 'im', 'arg', 'conj'}.contains(n.name)),
  );

  (double, double) Function() _complex(Expr e, String variable) {
    if (!_mentionsComplex(e)) {
      final f = compile(e, variable: variable);
      return () => (f(env), 0);
    }
    final a = e.args;
    (double, double) Function() arg(int k) => _complex(a[k], variable);
    switch (e.op) {
      case Op.constant:
        return () => (0, 1);
      case Op.neg:
        final x = arg(0);
        return () {
          final (r, i) = x();
          return (-r, -i);
        };
      case Op.add:
        final x = arg(0), y = arg(1);
        return () {
          final (ar, ai) = x();
          final (br, bi) = y();
          return (ar + br, ai + bi);
        };
      case Op.sub:
        final x = arg(0), y = arg(1);
        return () {
          final (ar, ai) = x();
          final (br, bi) = y();
          return (ar - br, ai - bi);
        };
      case Op.mul:
        final x = arg(0), y = arg(1);
        return () {
          final (ar, ai) = x();
          final (br, bi) = y();
          return (ar * br - ai * bi, ar * bi + ai * br);
        };
      case Op.div:
        final x = arg(0), y = arg(1);
        return () => _cdiv(x(), y());
      case Op.pow:
        final x = arg(0), y = arg(1);
        return () {
          final base = x();
          final (er, ei) = y();
          if (base.$1 == 0 && base.$2 == 0) return (er > 0 ? 0.0 : double.nan, 0.0);
          // Whole powers by multiplying, so (1+i)^2 is exactly 2i.
          if (ei == 0 && er == er.roundToDouble() && er.abs() <= 64) {
            var result = (1.0, 0.0);
            for (var k = 0; k < er.abs(); k++) {
              result = (
                result.$1 * base.$1 - result.$2 * base.$2,
                result.$1 * base.$2 + result.$2 * base.$1,
              );
            }
            return er < 0 ? _cdiv((1, 0), result) : result;
          }
          final (lr, li) = _cln(base);
          return _cexp((lr * er - li * ei, lr * ei + li * er));
        };
      case Op.abs:
        final x = arg(0);
        return () {
          final (r, i) = x();
          return (math.sqrt(r * r + i * i), 0);
        };
      case Op.call when a.length == 1:
        final x = arg(0);
        switch (e.name) {
          case 're':
            return () => (x().$1, 0);
          case 'im':
            return () => (x().$2, 0);
          case 'arg':
            return () {
              final (r, i) = x();
              return (math.atan2(i, r), 0);
            };
          case 'conj':
            return () {
              final (r, i) = x();
              return (r, -i);
            };
          case 'abs':
            return () {
              final (r, i) = x();
              return (math.sqrt(r * r + i * i), 0);
            };
          case 'exp':
            return () => _cexp(x());
          case 'ln':
            return () => _cln(x());
          case 'sqrt':
            return () {
              final (lr, li) = _cln(x());
              return _cexp((lr / 2, li / 2));
            };
          case 'sin' || 'sen':
            return () {
              final (r, i) = x();
              return (math.sin(r) * _cosh(i), math.cos(r) * _sinh(i));
            };
          case 'cos':
            return () {
              final (r, i) = x();
              return (math.cos(r) * _cosh(i), -math.sin(r) * _sinh(i));
            };
          case 'tan' || 'tg':
            return () {
              final (r, i) = x();
              return _cdiv(
                (math.sin(r) * _cosh(i), math.cos(r) * _sinh(i)),
                (math.cos(r) * _cosh(i), -math.sin(r) * _sinh(i)),
              );
            };
        }
        final f = unaryFunctions[e.name];
        if (f == null) throw FormatException('unknown ${e.name}');
        return () {
          final (r, i) = x();
          return i == 0 ? (f(r), 0) : (double.nan, 0);
        };
      default:
        // Anything else is worked out over the reals where its parts are real.
        final parts = [for (var k = 0; k < a.length; k++) arg(k)];
        final real = Expr(
          e.op,
          value: e.value,
          name: e.name,
          order: e.order,
          args: [for (var k = 0; k < a.length; k++) Expr.variable('ℂ$k·${_slots.length}')],
        );
        final slots = [for (final v in real.args) slot(v.name)];
        final f = compile(real, variable: variable);
        return () {
          for (var k = 0; k < parts.length; k++) {
            final (r, i) = parts[k]();
            env[slots[k]] = i == 0 ? r : double.nan;
          }
          return (f(env), 0);
        };
    }
  }

  static (double, double) _cdiv((double, double) a, (double, double) b) {
    final d = b.$1 * b.$1 + b.$2 * b.$2;
    return ((a.$1 * b.$1 + a.$2 * b.$2) / d, (a.$2 * b.$1 - a.$1 * b.$2) / d);
  }

  static (double, double) _cexp((double, double) a) {
    final m = math.exp(a.$1);
    return (m * math.cos(a.$2), m * math.sin(a.$2));
  }

  static (double, double) _cln((double, double) a) =>
      (math.log(math.sqrt(a.$1 * a.$1 + a.$2 * a.$2)), math.atan2(a.$2, a.$1));
}
