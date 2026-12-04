// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../models/doc_body.dart';
import '../../models/graph_spec.dart';
import '../../models/text_item.dart' show TextRun, runAt;
import '../../models/text_layout.dart' show textFontOfficeName;
import '../font_library.dart';
import '../../ui/study/math/graph_view.dart' show renderGraphPng;

/// Exporta un documento a PDF, Word (.docx), Markdown y texto plano.
abstract final class DocExport {
  // ------------------------------------------------------------------ texto

  static Uint8List plainText(DocBody doc) {
    final out = StringBuffer();
    for (var i = 0; i < doc.blocks.length; i++) {
      final b = doc.blocks[i];
      final pad = '  ' * b.indent;
      switch (b.type) {
        case BlockType.bullet:
          out.writeln('$pad• ${b.text}');
        case BlockType.numbered:
          out.writeln('$pad${doc.numberOf(i)}. ${b.text}');
        case BlockType.todo:
          out.writeln('$pad[${b.checked ? 'x' : ' '}] ${b.text}');
        case BlockType.divider:
          out.writeln('────────');
        case BlockType.table:
          for (final r in b.table!) {
            out.writeln(r.join('\t'));
          }
        case BlockType.graph:
          for (final e in GraphSpec.fromJson(b.graph ?? const {}).exprs) {
            out.writeln(e.text);
          }
        case BlockType.image || BlockType.pageBreak:
          break;
        case BlockType.toc:
          for (final (i, level) in doc.headings) {
            out.writeln('${'  ' * (level - 1)}${doc.blocks[i].text}');
          }
        default:
          out.writeln(b.text);
      }
    }
    final notes = doc.footnotes;
    if (notes.isNotEmpty) {
      out.writeln('\n————');
      for (var k = 0; k < notes.length; k++) {
        out.writeln('[${k + 1}] ${notes[k].$2.note}');
      }
    }
    return Uint8List.fromList(utf8.encode(out.toString()));
  }

  // --------------------------------------------------------------- markdown

  static String _mdInline(DocBlock b, [Map<String, int> notes = const {}]) {
    final text = b.text;
    if (b.runs.isEmpty) return _mdEscape(text);
    final cuts = <int>{0, text.length, for (final r in b.runs) ...[r.start, r.end]}
        .where((c) => c >= 0 && c <= text.length)
        .toList()
      ..sort();
    final out = StringBuffer();
    for (var i = 0; i + 1 < cuts.length; i++) {
      final seg = _mdEscape(text.substring(cuts[i], cuts[i + 1]));
      final r = runAt(b.runs, cuts[i]);
      var s = seg;
      if (s.trim().isEmpty) {
        out.write(s);
        continue;
      }
      if (r.strike == true) s = '~~$s~~';
      if (r.italic == true) s = '*$s*';
      if (r.bold == true) s = '**$s**';
      if (r.underline == true) s = '<u>$s</u>';
      if (r.script == 'sup') s = '<sup>$s</sup>';
      if (r.script == 'sub') s = '<sub>$s</sub>';
      if (r.link != null) s = '[$s](${r.link})';
      out.write(s);
      if (r.note != null && cuts[i + 1] == r.end) out.write('[^${notes[_noteKey(b, r)]}]');
    }
    return out.toString();
  }

  static String _mdEscape(String s) => s.replaceAllMapped(RegExp(r'([*_~`\\])'), (m) => '\\${m[1]}');

  static String _noteKey(DocBlock b, TextRun r) => '${b.id}:${r.start}:${r.end}';

  /// Número de cada nota al pie (por orden de aparición).
  static Map<String, int> _noteNumbers(DocBody doc) {
    final notes = doc.footnotes;
    return {for (var k = 0; k < notes.length; k++) _noteKey(notes[k].$1, notes[k].$2): k + 1};
  }

