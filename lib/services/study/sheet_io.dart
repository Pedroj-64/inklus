// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import '../../logic/sheet_formula.dart';
import '../../models/sheet_body.dart';

/// Importa y exporta hojas de cálculo: CSV y Excel (.xlsx).
abstract final class SheetIO {
  // -------------------------------------------------------------------- CSV

  /// Lee un CSV (separador `,`, `;` o tabulador, detectado solo; comillas
  /// dobles como en RFC 4180).
  static SheetTab csv(String text, {String name = 'Hoja 1'}) {
    if (text.startsWith('﻿')) text = text.substring(1);
    final firstLine = text.split('\n').first;
    final sep = [';', '\t', ','].reduce((a, b) => firstLine.split(a).length >= firstLine.split(b).length ? a : b);
    final tab = SheetTab(name: name);
    var row = 0, col = 0;
    final field = StringBuffer();
    var quoted = false;
    void put() {
      final v = field.toString();
      if (v.isNotEmpty && row < SheetTab.maxRows && col < SheetTab.maxCols) tab.setRaw(row, col, v);
      field.clear();
    }

    for (var i = 0; i < text.length; i++) {
      final c = text[i];
      if (quoted) {
        if (c == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            quoted = false;
          }
        } else {
          field.write(c);
        }
      } else if (c == '"' && field.isEmpty) {
        quoted = true;
      } else if (c == sep) {
        put();
        col++;
      } else if (c == '\n' || c == '\r') {
        if (c == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
        put();
        row++;
        col = 0;
      } else {
        field.write(c);
      }
    }
    put();
    return tab;
  }

  /// Escribe los valores calculados de [tab] como CSV (UTF-8 con BOM para que
  /// Excel respete las tildes).
  static Uint8List toCsv(SheetTab tab) {
    final engine = SheetEngine(tab);
    var maxR = -1, maxC = -1;
    for (final k in tab.cells.keys) {
      final (r, c) = parseCellRef(k)!;
      if (r > maxR) maxR = r;
      if (c > maxC) maxC = c;
    }
    final out = StringBuffer('﻿');
    for (var r = 0; r <= maxR; r++) {
      out.writeln([
        for (var c = 0; c <= maxC; c++)
          () {
            final v = engine.display(r, c);
            return RegExp(r'[",\n\r]').hasMatch(v) ? '"${v.replaceAll('"', '""')}"' : v;
          }(),
      ].join(','));
    }
    return Uint8List.fromList(utf8.encode(out.toString()));
  }

  // ------------------------------------------------------------------- XLSX

  static const _main = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';

