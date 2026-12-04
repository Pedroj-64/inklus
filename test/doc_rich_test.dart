import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:inklus/models/doc_body.dart';
import 'package:inklus/models/text_item.dart';
import 'package:inklus/services/font_library.dart';
import 'package:inklus/services/study/doc_export.dart';
import 'package:inklus/services/study/doc_import.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('TextRun guarda tamaño, super/subíndice y enlace', () {
    const r = TextRun(0, 4, size: 18, script: 'sup', link: 'https://example.com', font: 'g:Roboto');
    final back = TextRun.fromJson(jsonDecode(jsonEncode(r.toJson())) as Map<String, dynamic>);
    expect(back.size, 18);
    expect(back.script, 'sup');
    expect(back.link, 'https://example.com');
    expect(back.font, 'g:Roboto');
    expect(back.copyStyle(clearSize: true, clearScript: true, clearLink: true, clearFont: true).isBlank, isTrue);
  });

  test('parseCss toma solo 400/700 en .ttf de gstatic', () {
    const css = '''
@font-face { font-family: 'X'; font-style: normal; font-weight: 400; src: url(https://fonts.gstatic.com/s/x/a.ttf) format('truetype'); }
@font-face { font-family: 'X'; font-style: italic; font-weight: 700; src: url(https://fonts.gstatic.com/s/x/b.ttf) format('truetype'); }
@font-face { font-family: 'X'; font-style: normal; font-weight: 300; src: url(https://fonts.gstatic.com/s/x/c.ttf) format('truetype'); }
@font-face { font-family: 'X'; font-style: normal; font-weight: 700; src: url(https://evil.example/d.ttf) format('truetype'); }
''';
    expect(FontLibrary.parseCss(css), {
      '400': 'https://fonts.gstatic.com/s/x/a.ttf',
      '700i': 'https://fonts.gstatic.com/s/x/b.ttf',
    });
  });

  test('Word ida y vuelta conserva fuente, tamaño, scripts, enlace, interlineado y salto', () async {
    final doc = DocBody(blocks: [
      DocBlock(text: 'Agua H2O y E=mc2', lineHeight: 2, runs: const [
        TextRun(0, 4, size: 28, font: 'g:Roboto'),
        TextRun(6, 7, script: 'sub'),
        TextRun(15, 16, script: 'sup'),
      ]),
      DocBlock(type: BlockType.pageBreak),
      DocBlock(text: 'Visita la web', runs: const [TextRun(9, 13, link: 'https://inklus.app')]),
    ]);
    final back = DocImport.docx(await DocExport.docx(doc, 'Prueba')).body;
    final types = back.blocks.map((b) => b.type).toList();
    expect(types, contains(BlockType.pageBreak));
    final first = back.blocks.first;
    expect(first.lineHeight, 2);
    expect(runAt(first.runs, 0).size, 28);
    expect(runAt(first.runs, 0).font, 'g:Roboto');
    expect(runAt(first.runs, 6).script, 'sub');
    expect(runAt(first.runs, 15).script, 'sup');
    final last = back.blocks.lastWhere((b) => b.text.isNotEmpty);
    expect(runAt(last.runs, 10).link, 'https://inklus.app');
    expect(runAt(last.runs, 2).link, isNull);
  });

  test('Word ida y vuelta: comentarios, notas al pie, índice, encabezado y página', () async {
    final doc = DocBody(
      header: 'Apuntes',
      footer: 'Curso 2026',
      pageSize: 'letter',
      landscape: true,
      columns: 2,
      blocks: [
        DocBlock(type: BlockType.toc),
        DocBlock(type: BlockType.h1, text: 'Tema 1'),
        DocBlock(text: 'La energía se conserva', runs: const [
          TextRun(3, 10, comment: 'Revisar definición'),
          TextRun(14, 22, note: 'Primera ley', underline: true, underlineStyle: 'wavy'),
        ]),
      ],
    );
    final back = DocImport.docx(await DocExport.docx(doc, 'x')).body;
    expect(back.header, 'Apuntes');
    expect(back.footer, 'Curso 2026');
    expect(back.pageSize, 'letter');
    expect(back.landscape, isTrue);
    expect(back.columns, 2);
    final p = back.blocks.firstWhere((b) => b.text.startsWith('La'));
    expect(runAt(p.runs, 4).comment, 'Revisar definición');
    expect(runAt(p.runs, 15).underlineStyle, 'wavy');
    expect(back.footnotes.single.$2.note, 'Primera ley');
    final md = utf8.decode(DocExport.markdown(doc));
    expect(md, contains('[^1]: Primera ley'));
    expect(md, contains('- Tema 1'));
    expect((await DocExport.pdf(doc, 'x')).length, greaterThan(1000));
  });

  test('Markdown entiende y escribe enlaces', () {
    final b = DocImport.markdown('Lee [esto](https://a.com) ya').body.blocks.first;
    expect(b.text, 'Lee esto ya');
    expect(runAt(b.runs, 5).link, 'https://a.com');
    expect(utf8.decode(DocExport.markdown(DocBody(blocks: [b]))), contains('[esto](https://a.com)'));
  });

  test('fontIdFor reconoce fuentes de Word y de Google', () {
    expect(DocImport.fontIdFor('Times New Roman'), 'serif');
    expect(DocImport.fontIdFor('Roboto'), 'g:Roboto');
    expect(DocImport.fontIdFor('Calibri'), isNull);
  });
}
