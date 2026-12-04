// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:math' as math;

import '../models/sheet_body.dart';

/// Valor de una celda ya calculado.
sealed class CellValue {
  const CellValue();
}

class EmptyValue extends CellValue {
  const EmptyValue();
}

class NumberValue extends CellValue {
  const NumberValue(this.value);
  final double value;
}

class TextValue extends CellValue {
  const TextValue(this.value);
  final String value;
}

class BoolValue extends CellValue {
  const BoolValue(this.value);
  final bool value;
}

/// Error con el código de las hojas de cálculo (`#DIV/0!`, `#REF!`…).
class ErrorValue extends CellValue {
  const ErrorValue(this.code);
  final String code;

  static const div0 = ErrorValue('#DIV/0!');
  static const ref = ErrorValue('#REF!');
  static const name = ErrorValue('#NAME?');
  static const value = ErrorValue('#VALUE!');
  static const circular = ErrorValue('#CIRC!');
  static const na = ErrorValue('#N/A');
}

class _Fail implements Exception {
  const _Fail(this.error);
  final ErrorValue error;
}

// ---------------------------------------------------------------------------
// Tokens y árbol
// ---------------------------------------------------------------------------

enum _T { number, string, ref, range, name, op, lparen, rparen, sep, end }

class _Tok {
  const _Tok(this.type, this.text, this.start, this.end);
  final _T type;
  final String text;
  final int start, end;
}

final _refRe = RegExp(r'^\$?[A-Za-z]{1,3}\$?\d{1,5}');

List<_Tok> _tokenize(String s) {
  final out = <_Tok>[];
  var i = 0;
  while (i < s.length) {
    final c = s[i];
    if (c == ' ' || c == '\t' || c == '\n') {
      i++;
      continue;
    }
    if (c == '"') {
      final b = StringBuffer();
      var j = i + 1;
      while (j < s.length) {
        if (s[j] == '"') {
          if (j + 1 < s.length && s[j + 1] == '"') {
            b.write('"');
            j += 2;
            continue;
          }
          break;
        }
        b.write(s[j]);
        j++;
      }
      out.add(_Tok(_T.string, b.toString(), i, j + 1));
      i = j + 1;
      continue;
    }
    final num = RegExp(r'(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?').matchAsPrefix(s, i);
    if (num != null) {
      out.add(_Tok(_T.number, num[0]!, i, num.end));
      i = num.end;
      continue;
    }
    final ref = _refRe.matchAsPrefix(s.substring(i));
    if (ref != null) {
      final end = i + ref.end;
      final after = end < s.length ? s[end] : '';
      if (!RegExp(r'[A-Za-z0-9_.(]').hasMatch(after) || after == ':') {
        if (after == ':') {
          final second = _refRe.matchAsPrefix(s.substring(end + 1));
          if (second != null) {
            final e2 = end + 1 + second.end;
            out.add(_Tok(_T.range, s.substring(i, e2), i, e2));
            i = e2;
            continue;
          }
        }
        out.add(_Tok(_T.ref, s.substring(i, end), i, end));
        i = end;
        continue;
      }
    }
    final name = RegExp(r'^[A-Za-zÀ-ÿ_][A-Za-zÀ-ÿ0-9_.]*').matchAsPrefix(s.substring(i));
    if (name != null) {
      out.add(_Tok(_T.name, name[0]!, i, i + name.end));
      i += name.end;
      continue;
    }
    final op = const ['<=', '>=', '<>', '+', '-', '*', '/', '^', '&', '=', '<', '>', '%']
        .where((o) => s.startsWith(o, i))
        .firstOrNull;
    if (op != null) {
      out.add(_Tok(_T.op, op, i, i + op.length));
      i += op.length;
      continue;
    }
    if (c == '(') {
      out.add(_Tok(_T.lparen, c, i, i + 1));
    } else if (c == ')') {
      out.add(_Tok(_T.rparen, c, i, i + 1));
    } else if (c == ',' || c == ';') {
      out.add(_Tok(_T.sep, c, i, i + 1));
    } else {
      throw const _Fail(ErrorValue.name);
    }
    i++;
  }
  out.add(_Tok(_T.end, '', s.length, s.length));
  return out;
}

sealed class _Node {}

class _Num extends _Node {
  _Num(this.v);
  final double v;
}