  /// Lee un .xlsx: todas las hojas, valores, fórmulas (con su sintaxis de
  /// Excel), negritas y anchos de columna. Lanza [FormatException] si no lo es.
  static SheetBody xlsx(Uint8List bytes) {
    final Archive zip;
    try {
      zip = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const FormatException('not an xlsx');
    }
    XmlDocument? read(String path) {
      final data = zip.findFile(path)?.readBytes();
      return data == null ? null : XmlDocument.parse(utf8.decode(data, allowMalformed: true));
    }

    final workbook = read('xl/workbook.xml');
    if (workbook == null) throw const FormatException('not an xlsx');
    final rels = <String, String>{};
    for (final r in read('xl/_rels/workbook.xml.rels')?.descendantElements.where((e) => e.localName == 'Relationship') ??
        const <XmlElement>[]) {
      final target = r.getAttribute('Target') ?? '';
      rels[r.getAttribute('Id') ?? ''] = target.startsWith('/') ? target.substring(1) : 'xl/$target';
    }
    final shared = <String>[
      for (final si in read('xl/sharedStrings.xml')?.descendantElements.where((e) => e.localName == 'si') ??
          const <XmlElement>[])
        si.descendantElements.where((e) => e.localName == 't').map((t) => t.innerText).join(),
    ];
    // Estilos: qué índices de estilo de celda son negrita.
    final boldStyles = <int>{};
    final styles = read('xl/styles.xml');
    if (styles != null) {
      final fonts = styles.descendantElements.where((e) => e.localName == 'fonts').firstOrNull;
      final boldFonts = <int>{
        if (fonts != null)
          for (final (i, f) in fonts.childElements.indexed)
            if (f.childElements.any((c) => c.localName == 'b' && c.getAttribute('val') != '0')) i,
      };
      final xfs = styles.descendantElements.where((e) => e.localName == 'cellXfs').firstOrNull;
      if (xfs != null) {
        for (final (i, xf) in xfs.childElements.indexed) {
          if (boldFonts.contains(int.tryParse(xf.getAttribute('fontId') ?? ''))) boldStyles.add(i);
        }
      }
    }

    final tabs = <SheetTab>[];
    for (final s in workbook.descendantElements.where((e) => e.localName == 'sheet')) {
      final rid = s.attributes.where((a) => a.localName == 'id').firstOrNull?.value;
      final path = rels[rid];
      final sheet = path == null ? null : read(path);
      if (sheet == null) continue;
      final tab = SheetTab(name: s.getAttribute('name') ?? 'Hoja ${tabs.length + 1}');
      for (final col in sheet.descendantElements.where((e) => e.localName == 'col')) {
        final min = int.tryParse(col.getAttribute('min') ?? ''), max = int.tryParse(col.getAttribute('max') ?? '');
        final w = double.tryParse(col.getAttribute('width') ?? '');
        if (min == null || max == null || w == null || max - min > 200) continue;
        for (var c = min - 1; c < max && c < SheetTab.maxCols; c++) {
          tab.colWidths[c] = (w * 7.5).clamp(32, 600);
        }
      }
      for (final c in sheet.descendantElements.where((e) => e.localName == 'c')) {
        final ref = parseCellRef(c.getAttribute('r') ?? '');
        if (ref == null || ref.$1 >= SheetTab.maxRows || ref.$2 >= SheetTab.maxCols) continue;
        final type = c.getAttribute('t');
        final f = c.childElements.where((e) => e.localName == 'f').firstOrNull?.innerText;
        final v = c.childElements.where((e) => e.localName == 'v').firstOrNull?.innerText;
        String raw;
        if (f != null && f.isNotEmpty) {
          raw = '=$f';
        } else {
          raw = switch (type) {
            's' => shared.elementAtOrNull(int.tryParse(v ?? '') ?? -1) ?? '',
            'inlineStr' => c.descendantElements.where((e) => e.localName == 't').map((t) => t.innerText).join(),
            'b' => v == '1' ? 'TRUE' : 'FALSE',
            _ => v ?? '',
          };
        }
        final bold = boldStyles.contains(int.tryParse(c.getAttribute('s') ?? ''));
        if (raw.isEmpty && !bold) continue;
        tab.cells[cellRef(ref.$1, ref.$2)] = Cell(raw, bold: bold);
        tab.ensureSize(ref.$1 + 1, ref.$2 + 1);
      }
      tabs.add(tab);
    }
    if (tabs.isEmpty) throw const FormatException('empty xlsx');
    return SheetBody(tabs: tabs);
  }

  static String _num(double v) => v == v.truncateToDouble() && v.abs() < 1e15 ? v.toInt().toString() : '$v';

