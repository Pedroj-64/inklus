// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import '../font_library.dart' show kGoogleFonts, googleFontId;

import '../../models/doc_body.dart';
import '../../models/text_item.dart' show TextRun;

/// Un archivo que el documento importado necesita (imágenes de un .docx).
/// [placeholder] es la ruta provisional que llevan los bloques: quien guarda
/// los archivos la cambia por la definitiva (`Note.remapPaths`).
class ImportedFile {
  ImportedFile(this.placeholder, this.bytes, this.extension);
  final String placeholder;
  final Uint8List bytes;
  final String extension;
}

class ImportedDoc {
  ImportedDoc(this.body, {this.title = '', List<ImportedFile>? files}) : files = files ?? [];
  final DocBody body;
  final String title;
  final List<ImportedFile> files;
}

/// Convierte Word (.docx), Markdown y texto plano en un documento de Inklus.
abstract final class DocImport {
  // ------------------------------------------------------------------ texto

  static ImportedDoc plainText(String text) => ImportedDoc(DocBody(blocks: [
        for (final line in const LineSplitter().convert(text)) DocBlock(text: line),
      ].ifEmpty(DocBlock())));

  // --------------------------------------------------------------- markdown

  static final _inline =
      RegExp(r'(\*\*|__)(.+?)\1|~~(.+?)~~|(\*|_)(.+?)\4|`([^`]+)`|\\([*_~`\\])|\[([^\]]+)\]\(((?:https?|mailto):[^)\s]+)\)');

  /// Texto y tramos de una línea con `**negrita**`, `*cursiva*`, `~~tachado~~`
  /// y `` `código` ``.
  static (String, List<TextRun>) _mdLine(String s) {
    final out = StringBuffer();
    final runs = <TextRun>[];
    var last = 0;
    for (final m in _inline.allMatches(s)) {
      out.write(s.substring(last, m.start));
      final start = out.length;
      if (m[7] != null) {
        out.write(m[7]);
      } else if (m[2] != null) {
        out.write(m[2]);
        runs.add(TextRun(start, out.length, bold: true));
      } else if (m[3] != null) {
        out.write(m[3]);
        runs.add(TextRun(start, out.length, strike: true));
      } else if (m[5] != null) {
        out.write(m[5]);
        runs.add(TextRun(start, out.length, italic: true));
      } else if (m[6] != null) {
        out.write(m[6]);
        runs.add(TextRun(start, out.length, font: 'sourcecode'));
      } else if (m[8] != null) {
        out.write(m[8]);
        runs.add(TextRun(start, out.length, link: m[9]));
      }
      last = m.end;
    }
    out.write(s.substring(last));
    return (out.toString(), runs);
  }