class _Str extends _Node {
  _Str(this.v);
  final String v;
}

class _Bool extends _Node {
  _Bool(this.v);
  final bool v;
}

class _Ref extends _Node {
  _Ref(this.row, this.col);
  final int row, col;
}

class _Range extends _Node {
  _Range(this.r0, this.c0, this.r1, this.c1);
  final int r0, c0, r1, c1;
}

class _Unary extends _Node {
  _Unary(this.op, this.a);
  final String op;
  final _Node a;
}

class _Bin extends _Node {
  _Bin(this.op, this.a, this.b);
  final String op;
  final _Node a, b;
}

class _Call extends _Node {
  _Call(this.name, this.args);
  final String name;
  final List<_Node> args;
}

class _Parser {
  _Parser(this.t);
  final List<_Tok> t;
  int i = 0;

  _Tok get peek => t[i];
  _Tok next() => t[i++];

  _Node parse() {
    final n = _compare();
    if (peek.type != _T.end) throw const _Fail(ErrorValue.name);
    return n;
  }

  _Node _compare() {
    var a = _concat();
    while (peek.type == _T.op && const ['=', '<>', '<', '>', '<=', '>='].contains(peek.text)) {
      final op = next().text;
      a = _Bin(op, a, _concat());
    }
    return a;
  }

  _Node _concat() {
    var a = _additive();
    while (peek.type == _T.op && peek.text == '&') {
      next();
      a = _Bin('&', a, _additive());
    }
    return a;
  }

  _Node _additive() {
    var a = _term();
    while (peek.type == _T.op && (peek.text == '+' || peek.text == '-')) {
      final op = next().text;
      a = _Bin(op, a, _term());
    }
    return a;
  }

  _Node _term() {
    var a = _power();
    while (peek.type == _T.op && (peek.text == '*' || peek.text == '/')) {
      final op = next().text;
      a = _Bin(op, a, _power());
    }
    return a;
  }

  _Node _power() {
    final a = _unary();
    if (peek.type == _T.op && peek.text == '^') {
      next();
      return _Bin('^', a, _power());
    }
    return a;
  }

  _Node _unary() {
    if (peek.type == _T.op && (peek.text == '-' || peek.text == '+')) {
      final op = next().text;
      return _Unary(op, _unary());
    }
    var a = _primary();
    while (peek.type == _T.op && peek.text == '%') {
      next();
      a = _Bin('/', a, _Num(100));
    }
    return a;
  }

  _Node _primary() {
    final tok = next();
    switch (tok.type) {
      case _T.number:
        return _Num(double.parse(tok.text));
      case _T.string:
        return _Str(tok.text);
      case _T.ref:
        final (r, c) = parseCellRef(tok.text.replaceAll(r'$', ''))!;
        return _Ref(r, c);
      case _T.range:
        final ((r0, c0), (r1, c1)) = parseRange(tok.text.replaceAll(r'$', ''))!;
        return _Range(r0, c0, r1, c1);
      case _T.lparen:
        final n = _compare();
        if (next().type != _T.rparen) throw const _Fail(ErrorValue.name);
        return n;
      case _T.name:
        final up = tok.text.toUpperCase();
        if (peek.type == _T.lparen) {
          next();
          final args = <_Node>[];
          if (peek.type != _T.rparen) {
            while (true) {
              args.add(_compare());
              if (peek.type == _T.sep) {
                next();
                continue;
              }
              break;
            }
          }
          if (next().type != _T.rparen) throw const _Fail(ErrorValue.name);
          return _Call(_aliases[up] ?? up, args);
        }
        if (up == 'TRUE' || up == 'VERDADERO') return _Bool(true);
        if (up == 'FALSE' || up == 'FALSO') return _Bool(false);
        throw const _Fail(ErrorValue.name);
      default:
        throw const _Fail(ErrorValue.name);
    }
  }
}

