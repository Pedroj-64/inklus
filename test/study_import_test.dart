import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inklus/models/stroke.dart';
import 'package:inklus/services/app_paths.dart';
import 'package:inklus/models/sheet_body.dart';
import 'package:inklus/services/study/epub.dart';
import 'package:inklus/services/study/sheet_io.dart';
import 'package:inklus/services/study/study_import.dart';

Uint8List _zip(Map<String, String> files) {
  final a = Archive();
  files.forEach((k, v) {
    final b = utf8.encode(v);
    a.addFile(ArchiveFile(k, b.length, b));
  });
  return Uint8List.fromList(ZipEncoder().encode(a));
}

void main() {
  late Directory tmp;
  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('inklus_import');
    AppPaths.rootOverride = tmp;
  });
  tearDown(() async {
    AppPaths.rootOverride = null;
    await tmp.delete(recursive: true);
  });

  test('detecta por contenido', () {
    expect(StudyImport.detect('x.bin', Uint8List.fromList(utf8.encode('%PDF-1.7'))), StudyFileKind.pdf);
    expect(StudyImport.detect('a.zip', _zip({'word/document.xml': '<w/>'})), StudyFileKind.docx);
    expect(StudyImport.detect('a.zip', _zip({'META-INF/container.xml': '<c/>'})), StudyFileKind.epub);
    expect(StudyImport.detect('a.zip', _zip({'notebook.json': '{}'})), StudyFileKind.inklus);
    expect(StudyImport.detect('n.md', Uint8List.fromList(utf8.encode('# hola'))), StudyFileKind.markdown);
    expect(StudyImport.detect('n.csv', Uint8List.fromList(utf8.encode('a,b'))), StudyFileKind.csv);
    final xopp = Uint8List.fromList(const GZipEncoder().encode(utf8.encode('<xournal><page/></xournal>')));
    expect(StudyImport.detect('a.xopp', xopp), StudyFileKind.xournal);
  });

  test('Xournal++: trazos vectoriales centrados en la hoja', () async {
    const xml = '<?xml version="1.0"?><xournal><page width="595" height="842">'
        '<background type="solid" color="#ffffffff" style="plain"/><layer>'
        '<stroke tool="pen" color="#ff0000ff" width="2 1 2">0 0 595 842</stroke>'
        '<stroke tool="highlighter" color="#ffff00ff" width="8">10 10 20 20</stroke>'
        '</layer></page></xournal>';
    final pages = await StudyImport.xournalPages(Uint8List.fromList(utf8.encode(xml)));
    expect(pages, hasLength(1));
    final pen = pages.first.strokes.first;
    expect(pen.colorValue, 0xFFFF0000);
    expect(pen.tool, ToolType.pencil);
    expect(pen.points.first.x, closeTo(-595, 1));
    expect(pen.points.last.y, closeTo(842, 1));
    expect(pages.first.strokes[1].tool, ToolType.highlighter);
  });

  test('EPUB: capítulos, índice y formato', () {
    final epub = _zip({
      'mimetype': 'application/epub+zip',
      'META-INF/container.xml':
          '<container><rootfiles><rootfile full-path="OEBPS/c.opf"/></rootfiles></container>',
      'OEBPS/c.opf': '<package xmlns:dc="http://purl.org/dc/elements/1.1/"><metadata>'
          '<dc:title>Libro</dc:title><dc:creator>Ana</dc:creator></metadata><manifest>'
          '<item id="a" href="t/a.xhtml" media-type="application/xhtml+xml"/></manifest>'
          '<spine><itemref idref="a"/></spine></package>',
      'OEBPS/t/a.xhtml': '<html><body><h1>Uno</h1><p>Hola <b>mundo</b>&nbsp;feliz</p></body></html>',
    });
    final book = EpubReader.parseSync(epub);
    expect(book.title, 'Libro');
    expect(book.author, 'Ana');
    final blocks = book.chapters.single.blocks;
    expect(book.chapters.single.title, 'Uno');
    expect(blocks[1].text, startsWith('Hola mundo'));
    expect(blocks[1].runs.single.bold, isTrue);
    expect(blocks[1].text.substring(blocks[1].runs.single.start, blocks[1].runs.single.end), 'mundo');
  });

  test('XLSX: ida y vuelta con fórmulas', () {
    final tab = SheetIO.csv('a;b\n1;2\n3;4');
    tab.setRaw(3, 1, '=SUM(B2:B3)');
    final back = SheetIO.xlsx(SheetIO.toXlsx(SheetBody(tabs: [tab])));
    expect(back.tabs.single.cell(3, 1)?.raw, '=SUM(B2:B3)');
    expect(back.tabs.single.cell(1, 0)?.raw, '1');
  });
}
