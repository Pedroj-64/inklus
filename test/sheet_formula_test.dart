// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:flutter_test/flutter_test.dart';
import 'package:inklus/logic/sheet_formula.dart';
import 'package:inklus/models/sheet_body.dart';

SheetTab tab(Map<String, String> cells) =>
    SheetTab(name: 'H', cells: {for (final e in cells.entries) e.key: Cell(e.value)});

String show(SheetTab t, String ref) {
  final (r, c) = parseCellRef(ref)!;
  return SheetEngine(t).display(r, c);
}

void main() {
  test('referencias A1', () {
    expect(columnName(0), 'A');
    expect(columnName(25), 'Z');
    expect(columnName(26), 'AA');
    expect(parseCellRef(r'$B$3'), (2, 1));
    expect(parseRange('C3:A1'), ((0, 0), (2, 2)));
  });

  test('aritmética, precedencia y porcentajes', () {
    final t = tab({'A1': '2', 'A2': '3,5', 'A3': '=A1+A2*2', 'A4': '=-A1^2', 'A5': '=50%*A1', 'A6': '=(A1+1)/0'});
    expect(show(t, 'A3'), '9');
    expect(show(t, 'A4'), '4'); // como Excel: el signo va antes que la potencia
    expect(show(t, 'A5'), '1');
    expect(show(t, 'A6'), '#DIV/0!');
  });

  test('funciones en inglés y en español', () {
    final t = tab({
      'A1': '4', 'A2': '6', 'A3': 'texto', 'A4': '10',
      'B1': '=SUM(A1:A4)', 'B2': '=PROMEDIO(A1:A4)', 'B3': '=SI(A1>3;"alto";"bajo")',
      'B4': '=CONTAR.SI(A1:A4,">5")', 'B5': '=SUMIF(A1:A4,">5")', 'B6': '=ROUND(PI(),2)',
      'B7': '=CONCAT("a";A1)', 'B8': '=MEDIAN(A1:A4)', 'B9': '=COUNTA(A1:A4)', 'B10': '=noexiste(1)',
    });
    expect(show(t, 'B1'), '20');
    expect(show(t, 'B2'), '6.666666667');
    expect(show(t, 'B3'), 'alto');
    expect(show(t, 'B4'), '2');
    expect(show(t, 'B5'), '16');
    expect(show(t, 'B6'), '3.14');
    expect(show(t, 'B7'), 'a4');
    expect(show(t, 'B8'), '6');
    expect(show(t, 'B9'), '4');
    expect(show(t, 'B10'), '#NAME?');
  });

  test('referencias circulares no cuelgan', () {
    final t = tab({'A1': '=B1+1', 'B1': '=A1+1'});
    expect(show(t, 'A1'), '#CIRC!');
  });

  test('copiar una fórmula mueve las referencias relativas', () {
    expect(shiftFormula(r'=A1+$B$1+B$2+"A1"', 1, 1), r'=B2+$B$1+C$2+"A1"');
    expect(shiftFormula('=A1', -1, 0), '=#REF!');
  });

  test('insertar y borrar filas reescribe las fórmulas', () {
    final t = tab({'A1': '1', 'A2': '2', 'A3': '=SUM(A1:A2)'});
    insertLines(t, rows: true, index: 1, count: 1);
    expect(t.cells['A4']!.raw, '=SUM(A1:A3)');
    expect(show(t, 'A4'), '3');
    insertLines(t, rows: true, index: 0, count: -1);
    expect(t.cells['A3']!.raw, '=SUM(#REF!:A2)');
  });

  test('formatos', () {
    expect(formatValue(const NumberValue(0.256), CellFormat.percent, 1), '25.6%');
    expect(formatValue(const NumberValue(1234.5), CellFormat.currency, null), r'$1,234.50');
    expect(formatNumber(1 / 3), '0.3333333333');
  });
}
