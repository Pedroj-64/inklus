// SPDX-License-Identifier: GPL-3.0-or-later

/// Una línea de una gráfica: lo que se escribió (`y = x^2`, `f(x) = sin x`,
/// `x^2 + y^2 = 4`, `y <= 2x`) y su color.
class GraphExpr {
  GraphExpr(this.text, {this.color = 0xFF1C7ED6});

  String text;
  int color;

  Map<String, dynamic> toJson() => {'t': text, 'c': color};

  factory GraphExpr.fromJson(Map<String, dynamic> j) =>
      GraphExpr('${j['t'] ?? ''}', color: (j['c'] as num?)?.toInt() ?? 0xFF1C7ED6);
}

/// Una gráfica de funciones: expresiones, ventana visible y valores de los
/// parámetros (las letras sueltas como `a` en `y = a x^2` se vuelven
/// deslizadores).
class GraphSpec {
  GraphSpec({
    List<GraphExpr>? exprs,
    this.xMin = -10,
    this.xMax = 10,
    this.yMin = -7,
    this.yMax = 7,
    Map<String, double>? params,
    this.grid = true,
  })  : exprs = exprs ?? [],
        params = params ?? {};

  final List<GraphExpr> exprs;
  double xMin, xMax, yMin, yMax;
  final Map<String, double> params;
  bool grid;

  static const maxExprs = 8;

  /// Colores que se van asignando a las expresiones nuevas.
  static const palette = [
    0xFF1C7ED6,
    0xFFE03131,
    0xFF2F9E44,
    0xFF7048E8,
    0xFFE8590C,
    0xFF0CA678,
    0xFFD6336C,
    0xFF495057,
  ];

  GraphSpec copy() => GraphSpec.fromJson(toJson());

  Map<String, dynamic> toJson() => {
        'e': [for (final e in exprs) e.toJson()],
        'w': [xMin, xMax, yMin, yMax],
        if (params.isNotEmpty) 'p': params,
        if (!grid) 'g': false,
      };

  factory GraphSpec.fromJson(Map<String, dynamic> j) {
    final w = j['w'];
    final win = w is List && w.length == 4 && w.every((v) => v is num)
        ? [for (final v in w) (v as num).toDouble()]
        : const [-10.0, 10.0, -7.0, 7.0];
    final ok = win[1] > win[0] && win[3] > win[2] && win.every((v) => v.isFinite);
    return GraphSpec(
      exprs: [
        for (final e in j['e'] as List? ?? const [])
          if (e is Map<String, dynamic>) GraphExpr.fromJson(e),
      ].take(maxExprs).toList(),
      xMin: ok ? win[0] : -10,
      xMax: ok ? win[1] : 10,
      yMin: ok ? win[2] : -7,
      yMax: ok ? win[3] : 7,
      params: {
        if (j['p'] case final Map<String, dynamic> p)
          for (final e in p.entries)
            if (e.value is num && (e.value as num).isFinite) e.key: (e.value as num).toDouble(),
      },
      grid: j['g'] != false,
    );
  }
}