  static ImportedDoc markdown(String source) {
    final lines = const LineSplitter().convert(source);
    final blocks = <DocBlock>[];
    var title = '';
    for (var i = 0; i < lines.length; i++) {
      final raw = lines[i];
      final line = raw.trimRight();
      if (line.trim().isEmpty) continue;
      // Bloque de código.
      if (line.trimLeft().startsWith('```')) {
        final code = <String>[];
        i++;
        while (i < lines.length && !lines[i].trimLeft().startsWith('```')) {
          code.add(lines[i]);
          i++;
        }
        blocks.add(DocBlock(type: BlockType.code, text: code.join('\n')));
        continue;
      }
      // Tabla con fila separadora.
      if (line.trimLeft().startsWith('|') &&
          i + 1 < lines.length &&
          RegExp(r'^\s*\|?\s*:?-{2,}').hasMatch(lines[i + 1])) {
        List<String> cells(String l) {
          var t = l.trim();
          if (t.startsWith('|')) t = t.substring(1);
          if (t.endsWith('|')) t = t.substring(0, t.length - 1);
          return [for (final c in t.split(RegExp(r'(?<!\\)\|'))) c.trim().replaceAll(r'\|', '|')];
        }

        final rows = [cells(line)];
        i += 2;
        while (i < lines.length && lines[i].trimLeft().startsWith('|')) {
          rows.add(cells(lines[i]));
          i++;
        }
        i--;
        final width = rows.map((r) => r.length).reduce((a, b) => a > b ? a : b);
        blocks.add(DocBlock(type: BlockType.table, table: [
          for (final r in rows) [...r, ...List.filled(width - r.length, '')],
        ]));
        continue;
      }
      final indent = ((raw.length - raw.trimLeft().length) ~/ 2).clamp(0, DocBlock.maxIndent);
      final t = line.trimLeft();
      if (RegExp(r'^(-{3,}|\*{3,}|_{3,})$').hasMatch(t)) {
        blocks.add(DocBlock(type: BlockType.divider));
        continue;
      }
      final heading = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(t);
      if (heading != null) {
        final level = heading[1]!.length;
        final (text, runs) = _mdLine(heading[2]!);
        if (title.isEmpty && level == 1) title = text;
        blocks.add(DocBlock(
          type: level == 1 ? BlockType.h1 : (level == 2 ? BlockType.h2 : BlockType.h3),
          text: text,
          runs: runs,
        ));
        continue;
      }
      final task = RegExp(r'^[-*+]\s+\[([ xX])\]\s+(.*)$').firstMatch(t);
      if (task != null) {
        final (text, runs) = _mdLine(task[2]!);
        blocks.add(DocBlock(type: BlockType.todo, text: text, runs: runs, checked: task[1] != ' ', indent: indent));
        continue;
      }
      final bullet = RegExp(r'^[-*+]\s+(.*)$').firstMatch(t);
      if (bullet != null) {
        final (text, runs) = _mdLine(bullet[1]!);
        blocks.add(DocBlock(type: BlockType.bullet, text: text, runs: runs, indent: indent));
        continue;
      }
      final numbered = RegExp(r'^\d+[.)]\s+(.*)$').firstMatch(t);
      if (numbered != null) {
        final (text, runs) = _mdLine(numbered[1]!);
        blocks.add(DocBlock(type: BlockType.numbered, text: text, runs: runs, indent: indent));
        continue;
      }
      if (t.startsWith('>')) {
        final (text, runs) = _mdLine(t.substring(1).trimLeft());
        blocks.add(DocBlock(type: BlockType.quote, text: text, runs: runs));
        continue;
      }
      final (text, runs) = _mdLine(t);
      blocks.add(DocBlock(text: text, runs: runs));
    }
    return ImportedDoc(DocBody(blocks: blocks.ifEmpty(DocBlock())), title: title);
  }

  // ------------------------------------------------------------------- DOCX

  static const _w = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main';

  static bool _on(XmlElement? e) {
    if (e == null) return false;
    final v = e.getAttribute('val', namespaceUri: _w);
    return v == null || !(v == '0' || v == 'false' || v == 'none');
  }

  static XmlElement? _child(XmlElement? e, String name) =>
      e?.childElements.where((c) => c.localName == name).firstOrNull;

  static String? _val(XmlElement? e) => e?.getAttribute('val', namespaceUri: _w);

