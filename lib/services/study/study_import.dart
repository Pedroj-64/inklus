// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import '../../models/id.dart';
import '../../models/image_item.dart';
import '../../models/note.dart';
import '../../models/page.dart';
import '../../models/sheet_body.dart';
import '../../models/book_body.dart';
import '../../models/stroke.dart';
import '../../models/template.dart';
import '../../models/text_item.dart';
import '../app_paths.dart';
import '../file_utils.dart';
import '../pdf_import_service.dart';
import '../storage_service.dart';
import 'doc_import.dart';
import 'epub.dart';
import 'sheet_io.dart';

/// Qué es un archivo, según su contenido (la extensión solo desempata entre
/// textos planos: `.md`, `.csv`).
enum StudyFileKind { docx, markdown, text, xlsx, csv, epub, xournal, pdf, inklus, image }

/// Importación única de archivos de otras apps: Word, Markdown, texto,
/// Excel, CSV, EPUB, Xournal++ (.xopp/.xoj), PDF, imágenes y `.inklus`.
/// PDF e `.inklus` siguen yendo por sus importadores de siempre (la UI decide).
abstract final class StudyImport {
  static StudyFileKind? detect(String name, Uint8List bytes) {
    final lower = name.toLowerCase();
    bool starts(List<int> magic) =>
        bytes.length >= magic.length && List.generate(magic.length, (i) => bytes[i] == magic[i]).every((x) => x);
    if (starts(const [0x25, 0x50, 0x44, 0x46])) return StudyFileKind.pdf; // %PDF
    if (starts(const [0x89, 0x50, 0x4E, 0x47]) || starts(const [0xFF, 0xD8, 0xFF])) return StudyFileKind.image;
    if (starts(const [0x50, 0x4B])) {
      final Set<String> names;
      try {
        names = ZipDecoder().decodeBytes(bytes).files.map((f) => f.name).toSet();
      } catch (_) {
        return null;
      }
      if (names.contains('word/document.xml')) return StudyFileKind.docx;
      if (names.contains('xl/workbook.xml')) return StudyFileKind.xlsx;
      if (names.contains('META-INF/container.xml')) return StudyFileKind.epub;
      if (const {'notebook.json', 'document.json', 'backup.json', 'index.json'}.any(names.contains)) {
        return StudyFileKind.inklus;
      }
      return null;
    }
    if (starts(const [0x1F, 0x8B])) return _isXournal(bytes) ? StudyFileKind.xournal : null;
    final head = utf8.decode(bytes.take(512).toList(), allowMalformed: true);
    if (head.contains('<xournal')) return StudyFileKind.xournal;
    // PDF con bytes sueltos antes de la cabecera (escáneres, descargas).
    if (!RegExp(r'\.(md|markdown|txt|csv|tsv)$').hasMatch(lower) && PdfImportService.looksLikePdf(bytes)) {
      return StudyFileKind.pdf;
    }
    // Texto: debe ser UTF-8 válido.
    try {
      utf8.decode(bytes);
    } catch (_) {
      return null;
    }
    if (lower.endsWith('.csv') || lower.endsWith('.tsv')) return StudyFileKind.csv;
    if (lower.endsWith('.md') || lower.endsWith('.markdown')) return StudyFileKind.markdown;
    return StudyFileKind.text;
  }

  static bool _isXournal(Uint8List bytes) {
    try {
      final head = const GZipDecoder().decodeBytes(bytes);
      return utf8.decode(head.take(512).toList(), allowMalformed: true).contains('<xournal');
    } catch (_) {
      return false;
    }
  }

  static String _title(String fileName) {
    final base = fileName.split(RegExp(r'[\\/]')).last;
    final dot = base.lastIndexOf('.');
    return (dot > 0 ? base.substring(0, dot) : base).trim();
  }

