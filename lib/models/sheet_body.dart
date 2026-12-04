// SPDX-License-Identifier: GPL-3.0-or-later
import 'id.dart';

/// Formato numérico de una celda.
enum CellFormat {
  auto,
  number,
  percent,
  currency,
  date,
  text;

  static CellFormat parse(Object? v) =>
      values.firstWhere((f) => f.name == v, orElse: () => auto);
}

/// Una celda: lo que se escribió ([raw]; si empieza por `=` es una fórmula)
/// y su formato. Inmutable: editar = reemplazar con [copyWith].
class Cell {
  const Cell(
    this.raw, {
    this.bold = false,
    this.italic = false,
    this.color,
    this.fill,
    this.align,
    this.format = CellFormat.auto,
    this.decimals,
  });

  final String raw;
  final bool bold;
  final bool italic;

  /// Colores ARGB del texto y del fondo (null = por defecto del tema).
  final int? color;
  final int? fill;

  /// 'left' | 'center' | 'right' | null (números a la derecha, texto a la izquierda).
  final String? align;
  final CellFormat format;
  final int? decimals;

  bool get isFormula => raw.startsWith('=');
  bool get isEmptyStyle =>
      !bold && !italic && color == null && fill == null && align == null &&
      format == CellFormat.auto && decimals == null;

  Cell copyWith({
    String? raw,
    bool? bold,
    bool? italic,
    int? color,
    int? fill,
    String? align,
    CellFormat? format,
    int? decimals,
    bool clearColor = false,
    bool clearFill = false,
    bool clearAlign = false,
    bool clearDecimals = false,
  }) =>
      Cell(
        raw ?? this.raw,
        bold: bold ?? this.bold,
        italic: italic ?? this.italic,
        color: clearColor ? null : (color ?? this.color),
        fill: clearFill ? null : (fill ?? this.fill),
        align: clearAlign ? null : (align ?? this.align),
        format: format ?? this.format,
        decimals: clearDecimals ? null : (decimals ?? this.decimals),
      );

  Map<String, dynamic> toJson() => {
        if (raw.isNotEmpty) 'v': raw,
        if (bold) 'b': true,
        if (italic) 'i': true,
        if (color != null) 'c': color,
        if (fill != null) 'f': fill,
        if (align != null) 'a': align,
        if (format != CellFormat.auto) 'fmt': format.name,
        if (decimals != null) 'd': decimals,
      };

  factory Cell.fromJson(Map<String, dynamic> j) => Cell(
        j['v'] as String? ?? '',
        bold: j['b'] == true,
        italic: j['i'] == true,
        color: (j['c'] as num?)?.toInt(),
        fill: (j['f'] as num?)?.toInt(),
        align: j['a'] as String?,
        format: CellFormat.parse(j['fmt']),
        decimals: (j['d'] as num?)?.toInt().clamp(0, 10),
      );
}

/// Tipo de gráfico de una hoja.
enum ChartType {
  bar,
  line,
  pie;

  static ChartType parse(Object? v) =>
      values.firstWhere((t) => t.name == v, orElse: () => bar);
}

/// Gráfico hecho con un rango de la hoja (`A1:B6`): la primera columna son
/// las etiquetas y cada columna siguiente una serie.
class SheetChart {
  SheetChart({String? id, required this.range, this.type = ChartType.bar, this.title = ''})
      : id = id ?? newId('chart');

  final String id;
  String range;
  ChartType type;
  String title;

  Map<String, dynamic> toJson() =>
      {'id': id, 'range': range, 'type': type.name, if (title.isNotEmpty) 'title': title};

  factory SheetChart.fromJson(Map<String, dynamic> j) => SheetChart(
        id: j['id'] as String?,
        range: j['range'] as String? ?? 'A1:B2',
        type: ChartType.parse(j['type']),
        title: j['title'] as String? ?? '',
      );
}

/// Una pestaña de la hoja de cálculo. Las celdas se guardan dispersas por su
/// referencia (`A1`), así una hoja grande y casi vacía no pesa.
class SheetTab {
  SheetTab({
    required this.name,
    Map<String, Cell>? cells,
    Map<int, double>? colWidths,
    this.rows = 60,
    this.cols = 12,
    this.frozenRows = 0,
    List<SheetChart>? charts,
  })  : cells = cells ?? {},
        colWidths = colWidths ?? {},
        charts = charts ?? [];

  String name;
  final Map<String, Cell> cells;
  final Map<int, double> colWidths;
  int rows;
  int cols;

  /// Filas fijas arriba (cabecera) al desplazarse.
  int frozenRows;
  final List<SheetChart> charts;

  static const maxRows = 5000;
  static const maxCols = 200;
  static const defaultColWidth = 96.0;

  double widthOf(int col) => colWidths[col] ?? defaultColWidth;

  Cell? cell(int row, int col) => cells[cellRef(row, col)];

  /// Pone el texto de una celda conservando su formato; borra la celda si no
  /// queda ni texto ni formato. Hace crecer la hoja si hace falta.
  void setRaw(int row, int col, String raw) {
    final key = cellRef(row, col);
    final next = (cells[key] ?? const Cell('')).copyWith(raw: raw);
    if (next.raw.isEmpty && next.isEmptyStyle) {
      cells.remove(key);
    } else {
      cells[key] = next;
    }
    ensureSize(row + 1, col + 1);
  }