  /// Lee un .docx: párrafos con estilo (títulos, listas, citas), formato de
  /// los tramos (negrita, cursiva, subrayado, tachado, color, resaltado),
  /// alineación, tablas e imágenes. Lanza [FormatException] si no es Word.
  static ImportedDoc docx(Uint8List bytes) {
    final Archive zip;
    try {
      zip = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const FormatException('not a docx');
    }
    String? read(String name) {
      final f = zip.findFile(name);
      final data = f?.readBytes();
      return data == null ? null : utf8.decode(data, allowMalformed: true);
    }

    final main = read('word/document.xml');
    if (main == null) throw const FormatException('not a docx');
    final document = XmlDocument.parse(main);

    // Nombres de estilo (el id cambia con el idioma de Word: "Ttulo1").
    final styleNames = <String, String>{};
    final styles = read('word/styles.xml');
    if (styles != null) {
      for (final s in XmlDocument.parse(styles).findAllElements('style', namespaceUri: _w)) {
        final id = s.getAttribute('styleId', namespaceUri: _w);
        final name = _val(_child(s, 'name'));
        if (id != null && name != null) styleNames[id] = name.toLowerCase();
      }
    }
    // Listas: numId → formato por nivel.
    final listFormats = <String, Map<String, String>>{};
    final numbering = read('word/numbering.xml');
    if (numbering != null) {
      final n = XmlDocument.parse(numbering);
      final abstract = <String, Map<String, String>>{};
      for (final a in n.findAllElements('abstractNum', namespaceUri: _w)) {
        abstract[a.getAttribute('abstractNumId', namespaceUri: _w) ?? ''] = {
          for (final l in a.findElements('lvl', namespaceUri: _w))
            l.getAttribute('ilvl', namespaceUri: _w) ?? '0': _val(_child(l, 'numFmt')) ?? 'decimal',
        };
      }
      for (final num in n.findAllElements('num', namespaceUri: _w)) {
        final id = num.getAttribute('numId', namespaceUri: _w);
        final a = _val(_child(num, 'abstractNumId'));
        if (id != null && a != null && abstract[a] != null) listFormats[id] = abstract[a]!;
      }
    }
    // Imágenes: rId → archivo.
    final rels = <String, String>{};
    final links = <String, String>{};
    final relsXml = read('word/_rels/document.xml.rels');
    if (relsXml != null) {
      for (final r in XmlDocument.parse(relsXml).descendantElements.where((e) => e.localName == 'Relationship')) {
        final id = r.getAttribute('Id'), target = r.getAttribute('Target');
        if (id == null || target == null) continue;
        if (r.getAttribute('TargetMode') == 'External') {
          if (RegExp(r'^(https?|mailto):', caseSensitive: false).hasMatch(target)) links[id] = target;
        } else {
          rels[id] = target.startsWith('/') ? target.substring(1) : 'word/$target';
        }
      }
    }

    final blocks = <DocBlock>[];
    final files = <ImportedFile>[];
    var title = '';

    void picture(String rid) {
      final path = rels[rid];
      final data = path == null ? null : zip.findFile(path)?.readBytes();
      if (data == null) return;
      final ext = path!.split('.').last.toLowerCase();
      if (!const ['png', 'jpg', 'jpeg', 'gif', 'bmp', 'webp'].contains(ext)) return;
      final placeholder = 'docx-import://${files.length}';
      files.add(ImportedFile(placeholder, data, ext));
      blocks.add(DocBlock(type: BlockType.image, image: placeholder, imageWidth: 0.8));
    }

    /// Texto y tramos de un párrafo; las imágenes salen como bloques aparte.
    // Comentarios y notas al pie: id → texto.
    Map<String, String> notesOf(String file, String tag) {
      final xml = read(file);
      if (xml == null) return const {};
      return {
        for (final c in XmlDocument.parse(xml).findAllElements(tag, namespaceUri: _w))
          if (c.getAttribute('id', namespaceUri: _w) case final String id)
            id: c.findAllElements('t', namespaceUri: _w).map((t) => t.innerText).join().trim(),
      };
    }

    final comments = notesOf('word/comments.xml', 'comment');
    final footnotes = notesOf('word/footnotes.xml', 'footnote');
    final openComments = <String>[];

    var pageBreak = false;
    (String, List<TextRun>, List<String>) runsOf(XmlElement p) {
      final out = StringBuffer();
      final runs = <TextRun>[];
      final pics = <String>[];
      for (final r in p.descendantElements.where((e) => const {'r', 'commentRangeStart', 'commentRangeEnd'}.contains(e.localName))) {
        final id = r.getAttribute('id', namespaceUri: _w);
        if (r.localName == 'commentRangeStart') {
          if (id != null && comments[id]?.isNotEmpty == true) openComments.add(id);
          continue;
        }
        if (r.localName == 'commentRangeEnd') {
          openComments.remove(id);
          continue;
        }
        final noteRef = _child(r, 'footnoteReference')?.getAttribute('id', namespaceUri: _w);
        final noteText = noteRef == null ? null : footnotes[noteRef];
        if (noteText != null && noteText.isNotEmpty && out.isNotEmpty) {
          // La nota se ancla al texto que la precede.
          if (runs.isNotEmpty && runs.last.end == out.length) {
            runs.last = runs.last.copyStyle(note: noteText);
          } else {
            runs.add(TextRun(out.length - 1, out.length, note: noteText));
          }
          continue;
        }
        final comment = openComments.isEmpty ? null : comments[openComments.last];
        final hyperlink = r.ancestorElements.where((a) => a.localName == 'hyperlink').firstOrNull;
        final link = links[hyperlink?.attributes.where((a) => a.localName == 'id').firstOrNull?.value];
        // Los tramos de un hipervínculo están dentro de <w:hyperlink>: valen igual.
        final props = _child(r, 'rPr');
        final start = out.length;
        for (final c in r.childElements) {
          switch (c.localName) {
            case 't':
              out.write(c.innerText);
            case 'tab':
              out.write('\t');
            case 'br' || 'cr':
              if (c.getAttribute('type', namespaceUri: _w) == 'page') {
                pageBreak = true;
              } else {
                out.write(' ');
              }
            case 'drawing' || 'pict':
              for (final blip in c.descendantElements.where((e) => e.localName == 'blip' || e.localName == 'imagedata')) {
                final rid = blip.attributes
                    .where((a) => a.localName == 'embed' || a.localName == 'id')
                    .map((a) => a.value)
                    .firstOrNull;
                if (rid != null) pics.add(rid);
              }
          }
        }
        if (out.length == start || (props == null && link == null && comment == null)) continue;
        final color = _val(_child(props, 'color'));
        final highlight = _val(_child(props, 'highlight'));
        final shd = _child(props, 'shd')?.getAttribute('fill', namespaceUri: _w);
        int? hex(String? v) => v != null && RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(v) ? 0xFF000000 | int.parse(v, radix: 16) : null;
        final u = _child(props, 'u');
        final fonts = _child(props, 'rFonts');
        final fontName = fonts?.getAttribute('ascii', namespaceUri: _w) ?? fonts?.getAttribute('hAnsi', namespaceUri: _w);
        final sz = int.tryParse(_val(_child(props, 'sz')) ?? '');
        final vert = _val(_child(props, 'vertAlign'));
        final run = TextRun(
          start,
          out.length,
          bold: _on(_child(props, 'b')) ? true : null,
          italic: _on(_child(props, 'i')) ? true : null,
          underline: u != null && _val(u) != 'none' ? true : null,
          underlineStyle: switch (_val(u) ?? '') {
            final v when v.startsWith('double') => 'double',
            final v when v.startsWith('wav') => 'wavy',
            final v when v.startsWith('dash') || v.startsWith('dotDash') => 'dashed',
            final v when v.startsWith('dot') => 'dotted',
            _ => null,
          },
          comment: comment,
          strike: _on(_child(props, 'strike')) || _on(_child(props, 'dstrike')) ? true : null,
          color: color == 'auto' || hex(color) == 0xFF000000 ? null : hex(color),
          highlight: _highlightColors[highlight] ?? (shd == 'auto' || hex(shd) == 0xFFFFFFFF ? null : hex(shd)),
          font: fontName == null ? null : fontIdFor(fontName),
          size: sz == null ? null : sz / 1.5,
          script: vert == 'superscript' ? 'sup' : (vert == 'subscript' ? 'sub' : null),
          link: link,
        );
        if (!run.isBlank) runs.add(run);
      }
      return (out.toString(), runs, pics);
    }

    void paragraph(XmlElement p) {
      final pPr = _child(p, 'pPr');
      final styleId = _val(_child(pPr, 'pStyle')) ?? '';
      final style = styleNames[styleId] ?? styleId.toLowerCase();
      final numPr = _child(pPr, 'numPr');
      final numId = _val(_child(numPr, 'numId'));
      final level = int.tryParse(_val(_child(numPr, 'ilvl')) ?? '0') ?? 0;
      // Entradas de un índice de Word: un solo bloque de índice.
      if (style.startsWith('toc') && !style.contains('heading')) {
        if (blocks.isEmpty || blocks.last.type != BlockType.toc) blocks.add(DocBlock(type: BlockType.toc));
        return;
      }
      final (text, runs, pics) = runsOf(p);
      var type = BlockType.paragraph;
      if (style == 'title' || style == 'heading 1' || style.endsWith('heading1')) {
        type = BlockType.h1;
      } else if (style == 'subtitle' || style == 'heading 2' || style.endsWith('heading2')) {
        type = BlockType.h2;
      } else if (style.startsWith('heading')) {
        type = BlockType.h3;
      } else if (style.contains('quote')) {
        type = BlockType.quote;
      } else if (style.contains('code') || style.contains('source')) {
        type = BlockType.code;
      } else if (numId != null && numId != '0') {
        final fmt = listFormats[numId]?['$level'] ?? 'bullet';
        type = fmt == 'bullet' ? BlockType.bullet : BlockType.numbered;
      }
      var body = text;
      var spans = runs;
      // Casillas escritas como ☐/☒ (las que exporta Inklus).
      final box = RegExp(r'^\s*([☐☑☒])\s?').firstMatch(text);
      if (box != null && type == BlockType.paragraph) {
        type = BlockType.todo;
        body = text.substring(box.end);
        spans = [
          for (final r in runs)
            if (r.end > box.end) r.withRange((r.start - box.end).clamp(0, body.length), r.end - box.end),
        ];
      }
      final align = switch (_val(_child(pPr, 'jc'))) {
        'center' => BlockAlign.center,
        'right' || 'end' => BlockAlign.right,
        'both' || 'distribute' => BlockAlign.justify,
        _ => BlockAlign.left,
      };
      final hasBorder = _child(_child(pPr, 'pBdr'), 'bottom') != null;
      if (_on(_child(pPr, 'pageBreakBefore')) && blocks.isNotEmpty) blocks.add(DocBlock(type: BlockType.pageBreak));
      final spacing = _child(pPr, 'spacing');
      final line = int.tryParse(spacing?.getAttribute('line', namespaceUri: _w) ?? '');
      final rule = spacing?.getAttribute('lineRule', namespaceUri: _w) ?? 'auto';
      // Los interlineados por defecto de Word/Docs (1–1,15) no se copian.
      final lineHeight = line != null && rule == 'auto' && !const {240, 259, 264, 276}.contains(line)
          ? (line / 240).clamp(0.8, 3.0)
          : null;
      if (body.trim().isEmpty && hasBorder) {
        blocks.add(DocBlock(type: BlockType.divider));
      } else if (body.isNotEmpty || pics.isEmpty) {
        if (title.isEmpty && type == BlockType.h1) title = body.trim();
        blocks.add(DocBlock(
          type: type,
          text: body,
          runs: spans,
          align: align,
          indent: type.isList ? level.clamp(0, DocBlock.maxIndent) : 0,
          checked: box != null && box[1] != '☐',
          lineHeight: type.isText ? lineHeight : null,
        ));
      }
      pics.forEach(picture);
      if (pageBreak) {
        blocks.add(DocBlock(type: BlockType.pageBreak));
        pageBreak = false;
      }
    }

    final body = document.findAllElements('body', namespaceUri: _w).firstOrNull;
    if (body == null) throw const FormatException('not a docx');
    for (final e in body.childElements) {
      switch (e.localName) {
        case 'p':
          paragraph(e);
        case 'tbl':
          final rows = [
            for (final tr in e.childElements.where((c) => c.localName == 'tr'))
              [
                for (final tc in tr.childElements.where((c) => c.localName == 'tc'))
                  tc.descendantElements
                      .where((d) => d.localName == 'p')
                      .map((p) => runsOf(p).$1)
                      .join('\n'),
              ],
          ].where((r) => r.isNotEmpty).toList();
          if (rows.isEmpty) break;
          final width = rows.map((r) => r.length).reduce((a, b) => a > b ? a : b);
          blocks.add(DocBlock(type: BlockType.table, table: [
            for (final r in rows) [...r, ...List.filled(width - r.length, '')],
          ]));
        case 'sdt':
          for (final p in e.descendantElements.where((d) => d.localName == 'p')) {
            paragraph(p);
          }
      }
    }
    // Quitar párrafos vacíos repetidos (Word los usa como espaciado).
    final cleaned = <DocBlock>[];
    for (final b in blocks) {
      final empty = b.type == BlockType.paragraph && b.text.trim().isEmpty;
      if (empty && (cleaned.isEmpty || (cleaned.last.type == BlockType.paragraph && cleaned.last.text.trim().isEmpty))) {
        continue;
      }
      cleaned.add(b);
    }
    final doc = _promoteCommonStyle(DocBody(blocks: cleaned.ifEmpty(DocBlock())));
    // Encabezado y pie (sin el campo de número de página) y la página.
    String partText(String prefix) {
      for (final f in zip.files) {
        if (!f.name.startsWith('word/$prefix') || !f.name.endsWith('.xml')) continue;
        final t = XmlDocument.parse(read(f.name) ?? '<x/>')
            .findAllElements('t', namespaceUri: _w)
            .map((t) => t.innerText)
            .join()
            .trim();
        if (t.isNotEmpty) return t;
      }
      return '';
    }

    doc.header = partText('header');
    doc.footer = partText('footer').replaceAll(RegExp(r'^\d+$'), '');
    final sect = document.findAllElements('sectPr', namespaceUri: _w).lastOrNull;
    final pgSz = _child(sect, 'pgSz');
    final w = int.tryParse(pgSz?.getAttribute('w', namespaceUri: _w) ?? ''),
        h = int.tryParse(pgSz?.getAttribute('h', namespaceUri: _w) ?? '');
    if (w != null && h != null) {
      doc.landscape = w > h;
      final (a, b) = w > h ? (h, w) : (w, h);
      bool near(int x, int y) => (x - y).abs() < 200;
      doc.pageSize = near(a, 12240) && near(b, 15840)
          ? 'letter'
          : near(a, 12240) && near(b, 20160)
              ? 'legal'
              : near(a, 8391)
                  ? 'a5'
                  : 'a4';
    }
    final left = int.tryParse(_child(sect, 'pgMar')?.getAttribute('left', namespaceUri: _w) ?? '');
    if (left != null) doc.margin = (left / 56.7).clamp(5, 60).roundToDouble();
    doc.columns = (int.tryParse(_child(sect, 'cols')?.getAttribute('num', namespaceUri: _w) ?? '') ?? 1).clamp(1, 3);
    return ImportedDoc(doc, title: title, files: files);
  }

