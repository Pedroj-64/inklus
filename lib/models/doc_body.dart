// SPDX-License-Identifier: GPL-3.0-or-later
import 'id.dart';
import 'text_item.dart' show TextRun;

/// Tipo de un bloque de un documento (como los estilos de párrafo de Docs).
enum BlockType {
  paragraph,
  h1,
  h2,
  h3,
  bullet,
  numbered,
  todo,
  quote,
  code,
  divider,
  image,
  table,
  graph,
  pageBreak,

  /// Índice: la lista de títulos del documento (se calcula al pintar).
  toc;

  static BlockType parse(Object? v) =>
      values.firstWhere((t) => t.name == v, orElse: () => paragraph);

  /// Bloques que se escriben (tienen texto con formato).
  bool get isText => index <= code.index;
  bool get isList => this == bullet || this == numbered || this == todo;
}

/// Alineación de un párrafo.
enum BlockAlign {
  left,
  center,
  right,
  justify;

  static BlockAlign parse(Object? v) =>
      values.firstWhere((a) => a.name == v, orElse: () => left);
}

/// Un bloque del documento: un párrafo con formato, una imagen, una tabla,
/// una línea o una gráfica de funciones. Mutable: el editor lo cambia en
/// sitio y guarda el documento entero.
class DocBlock {
  DocBlock({
    String? id,
    this.type = BlockType.paragraph,
    this.text = '',
    List<TextRun>? runs,
    this.align = BlockAlign.left,
    this.indent = 0,
    this.checked = false,
    this.image,
    this.imageWidth = 1,
    List<List<String>>? table,
    this.graph,
    this.lineHeight,
  })  : id = id ?? newId('blk'),
        runs = runs ?? [],
        table = table ?? (type == BlockType.table ? blankTable() : null);

  final String id;
  BlockType type;
  String text;
  List<TextRun> runs;
  BlockAlign align;

  /// Sangría de listas (0..[maxIndent]).
  int indent;
  bool checked;

  /// Imagen: ruta absoluta (en `Note.attachments`) y ancho relativo (0.2–1).
  String? image;
  double imageWidth;

  /// Tabla: filas de celdas de texto; la primera es la cabecera.
  List<List<String>>? table;

  /// Gráfica: especificación de `GraphSpec` serializada.
  Map<String, dynamic>? graph;

  /// Interlineado del párrafo (null = el del documento).
  double? lineHeight;

  static const maxIndent = 4;

  static List<List<String>> blankTable([int rows = 3, int cols = 3]) =>
      [for (var r = 0; r < rows; r++) List.filled(cols, '', growable: true)];

  DocBlock copy() => DocBlock.fromJson(toJson()..remove('id'));

  Map<String, dynamic> toJson() => {
        'id': id,
        if (type != BlockType.paragraph) 't': type.name,
        if (text.isNotEmpty) 'x': text,
        if (runs.isNotEmpty) 'r': [for (final r in runs) r.toJson()],
        if (align != BlockAlign.left) 'a': align.name,
        if (indent > 0) 'n': indent,
        if (checked) 'c': true,
        if (image != null) 'img': image,
        if (imageWidth != 1) 'iw': imageWidth,
        if (table != null) 'tb': table,
        if (graph != null) 'g': graph,
        if (lineHeight != null) 'lh': lineHeight,
      };

  factory DocBlock.fromJson(Map<String, dynamic> j) {
    final type = BlockType.parse(j['t']);
    final text = j['x'] as String? ?? '';
    return DocBlock(
      id: j['id'] as String?,
      type: type,
      text: text,
      runs: [
        for (final r in j['r'] as List? ?? const [])
          if (r is Map<String, dynamic>) TextRun.fromJson(r),
      ].where((r) => r.start >= 0 && r.end <= text.length && r.end > r.start).toList(),
      align: BlockAlign.parse(j['a']),
      indent: ((j['n'] as num?)?.toInt() ?? 0).clamp(0, maxIndent),
      checked: j['c'] == true,
      image: j['img'] as String?,
      imageWidth: ((j['iw'] as num?)?.toDouble() ?? 1).clamp(0.2, 1),
      table: switch (j['tb']) {
        final List<dynamic> rows when rows.isNotEmpty => [
            for (final row in rows)
              [for (final c in row is List ? row : const []) '$c'],
          ],
        _ => type == BlockType.table ? blankTable() : null,
      },
      graph: j['g'] is Map<String, dynamic> ? j['g'] as Map<String, dynamic> : null,
      lineHeight: (j['lh'] as num?)?.toDouble().clamp(0.8, 3.0),
    );
  }
}

