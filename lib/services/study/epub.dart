// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import '../../models/text_item.dart' show TextRun;

/// Tipo de un bloque de un capítulo.
enum ReaderBlockType { heading, paragraph, quote, listItem, pre, image, divider }

/// Un párrafo (o imagen) de un capítulo, ya sin HTML: texto + tramos con
/// formato, como las cajas de texto. Los subrayados se guardan por índice de
/// bloque y rango dentro de [text].
class ReaderBlock {
  ReaderBlock(this.type, this.text, this.runs, {this.level = 0, this.image});
  final ReaderBlockType type;
  final String text;
  final List<TextRun> runs;

  /// Nivel del título (1–6).
  final int level;

  /// Ruta de la imagen dentro del EPUB.
  final String? image;
}

class EpubChapter {
  EpubChapter(this.title, this.href, this.blocks);
  final String title;
  final String href;
  final List<ReaderBlock> blocks;

  String get plainText => blocks.map((b) => b.text).join('\n');
}

class EpubBook {
  EpubBook({
    required this.title,
    required this.author,
    required this.chapters,
    required this.resources,
    this.cover,
  });

  final String title;
  final String author;
  final List<EpubChapter> chapters;

  /// Imágenes del libro por ruta dentro del EPUB.
  final Map<String, Uint8List> resources;
  final Uint8List? cover;
}

/// Lee libros EPUB (2 y 3) sin dependencias nuevas: el EPUB es un ZIP con
/// XHTML. El análisis va en otro isolate para no trabar la interfaz.
abstract final class EpubReader {
  static Future<EpubBook> parse(Uint8List bytes) => Isolate.run(() => parseSync(bytes));

  static String _dir(String path) => path.contains('/') ? path.substring(0, path.lastIndexOf('/') + 1) : '';

  /// Resuelve [href] relativo al archivo [base] (`../img/a.png`).
  static String resolve(String base, String href) {
    final clean = Uri.decodeFull(href.split('#').first);
    if (clean.isEmpty) return base;
    final parts = [..._dir(base).split('/').where((p) => p.isNotEmpty), ...clean.split('/')];
    final out = <String>[];
    for (final p in parts) {
      if (p == '..') {
        if (out.isNotEmpty) out.removeLast();
      } else if (p != '.' && p.isNotEmpty) {
        out.add(p);
      }
    }
    return out.join('/');
  }

  static XmlDocument _xml(String text) => XmlDocument.parse(
        text.replaceFirst(RegExp(r'<!DOCTYPE[^>]*>', caseSensitive: false), ''),
        entityMapping: const XmlDefaultEntityMapping.html5(),
      );