  /// Google Docs y Word repiten fuente y tamaño en cada tramo: el más usado
  /// pasa a ser el del documento y se quita de los tramos.
  static DocBody _promoteCommonStyle(DocBody doc) {
    final sizes = <double, int>{}, fonts = <String, int>{};
    var total = 0;
    for (final b in doc.blocks) {
      if (b.type != BlockType.paragraph && !b.type.isList) continue;
      total += b.text.length;
      for (final r in b.runs) {
        if (r.size != null) sizes[r.size!] = (sizes[r.size!] ?? 0) + r.end - r.start;
        if (r.font != null) fonts[r.font!] = (fonts[r.font!] ?? 0) + r.end - r.start;
      }
    }
    // Solo si cubre más de la mitad del texto: un título grande no cambia
    // el tamaño de todo el documento.
    MapEntry<K, int>? top<K>(Map<K, int> m) {
      final e = m.entries.fold<MapEntry<K, int>?>(null, (best, e) => best == null || e.value > best.value ? e : best);
      return e != null && e.value * 2 > total ? e : null;
    }
    final size = top(sizes)?.key, font = top(fonts)?.key;
    if (size != null) doc.fontSize = size.clamp(10, 40);
    if (font != null) doc.font = font;
    for (final b in doc.blocks) {
      b.runs = [
        for (final r in b.runs)
          r.copyStyle(clearSize: r.size == size || b.type.index >= 1 && b.type.index <= 3, clearFont: r.font == font),
      ].where((r) => !r.isBlank).toList();
    }
    return doc;
  }