/// Contenido de una nota de tipo documento.
class DocBody {
  DocBody({
    List<DocBlock>? blocks,
    this.font = 'sans',
    this.fontSize = 16,
    this.header = '',
    this.footer = '',
    this.pageNumbers = true,
    this.pageSize = 'a4',
    this.landscape = false,
    this.margin = 25,
    this.columns = 1,
  }) : blocks = blocks ?? [DocBlock()];

  factory DocBody.blank() => DocBody();

  /// Nunca vacía: siempre hay al menos un párrafo donde escribir.
  final List<DocBlock> blocks;

  /// Fuente y tamaño base del documento (los títulos escalan sobre él).
  String font;
  double fontSize;

  /// Encabezado y pie de página (al exportar e imprimir; en pantalla, arriba
  /// y abajo del documento).
  String header;
  String footer;

  /// Número de página en el pie (al exportar).
  bool pageNumbers;

  /// Página al exportar: `a4`, `letter`, `legal` o `a5`; márgenes en mm.
  String pageSize;
  bool landscape;
  double margin;

  /// Columnas del texto al exportar (1–3).
  int columns;

  static const pageSizes = ['a4', 'letter', 'legal', 'a5'];

  Map<String, dynamic> toJson() => {
        'blocks': [for (final b in blocks) b.toJson()],
        if (font != 'sans') 'font': font,
        if (fontSize != 16) 'size': fontSize,
        if (header.isNotEmpty) 'header': header,
        if (footer.isNotEmpty) 'footer': footer,
        if (!pageNumbers) 'pn': false,
        if (pageSize != 'a4') 'page': pageSize,
        if (landscape) 'land': true,
        if (margin != 25) 'margin': margin,
        if (columns != 1) 'cols': columns,
      };

  factory DocBody.fromJson(Map<String, dynamic> j) {
    final blocks = [
      for (final b in j['blocks'] as List? ?? const [])
        if (b is Map<String, dynamic>) DocBlock.fromJson(b),
    ];
    return DocBody(
      blocks: blocks.isEmpty ? null : blocks,
      font: j['font'] as String? ?? 'sans',
      fontSize: ((j['size'] as num?)?.toDouble() ?? 16).clamp(10, 40),
      header: j['header'] as String? ?? '',
      footer: j['footer'] as String? ?? '',
      pageNumbers: j['pn'] as bool? ?? true,
      pageSize: pageSizes.contains(j['page']) ? j['page'] as String : 'a4',
      landscape: j['land'] as bool? ?? false,
      margin: ((j['margin'] as num?)?.toDouble() ?? 25).clamp(5, 60),
      columns: ((j['cols'] as num?)?.toInt() ?? 1).clamp(1, 3),
    );
  }

  /// Texto plano (búsqueda, exportar a .txt, recuento de palabras).
  String get plainText => [
        for (final b in blocks)
          if (b.type.isText)
            b.text
          else if (b.table != null)
            b.table!.map((r) => r.join('\t')).join('\n'),
      ].where((t) => t.isNotEmpty).join('\n');

  /// Títulos del documento (para el índice): índice del bloque y nivel 1–3.
  List<(int, int)> get headings => [
        for (var i = 0; i < blocks.length; i++)
          if (blocks[i].type.index >= BlockType.h1.index && blocks[i].type.index <= BlockType.h3.index)
            (i, blocks[i].type.index - BlockType.h1.index + 1),
      ];

  /// Notas al pie en orden de aparición: (bloque, tramo).
  List<(DocBlock, TextRun)> get footnotes => [
        for (final b in blocks)
          if (b.type.isText)
            for (final r in [...b.runs]..sort((x, y) => x.start.compareTo(y.start)))
              if (r.note != null) (b, r),
      ];

  int get wordCount =>
      RegExp(r'[\p{L}\p{N}]+', unicode: true).allMatches(plainText).length;

  /// Número que lleva el bloque [index] si es de lista numerada (1, 2, 3…
  /// por nivel de sangría; se reinicia al cortarse la lista).
  int numberOf(int index) {
    final b = blocks[index];
    var n = 1;
    for (var i = index - 1; i >= 0; i--) {
      final p = blocks[i];
      if (!p.type.isList) break;
      if (p.indent < b.indent) break;
      if (p.indent == b.indent) {
        if (p.type != BlockType.numbered) break;
        n++;
      }
    }
    return n;
  }
}