  void ensureSize(int minRows, int minCols) {
    if (minRows + 5 > rows) rows = (minRows + 20).clamp(rows, maxRows);
    if (minCols + 2 > cols) cols = (minCols + 4).clamp(cols, maxCols);
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'cells': {for (final e in cells.entries) e.key: e.value.toJson()},
        if (colWidths.isNotEmpty) 'widths': {for (final e in colWidths.entries) '${e.key}': e.value},
        'rows': rows,
        'cols': cols,
        if (frozenRows > 0) 'frozen': frozenRows,
        if (charts.isNotEmpty) 'charts': [for (final c in charts) c.toJson()],
      };

  factory SheetTab.fromJson(Map<String, dynamic> j) {
    final cells = <String, Cell>{};
    final raw = j['cells'];
    if (raw is Map) {
      for (final e in raw.entries) {
        if (e.value is Map<String, dynamic> && parseCellRef('${e.key}') != null) {
          cells['${e.key}'.toUpperCase()] = Cell.fromJson(e.value as Map<String, dynamic>);
        }
      }
    }
    final widths = <int, double>{};
    final w = j['widths'];
    if (w is Map) {
      for (final e in w.entries) {
        final c = int.tryParse('${e.key}');
        if (c != null && e.value is num) widths[c] = (e.value as num).toDouble().clamp(32, 600);
      }
    }
    return SheetTab(
      name: j['name'] as String? ?? 'Hoja 1',
      cells: cells,
      colWidths: widths,
      rows: ((j['rows'] as num?)?.toInt() ?? 60).clamp(1, maxRows),
      cols: ((j['cols'] as num?)?.toInt() ?? 12).clamp(1, maxCols),
      frozenRows: ((j['frozen'] as num?)?.toInt() ?? 0).clamp(0, 10),
      charts: [
        for (final c in j['charts'] as List? ?? const [])
          if (c is Map<String, dynamic>) SheetChart.fromJson(c),
      ],
    );
  }
}

/// Contenido de una nota de tipo hoja de cálculo.
class SheetBody {
  SheetBody({List<SheetTab>? tabs, this.active = 0}) : tabs = tabs ?? [SheetTab(name: 'Hoja 1')];

  factory SheetBody.blank() => SheetBody();

  /// Nunca vacía.
  final List<SheetTab> tabs;
  int active;

  Map<String, dynamic> toJson() => {
        'tabs': [for (final t in tabs) t.toJson()],
        if (active != 0) 'active': active,
      };

  factory SheetBody.fromJson(Map<String, dynamic> j) {
    final tabs = [
      for (final t in j['tabs'] as List? ?? const [])
        if (t is Map<String, dynamic>) SheetTab.fromJson(t),
    ];
    return SheetBody(
      tabs: tabs.isEmpty ? null : tabs,
      active: ((j['active'] as num?)?.toInt() ?? 0).clamp(0, tabs.isEmpty ? 0 : tabs.length - 1),
    );
  }

  String get plainText => [
        for (final t in tabs)
          for (final c in t.cells.values)
            if (c.raw.isNotEmpty && !c.isFormula) c.raw,
      ].join(' ');
}

// ---------------------------------------------------------------------------
// Referencias de celda: A1 ⇄ (fila, columna), ambas desde 0.
// ---------------------------------------------------------------------------

/// Letra(s) de una columna: 0 → A, 25 → Z, 26 → AA.
String columnName(int col) {
  var n = col + 1;
  final chars = <int>[];
  while (n > 0) {
    final r = (n - 1) % 26;
    chars.add(65 + r);
    n = (n - 1) ~/ 26;
  }
  return String.fromCharCodes(chars.reversed);
}

String cellRef(int row, int col) => '${columnName(col)}${row + 1}';

final _refPattern = RegExp(r'^\$?([A-Za-z]{1,3})\$?(\d{1,5})$');

/// `B3` → (2, 1). Null si no es una referencia válida.
(int, int)? parseCellRef(String ref) {
  final m = _refPattern.firstMatch(ref.trim());
  if (m == null) return null;
  var col = 0;
  for (final c in m[1]!.toUpperCase().codeUnits) {
    col = col * 26 + (c - 64);
  }
  final row = int.parse(m[2]!) - 1;
  if (row < 0) return null;
  return (row, col - 1);
}

/// `A1:C3` → ((0,0), (2,2)) normalizado (esquina superior izquierda primero).
((int, int), (int, int))? parseRange(String range) {
  final parts = range.split(':');
  final a = parseCellRef(parts.first);
  if (a == null) return null;
  final b = parts.length > 1 ? parseCellRef(parts[1]) : a;
  if (b == null) return null;
  return (
    (a.$1 < b.$1 ? a.$1 : b.$1, a.$2 < b.$2 ? a.$2 : b.$2),
    (a.$1 > b.$1 ? a.$1 : b.$1, a.$2 > b.$2 ? a.$2 : b.$2),
  );
}