  static Uint8List markdown(DocBody doc) {
    final out = StringBuffer();
    final notes = _noteNumbers(doc);
    String inline(DocBlock b) => _mdInline(b, notes);
    for (var i = 0; i < doc.blocks.length; i++) {
      final b = doc.blocks[i];
      final pad = '  ' * b.indent;
      switch (b.type) {
        case BlockType.h1:
          out.writeln('# ${inline(b)}\n');
        case BlockType.h2:
          out.writeln('## ${inline(b)}\n');
        case BlockType.h3:
          out.writeln('### ${inline(b)}\n');
        case BlockType.bullet:
          out.writeln('$pad- ${inline(b)}');
        case BlockType.numbered:
          out.writeln('$pad${doc.numberOf(i)}. ${inline(b)}');
        case BlockType.todo:
          out.writeln('$pad- [${b.checked ? 'x' : ' '}] ${inline(b)}');
        case BlockType.quote:
          out.writeln('> ${inline(b)}\n');
        case BlockType.code:
          out.writeln('```\n${b.text}\n```\n');
        case BlockType.divider:
          out.writeln('\n---\n');
        case BlockType.table:
          final rows = b.table!;
          if (rows.isEmpty) break;
          String row(List<String> r) => '| ${r.map((c) => c.replaceAll('|', r'\|').replaceAll('\n', ' ')).join(' | ')} |';
          out.writeln(row(rows.first));
          out.writeln('| ${List.filled(rows.first.length, '---').join(' | ')} |');
          for (final r in rows.skip(1)) {
            out.writeln(row(r));
          }
          out.writeln();
        case BlockType.graph:
          final spec = GraphSpec.fromJson(b.graph ?? const {});
          out.writeln('```math\n${spec.exprs.map((e) => e.text).join('\n')}\n```\n');
        case BlockType.image:
          if (b.image != null) out.writeln('![](${Uri.file(b.image!)})\n');
        case BlockType.pageBreak:
          out.writeln('\n<div style="page-break-after: always"></div>\n');
        case BlockType.toc:
          for (final (h, level) in doc.headings) {
            out.writeln('${'  ' * (level - 1)}- ${doc.blocks[h].text}');
          }
          out.writeln();
        case BlockType.paragraph:
          out.writeln('${inline(b)}\n');
      }
      // Fin de una lista: línea en blanco.
      final next = i + 1 < doc.blocks.length ? doc.blocks[i + 1] : null;
      if (b.type.isList && (next == null || !next.type.isList)) out.writeln();
    }
    for (final n in doc.footnotes) {
      out.writeln('[^${notes[_noteKey(n.$1, n.$2)]}]: ${n.$2.note}');
    }
    return Uint8List.fromList(utf8.encode(out.toString().replaceAll(RegExp(r'\n{3,}'), '\n\n')));
  }

  // -------------------------------------------------------------------- PDF

  static Future<pw.Font> _asset(String name) async => pw.Font.ttf(await rootBundle.load('assets/fonts/$name.ttf'));

  /// Variantes (normal, negrita, cursiva, negrita cursiva) de cada fuente
  /// del documento, para que el PDF se vea como en pantalla.
  static Future<Map<String, List<pw.Font?>>> _pdfFonts(DocBody doc) async {
    final ids = {doc.font, for (final b in doc.blocks) for (final r in b.runs) if (r.font != null) r.font!};
    final out = <String, List<pw.Font?>>{};
    final lato = [
      await _asset('Lato-Regular'),
      await _asset('Lato-Bold'),
      await _asset('Lato-Italic'),
      await _asset('Lato-BoldItalic'),
    ];
    for (final id in ids) {
      final family = googleFamilyOf(id);
      if (family != null) {
        final files = await FontLibrary.fileBytes(family);
        if (files.isEmpty) continue;
        pw.Font? f(String v) => files[v] == null ? null : pw.Font.ttf(ByteData.sublistView(files[v]!));
        out[id] = [f('400'), f('700'), f('400i'), f('700i')];
        continue;
      }
      final single = switch (id) {
        'serif' || 'lora' => 'Lora',
        'playfair' => 'PlayfairDisplay',
        'oswald' => 'Oswald',
        'caveat' => 'Caveat',
        'indie' => 'IndieFlower-Regular',
        'pacifico' => 'Pacifico-Regular',
        'mono' || 'sourcecode' => 'SourceCodePro',
        _ => null,
      };
      if (single == null) {
        out[id] = lato;
      } else {
        out[id] = [await _asset(single), null, null, null];
      }
    }
    out['sans'] = lato;
    return out;
  }

  static pw.Font? _pick(List<pw.Font?>? v, bool bold, bool italic) {
    if (v == null) return null;
    return v[(bold ? 1 : 0) + (italic ? 2 : 0)] ?? (italic ? v[2] : null) ?? (bold ? v[1] : null) ?? v[0];
  }

  static List<pw.InlineSpan> _pdfSpans(DocBlock b, pw.TextStyle base, Map<String, List<pw.Font?>> fonts,
      {required String docFont, bool baseBold = false, bool baseItalic = false, Map<String, int> notes = const {}}) {
    final text = b.text;
    final cuts = <int>{0, text.length, for (final r in b.runs) ...[r.start, r.end]}
        .where((c) => c >= 0 && c <= text.length)
        .toList()
      ..sort();
    return [
      for (var i = 0; i + 1 < cuts.length; i++) ...[
        if (runAt(b.runs, cuts[i]) case final TextRun r)
          () {
            final bold = r.bold ?? baseBold, italic = r.italic ?? baseItalic;
            final size = (r.size != null ? r.size! * 0.75 : base.fontSize!) * (r.script != null ? 0.7 : 1);
            final font = _pick(fonts[r.font ?? docFont], bold, italic);
            return pw.TextSpan(
              text: text.substring(cuts[i], cuts[i + 1]),
              baseline: switch (r.script) {
                'sup' => base.fontSize! * 0.35,
                'sub' => -base.fontSize! * 0.15,
                _ => 0,
              },
              annotation: r.link == null ? null : pw.AnnotationUrl(r.link!),
              style: base.copyWith(
                font: font,
                fontBold: font,
                fontItalic: font,
                fontBoldItalic: font,
                fontSize: size,
                fontWeight: bold ? pw.FontWeight.bold : null,
                fontStyle: italic ? pw.FontStyle.italic : null,
                color: r.color != null
                    ? PdfColor.fromInt(r.color!)
                    : (r.link != null ? PdfColors.blue700 : null),
                background: r.highlight != null ? pw.BoxDecoration(color: PdfColor.fromInt(r.highlight!)) : null,
                decoration: pw.TextDecoration.combine([
                  if (r.underline == true || r.link != null) pw.TextDecoration.underline,
                  if (r.strike == true) pw.TextDecoration.lineThrough,
                ]),
                decorationStyle: r.underlineStyle == 'double' ? pw.TextDecorationStyle.double : null,
              ),
            );
          }(),
          if (runAt(b.runs, cuts[i]) case final TextRun r when r.note != null && cuts[i + 1] == r.end)
            pw.TextSpan(
              text: '${notes[_noteKey(b, r)]}',
              baseline: base.fontSize! * 0.35,
              style: base.copyWith(fontSize: base.fontSize! * 0.65, color: PdfColors.blue700),
            ),
      ],
    ];
  }