  /// Crea en [notebookId] la nota que corresponde a un archivo de tipo
  /// documento, hoja, libro, Xournal++ o imagen. Lanza [FormatException] si
  /// el contenido no se puede leer.
  static Future<Note> importNote(
    StorageService storage,
    String notebookId,
    String fileName,
    Uint8List bytes,
    StudyFileKind kind,
  ) async {
    final title = _title(fileName);
    switch (kind) {
      case StudyFileKind.docx || StudyFileKind.markdown || StudyFileKind.text:
        final doc = switch (kind) {
          StudyFileKind.docx => await Isolate.run(() => DocImport.docx(bytes)),
          StudyFileKind.markdown => DocImport.markdown(utf8.decode(bytes, allowMalformed: true)),
          _ => DocImport.plainText(utf8.decode(bytes, allowMalformed: true)),
        };
        final note = Note.newBlank(kind: NoteKind.document, body: doc.body.toJson());
        final paths = <String, String>{};
        for (final f in doc.files) {
          paths[f.placeholder] = await _store(f.bytes, f.extension);
        }
        note.remapPaths((p) => paths[p]);
        return storage.createNote(notebookId,
            title: doc.title.isNotEmpty ? doc.title : title,
            kind: NoteKind.document,
            body: note.body,
            attachments: paths.values.toList());
      case StudyFileKind.xlsx || StudyFileKind.csv:
        final body = kind == StudyFileKind.xlsx
            ? await Isolate.run(() => SheetIO.xlsx(bytes))
            : SheetBody(tabs: [SheetIO.csv(utf8.decode(bytes, allowMalformed: true), name: title)]);
        return storage.createNote(notebookId, title: title, kind: NoteKind.sheet, body: body.toJson());
      case StudyFileKind.epub:
        final book = await EpubReader.parse(bytes);
        final path = await _store(bytes, 'epub');
        return storage.createNote(notebookId,
            title: book.title.isNotEmpty ? book.title : title,
            kind: NoteKind.book,
            body: BookBody(file: path, author: book.author).toJson(),
            attachments: [path]);
      case StudyFileKind.xournal:
        final pages = await xournalPages(bytes);
        return storage.createNote(notebookId, title: title, pages: pages);
      case StudyFileKind.image:
        final ext = bytes[0] == 0x89 ? 'png' : 'jpg';
        final dir = await AppPaths.images();
        await dir.create(recursive: true);
        final file = File('${dir.path}/${newId('img')}.$ext');
        await writeAtomic(file, bytes);
        final (w, h) = _imageSize(bytes) ?? (1191, 1684);
        return storage.createNote(notebookId,
            title: title, pages: [Page.background(name: '1', path: file.path, width: w, height: h)]);
      case StudyFileKind.pdf || StudyFileKind.inklus:
        throw ArgumentError('handled elsewhere');
    }
  }

  static Future<String> _store(Uint8List bytes, String ext) async {
    final dir = await AppPaths.files();
    await dir.create(recursive: true);
    final clean = ext.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
    final file = File('${dir.path}/${newId('att')}.${clean.isEmpty ? 'bin' : clean}');
    await writeAtomic(file, bytes);
    return file.path;
  }

  /// Ancho y alto de un PNG o JPEG leyendo solo la cabecera.
  static (int, int)? _imageSize(Uint8List b) {
    if (b.length > 24 && b[0] == 0x89) {
      final d = ByteData.sublistView(b);
      return (d.getUint32(16), d.getUint32(20));
    }
    var i = 2;
    while (i + 9 < b.length) {
      if (b[i] != 0xFF) return null;
      final marker = b[i + 1];
      final len = (b[i + 2] << 8) | b[i + 3];
      if (marker >= 0xC0 && marker <= 0xCF && marker != 0xC4 && marker != 0xC8 && marker != 0xCC) {
        return ((b[i + 7] << 8) | b[i + 8], (b[i + 5] << 8) | b[i + 6]);
      }
      i += 2 + len;
    }
    return null;
  }

  // -------------------------------------------------------------- Xournal++

  /// Convierte un `.xopp`/`.xoj` (XML, normalmente en gzip) en páginas de
  /// Inklus con sus trazos **vectoriales** (con presión), textos e imágenes.
  /// Los fondos PDF de Xournal++ no viajan en el archivo y se omiten.
  static Future<List<Page>> xournalPages(Uint8List bytes) async {
    final parsed = await Isolate.run(() => _parseXournal(bytes));
    final imagesDir = await AppPaths.images();
    await imagesDir.create(recursive: true);
    final pages = <Page>[];
    for (final (i, p) in parsed.indexed) {
      final images = <ImageItem>[];
      for (final img in p.images) {
        final file = File('${imagesDir.path}/${newId('img')}.png');
        await writeAtomic(file, img.$2);
        final r = img.$1;
        images.add(ImageItem(
            id: newId('img'), localPath: file.path, x: r.$1, y: r.$2, width: r.$3, height: r.$4));
      }
      pages.add(Page(
        id: newId('pg'),
        name: '${i + 1}',
        strokes: p.strokes,
        images: images,
        textItems: p.texts,
        template: const PageTemplate(type: TemplateType.sheet),
      ));
    }
    if (pages.isEmpty) throw const FormatException('empty xournal');
    return pages;
  }