  static EpubBook parseSync(Uint8List bytes) {
    final Archive zip;
    try {
      zip = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const FormatException('not an epub');
    }
    Uint8List? raw(String path) => zip.findFile(path)?.readBytes();
    String? text(String path) {
      final b = raw(path);
      return b == null ? null : utf8.decode(b, allowMalformed: true);
    }

    final container = text('META-INF/container.xml');
    if (container == null) throw const FormatException('not an epub');
    final opfPath = _xml(container)
        .descendantElements
        .where((e) => e.localName == 'rootfile')
        .map((e) => e.getAttribute('full-path'))
        .nonNulls
        .firstOrNull;
    final opfText = opfPath == null ? null : text(opfPath);
    if (opfText == null) throw const FormatException('not an epub');
    final opf = _xml(opfText);

    String meta(String name) =>
        opf.descendantElements.where((e) => e.localName == name).map((e) => e.innerText.trim()).firstOrNull ?? '';
    final title = meta('title');
    final author = meta('creator');

    final manifest = <String, (String, String, String)>{}; // id → (ruta, tipo, propiedades)
    for (final item in opf.descendantElements.where((e) => e.localName == 'item')) {
      final id = item.getAttribute('id'), href = item.getAttribute('href');
      if (id == null || href == null) continue;
      manifest[id] = (resolve(opfPath!, href), item.getAttribute('media-type') ?? '', item.getAttribute('properties') ?? '');
    }

    // Portada: EPUB3 (properties="cover-image") o EPUB2 (<meta name="cover">).
    String? coverPath = manifest.values.where((m) => m.$3.contains('cover-image')).map((m) => m.$1).firstOrNull;
    final coverId = opf.descendantElements
        .where((e) => e.localName == 'meta' && e.getAttribute('name') == 'cover')
        .map((e) => e.getAttribute('content'))
        .firstOrNull;
    coverPath ??= manifest[coverId]?.$1;
    coverPath ??= manifest.values
        .where((m) => m.$2.startsWith('image/') && m.$1.toLowerCase().contains('cover'))
        .map((m) => m.$1)
        .firstOrNull;

    // Índice: títulos por archivo (nav de EPUB3 o toc.ncx de EPUB2).
    final titles = <String, String>{};
    final navPath = manifest.values.where((m) => m.$3.split(' ').contains('nav')).map((m) => m.$1).firstOrNull;
    final navText = navPath == null ? null : text(navPath);
    if (navText != null) {
      try {
        for (final a in _xml(navText).descendantElements.where((e) => e.localName == 'a')) {
          final href = a.getAttribute('href');
          if (href != null) titles.putIfAbsent(resolve(navPath!, href), () => a.innerText.trim());
        }
      } catch (_) {}
    }
    final ncxPath = manifest.values.where((m) => m.$2 == 'application/x-dtbncx+xml').map((m) => m.$1).firstOrNull;
    final ncxText = ncxPath == null ? null : text(ncxPath);
    if (ncxText != null) {
      try {
        for (final p in _xml(ncxText).descendantElements.where((e) => e.localName == 'navPoint')) {
          final label = p.descendantElements.where((e) => e.localName == 'text').map((e) => e.innerText.trim()).firstOrNull;
          final src = p.descendantElements.where((e) => e.localName == 'content').map((e) => e.getAttribute('src')).firstOrNull;
          if (label != null && src != null) titles.putIfAbsent(resolve(ncxPath!, src), () => label);
        }
      } catch (_) {}
    }

    final chapters = <EpubChapter>[];
    final resources = <String, Uint8List>{};
    for (final ref in opf.descendantElements.where((e) => e.localName == 'itemref')) {
      final m = manifest[ref.getAttribute('idref')];
      if (m == null || !(m.$2.contains('html') || m.$1.endsWith('html') || m.$1.endsWith('htm'))) continue;
      final xhtml = text(m.$1);
      if (xhtml == null) continue;
      List<ReaderBlock> blocks;
      try {
        blocks = _blocks(_xml(xhtml), m.$1);
      } catch (_) {
        // HTML que no es XML válido: se queda con el texto.
        final plain = xhtml.replaceAll(RegExp(r'<[^>]+>'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
        blocks = plain.isEmpty ? [] : [ReaderBlock(ReaderBlockType.paragraph, plain, const [])];
      }
      if (blocks.isEmpty) continue;
      for (final b in blocks) {
        if (b.image != null && !resources.containsKey(b.image)) {
          final data = raw(b.image!);
          if (data != null) resources[b.image!] = data;
        }
      }
      final heading = blocks.where((b) => b.type == ReaderBlockType.heading).map((b) => b.text).firstOrNull;
      chapters.add(EpubChapter(titles[m.$1] ?? heading ?? '', m.$1, blocks));
    }
    if (chapters.isEmpty) throw const FormatException('empty epub');
    return EpubBook(
      title: title,
      author: author,
      chapters: chapters,
      resources: resources,
      cover: coverPath == null ? null : raw(coverPath),
    );
  }

  static const _blockTags = {
    'p', 'div', 'section', 'article', 'header', 'footer', 'aside', 'main', 'body', 'blockquote', 'li', 'ul', 'ol', //
    'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'pre', 'table', 'tr', 'figure', 'figcaption', 'dl', 'dt', 'dd', 'hr',
  };

  static List<ReaderBlock> _blocks(XmlDocument doc, String path) {
    final out = <ReaderBlock>[];
    final buf = StringBuffer();
    var runs = <TextRun>[];
    var type = ReaderBlockType.paragraph;
    var level = 0;

    void flush() {
      final text = buf.toString().replaceAll(RegExp(r'[ \t\r\f]+'), ' ').replaceAll(RegExp(r' ?\n ?'), '\n');
      final lead = text.length - text.trimLeft().length;
      final trimmed = text.trim();
      if (trimmed.isNotEmpty) {
        out.add(ReaderBlock(
          type,
          trimmed,
          [
            for (final r in runs)
              if (r.end - lead > 0 && r.start - lead < trimmed.length)
                r.withRange((r.start - lead).clamp(0, trimmed.length), (r.end - lead).clamp(0, trimmed.length)),
          ].where((r) => r.end > r.start).toList(),
          level: level,
        ));
      }
      buf.clear();
      runs = [];
      type = ReaderBlockType.paragraph;
      level = 0;
    }

    void walk(XmlNode node, {bool bold = false, bool italic = false, bool underline = false, bool pre = false}) {
      for (final child in node.children) {
        if (child is XmlText || child is XmlCDATA) {
          var t = child.value ?? '';
          if (!pre) t = t.replaceAll(RegExp(r'\s+'), ' ');
          if (t.isEmpty) continue;
          final start = buf.length;
          buf.write(t);
          if (bold || italic || underline) {
            runs.add(TextRun(start, buf.length,
                bold: bold ? true : null, italic: italic ? true : null, underline: underline ? true : null));
          }
          continue;
        }
        if (child is! XmlElement) continue;
        final tag = child.localName.toLowerCase();
        if (const {'script', 'style', 'head', 'title', 'nav'}.contains(tag) &&
            !(tag == 'nav' && child.parent is XmlDocument)) {
          continue;
        }
        if (tag == 'br') {
          buf.write('\n');
          continue;
        }
        if (tag == 'img' || tag == 'image') {
          final src = child.getAttribute('src') ??
              child.attributes.where((a) => a.localName == 'href').map((a) => a.value).firstOrNull;
          if (src != null) {
            flush();
            out.add(ReaderBlock(ReaderBlockType.image, child.getAttribute('alt') ?? '', const [],
                image: resolve(path, src)));
          }
          continue;
        }
        if (tag == 'hr') {
          flush();
          out.add(ReaderBlock(ReaderBlockType.divider, '', const []));
          continue;
        }
        final isBlock = _blockTags.contains(tag);
        if (isBlock) {
          flush();
          if (tag.length == 2 && tag[0] == 'h' && int.tryParse(tag[1]) != null) {
            type = ReaderBlockType.heading;
            level = int.parse(tag[1]);
          } else if (tag == 'blockquote') {
            type = ReaderBlockType.quote;
          } else if (tag == 'li') {
            type = ReaderBlockType.listItem;
          } else if (tag == 'pre') {
            type = ReaderBlockType.pre;
          }
        }
        final keepType = type, keepLevel = level;
        walk(
          child,
          bold: bold || tag == 'b' || tag == 'strong' || (isBlock && type == ReaderBlockType.heading),
          italic: italic || tag == 'i' || tag == 'em' || tag == 'cite',
          underline: underline || tag == 'u',
          pre: pre || tag == 'pre',
        );
        if (isBlock) {
          type = keepType;
          level = keepLevel;
          flush();
        }
      }
    }

    final body = doc.descendantElements.where((e) => e.localName == 'body').firstOrNull ?? doc.rootElement;
    walk(body);
    flush();
    return out;
  }
}