/// Nombres en español (como en Excel/Sheets en español) → nombre interno.
const _aliases = <String, String>{
  'SUMA': 'SUM',
  'PROMEDIO': 'AVERAGE',
  'CONTAR': 'COUNT',
  'CONTARA': 'COUNTA',
  'SI': 'IF',
  'Y': 'AND',
  'O': 'OR',
  'NO': 'NOT',
  'REDONDEAR': 'ROUND',
  'RAIZ': 'SQRT',
  'RAÍZ': 'SQRT',
  'POTENCIA': 'POWER',
  'RESIDUO': 'MOD',
  'ENTERO': 'INT',
  'SENO': 'SIN',
  'MEDIANA': 'MEDIAN',
  'DESVEST': 'STDEV',
  'DESVEST.M': 'STDEV',
  'STDEV.S': 'STDEV',
  'VAR.S': 'VAR',
  'CONCATENAR': 'CONCAT',
  'CONCATENATE': 'CONCAT',
  'LARGO': 'LEN',
  'MAYUSC': 'UPPER',
  'MINUSC': 'LOWER',
  'ESPACIOS': 'TRIM',
  'IZQUIERDA': 'LEFT',
  'DERECHA': 'RIGHT',
  'EXTRAE': 'MID',
  'CONTAR.SI': 'COUNTIF',
  'SUMAR.SI': 'SUMIF',
  'PROMEDIO.SI': 'AVERAGEIF',
  'PRODUCTO': 'PRODUCT',
  'SI.ERROR': 'IFERROR',
  'MAX': 'MAX',
  'MIN': 'MIN',
};

/// Funciones que se ofrecen al escribir (nombre visible, inserción).
const sheetFunctionHints = [
  'SUM', 'AVERAGE', 'MIN', 'MAX', 'COUNT', 'IF', 'ROUND', 'SQRT', 'COUNTIF', 'SUMIF', //
  'MEDIAN', 'STDEV', 'ABS', 'POWER', 'CONCAT', 'IFERROR',
];

// ---------------------------------------------------------------------------
// Evaluación
// ---------------------------------------------------------------------------

/// Calcula los valores de una hoja. Las fórmulas se evalúan bajo demanda y
/// se cachean hasta [invalidate] (cualquier cambio de la hoja).
class SheetEngine {
  SheetEngine(this.tab);

  SheetTab tab;
  final _cache = <String, CellValue>{};
  final _visiting = <String>{};
  final _parsed = <String, Object>{}; // raw → _Node | ErrorValue

  void invalidate() => _cache.clear();

  CellValue valueAt(int row, int col) {
    final key = cellRef(row, col);
    final cached = _cache[key];
    if (cached != null) return cached;
    final cell = tab.cells[key];
    if (cell == null || cell.raw.isEmpty) return const EmptyValue();
    if (!cell.isFormula) return _cache[key] = literal(cell.raw, cell.format);
    if (_visiting.contains(key)) return ErrorValue.circular;
    _visiting.add(key);
    try {
      final node = _parse(cell.raw);
      final v = node is ErrorValue ? node : _scalar(_eval(node as _Node));
      return _cache[key] = v;
    } on _Fail catch (f) {
      return _cache[key] = f.error;
    } on StackOverflowError {
      return _cache[key] = ErrorValue.circular;
    } finally {
      _visiting.remove(key);
    }
  }

  Object _parse(String raw) => _parsed.putIfAbsent(raw, () {
        try {
          return _Parser(_tokenize(raw.substring(1))).parse();
        } on _Fail catch (f) {
          return f.error;
        } catch (_) {
          return ErrorValue.name;
        }
      });

  /// Lo que se escribe sin `=`: número (admite coma decimal y %), booleano o
  /// texto.
  static CellValue literal(String raw, [CellFormat format = CellFormat.auto]) {
    if (format == CellFormat.text) return TextValue(raw);
    final t = raw.trim();
    final pct = t.endsWith('%');
    final core = (pct ? t.substring(0, t.length - 1) : t).replaceAll(RegExp(r'^[$€£]'), '').trim();
    final normalized = RegExp(r'^-?\d+,\d+$').hasMatch(core) ? core.replaceAll(',', '.') : core;
    final n = double.tryParse(normalized);
    if (n != null && core.isNotEmpty) return NumberValue(pct ? n / 100 : n);
    final up = t.toUpperCase();
    if (up == 'TRUE' || up == 'VERDADERO') return const BoolValue(true);
    if (up == 'FALSE' || up == 'FALSO') return const BoolValue(false);
    return TextValue(raw);
  }