  static int _color(String? c, {int fallback = 0xFF1A1A1A}) {
    if (c == null) return fallback;
    const named = {
      'black': 0xFF000000, 'blue': 0xFF3333CC, 'red': 0xFFFF0000, 'green': 0xFF008000, 'gray': 0xFF808080, //
      'lightblue': 0xFF00C0FF, 'lightgreen': 0xFF00FF00, 'magenta': 0xFFFF00FF, 'orange': 0xFFFF8000,
      'yellow': 0xFFFFFF00, 'white': 0xFFFFFFFF,
    };
    if (named.containsKey(c)) return named[c]!;
    final hex = c.replaceFirst('#', '');
    final v = int.tryParse(hex, radix: 16);
    if (v == null) return fallback;
    // Xournal guarda RRGGBBAA.
    return hex.length == 8 ? ((v & 0xFF) << 24) | (v >> 8) : 0xFF000000 | v;
  }

  static List<_XPage> _parseXournal(Uint8List bytes) {
    final data = bytes.length > 2 && bytes[0] == 0x1F && bytes[1] == 0x8B ? const GZipDecoder().decodeBytes(bytes) : bytes;
    final doc = XmlDocument.parse(utf8.decode(data, allowMalformed: true));
    final out = <_XPage>[];
    for (final page in doc.findAllElements('page')) {
      final pw = double.tryParse(page.getAttribute('width') ?? '') ?? 612;
      final ph = double.tryParse(page.getAttribute('height') ?? '') ?? 792;
      // Escala para que la página quepa en la hoja de Inklus (A4 encaja
      // justo), centrada en el origen como la hoja.
      final s = [PageTemplate.sheetWidth / pw, PageTemplate.sheetHeight / ph].reduce((a, b) => a < b ? a : b);
      double wx(double x) => (x - pw / 2) * s;
      double wy(double y) => (y - ph / 2) * s;
      final strokes = <Stroke>[];
      final texts = <TextItem>[];
      final images = <((double, double, double, double), Uint8List)>[];
      // ponytail: todas las capas de Xournal van a la capa 1 de Inklus.
      for (final layer in page.findElements('layer')) {
        for (final e in layer.childElements) {
          switch (e.name.local) {
            case 'stroke':
              final tool = e.getAttribute('tool') ?? 'pen';
              if (tool == 'eraser') continue;
              final nums = e.innerText.trim().split(RegExp(r'\s+')).map(double.tryParse).nonNulls.toList();
              final widths = (e.getAttribute('width') ?? '1').split(RegExp(r'\s+')).map(double.tryParse).nonNulls.toList();
              if (nums.length < 2) continue;
              final base = widths.isEmpty ? 1.0 : widths.first;
              final pts = <StrokePoint>[];
              for (var k = 0; k + 1 < nums.length; k += 2) {
                final w = k ~/ 2 < widths.length - 1 ? widths[k ~/ 2 + 1] : base;
                pts.add(StrokePoint(wx(nums[k]), wy(nums[k + 1]), (w / base / 2).clamp(0.1, 1.0)));
              }
              final highlighter = tool == 'highlighter';
              var color = _color(e.getAttribute('color'));
              if (highlighter && (color >>> 24) == 0xFF) color = (color & 0xFFFFFF) | 0x80000000;
              strokes.add(Stroke(
                id: newId('st'),
                points: pts,
                tool: highlighter ? ToolType.highlighter : (widths.length > 1 ? ToolType.pencil : ToolType.pen),
                colorValue: color,
                size: (base * s).clamp(0.5, 120),
              ));
            case 'text':
              final size = (double.tryParse(e.getAttribute('size') ?? '') ?? 12) * s;
              texts.add(TextItem(
                id: newId('tx'),
                x: wx(double.tryParse(e.getAttribute('x') ?? '') ?? 0),
                y: wy(double.tryParse(e.getAttribute('y') ?? '') ?? 0),
                width: 600,
                text: e.innerText,
                fontSize: size,
                colorValue: _color(e.getAttribute('color')),
              ));
            case 'image':
              final l = double.tryParse(e.getAttribute('left') ?? '') ?? 0;
              final t = double.tryParse(e.getAttribute('top') ?? '') ?? 0;
              final r = double.tryParse(e.getAttribute('right') ?? '') ?? l;
              final b = double.tryParse(e.getAttribute('bottom') ?? '') ?? t;
              try {
                final png = base64.decode(e.innerText.replaceAll(RegExp(r'\s'), ''));
                images.add((
                  (wx((l + r) / 2), wy((t + b) / 2), (r - l) * s, (b - t) * s),
                  Uint8List.fromList(png),
                ));
              } catch (_) {}
          }
        }
      }
      out.add(_XPage(strokes, texts, images));
    }
    return out;
  }
}

class _XPage {
  _XPage(this.strokes, this.texts, this.images);
  final List<Stroke> strokes;
  final List<TextItem> texts;
  final List<((double, double, double, double), Uint8List)> images;
}
