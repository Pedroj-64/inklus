// SPDX-License-Identifier: GPL-3.0-or-later
import '../models/doc_body.dart';
import '../models/text_item.dart' show TextRun, applyRunStyle;

/// Operaciones puras sobre los bloques de un documento (el editor las usa y
/// los tests las comprueban sin interfaz).

/// Tramos de [runs] recortados a `[start, end)` y desplazados a 0.
List<TextRun> sliceRuns(List<TextRun> runs, int start, int end) => [
      for (final r in runs)
        if (r.end > start && r.start < end)
          r.withRange((r.start < start ? start : r.start) - start,
              (r.end > end ? end : r.end) - start),
    ];

/// Tramos de [b] desplazados [offset] (para pegarlos detrás de otro texto).
List<TextRun> shiftRuns(List<TextRun> runs, int offset) =>
    [for (final r in runs) r.withRange(r.start + offset, r.end + offset)];

/// Parte el bloque [i] en [at]: lo de detrás pasa a un bloque nuevo debajo.
/// Un título sigue con un párrafo; una lista, con otro elemento de la lista
/// (sin marcar). Devuelve el índice del bloque nuevo.
int splitBlock(DocBody doc, int i, int at) {
  final b = doc.blocks[i];
  final text = b.text;
  at = at.clamp(0, text.length);
  final tail = DocBlock(
    type: switch (b.type) {
      BlockType.h1 || BlockType.h2 || BlockType.h3 => BlockType.paragraph,
      final t => t,
    },
    text: text.substring(at),
    runs: sliceRuns(b.runs, at, text.length),
    align: b.align,
    indent: b.indent,
  );
  b
    ..text = text.substring(0, at)
    ..runs = sliceRuns(b.runs, 0, at);
  // Enter al principio de un título deja el título abajo, no un párrafo.
  if (at == 0 && b.type != tail.type && text.isNotEmpty) {
    tail.type = b.type;
    b.type = BlockType.paragraph;
  }
  doc.blocks.insert(i + 1, tail);
  return i + 1;
}

/// Une el bloque [i] al anterior de texto (Retroceso al principio). Devuelve
/// el índice del bloque resultante y dónde queda el cursor en él, o null si
/// no hay con qué unir. Un bloque de lista vacío o con sangría primero sale
/// de la lista / pierde sangría (como en Docs).
(int, int)? mergeBackward(DocBody doc, int i) {
  final b = doc.blocks[i];
  if (b.type.isList && b.indent > 0) {
    b.indent--;
    return (i, 0);
  }
  if (b.type != BlockType.paragraph && b.type.isText) {
    b.type = BlockType.paragraph;
    return (i, 0);
  }
  if (i == 0) return null;
  final prev = doc.blocks[i - 1];
  if (!prev.type.isText) {
    // Detrás de una imagen, tabla o línea: el bloque vacío se va; si tiene
    // texto, se quita lo de arriba (como Docs al borrar hacia atrás).
    doc.blocks.removeAt(i - 1);
    if (doc.blocks.isEmpty) doc.blocks.add(DocBlock());
    return (i - 1, 0);
  }
  final caret = prev.text.length;
  prev
    ..runs = [...prev.runs, ...shiftRuns(b.runs, caret)]
    ..text = prev.text + b.text;
  doc.blocks.removeAt(i);
  return (i - 1, caret);
}

/// Pega/escribe varias líneas en el bloque [i]: la primera se queda en él y
/// cada una de las demás es un bloque nuevo del mismo tipo de lista (o
/// párrafo). Devuelve el índice del último bloque.
int splitLines(DocBody doc, int i) {
  var idx = i;
  while (true) {
    final b = doc.blocks[idx];
    if (b.type == BlockType.code) return idx;
    final nl = b.text.indexOf('\n');
    if (nl < 0) return idx;
    final tail = splitBlock(doc, idx, nl);
    final t = doc.blocks[tail];
    final full = t.text; // empieza por el '\n' que la partió
    t
      ..runs = sliceRuns(t.runs, 1, full.length)
      ..text = full.substring(1);
    idx = tail;
  }
}