  CellValue _scalar(Object v) => v is List<CellValue> ? (v.isEmpty ? const EmptyValue() : v.first) : v as CellValue;

  /// Un nodo vale un valor o, si es un rango, una lista de valores.
  Object _eval(_Node n) {
    switch (n) {
      case _Num():
        return NumberValue(n.v);
      case _Str():
        return TextValue(n.v);
      case _Bool():
        return BoolValue(n.v);
      case _Ref():
        if (n.row >= SheetTab.maxRows || n.col >= SheetTab.maxCols) throw const _Fail(ErrorValue.ref);
        final v = valueAt(n.row, n.col);
        if (v is ErrorValue) throw _Fail(v);
        return v;
      case _Range():
        if ((n.r1 - n.r0 + 1) * (n.c1 - n.c0 + 1) > 200000) throw const _Fail(ErrorValue.ref);
        return <CellValue>[
          for (var r = n.r0; r <= n.r1; r++)
            for (var c = n.c0; c <= n.c1; c++) valueAt(r, c),
        ];
      case _Unary():
        final a = _num(_scalar(_eval(n.a)));
        return NumberValue(n.op == '-' ? -a : a);
      case _Bin():
        final a = _scalar(_eval(n.a)), b = _scalar(_eval(n.b));
        switch (n.op) {
          case '&':
            return TextValue(_text(a) + _text(b));
          case '=' || '<>' || '<' || '>' || '<=' || '>=':
            final cmp = _compare(a, b);
            return BoolValue(switch (n.op) {
              '=' => cmp == 0,
              '<>' => cmp != 0,
              '<' => cmp < 0,
              '>' => cmp > 0,
              '<=' => cmp <= 0,
              _ => cmp >= 0,
            });
        }
        final x = _num(a), y = _num(b);
        final r = switch (n.op) {
          '+' => x + y,
          '-' => x - y,
          '*' => x * y,
          '/' => y == 0 ? throw const _Fail(ErrorValue.div0) : x / y,
          _ => math.pow(x, y).toDouble(),
        };
        if (!r.isFinite) throw const _Fail(ErrorValue.value);
        return NumberValue(r);
      case _Call():
        return _call(n);
    }
  }

  static double _num(CellValue v) => switch (v) {
        NumberValue(:final value) => value,
        BoolValue(:final value) => value ? 1 : 0,
        EmptyValue() => 0,
        TextValue(:final value) => switch (literal(value)) {
            NumberValue(:final value) => value,
            _ => throw const _Fail(ErrorValue.value),
          },
        ErrorValue() => throw _Fail(v),
      };

  static String _text(CellValue v) => switch (v) {
        NumberValue(:final value) => formatNumber(value),
        TextValue(:final value) => value,
        BoolValue(:final value) => value ? 'TRUE' : 'FALSE',
        EmptyValue() => '',
        ErrorValue() => throw _Fail(v),
      };

  static bool _bool(CellValue v) => switch (v) {
        BoolValue(:final value) => value,
        NumberValue(:final value) => value != 0,
        EmptyValue() => false,
        TextValue(:final value) => value.toUpperCase() == 'TRUE' || value.toUpperCase() == 'VERDADERO',
        ErrorValue() => throw _Fail(v),
      };

  static int _compare(CellValue a, CellValue b) {
    if (a is ErrorValue) throw _Fail(a);
    if (b is ErrorValue) throw _Fail(b);
    final an = a is NumberValue || a is EmptyValue || a is BoolValue;
    final bn = b is NumberValue || b is EmptyValue || b is BoolValue;
    if (an && bn) return _num(a).compareTo(_num(b));
    return _text(a).toLowerCase().compareTo(_text(b).toLowerCase());
  }

  /// Valores de los argumentos aplanados (rangos incluidos).
  List<CellValue> _flat(List<_Node> args) => [
        for (final a in args)
          if (_eval(a) case final List<CellValue> list) ...list else _eval(a) as CellValue,
      ];

  /// Números de los argumentos: en rangos se ignora el texto (como Excel).
  List<double> _numbers(List<_Node> args) {
    final out = <double>[];
    for (final a in args) {
      final v = _eval(a);
      if (v is List<CellValue>) {
        for (final x in v) {
          if (x is ErrorValue) throw _Fail(x);
          if (x is NumberValue) out.add(x.value);
        }
      } else {
        final s = v as CellValue;
        if (s is! EmptyValue) out.add(_num(s));
      }
    }
    return out;
  }

