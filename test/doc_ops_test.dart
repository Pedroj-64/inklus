// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:flutter_test/flutter_test.dart';
import 'package:inklus/logic/doc_ops.dart';
import 'package:inklus/models/doc_body.dart';
import 'package:inklus/models/note.dart';
import 'package:inklus/models/text_item.dart';

void main() {
  test('partir un párrafo reparte texto y formato', () {
    final doc = DocBody(blocks: [
      DocBlock(text: 'Hola mundo', runs: [const TextRun(0, 10, bold: true)]),
    ]);
    final i = splitBlock(doc, 0, 4);
    expect(i, 1);
    expect(doc.blocks[0].text, 'Hola');
    expect(doc.blocks[1].text, ' mundo');
    expect(doc.blocks[0].runs.single.end, 4);
    expect(doc.blocks[1].runs.single.start, 0);
    expect(doc.blocks[1].runs.single.end, 6);
  });

  test('Enter al final de un título sigue con un párrafo', () {
    final doc = DocBody(blocks: [DocBlock(type: BlockType.h1, text: 'Tema')]);
    splitBlock(doc, 0, 4);
    expect(doc.blocks[1].type, BlockType.paragraph);
  });

  test('una lista sigue siendo lista y Retroceso sale de ella', () {
    final doc = DocBody(blocks: [DocBlock(type: BlockType.bullet, text: 'a')]);
    splitBlock(doc, 0, 1);
    expect(doc.blocks[1].type, BlockType.bullet);
    expect(mergeBackward(doc, 1), (1, 0));
    expect(doc.blocks[1].type, BlockType.paragraph);
    expect(mergeBackward(doc, 1), (0, 1));
    expect(doc.blocks.single.text, 'a');
  });

  test('unir conserva el formato desplazado', () {
    final doc = DocBody(blocks: [
      DocBlock(text: 'ab'),
      DocBlock(text: 'cd', runs: [const TextRun(0, 2, italic: true)]),
    ]);
    expect(mergeBackward(doc, 1), (0, 2));
    expect(doc.blocks.single.text, 'abcd');
    expect(doc.blocks.single.runs.single.start, 2);
  });

  test('pegar varias líneas crea un bloque por línea', () {
    final doc = DocBody(blocks: [DocBlock(type: BlockType.bullet, text: 'uno\ndos\ntres')]);
    expect(splitLines(doc, 0), 2);
    expect(doc.blocks.map((b) => b.text), ['uno', 'dos', 'tres']);
    expect(doc.blocks.every((b) => b.type == BlockType.bullet), isTrue);
  });

  test('atajos Markdown', () {
    final h = DocBlock(text: '## Hola');
    expect(applyMarkdownShortcut(h), 3);
    expect((h.type, h.text), (BlockType.h2, 'Hola'));
    final t = DocBlock(text: '[] tarea');
    applyMarkdownShortcut(t);
    expect(t.type, BlockType.todo);
    final d = DocBlock(text: '---');
    applyMarkdownShortcut(d);
    expect(d.type, BlockType.divider);
  });

  test('numeración por nivel y reinicio', () {
    final doc = DocBody(blocks: [
      DocBlock(type: BlockType.numbered, text: 'a'),
      DocBlock(type: BlockType.numbered, text: 'b'),
      DocBlock(type: BlockType.numbered, text: 'b.1', indent: 1),
      DocBlock(type: BlockType.numbered, text: 'c'),
      DocBlock(text: 'corte'),
      DocBlock(type: BlockType.numbered, text: 'otra'),
    ]);
    expect([for (final i in [0, 1, 2, 3, 5]) doc.numberOf(i)], [1, 2, 1, 3, 1]);
  });

  test('negrita alterna sobre el rango', () {
    final b = DocBlock(text: 'texto');
    styleRange(b, 0, 5, (r) => r.copyStyle(bold: true));
    expect(rangeHas(b, 0, 5, (r) => r.bold), isTrue);
    expect(rangeHas(b, 0, 5, (r) => r.italic), isFalse);
    expect(wordAt('hola mundo', 7), (5, 10));
  });

  test('buscar y reemplazar', () {
    final doc = DocBody(blocks: [DocBlock(text: 'gato y Gato'), DocBlock(text: 'perro')]);
    expect(findNext(doc, 'gato', 0, 1), (0, 7));
    expect(replaceAll(doc, 'gato', 'felino'), 2);
    expect(doc.blocks.first.text, 'felino y felino');
  });

  test('el documento viaja en la nota y se busca su texto', () {
    final body = DocBody(blocks: [
      DocBlock(type: BlockType.h1, text: 'Biología'),
      DocBlock(type: BlockType.table, table: [
        ['célula', 'núcleo'],
      ]),
    ]);
    final note = Note.newBlank(kind: NoteKind.document, body: body.toJson());
    final back = Note.fromJson(note.toJson());
    expect(back.kind, NoteKind.document);
    expect(back.bodyText, contains('Biología'));
    expect(back.bodyText, contains('núcleo'));
    expect(DocBody.fromJson(back.body).blocks.first.type, BlockType.h1);
  });
}
