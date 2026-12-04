// SPDX-License-Identifier: GPL-3.0-or-later
import 'id.dart';

/// Un subrayado de un libro: un tramo `[start, end)` del párrafo [block] del
/// capítulo [chapter], con su color y una nota opcional.
class BookHighlight {
  BookHighlight({
    String? id,
    required this.chapter,
    required this.block,
    required this.start,
    required this.end,
    required this.text,
    this.color = 0xFFFFE066,
    this.note = '',
    DateTime? createdAt,
  })  : id = id ?? newId('hl'),
        createdAt = createdAt ?? DateTime.now();

  final String id;
  final int chapter;
  final int block;
  final int start;
  final int end;

  /// Texto subrayado (para la lista y la búsqueda sin abrir el libro).
  final String text;
  int color;
  String note;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'ch': chapter,
        'b': block,
        's': start,
        'e': end,
        'x': text,
        'c': color,
        if (note.isNotEmpty) 'n': note,
        'at': createdAt.toIso8601String(),
      };

  factory BookHighlight.fromJson(Map<String, dynamic> j) => BookHighlight(
        id: j['id'] as String?,
        chapter: (j['ch'] as num?)?.toInt() ?? 0,
        block: (j['b'] as num?)?.toInt() ?? 0,
        start: (j['s'] as num?)?.toInt() ?? 0,
        end: (j['e'] as num?)?.toInt() ?? 0,
        text: j['x'] as String? ?? '',
        color: (j['c'] as num?)?.toInt() ?? 0xFFFFE066,
        note: j['n'] as String? ?? '',
        createdAt: DateTime.tryParse(j['at'] as String? ?? ''),
      );
}

/// Un marcador: capítulo y posición relativa (0–1) dentro de él.
class BookBookmark {
  BookBookmark({required this.chapter, required this.offset, this.label = ''});
  final int chapter;
  final double offset;
  final String label;

  Map<String, dynamic> toJson() => {'ch': chapter, 'o': offset, if (label.isNotEmpty) 'l': label};
  factory BookBookmark.fromJson(Map<String, dynamic> j) => BookBookmark(
        chapter: (j['ch'] as num?)?.toInt() ?? 0,
        offset: ((j['o'] as num?)?.toDouble() ?? 0).clamp(0, 1),
        label: j['l'] as String? ?? '',
      );
}

/// Tema de lectura.
enum ReaderTheme {
  paper,
  sepia,
  night;

  static ReaderTheme parse(Object? v) =>
      values.firstWhere((t) => t.name == v, orElse: () => paper);
}

/// Contenido de una nota de tipo libro: el archivo EPUB (en
/// `Note.attachments`), por dónde se va, subrayados, marcadores y ajustes de
/// lectura. El libro en sí no se copia en el JSON.
class BookBody {
  BookBody({
    required this.file,
    this.author = '',
    this.chapter = 0,
    this.offset = 0,
    this.progress = 0,
    List<BookHighlight>? highlights,
    List<BookBookmark>? bookmarks,
    this.fontScale = 1,
    this.lineHeight = 1.5,
    this.font = 'serif',
    this.theme = ReaderTheme.paper,
  })  : highlights = highlights ?? [],
        bookmarks = bookmarks ?? [];

  /// Ruta absoluta del EPUB.
  String file;
  String author;

  /// Capítulo actual (índice del *spine*) y desplazamiento relativo en él.
  int chapter;
  double offset;

  /// Progreso total (0–1), para mostrarlo sin abrir el libro.
  double progress;
  final List<BookHighlight> highlights;
  final List<BookBookmark> bookmarks;
  double fontScale;
  double lineHeight;
  String font;
  ReaderTheme theme;

  Map<String, dynamic> toJson() => {
        'file': file,
        if (author.isNotEmpty) 'author': author,
        'ch': chapter,
        'o': offset,
        'p': progress,
        if (highlights.isNotEmpty) 'hl': [for (final h in highlights) h.toJson()],
        if (bookmarks.isNotEmpty) 'bm': [for (final b in bookmarks) b.toJson()],
        if (fontScale != 1) 'fs': fontScale,
        if (lineHeight != 1.5) 'lh': lineHeight,
        if (font != 'serif') 'font': font,
        if (theme != ReaderTheme.paper) 'theme': theme.name,
      };

  factory BookBody.fromJson(Map<String, dynamic> j) => BookBody(
        file: j['file'] as String? ?? '',
        author: j['author'] as String? ?? '',
        chapter: ((j['ch'] as num?)?.toInt() ?? 0).clamp(0, 100000),
        offset: ((j['o'] as num?)?.toDouble() ?? 0).clamp(0, 1),
        progress: ((j['p'] as num?)?.toDouble() ?? 0).clamp(0, 1),
        highlights: [
          for (final h in j['hl'] as List? ?? const [])
            if (h is Map<String, dynamic>) BookHighlight.fromJson(h),
        ],
        bookmarks: [
          for (final b in j['bm'] as List? ?? const [])
            if (b is Map<String, dynamic>) BookBookmark.fromJson(b),
        ],
        fontScale: ((j['fs'] as num?)?.toDouble() ?? 1).clamp(0.6, 2.5),
        lineHeight: ((j['lh'] as num?)?.toDouble() ?? 1.5).clamp(1.0, 2.4),
        font: j['font'] as String? ?? 'serif',
        theme: ReaderTheme.parse(j['theme']),
      );

  /// Autor y subrayados con sus notas: lo que se busca sin abrir el EPUB.
  String get searchText => [
        author,
        for (final h in highlights) ...[h.text, h.note],
      ].where((t) => t.isNotEmpty).join('\n');
}