  /// Criterio de CONTAR.SI/SUMAR.SI: `">5"`, `"<>x"`, `"=3"` o un valor.
  static bool Function(CellValue) _criterion(CellValue c) {
    final text = c is TextValue ? c.value : null;
    final m = text == null ? null : RegExp(r'^(<=|>=|<>|<|>|=)(.*)$').firstMatch(text);
    final op = m?[1] ?? '=';
    final target = m != null ? literal(m[2]!) : c;
    return (v) {
      if (v is ErrorValue) return false;
      if (target is TextValue && op == '=' && (v is TextValue || v is EmptyValue)) {
        final pattern = RegExp(
            '^${RegExp.escape(target.value).replaceAll(r'\*', '.*').replaceAll(r'\?', '.')}\$',
            caseSensitive: false);
        return pattern.hasMatch(v is TextValue ? v.value : '');
      }
      if (v is EmptyValue && op != '<>') return false;
      // Un criterio numérico no cuenta el texto (como Excel).
      if (target is NumberValue && v is TextValue && literal(v.value) is! NumberValue) return op == '<>';
      final int cmp;
      try {
        cmp = _compare(v, target);
      } on _Fail {
        return false;
      }
      return switch (op) {
        '=' => cmp == 0,
        '<>' => cmp != 0,
        '<' => cmp < 0,
        '>' => cmp > 0,
        '<=' => cmp <= 0,
        _ => cmp >= 0,
      };
    };
  }