/// Atajo tipo Markdown al principio de un párrafo: `# `, `## `, `### `,
/// `- `/`* `, `1. `, `[] `, `> `, ` ``` ` y `---`. Cambia el tipo del bloque
/// y quita el prefijo; devuelve cuántos caracteres quitó (0 = nada).
int applyMarkdownShortcut(DocBlock b) {
  if (b.type != BlockType.paragraph) return 0;
  const prefixes = <String, BlockType>{
    '# ': BlockType.h1,
    '## ': BlockType.h2,
    '### ': BlockType.h3,
    '- ': BlockType.bullet,
    '* ': BlockType.bullet,
    '• ': BlockType.bullet,
    '1. ': BlockType.numbered,
    '1) ': BlockType.numbered,
    '[] ': BlockType.todo,
    '[ ] ': BlockType.todo,
    '> ': BlockType.quote,
    '```': BlockType.code,
  };
  if (b.text == '---' || b.text == '***') {
    b
      ..type = BlockType.divider
      ..text = ''
      ..runs = [];
    return 3;
  }
  for (final e in prefixes.entries) {
    if (b.text.startsWith(e.key)) {
      final n = e.key.length;
      b
        ..type = e.value
        ..runs = sliceRuns(b.runs, n, b.text.length)
        ..text = b.text.substring(n);
      return n;
    }
  }
  return 0;
}

/// Rango de la palabra que contiene [offset] (formato con el cursor sin
/// selección, como Word).
(int, int) wordAt(String text, int offset) {
  bool isWord(int i) => RegExp(r'[\p{L}\p{N}_]', unicode: true).hasMatch(text[i]);
  var a = offset.clamp(0, text.length), b = a;
  while (a > 0 && isWord(a - 1)) {
    a--;
  }
  while (b < text.length && isWord(b)) {
    b++;
  }
  return (a, b);
}

/// Cambia el formato de `[start, end)` del bloque (ver [applyRunStyle]).
void styleRange(DocBlock b, int start, int end, TextRun Function(TextRun) change) {
  b.runs = applyRunStyle(b.runs, start, end, change);
}

/// ¿Todo `[start, end)` tiene el atributo? (para que B/I/U alternen).
bool rangeHas(DocBlock b, int start, int end, bool? Function(TextRun) attr) {
  if (end <= start) return false;
  var covered = start;
  final runs = [...b.runs]..sort((x, y) => x.start.compareTo(y.start));
  for (final r in runs) {
    if (r.end <= covered || r.start > covered) continue;
    if (attr(r) != true) return false;
    covered = r.end;
    if (covered >= end) return true;
  }
  return covered >= end;
}

/// Busca [query] (sin distinguir mayúsculas) a partir del bloque/posición
/// dados; vuelve a empezar desde arriba. Devuelve (bloque, inicio) o null.
(int, int)? findNext(DocBody doc, String query, int fromBlock, int fromOffset) {
  if (query.isEmpty) return null;
  final q = query.toLowerCase();
  final n = doc.blocks.length;
  for (var k = 0; k <= n; k++) {
    final i = (fromBlock + k) % n;
    final b = doc.blocks[i];
    if (!b.type.isText) continue;
    final start = k == 0 ? fromOffset : 0;
    if (start > b.text.length) continue;
    final at = b.text.toLowerCase().indexOf(q, start);
    if (at >= 0) return (i, at);
  }
  return null;
}

/// Reemplaza todas las apariciones de [query] por [replacement] (conserva el
/// formato del principio de cada aparición). Devuelve cuántas cambió.
int replaceAll(DocBody doc, String query, String replacement) {
  if (query.isEmpty) return 0;
  var count = 0;
  for (final b in doc.blocks) {
    if (!b.type.isText) continue;
    var from = 0;
    while (true) {
      final at = b.text.toLowerCase().indexOf(query.toLowerCase(), from);
      if (at < 0) break;
      final end = at + query.length;
      final delta = replacement.length - query.length;
      b.runs = [
        for (final r in b.runs)
          if (r.end <= at)
            r
          else if (r.start >= end)
            r.withRange(r.start + delta, r.end + delta)
          else
            r.withRange(r.start < at ? r.start : at,
                (r.end > end ? r.end + delta : at + replacement.length)),
      ].where((r) => r.end > r.start).toList();
      b.text = b.text.replaceRange(at, end, replacement);
      from = at + replacement.length;
      count++;
    }
  }
  return count;
}