  static Future<Uint8List> pdf(DocBody doc, String title) async {
    final fonts = await _pdfFonts(doc);
    final lato = fonts['sans']!;
    final theme = pw.ThemeData.withFont(base: lato[0], bold: lato[1], italic: lato[2], boldItalic: lato[3]);
    final mono = await _asset('SourceCodePro');
    final pages = <List<pw.Widget>>[[]];
    final notes = _noteNumbers(doc);
    final size = doc.fontSize * 0.75; // px de pantalla → puntos tipográficos
    var format = switch (doc.pageSize) {
      'letter' => PdfPageFormat.letter,
      'legal' => PdfPageFormat.legal,
      'a5' => PdfPageFormat.a5,
      _ => PdfPageFormat.a4,
    };
    if (doc.landscape) format = format.landscape;
    final margin = doc.margin * PdfPageFormat.mm;
    final contentWidth = format.width - 2 * margin;
    for (var i = 0; i < doc.blocks.length; i++) {
      final b = doc.blocks[i];
      final widgets = pages.last;
      final lh = b.lineHeight ?? 1.35;
      final base = pw.TextStyle(fontSize: size, lineSpacing: size * (lh - 1).clamp(0.0, 2.0));
      final align = switch (b.align) {
        BlockAlign.center => pw.TextAlign.center,
        BlockAlign.right => pw.TextAlign.right,
        BlockAlign.justify => pw.TextAlign.justify,
        BlockAlign.left => pw.TextAlign.left,
      };
      pw.Widget rich(pw.TextStyle s, {bool bold = false, bool italic = false}) => pw.RichText(
          text: pw.TextSpan(
              children:
                  _pdfSpans(b, s, fonts, docFont: doc.font, baseBold: bold, baseItalic: italic, notes: notes)),
          textAlign: align);
      // Los títulos son destinos de los enlaces del índice.
      pw.Widget anchored(pw.Widget w) => pw.Anchor(name: 'h$i', child: w);
      pw.Widget listRow(pw.Widget lead) => pw.Padding(
            padding: pw.EdgeInsets.only(left: 18.0 * b.indent, bottom: 3),
            child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.SizedBox(width: 18, child: lead),
              pw.Expanded(child: rich(base)),
            ]),
          );
      switch (b.type) {
        case BlockType.h1:
          widgets.add(anchored(pw.Padding(
              padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
              child: rich(base.copyWith(fontSize: size * 2), bold: true))));
        case BlockType.h2:
          widgets.add(anchored(pw.Padding(
              padding: const pw.EdgeInsets.only(top: 10, bottom: 4),
              child: rich(base.copyWith(fontSize: size * 1.55), bold: true))));
        case BlockType.h3:
          widgets.add(anchored(pw.Padding(
              padding: const pw.EdgeInsets.only(top: 8, bottom: 3),
              child: rich(base.copyWith(fontSize: size * 1.25), bold: true))));
        case BlockType.bullet:
          widgets.add(listRow(pw.Text(const ['•', '◦', '▪', '•', '◦'][b.indent], style: base)));
        case BlockType.numbered:
          widgets.add(listRow(pw.Text('${doc.numberOf(i)}.', style: base)));
        case BlockType.todo:
          widgets.add(listRow(pw.Padding(
            padding: const pw.EdgeInsets.only(top: 2),
            child: pw.Container(
              width: size * 0.8,
              height: size * 0.8,
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey700),
                color: b.checked ? PdfColors.grey700 : null,
              ),
            ),
          )));
        case BlockType.quote:
          widgets.add(pw.Container(
            margin: const pw.EdgeInsets.symmetric(vertical: 4),
            padding: const pw.EdgeInsets.only(left: 10),
            decoration: const pw.BoxDecoration(
                border: pw.Border(left: pw.BorderSide(color: PdfColors.blue600, width: 2.5))),
            child: rich(base.copyWith(color: PdfColors.grey800), italic: true),
          ));
        case BlockType.code:
          widgets.add(pw.Container(
            margin: const pw.EdgeInsets.symmetric(vertical: 4),
            padding: const pw.EdgeInsets.all(8),
            decoration: const pw.BoxDecoration(color: PdfColors.grey200),
            child: pw.Text(b.text, style: base.copyWith(font: mono, fontSize: size * 0.9)),
          ));
        case BlockType.divider:
          widgets.add(pw.Divider(color: PdfColors.grey400));
        case BlockType.table:
          final rows = b.table!;
          widgets.add(pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 6),
            child: pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey500, width: 0.6),
              children: [
                for (var r = 0; r < rows.length; r++)
                  pw.TableRow(
                    decoration: r == 0 ? const pw.BoxDecoration(color: PdfColors.grey200) : null,
                    children: [
                      for (final c in rows[r])
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Text(c,
                              style: base.copyWith(
                                  fontSize: size * 0.95, fontWeight: r == 0 ? pw.FontWeight.bold : null)),
                        ),
                    ],
                  ),
              ],
            ),
          ));
        case BlockType.image:
          final path = b.image;
          if (path == null || !File(path).existsSync()) break;
          widgets.add(pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 6),
            child: pw.Center(
              child: pw.Image(pw.MemoryImage(await File(path).readAsBytes()),
                  width: contentWidth * b.imageWidth, fit: pw.BoxFit.contain),
            ),
          ));
        case BlockType.graph:
          final png = await renderGraphPng(GraphSpec.fromJson(b.graph ?? const {}));
          widgets.add(pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 6),
            child: pw.Image(pw.MemoryImage(png), width: contentWidth),
          ));
        case BlockType.pageBreak:
          pages.add([]);
        case BlockType.toc:
          widgets.add(pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 6),
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              for (final (h, level) in doc.headings)
                pw.Padding(
                  padding: pw.EdgeInsets.only(left: 16.0 * (level - 1), bottom: 3),
                  child: pw.Link(
                    destination: 'h$h',
                    child: pw.Text(doc.blocks[h].text,
                        style: base.copyWith(
                            color: PdfColors.blue800, fontWeight: level == 1 ? pw.FontWeight.bold : null)),
                  ),
                ),
            ]),
          ));
        case BlockType.paragraph:
          widgets.add(pw.Padding(padding: const pw.EdgeInsets.only(bottom: 4), child: rich(base)));
      }
    }
    // Notas al pie: al final del documento, numeradas.
    final footnotes = doc.footnotes;
    if (footnotes.isNotEmpty) {
      pages.last.add(pw.Padding(
        padding: const pw.EdgeInsets.only(top: 16, bottom: 6),
        child: pw.SizedBox(width: 120, child: pw.Divider(color: PdfColors.grey500, thickness: 0.6)),
      ));
      for (var k = 0; k < footnotes.length; k++) {
        pages.last.add(pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 3),
          child: pw.Text('${k + 1}. ${footnotes[k].$2.note}', style: pw.TextStyle(fontSize: size * 0.85)),
        ));
      }
    }
    const small = pw.TextStyle(fontSize: 9, color: PdfColors.grey600);
    final pdf = pw.Document(theme: theme, title: title);
    // Cada salto de página empieza otra MultiPage: el número de página sigue
    // siendo el del documento entero.
    for (final widgets in pages) {
      pdf.addPage(pw.MultiPage(
        pageFormat: format,
        margin: pw.EdgeInsets.all(margin),
        build: (_) => widgets.isEmpty ? [pw.SizedBox()] : widgets,
        header: doc.header.isEmpty
            ? null
            : (_) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 12),
                  child: pw.Center(child: pw.Text(doc.header, style: small)),
                ),
        footer: (ctx) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 12),
          child: pw.Row(children: [
            pw.Expanded(child: pw.Text(doc.footer, style: small)),
            if (doc.pageNumbers) pw.Text('${ctx.pageNumber} / ${ctx.pagesCount}', style: small),
          ]),
        ),
      ));
    }
    return pdf.save();
  }

  // ------------------------------------------------------------------- DOCX

  static String _x(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll(RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F]'), '');

  static String _hex(int argb) => (argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

  static String _runs(DocBlock b, String Function(String url) linkId,
      {int Function(String text)? commentId, int Function(DocBlock b, TextRun r)? noteId}) {
    final text = b.text;
    final cuts = <int>{0, text.length, for (final r in b.runs) ...[r.start, r.end]}
        .where((c) => c >= 0 && c <= text.length)
        .toList()
      ..sort();
    final out = StringBuffer();
    for (var i = 0; i + 1 < cuts.length; i++) {
      final r = runAt(b.runs, cuts[i]);
      final props = StringBuffer();
      if (r.bold == true) props.write('<w:b/>');
      if (r.italic == true) props.write('<w:i/>');
      if (r.underline == true) {
        final u = switch (r.underlineStyle) {
          'double' => 'double',
          'wavy' => 'wave',
          'dotted' => 'dotted',
          'dashed' => 'dash',
          _ => 'single',
        };
        props.write('<w:u w:val="$u"/>');
      }
      if (r.strike == true) props.write('<w:strike/>');
      if (r.color != null) props.write('<w:color w:val="${_hex(r.color!)}"/>');
      if (r.highlight != null) props.write('<w:shd w:val="clear" w:color="auto" w:fill="${_hex(r.highlight!)}"/>');
      if (r.size != null) props.write('<w:sz w:val="${(r.size! * 1.5).round()}"/>');
      if (r.script != null) props.write('<w:vertAlign w:val="${r.script == 'sup' ? 'superscript' : 'subscript'}"/>');
      final font = r.font == null ? null : textFontOfficeName(r.font!);
      // rFonts va primero en rPr (orden del esquema).
      final rPr = '${font == null ? '' : '<w:rFonts w:ascii="${_x(font)}" w:hAnsi="${_x(font)}" w:cs="${_x(font)}"/>'}'
          '${r.link != null && r.color == null ? '<w:color w:val="1155CC"/><w:u w:val="single"/>' : ''}$props';
      final lines = text.substring(cuts[i], cuts[i + 1]).split('\n');
      // Un comentario abarca su tramo: se abre en su primer trozo.
      final cid = r.comment == null || commentId == null ? null : commentId(r.comment!);
      if (cid != null && cuts[i] == r.start) out.write('<w:commentRangeStart w:id="$cid"/>');
      if (r.link != null) out.write('<w:hyperlink r:id="${linkId(r.link!)}">');
      out.write('<w:r>${rPr.isEmpty ? '' : '<w:rPr>$rPr</w:rPr>'}');
      for (var k = 0; k < lines.length; k++) {
        if (k > 0) out.write('<w:br/>');
        out.write('<w:t xml:space="preserve">${_x(lines[k])}</w:t>');
      }
      out.write('</w:r>');
      if (r.link != null) out.write('</w:hyperlink>');
      if (cid != null && cuts[i + 1] == r.end) {
        out.write('<w:commentRangeEnd w:id="$cid"/>'
            '<w:r><w:rPr><w:rStyle w:val="CommentReference"/></w:rPr><w:commentReference w:id="$cid"/></w:r>');
      }
      if (r.note != null && noteId != null && cuts[i + 1] == r.end) {
        out.write('<w:r><w:rPr><w:vertAlign w:val="superscript"/></w:rPr>'
            '<w:footnoteReference w:id="${noteId(b, r)}"/></w:r>');
      }
    }
    return out.toString();
  }

  static Future<(int, int)> _imageSize(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final s = (frame.image.width, frame.image.height);
      frame.image.dispose();
      return s;
    } catch (_) {
      return (800, 600);
    }
  }

  static Future<Uint8List> docx(DocBody doc, String title) async {
    final body = StringBuffer();
    final media = <String, Uint8List>{};
    final rels = StringBuffer();
    var numId = 2; // 1 = viñetas; 2… = cada lista numerada reinicia
    final nums = StringBuffer('<w:num w:numId="1"><w:abstractNumId w:val="0"/></w:num>');
    var drawing = 0;
    final links = <String, String>{};
    String linkId(String url) => links.putIfAbsent(url, () {
          final id = 'rIdLink${links.length + 1}';
          rels.write('<Relationship Id="$id" '
              'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/hyperlink" '
              'Target="${_x(url)}" TargetMode="External"/>');
          return id;
        });
    // Comentarios y notas al pie.
    final comments = StringBuffer();
    var commentCount = 0;
    int commentId(String text) {
      comments.write('<w:comment w:id="$commentCount" w:author="Inklus" w:initials="IN">'
          '<w:p><w:r><w:t xml:space="preserve">${_x(text)}</w:t></w:r></w:p></w:comment>');
      return commentCount++;
    }

    final footnotes = StringBuffer(
        '<w:footnote w:type="separator" w:id="-1"><w:p><w:r><w:separator/></w:r></w:p></w:footnote>'
        '<w:footnote w:type="continuationSeparator" w:id="0"><w:p><w:r><w:continuationSeparator/></w:r></w:p></w:footnote>');
    var noteCount = 0;
    int noteId(DocBlock b, TextRun r) {
      noteCount++;
      footnotes.write('<w:footnote w:id="$noteCount"><w:p><w:r><w:rPr><w:vertAlign w:val="superscript"/></w:rPr>'
          '<w:footnoteRef/></w:r><w:r><w:t xml:space="preserve"> ${_x(r.note!)}</w:t></w:r></w:p></w:footnote>');
      return noteCount;
    }

    // Tamaño de página en twips (vertical) y márgenes.
    var (pageW, pageH) = switch (doc.pageSize) {
      'letter' => (12240, 15840),
      'legal' => (12240, 20160),
      'a5' => (8391, 11906),
      _ => (11906, 16838),
    };
    if (doc.landscape) (pageW, pageH) = (pageH, pageW);
    final marginTw = (doc.margin * 56.7).round();
    final contentEmu = ((pageW - 2 * marginTw) * 635 / doc.columns).round();

    Future<void> picture(Uint8List bytes, double widthFraction) async {
      drawing++;
      final name = 'image$drawing.png';
      media[name] = bytes;
      rels.write('<Relationship Id="rIdImg$drawing" '
          'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" '
          'Target="media/$name"/>');
      final (w, h) = await _imageSize(bytes);
      final cx = (contentEmu * widthFraction).round();
      final cy = (cx * h / (w == 0 ? 1 : w)).round();
      body.write('<w:p><w:pPr><w:jc w:val="center"/></w:pPr><w:r><w:drawing>'
          '<wp:inline distT="0" distB="0" distL="0" distR="0"><wp:extent cx="$cx" cy="$cy"/>'
          '<wp:docPr id="$drawing" name="Picture $drawing"/>'
          '<a:graphic xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main">'
          '<a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">'
          '<pic:pic xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture">'
          '<pic:nvPicPr><pic:cNvPr id="$drawing" name="$name"/><pic:cNvPicPr/></pic:nvPicPr>'
          '<pic:blipFill><a:blip r:embed="rIdImg$drawing"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>'
          '<pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="$cx" cy="$cy"/></a:xfrm>'
          '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic>'
          '</a:graphicData></a:graphic></wp:inline></w:drawing></w:r></w:p>');
    }

    var listNum = 0;
    for (var i = 0; i < doc.blocks.length; i++) {
      final b = doc.blocks[i];
      final prev = i > 0 ? doc.blocks[i - 1] : null;
      final jc = switch (b.align) {
        BlockAlign.center => '<w:jc w:val="center"/>',
        BlockAlign.right => '<w:jc w:val="right"/>',
        BlockAlign.justify => '<w:jc w:val="both"/>',
        BlockAlign.left => '',
      };
      final spacing = b.lineHeight == null ? '' : '<w:spacing w:line="${(240 * b.lineHeight!).round()}" w:lineRule="auto"/>';
      String p(String props, String runs) => '<w:p><w:pPr>$props$spacing$jc</w:pPr>$runs</w:p>';
      String runs(DocBlock b) => _runs(b, linkId, commentId: commentId, noteId: noteId);
      switch (b.type) {
        case BlockType.h1 || BlockType.h2 || BlockType.h3:
          final level = b.type.index; // h1=1, h2=2, h3=3
          // Marcador para el índice.
          body.write(p('<w:pStyle w:val="Heading$level"/>',
              '<w:bookmarkStart w:id="$i" w:name="_Toc$i"/>${runs(b)}<w:bookmarkEnd w:id="$i"/>'));
        case BlockType.bullet:
          body.write(p('<w:pStyle w:val="ListParagraph"/><w:numPr><w:ilvl w:val="${b.indent}"/><w:numId w:val="1"/></w:numPr>',
              runs(b)));
        case BlockType.numbered:
          if (prev == null || !prev.type.isList || (prev.type != BlockType.numbered && prev.indent >= b.indent)) {
            listNum = numId++;
            nums.write('<w:num w:numId="$listNum"><w:abstractNumId w:val="1"/>'
                '<w:lvlOverride w:ilvl="0"><w:startOverride w:val="1"/></w:lvlOverride></w:num>');
          }
          body.write(p(
              '<w:pStyle w:val="ListParagraph"/><w:numPr><w:ilvl w:val="${b.indent}"/><w:numId w:val="$listNum"/></w:numPr>',
              runs(b)));
        case BlockType.todo:
          body.write(p('<w:ind w:left="${360 * (b.indent + 1)}"/>',
              '<w:r><w:t xml:space="preserve">${b.checked ? '☒' : '☐'} </w:t></w:r>${runs(b)}'));
        case BlockType.quote:
          body.write(p('<w:pStyle w:val="Quote"/>', runs(b)));
        case BlockType.code:
          body.write(p('<w:pStyle w:val="Code"/>', runs(b)));
        case BlockType.divider:
          body.write('<w:p><w:pPr><w:pBdr><w:bottom w:val="single" w:sz="6" w:space="1" w:color="AAAAAA"/></w:pBdr></w:pPr></w:p>');
        case BlockType.table:
          final rows = b.table!;
          final cols = rows.isEmpty ? 0 : rows.first.length;
          body.write('<w:tbl><w:tblPr><w:tblW w:w="5000" w:type="pct"/><w:tblBorders>');
          for (final side in ['top', 'left', 'bottom', 'right', 'insideH', 'insideV']) {
            body.write('<w:$side w:val="single" w:sz="4" w:space="0" w:color="999999"/>');
          }
          body.write('</w:tblBorders></w:tblPr><w:tblGrid>');
          for (var c = 0; c < cols; c++) {
            body.write('<w:gridCol/>');
          }
          body.write('</w:tblGrid>');
          for (var r = 0; r < rows.length; r++) {
            body.write('<w:tr>');
            for (final cell in rows[r]) {
              body.write('<w:tc><w:tcPr>${r == 0 ? '<w:shd w:val="clear" w:color="auto" w:fill="EEEEEE"/>' : ''}</w:tcPr>'
                  '<w:p><w:r>${r == 0 ? '<w:rPr><w:b/></w:rPr>' : ''}<w:t xml:space="preserve">${_x(cell)}</w:t></w:r></w:p></w:tc>');
            }
            body.write('</w:tr>');
          }
          body.write('</w:tbl><w:p/>');
        case BlockType.image:
          final path = b.image;
          if (path != null && File(path).existsSync()) {
            await picture(await File(path).readAsBytes(), b.imageWidth);
          }
        case BlockType.graph:
          await picture(await renderGraphPng(GraphSpec.fromJson(b.graph ?? const {})), 1);
        case BlockType.pageBreak:
          body.write('<w:p><w:r><w:br w:type="page"/></w:r></w:p>');
        case BlockType.toc:
          // Campo TOC de Word con las entradas ya escritas (Word lo puede
          // actualizar con números de página).
          final hs = doc.headings;
          body.write('<w:p><w:r><w:fldChar w:fldCharType="begin"/></w:r>'
              '<w:r><w:instrText xml:space="preserve"> TOC \\o "1-3" \\h \\z \\u </w:instrText></w:r>'
              '<w:r><w:fldChar w:fldCharType="separate"/></w:r></w:p>');
          for (final (h, level) in hs) {
            body.write('<w:p><w:pPr><w:pStyle w:val="TOC$level"/></w:pPr>'
                '<w:hyperlink w:anchor="_Toc$h"><w:r><w:t xml:space="preserve">${_x(doc.blocks[h].text)}</w:t></w:r></w:hyperlink></w:p>');
          }
          body.write('<w:p><w:r><w:fldChar w:fldCharType="end"/></w:r></w:p>');
        case BlockType.paragraph:
          body.write(p('', runs(b)));
      }
    }

    const ns = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
        'xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing"';
    final size = (doc.fontSize * 0.75 * 2).round(); // medios puntos
    String hf(String tag, String text, {bool page = false}) =>
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:$tag $ns><w:p><w:pPr><w:jc w:val="${page ? 'right' : 'center'}"/></w:pPr>'
        '${text.isEmpty ? '' : '<w:r><w:rPr><w:color w:val="666666"/></w:rPr><w:t xml:space="preserve">${_x(text)}${page ? '    ' : ''}</w:t></w:r>'}'
        '${page ? '<w:r><w:rPr><w:color w:val="666666"/></w:rPr><w:fldChar w:fldCharType="begin"/></w:r><w:r><w:instrText xml:space="preserve"> PAGE </w:instrText></w:r><w:r><w:fldChar w:fldCharType="end"/></w:r>' : ''}'
        '</w:p></w:$tag>';
    final hasHeader = doc.header.isNotEmpty, hasFooter = doc.footer.isNotEmpty || doc.pageNumbers;
    final files = <String, String>{
      '[Content_Types].xml': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
          '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
          '<Default Extension="xml" ContentType="application/xml"/>'
          '<Default Extension="png" ContentType="image/png"/>'
          '<Default Extension="jpg" ContentType="image/jpeg"/>'
          '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
          '<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>'
          '<Override PartName="/word/numbering.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.numbering+xml"/>'
          '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>'
          '${commentCount > 0 ? '<Override PartName="/word/comments.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.comments+xml"/>' : ''}'
          '${noteCount > 0 ? '<Override PartName="/word/footnotes.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.footnotes+xml"/>' : ''}'
          '${hasHeader ? '<Override PartName="/word/header1.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.header+xml"/>' : ''}'
          '${hasFooter ? '<Override PartName="/word/footer1.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml"/>' : ''}'
          '</Types>',
      '_rels/.rels': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
          '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
          '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>'
          '</Relationships>',
      'docProps/core.xml': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" '
          'xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:title>${_x(title)}</dc:title><dc:creator>Inklus</dc:creator></cp:coreProperties>',
      'word/_rels/document.xml.rels': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
          '<Relationship Id="rIdStyles" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
          '<Relationship Id="rIdNum" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/numbering" Target="numbering.xml"/>'
          '${commentCount > 0 ? '<Relationship Id="rIdComments" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/comments" Target="comments.xml"/>' : ''}'
          '${noteCount > 0 ? '<Relationship Id="rIdNotes" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/footnotes" Target="footnotes.xml"/>' : ''}'
          '${hasHeader ? '<Relationship Id="rIdHeader" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/header" Target="header1.xml"/>' : ''}'
          '${hasFooter ? '<Relationship Id="rIdFooter" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/footer" Target="footer1.xml"/>' : ''}'
          '$rels</Relationships>',
      'word/document.xml': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<w:document $ns><w:body>$body<w:sectPr>'
          '${hasHeader ? '<w:headerReference w:type="default" r:id="rIdHeader"/>' : ''}'
          '${hasFooter ? '<w:footerReference w:type="default" r:id="rIdFooter"/>' : ''}'
          '<w:pgSz w:w="$pageW" w:h="$pageH"${doc.landscape ? ' w:orient="landscape"' : ''}/>'
          '<w:pgMar w:top="$marginTw" w:right="$marginTw" w:bottom="$marginTw" w:left="$marginTw" w:header="708" w:footer="708" w:gutter="0"/>'
          '${doc.columns > 1 ? '<w:cols w:num="${doc.columns}" w:space="708"/>' : ''}'
          '</w:sectPr></w:body></w:document>',
      if (commentCount > 0)
        'word/comments.xml': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:comments $ns>$comments</w:comments>',
      if (noteCount > 0)
        'word/footnotes.xml': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:footnotes $ns>$footnotes</w:footnotes>',
      if (hasHeader) 'word/header1.xml': hf('hdr', doc.header),
      if (hasFooter) 'word/footer1.xml': hf('ftr', doc.footer, page: doc.pageNumbers),
      'word/styles.xml': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
          '<w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:cs="Calibri"/>'
          '<w:sz w:val="$size"/></w:rPr></w:rPrDefault><w:pPrDefault><w:pPr><w:spacing w:after="120" w:line="300" w:lineRule="auto"/></w:pPr></w:pPrDefault></w:docDefaults>'
          '<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/></w:style>'
          '${_heading(1, size * 2)}${_heading(2, (size * 1.55).round())}${_heading(3, (size * 1.25).round())}'
          '<w:style w:type="paragraph" w:styleId="ListParagraph"><w:name w:val="List Paragraph"/><w:basedOn w:val="Normal"/><w:pPr><w:spacing w:after="40"/></w:pPr></w:style>'
          '<w:style w:type="paragraph" w:styleId="Quote"><w:name w:val="Quote"/><w:basedOn w:val="Normal"/>'
          '<w:pPr><w:pBdr><w:left w:val="single" w:sz="18" w:space="8" w:color="3B6FF6"/></w:pBdr><w:ind w:left="284"/></w:pPr><w:rPr><w:i/><w:color w:val="555555"/></w:rPr></w:style>'
          '<w:style w:type="paragraph" w:styleId="Code"><w:name w:val="Code"/><w:basedOn w:val="Normal"/>'
          '<w:pPr><w:shd w:val="clear" w:color="auto" w:fill="F1F3F5"/><w:spacing w:after="0"/></w:pPr><w:rPr><w:rFonts w:ascii="Consolas" w:hAnsi="Consolas"/></w:rPr></w:style>'
          '${[for (var l = 1; l <= 3; l++) '<w:style w:type="paragraph" w:styleId="TOC$l"><w:name w:val="toc $l"/><w:basedOn w:val="Normal"/><w:pPr><w:ind w:left="${(l - 1) * 240}"/></w:pPr></w:style>'].join()}'
          '<w:style w:type="character" w:styleId="CommentReference"><w:name w:val="annotation reference"/><w:rPr><w:sz w:val="16"/></w:rPr></w:style>'
          '</w:styles>',
      'word/numbering.xml': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<w:numbering xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
          '${_abstractNum(0, bullet: true)}${_abstractNum(1, bullet: false)}$nums</w:numbering>',
    };
    final archive = Archive();
    files.forEach((name, xml) {
      final bytes = utf8.encode(xml);
      archive.addFile(ArchiveFile(name, bytes.length, bytes));
    });
    media.forEach((name, bytes) => archive.addFile(ArchiveFile('word/media/$name', bytes.length, bytes)));
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  static String _heading(int level, int size) =>
      '<w:style w:type="paragraph" w:styleId="Heading$level"><w:name w:val="heading $level"/>'
      '<w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/>'
      '<w:pPr><w:keepNext/><w:spacing w:before="${360 - level * 60}" w:after="120"/><w:outlineLvl w:val="${level - 1}"/></w:pPr>'
      '<w:rPr><w:b/><w:sz w:val="$size"/></w:rPr></w:style>';

  static String _abstractNum(int id, {required bool bullet}) {
    final out = StringBuffer('<w:abstractNum w:abstractNumId="$id"><w:multiLevelType w:val="hybridMultilevel"/>');
    const bullets = ['•', '◦', '▪', '•', '◦'];
    const formats = ['decimal', 'lowerLetter', 'lowerRoman', 'decimal', 'lowerLetter'];
    for (var l = 0; l < 5; l++) {
      out.write('<w:lvl w:ilvl="$l"><w:start w:val="1"/>'
          '<w:numFmt w:val="${bullet ? 'bullet' : formats[l]}"/>'
          '<w:lvlText w:val="${bullet ? bullets[l] : '%${l + 1}.'}"/><w:lvlJc w:val="left"/>'
          '<w:pPr><w:ind w:left="${720 * (l + 1)}" w:hanging="360"/></w:pPr></w:lvl>');
    }
    out.write('</w:abstractNum>');
    return out.toString();
  }
}