  Object _call(_Call n) {
    final a = n.args;
    CellValue arg(int i) => i < a.length ? _scalar(_eval(a[i])) : throw const _Fail(ErrorValue.value);
    double numArg(int i) => _num(arg(i));
    void need(int min, [int? max]) {
      if (a.length < min || (max != null && a.length > max)) throw const _Fail(ErrorValue.value);
    }

    NumberValue out(double v) => v.isFinite ? NumberValue(v) : throw const _Fail(ErrorValue.value);

    switch (n.name) {
      case 'SUM':
        return out(_numbers(a).fold(0.0, (s, x) => s + x));
      case 'PRODUCT':
        return out(_numbers(a).fold(1.0, (s, x) => s * x));
      case 'AVERAGE':
        final xs = _numbers(a);
        if (xs.isEmpty) throw const _Fail(ErrorValue.div0);
        return out(xs.reduce((s, x) => s + x) / xs.length);
      case 'MIN':
        final xs = _numbers(a);
        return out(xs.isEmpty ? 0 : xs.reduce(math.min));
      case 'MAX':
        final xs = _numbers(a);
        return out(xs.isEmpty ? 0 : xs.reduce(math.max));
      case 'COUNT':
        return NumberValue(_flat(a).whereType<NumberValue>().length.toDouble());
      case 'COUNTA':
        return NumberValue(_flat(a).where((v) => v is! EmptyValue).length.toDouble());
      case 'MEDIAN':
        final xs = _numbers(a)..sort();
        if (xs.isEmpty) throw const _Fail(ErrorValue.na);
        final m = xs.length ~/ 2;
        return out(xs.length.isOdd ? xs[m] : (xs[m - 1] + xs[m]) / 2);
      case 'STDEV' || 'VAR':
        final xs = _numbers(a);
        if (xs.length < 2) throw const _Fail(ErrorValue.div0);
        final mean = xs.reduce((s, x) => s + x) / xs.length;
        final v = xs.fold(0.0, (s, x) => s + (x - mean) * (x - mean)) / (xs.length - 1);
        return out(n.name == 'VAR' ? v : math.sqrt(v));
      case 'IF':
        need(2, 3);
        return _bool(arg(0)) ? arg(1) : (a.length > 2 ? arg(2) : const BoolValue(false));
      case 'IFERROR':
        need(2, 2);
        try {
          final v = arg(0);
          return v is ErrorValue ? arg(1) : v;
        } on _Fail {
          return arg(1);
        }
      case 'AND':
        return BoolValue(_flat(a).where((v) => v is! EmptyValue).every(_bool));
      case 'OR':
        return BoolValue(_flat(a).where((v) => v is! EmptyValue).any(_bool));
      case 'NOT':
        need(1, 1);
        return BoolValue(!_bool(arg(0)));
      case 'ROUND':
        need(1, 2);
        final d = a.length > 1 ? numArg(1).round() : 0;
        final f = math.pow(10, d).toDouble();
        return out((numArg(0) * f).roundToDouble() / f);
      case 'INT':
        return out(numArg(0).floorToDouble());
      case 'ABS':
        return out(numArg(0).abs());
      case 'SQRT':
        final x = numArg(0);
        if (x < 0) throw const _Fail(ErrorValue.value);
        return out(math.sqrt(x));
      case 'POWER':
        need(2, 2);
        return out(math.pow(numArg(0), numArg(1)).toDouble());
      case 'MOD':
        need(2, 2);
        final d = numArg(1);
        if (d == 0) throw const _Fail(ErrorValue.div0);
        final m = numArg(0) % d;
        return out(m != 0 && (m < 0) != (d < 0) ? m + d : m);
      case 'PI':
        return const NumberValue(math.pi);
      case 'SIN':
        return out(math.sin(numArg(0)));
      case 'COS':
        return out(math.cos(numArg(0)));
      case 'TAN':
        return out(math.tan(numArg(0)));
      case 'LN':
        return out(math.log(numArg(0)));
      case 'LOG10':
        return out(math.log(numArg(0)) / math.ln10);
      case 'LOG':
        final base = a.length > 1 ? numArg(1) : 10;
        return out(math.log(numArg(0)) / math.log(base));
      case 'EXP':
        return out(math.exp(numArg(0)));
      case 'CONCAT':
        return TextValue(_flat(a).map(_text).join());
      case 'LEN':
        return NumberValue(_text(arg(0)).length.toDouble());
      case 'UPPER':
        return TextValue(_text(arg(0)).toUpperCase());
      case 'LOWER':
        return TextValue(_text(arg(0)).toLowerCase());
      case 'TRIM':
        return TextValue(_text(arg(0)).trim().replaceAll(RegExp(r'\s+'), ' '));
      case 'LEFT' || 'RIGHT':
        final s = _text(arg(0));
        final k = (a.length > 1 ? numArg(1).round() : 1).clamp(0, s.length);
        return TextValue(n.name == 'LEFT' ? s.substring(0, k) : s.substring(s.length - k));
      case 'MID':
        need(3, 3);
        final s = _text(arg(0));
        final from = (numArg(1).round() - 1).clamp(0, s.length);
        final len = numArg(2).round().clamp(0, s.length - from);
        return TextValue(s.substring(from, from + len));
      case 'COUNTIF':
        need(2, 2);
        final test = _criterion(arg(1));
        return NumberValue(_flat([a[0]]).where(test).length.toDouble());
      case 'SUMIF' || 'AVERAGEIF':
        need(2, 3);
        final test = _criterion(arg(1));
        final range = _flat([a[0]]);
        final values = a.length > 2 ? _flat([a[2]]) : range;
        final xs = <double>[
          for (var i = 0; i < range.length && i < values.length; i++)
            if (test(range[i]) && values[i] is NumberValue) (values[i] as NumberValue).value,
        ];
        if (n.name == 'SUMIF') return out(xs.fold(0.0, (s, x) => s + x));
        if (xs.isEmpty) throw const _Fail(ErrorValue.div0);
        return out(xs.reduce((s, x) => s + x) / xs.length);
      default:
        throw const _Fail(ErrorValue.name);
    }
  }

  /// Texto que se muestra en la celda.
  String display(int row, int col) {
    final v = valueAt(row, col);
    final cell = tab.cell(row, col);
    return formatValue(v, cell?.format ?? CellFormat.auto, cell?.decimals);
  }
}

/// Número sin ceros sobrantes (`3`, `2.5`, `0.333333333`).
String formatNumber(double v) {
  if (v == v.roundToDouble() && v.abs() < 1e15) return v.toStringAsFixed(0);
  final s = v.toStringAsPrecision(10);
  if (s.contains('e')) return s;
  return s.contains('.') ? s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '') : s;
}