  /// Id de fuente de Inklus para un nombre de fuente de Word (null = la por
  /// defecto). Las de Google Fonts se marcan aunque no estén descargadas:
  /// se ven en cuanto el usuario las descarga.
  static String? fontIdFor(String name) {
    final n = name.trim();
    const office = {
      'times new roman': 'serif', 'georgia': 'serif', 'cambria': 'serif', 'garamond': 'serif', //
      'courier new': 'mono', 'consolas': 'mono', 'courier': 'mono',
      'lato': 'lato', 'lora': 'lora', 'playfair display': 'playfair', 'oswald': 'oswald',
      'source code pro': 'sourcecode', 'caveat': 'caveat', 'indie flower': 'indie', 'pacifico': 'pacifico',
    };
    final known = office[n.toLowerCase()];
    if (known != null) return known;
    final g = kGoogleFonts.where((f) => f.$1.toLowerCase() == n.toLowerCase()).firstOrNull;
    return g == null ? null : googleFontId(g.$1);
  }

  /// Colores de `<w:highlight>` de Word.
  static const _highlightColors = <String, int>{
    'yellow': 0xFFFFF176,
    'green': 0xFFA5D6A7,
    'cyan': 0xFF90CAF9,
    'blue': 0xFF90CAF9,
    'magenta': 0xFFF48FB1,
    'red': 0xFFF48FB1,
    'lightGray': 0xFFE0E0E0,
    'darkYellow': 0xFFFFCC80,
  };
}

extension<T> on List<T> {
  List<T> ifEmpty(T fallback) => isEmpty ? [fallback] : this;
}