  static String _x(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll(RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F]'), '');

  /// Escribe todas las pestañas como .xlsx (fórmulas con su último valor).
  static Uint8List toXlsx(SheetBody body) {
    final files = <String, String>{};
    final sheets = StringBuffer();
    final sheetRels = StringBuffer();
    final overrides = StringBuffer();
    for (var i = 0; i < body.tabs.length; i++) {
      final tab = body.tabs[i];
      final engine = SheetEngine(tab);
      final byRow = <int, List<(int, Cell)>>{};
      for (final e in tab.cells.entries) {
        final (r, c) = parseCellRef(e.key)!;
        byRow.putIfAbsent(r, () => []).add((c, e.value));
      }
      final rows = StringBuffer();
      for (final r in byRow.keys.toList()..sort()) {
        rows.write('<row r="${r + 1}">');
        for (final (c, cell) in byRow[r]!..sort((a, b) => a.$1.compareTo(b.$1))) {
          final ref = cellRef(r, c);
          final s = cell.bold ? ' s="1"' : '';
          final value = engine.valueAt(r, c);
          if (cell.isFormula) {
            final f = '<f>${_x(cell.raw.substring(1))}</f>';
            rows.write(switch (value) {
              NumberValue(:final value) => '<c r="$ref"$s>$f<v>${_num(value)}</v></c>',
              BoolValue(:final value) => '<c r="$ref" t="b"$s>$f<v>${value ? 1 : 0}</v></c>',
              TextValue(:final value) => '<c r="$ref" t="str"$s>$f<v>${_x(value)}</v></c>',
              _ => '<c r="$ref"$s>$f</c>',
            });
          } else {
            rows.write(switch (value) {
              NumberValue(:final value) => '<c r="$ref"$s><v>${_num(value)}</v></c>',
              BoolValue(:final value) => '<c r="$ref" t="b"$s><v>${value ? 1 : 0}</v></c>',
              _ => '<c r="$ref" t="inlineStr"$s><is><t xml:space="preserve">${_x(cell.raw)}</t></is></c>',
            });
          }
        }
        rows.write('</row>');
      }
      final cols = StringBuffer();
      if (tab.colWidths.isNotEmpty) {
        cols.write('<cols>');
        for (final c in tab.colWidths.keys.toList()..sort()) {
          cols.write('<col min="${c + 1}" max="${c + 1}" width="${(tab.widthOf(c) / 7.5).toStringAsFixed(2)}" customWidth="1"/>');
        }
        cols.write('</cols>');
      }
      final frozen = tab.frozenRows > 0
          ? '<sheetViews><sheetView workbookViewId="0"><pane ySplit="${tab.frozenRows}" topLeftCell="A${tab.frozenRows + 1}" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>'
          : '';
      files['xl/worksheets/sheet${i + 1}.xml'] = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<worksheet xmlns="$_main">$frozen$cols<sheetData>$rows</sheetData></worksheet>';
      final name = _x(tab.name.replaceAll(RegExp(r'[\\/?*\[\]:]'), ' ')).trim();
      sheets.write('<sheet name="${name.isEmpty ? 'Hoja ${i + 1}' : (name.length > 31 ? name.substring(0, 31) : name)}" '
          'sheetId="${i + 1}" r:id="rIdS${i + 1}"/>');
      sheetRels.write('<Relationship Id="rIdS${i + 1}" '
          'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet${i + 1}.xml"/>');
      overrides.write('<Override PartName="/xl/worksheets/sheet${i + 1}.xml" '
          'ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    }
    files['[Content_Types].xml'] = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
        '$overrides</Types>';
    files['_rels/.rels'] = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
        '</Relationships>';
    files['xl/workbook.xml'] = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<workbook xmlns="$_main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        '<sheets>$sheets</sheets></workbook>';
    files['xl/_rels/workbook.xml.rels'] = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">$sheetRels'
        '<Relationship Id="rIdStyles" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
        '</Relationships>';
    files['xl/styles.xml'] = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<styleSheet xmlns="$_main"><fonts count="2"><font><sz val="11"/><name val="Calibri"/></font>'
        '<font><b/><sz val="11"/><name val="Calibri"/></font></fonts>'
        '<fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills>'
        '<borders count="1"><border/></borders><cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
        '<cellXfs count="2"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
        '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/></cellXfs></styleSheet>';
    final archive = Archive();
    files.forEach((name, xml) {
      final b = utf8.encode(xml);
      archive.addFile(ArchiveFile(name, b.length, b));
    });
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }
}