String formatValue(CellValue v, CellFormat format, int? decimals) {
  switch (v) {
    case EmptyValue():
      return '';
    case TextValue(:final value):
      return value;
    case BoolValue(:final value):
      return value ? 'TRUE' : 'FALSE';
    case ErrorValue(:final code):
      return code;
    case NumberValue(:final value):
      return switch (format) {
        CellFormat.percent => '${(value * 100).toStringAsFixed(decimals ?? 0)}%',
        CellFormat.currency => '\$${_grouped(value.toStringAsFixed(decimals ?? 2))}',
        CellFormat.number => _grouped(value.toStringAsFixed(decimals ?? 2)),
        _ => decimals != null ? value.toStringAsFixed(decimals) : formatNumber(value),
      };
  }
}

String _grouped(String s) {
  final neg = s.startsWith('-');
  final parts = (neg ? s.substring(1) : s).split('.');
  final int = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return '${neg ? '-' : ''}$int${parts.length > 1 ? '.${parts[1]}' : ''}';
}

// ---------------------------------------------------------------------------
// Reescritura de referencias (copiar/rellenar, insertar/borrar filas)
// ---------------------------------------------------------------------------

final _refInFormula = RegExp(r'("(?:[^"]|"")*")|(\$?)([A-Za-z]{1,3})(\$?)(\d{1,5})(?![A-Za-z0-9_(])');

/// Mueve las referencias relativas de [raw] (`A1`, no `$A$1`) [dRow] filas y
/// [dCol] columnas, como al copiar una fórmula. Fuera de la hoja → `#REF!`.
String shiftFormula(String raw, int dRow, int dCol) {
  if (!raw.startsWith('=') || (dRow == 0 && dCol == 0)) return raw;
  return raw.replaceAllMapped(_refInFormula, (m) {
    if (m[1] != null) return m[0]!;
    final ref = parseCellRef('${m[3]}${m[5]}');
    if (ref == null) return m[0]!;
    final r = m[4] == r'$' ? ref.$1 : ref.$1 + dRow;
    final c = m[2] == r'$' ? ref.$2 : ref.$2 + dCol;
    if (r < 0 || c < 0) return '#REF!';
    return '${m[2]}${columnName(c)}${m[4]}${r + 1}';
  });
}

/// Inserta ([count] > 0) o borra ([count] < 0) filas o columnas desde
/// [index] en [tab], moviendo celdas y referencias de todas las fórmulas.
void insertLines(SheetTab tab, {required bool rows, required int index, required int count}) {
  if (count == 0) return;
  (int, int)? move(int r, int c) {
    final v = rows ? r : c;
    if (v < index) return (r, c);
    if (count < 0 && v < index - count) return null; // borrada
    final nv = v + count;
    return rows ? (nv, c) : (r, nv);
  }

  String fix(String raw) {
    if (!raw.startsWith('=')) return raw;
    return raw.replaceAllMapped(_refInFormula, (m) {
      if (m[1] != null) return m[0]!;
      final ref = parseCellRef('${m[3]}${m[5]}');
      if (ref == null) return m[0]!;
      final moved = move(ref.$1, ref.$2);
      if (moved == null) return '#REF!';
      return '${m[2]}${columnName(moved.$2)}${m[4]}${moved.$1 + 1}';
    });
  }

  final next = <String, Cell>{};
  for (final e in tab.cells.entries) {
    final (r, c) = parseCellRef(e.key)!;
    final moved = move(r, c);
    if (moved == null) continue;
    next[cellRef(moved.$1, moved.$2)] = e.value.copyWith(raw: fix(e.value.raw));
  }
  tab.cells
    ..clear()
    ..addAll(next);
  if (!rows) {
    final widths = <int, double>{};
    tab.colWidths.forEach((c, w) {
      final moved = move(0, c);
      if (moved != null) widths[moved.$2] = w;
    });
    tab.colWidths
      ..clear()
      ..addAll(widths);
  }
  for (final chart in tab.charts) {
    chart.range = chart.range.split(':').map((p) {
      final ref = parseCellRef(p);
      final moved = ref == null ? null : move(ref.$1, ref.$2);
      return moved == null ? p : cellRef(moved.$1, moved.$2);
    }).join(':');
  }
  if (rows) {
    tab.rows = (tab.rows + count).clamp(1, SheetTab.maxRows);
  } else {
    tab.cols = (tab.cols + count).clamp(1, SheetTab.maxCols);
  }
}
