// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../constants.dart';
import '../../../l10n/l10n.dart';
import '../../../logic/sheet_formula.dart';
import '../../../models/note.dart';
import '../../../models/sheet_body.dart';
import '../../../services/study/sheet_io.dart';
import '../../theme/inklus_colors.dart';
import '../../theme/tokens.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/notebook_covers.dart' show displayTitle;
import '../study_files.dart';
import '../study_session.dart';
import 'sheet_chart.dart';

/// Hoja de cálculo: cuadrícula con cabeceras fijas, barra de fórmulas,
/// formato de celdas, pestañas, gráficos y menú de celda (insertar/borrar
/// filas y columnas, rellenar, ordenar). Táctil y con teclado.
class SheetEditorScreen extends StatefulWidget {
  const SheetEditorScreen({super.key, required this.note, required this.notebookId});

  final Note note;
  final String notebookId;

  @override
  State<SheetEditorScreen> createState() => _SheetEditorScreenState();
}

class _SheetEditorScreenState extends State<SheetEditorScreen> {
  static const _rowH = 34.0;
  static const _headW = 52.0;
  static const _headH = 30.0;

  late SheetBody _body;
  late SheetEngine _engine;
  late final StudyNoteSession _session;

  // Selección: ancla y extremo (fila, columna).
  (int, int) _anchor = (0, 0);
  (int, int) _focusCell = (0, 0);

  bool _editing = false;

  /// Se edita en la propia celda (si no, en la barra de fórmulas).
  bool _inCell = false;

  /// Cambia con cada modificación (para repintar la cuadrícula).
  int _rev = 0;
  final _input = TextEditingController();
  final _inputFocus = FocusNode();
  final _barFocus = FocusNode();
  final _gridFocus = FocusNode();

  final _h = ScrollController();
  final _v = ScrollController();
  final _hHead = ScrollController();
  final _vHead = ScrollController();

  final _past = <String>[];
  final _future = <String>[];

  /// Portapapeles interno: celdas con su posición relativa (las fórmulas se
  /// mueven al pegar).
  List<List<Cell?>>? _clip;
  (int, int)? _clipOrigin;

  AppLocalizations get _l10n => context.l10n;
  SheetTab get _tab => _body.tabs[_body.active];

  @override
  void initState() {
    super.initState();
    _body = SheetBody.fromJson(widget.note.body);
    _engine = SheetEngine(_tab);
    _session = StudyNoteSession(widget.note, widget.notebookId)
      ..beforeSave = () {
        widget.note.body = _body.toJson();
      }
      ..onSaveError = () {
        if (mounted) showSnack(context, _l10n.saveFailed);
      };
    _h.addListener(() {
      if (_hHead.hasClients) _hHead.jumpTo(_h.offset);
    });
    _v.addListener(() {
      if (_vHead.hasClients) _vHead.jumpTo(_v.offset);
    });
    _syncInput();
  }

  @override
  void dispose() {
    unawaited(_session.close());
    _input.dispose();
    _inputFocus.dispose();
    _barFocus.dispose();
    _gridFocus.dispose();
    _h.dispose();
    _v.dispose();
    _hHead.dispose();
    _vHead.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- estado

  ((int, int), (int, int)) get _sel => (
        (math.min(_anchor.$1, _focusCell.$1), math.min(_anchor.$2, _focusCell.$2)),
        (math.max(_anchor.$1, _focusCell.$1), math.max(_anchor.$2, _focusCell.$2)),
      );

  bool get _single => _anchor == _focusCell;

  String get _selLabel {
    final ((r0, c0), (r1, c1)) = _sel;
    return _single ? cellRef(r0, c0) : '${cellRef(r0, c0)}:${cellRef(r1, c1)}';
  }

  void _syncInput() {
    _input.text = _tab.cell(_focusCell.$1, _focusCell.$2)?.raw ?? '';
  }

  void _snapshot() {
    _past.add(jsonEncode(_body.toJson()));
    if (_past.length > kMaxUndoDepth) _past.removeAt(0);
    _future.clear();
  }

  void _changed() {
    _rev++;
    _engine
      ..tab = _tab
      ..invalidate();
    _session.changed();
    setState(() {});
  }

  void _mutate(void Function() f) {
    _snapshot();
    f();
    _changed();
  }

  void _restore(String json) {
    _body = SheetBody.fromJson(jsonDecode(json) as Map<String, dynamic>);
    _engine = SheetEngine(_tab);
    _syncInput();
    _changed();
  }

  void _undo() {
    if (_past.isEmpty) return;
    _future.add(jsonEncode(_body.toJson()));
    _restore(_past.removeLast());
  }

  void _redo() {
    if (_future.isEmpty) return;
    _past.add(jsonEncode(_body.toJson()));
    _restore(_future.removeLast());
  }

  void _select(int r, int c, {bool extend = false}) {
    r = r.clamp(0, _tab.rows - 1);
    c = c.clamp(0, _tab.cols - 1);
    setState(() {
      _focusCell = (r, c);
      if (!extend) _anchor = (r, c);
    });
    _syncInput();
    _ensureVisible(r, c);
  }

  void _ensureVisible(int r, int c) {
    if (!_h.hasClients || !_v.hasClients) return;
    final x0 = _colX(c), x1 = x0 + _tab.widthOf(c);
    final y0 = r * _rowH, y1 = y0 + _rowH;
    final vw = _h.position.viewportDimension, vh = _v.position.viewportDimension;
    if (x0 < _h.offset) _h.jumpTo(x0);
    if (x1 > _h.offset + vw) _h.jumpTo(math.min(x1 - vw, _h.position.maxScrollExtent));
    if (y0 < _v.offset) _v.jumpTo(y0);
    if (y1 > _v.offset + vh) _v.jumpTo(math.min(y1 - vh, _v.position.maxScrollExtent));
  }

  double _colX(int c) {
    var x = 0.0;
    for (var i = 0; i < c; i++) {
      x += _tab.widthOf(i);
    }
    return x;
  }

  int _colAt(double x) {
    var acc = 0.0;
    for (var c = 0; c < _tab.cols; c++) {
      acc += _tab.widthOf(c);
      if (x < acc) return c;
    }
    return _tab.cols - 1;
  }

  // ---------------------------------------------------------------- edición

  void _startEdit({String? initial}) {
    setState(() {
      _editing = true;
      _inCell = true;
    });
    if (initial != null) {
      _input.value = TextEditingValue(text: initial, selection: TextSelection.collapsed(offset: initial.length));
    } else {
      _syncInput();
      _input.selection = TextSelection.collapsed(offset: _input.text.length);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _inputFocus.requestFocus());
  }

  /// Guarda lo escrito en la celda activa y se mueve ([dr], [dc]).
  void _commit({int dr = 1, int dc = 0}) {
    final (r, c) = _focusCell;
    final raw = _input.text;
    if (raw != (_tab.cell(r, c)?.raw ?? '')) {
      _mutate(() => _tab.setRaw(r, c, raw));
    }
    setState(() => _editing = false);
    _gridFocus.requestFocus();
    if (dr != 0 || dc != 0) _select(r + dr, c + dc);
  }

  void _cancelEdit() {
    setState(() => _editing = false);
    _syncInput();
    _gridFocus.requestFocus();
  }

  /// Con una fórmula a medio escribir, tocar una celda inserta su referencia.
  bool get _pickingRefs =>
      _editing && _input.text.startsWith('=') && RegExp(r'[=(,;+\-*/^&<>:]\s*$').hasMatch(
          _input.text.substring(0, _input.selection.isValid ? _input.selection.baseOffset : _input.text.length));

  void _insertRef(String ref) {
    final sel = _input.selection.isValid ? _input.selection : TextSelection.collapsed(offset: _input.text.length);
    _input.value = TextEditingValue(
      text: _input.text.replaceRange(sel.start, sel.end, ref),
      selection: TextSelection.collapsed(offset: sel.start + ref.length),
    );
    (_inCell ? _inputFocus : _barFocus).requestFocus();
    setState(() {});
  }

  void _forEachSelected(void Function(int r, int c) f) {
    final ((r0, c0), (r1, c1)) = _sel;
    for (var r = r0; r <= r1; r++) {
      for (var c = c0; c <= c1; c++) {
        f(r, c);
      }
    }
  }

  void _styleSelected(Cell Function(Cell) change) {
    _mutate(() => _forEachSelected((r, c) {
          final key = cellRef(r, c);
          final next = change(_tab.cells[key] ?? const Cell(''));
          if (next.raw.isEmpty && next.isEmptyStyle) {
            _tab.cells.remove(key);
          } else {
            _tab.cells[key] = next;
          }
        }));
  }

  void _clearSelected() => _mutate(() => _forEachSelected((r, c) => _tab.setRaw(r, c, '')));

  // ---------------------------------------------------------------- portapapeles

  void _copy({bool cut = false}) {
    final ((r0, c0), (r1, c1)) = _sel;
    _clip = [
      for (var r = r0; r <= r1; r++) [for (var c = c0; c <= c1; c++) _tab.cell(r, c)],
    ];
    _clipOrigin = (r0, c0);
    // También como texto (TSV) para pegar en otras apps.
    final tsv = [
      for (var r = r0; r <= r1; r++) [for (var c = c0; c <= c1; c++) _engine.display(r, c)].join('\t'),
    ].join('\n');
    unawaited(Clipboard.setData(ClipboardData(text: tsv)));
    if (cut) _clearSelected();
    showSnack(context, cut ? _l10n.sheetCut : _l10n.sheetCopied, duration: const Duration(seconds: 1));
  }

  Future<void> _paste() async {
    final (r0, c0) = _sel.$1;
    final sys = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    final clip = _clip;
    final ownTsv = clip == null
        ? null
        : [
            for (var r = 0; r < clip.length; r++)
              [for (var c = 0; c < clip[r].length; c++) _engine.display(_clipOrigin!.$1 + r, _clipOrigin!.$2 + c)]
                  .join('\t'),
          ].join('\n');
    _mutate(() {
      if (clip != null && (sys == null || sys == ownTsv)) {
        final (or, oc) = _clipOrigin!;
        for (var r = 0; r < clip.length; r++) {
          for (var c = 0; c < clip[r].length; c++) {
            final cell = clip[r][c];
            final key = cellRef(r0 + r, c0 + c);
            if (cell == null) {
              _tab.cells.remove(key);
            } else {
              _tab.cells[key] = cell.copyWith(raw: shiftFormula(cell.raw, r0 - or, c0 - oc));
            }
            _tab.ensureSize(r0 + r + 1, c0 + c + 1);
          }
        }
      } else if (sys != null) {
        final lines = const LineSplitter().convert(sys);
        for (var r = 0; r < lines.length; r++) {
          final cells = lines[r].split('\t');
          for (var c = 0; c < cells.length; c++) {
            _tab.setRaw(r0 + r, c0 + c, cells[c]);
          }
        }
      }
    });
  }

  // ---------------------------------------------------------------- acciones

  void _fill({required bool down}) {
    final ((r0, c0), (r1, c1)) = _sel;
    _mutate(() {
      if (down) {
        for (var c = c0; c <= c1; c++) {
          final src = _tab.cell(r0, c);
          for (var r = r0 + 1; r <= r1; r++) {
            if (src == null) {
              _tab.cells.remove(cellRef(r, c));
            } else {
              _tab.cells[cellRef(r, c)] = src.copyWith(raw: shiftFormula(src.raw, r - r0, 0));
            }
          }
        }
      } else {
        for (var r = r0; r <= r1; r++) {
          final src = _tab.cell(r, c0);
          for (var c = c0 + 1; c <= c1; c++) {
            if (src == null) {
              _tab.cells.remove(cellRef(r, c));
            } else {
              _tab.cells[cellRef(r, c)] = src.copyWith(raw: shiftFormula(src.raw, 0, c - c0));
            }
          }
        }
      }
    });
  }

  /// Ordena las filas de la selección (o de toda la zona con datos) por la
  /// columna activa.
  void _sort({required bool ascending}) {
    var ((r0, c0), (r1, c1)) = _sel;
    if (_single) {
      r0 = 0;
      c0 = 0;
      r1 = 0;
      c1 = 0;
      for (final k in _tab.cells.keys) {
        final (r, c) = parseCellRef(k)!;
        r1 = math.max(r1, r);
        c1 = math.max(c1, c);
      }
      // Una primera fila en negrita es cabecera: se queda arriba.
      if (_tab.cell(0, _focusCell.$2)?.bold ?? false) r0 = 1;
    }
    final key = _focusCell.$2;
    final rows = [for (var r = r0; r <= r1; r++) r];
    int cmp(int a, int b) {
      final va = _engine.valueAt(a, key), vb = _engine.valueAt(b, key);
      if (va is EmptyValue) return vb is EmptyValue ? 0 : 1;
      if (vb is EmptyValue) return -1;
      final x = va is NumberValue && vb is NumberValue
          ? va.value.compareTo(vb.value)
          : _engine.display(a, key).toLowerCase().compareTo(_engine.display(b, key).toLowerCase());
      return ascending ? x : -x;
    }

    rows.sort(cmp);
    _mutate(() {
      final copy = {
        for (var r = r0; r <= r1; r++)
          for (var c = c0; c <= c1; c++) (r, c): _tab.cell(r, c),
      };
      for (var i = 0; i < rows.length; i++) {
        final from = rows[i], to = r0 + i;
        for (var c = c0; c <= c1; c++) {
          final cell = copy[(from, c)];
          if (cell == null) {
            _tab.cells.remove(cellRef(to, c));
          } else {
            _tab.cells[cellRef(to, c)] = cell.copyWith(raw: shiftFormula(cell.raw, to - from, 0));
          }
        }
      }
    });
  }

  void _autoSum() {
    final ((r0, c0), (r1, c1)) = _sel;
    if (!_single) {
      // Suma de cada columna debajo de la selección.
      _mutate(() {
        for (var c = c0; c <= c1; c++) {
          _tab.setRaw(r1 + 1, c, '=SUM(${cellRef(r0, c)}:${cellRef(r1, c)})');
        }
      });
      _select(r1 + 1, c0);
      return;
    }
    var top = r0 - 1;
    while (top >= 0 && _engine.valueAt(top, c0) is NumberValue) {
      top--;
    }
    final formula = top + 1 < r0 ? '=SUM(${cellRef(top + 1, c0)}:${cellRef(r0 - 1, c0)})' : '=SUM()';
    _startEdit(initial: formula);
    if (formula == '=SUM()') _input.selection = TextSelection.collapsed(offset: formula.length - 1);
  }

  Future<void> _colWidth() async {
    final c = _focusCell.$2;
    final v = await showTextPrompt(context,
        title: _l10n.sheetColWidth(columnName(c)),
        initialValue: _tab.widthOf(c).round().toString(),
        keyboardType: TextInputType.number);
    final w = double.tryParse(v ?? '');
    if (w == null) return;
    _mutate(() => _tab.colWidths[c] = w.clamp(32, 600));
  }

  void _lines({required bool rows, required bool before, bool delete = false}) {
    final ((r0, c0), (r1, c1)) = _sel;
    final count = rows ? r1 - r0 + 1 : c1 - c0 + 1;
    final index = rows ? (before || delete ? r0 : r1 + 1) : (before || delete ? c0 : c1 + 1);
    _mutate(() => insertLines(_tab, rows: rows, index: index, count: delete ? -count : count));
    _syncInput();
  }

  Future<void> _cellMenu(Offset at) async {
    final l = _l10n;
    final choice = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(at.dx, at.dy, at.dx, at.dy),
      items: [
        PopupMenuItem(value: 'cut', child: _Row(Icons.content_cut, l.sheetCutAction)),
        PopupMenuItem(value: 'copy', child: _Row(Icons.copy, l.sheetCopyAction)),
        PopupMenuItem(value: 'paste', child: _Row(Icons.paste, l.sheetPasteAction)),
        PopupMenuItem(value: 'clear', child: _Row(Icons.backspace_outlined, l.sheetClear)),
        const PopupMenuDivider(),
        PopupMenuItem(value: 'rowAbove', child: _Row(Icons.vertical_align_top, l.sheetRowAbove)),
        PopupMenuItem(value: 'rowBelow', child: _Row(Icons.vertical_align_bottom, l.sheetRowBelow)),
        PopupMenuItem(value: 'rowDel', child: _Row(Icons.delete_sweep_outlined, l.sheetRowDelete)),
        PopupMenuItem(value: 'colLeft', child: _Row(Icons.border_left, l.sheetColLeft)),
        PopupMenuItem(value: 'colRight', child: _Row(Icons.border_right, l.sheetColRight)),
        PopupMenuItem(value: 'colDel', child: _Row(Icons.delete_sweep_outlined, l.sheetColDelete)),
        const PopupMenuDivider(),
        PopupMenuItem(value: 'fillDown', child: _Row(Icons.south, l.sheetFillDown)),
        PopupMenuItem(value: 'fillRight', child: _Row(Icons.east, l.sheetFillRight)),
        PopupMenuItem(value: 'sortAsc', child: _Row(Icons.arrow_upward, l.sheetSortAsc)),
        PopupMenuItem(value: 'sortDesc', child: _Row(Icons.arrow_downward, l.sheetSortDesc)),
        PopupMenuItem(value: 'width', child: _Row(Icons.width_normal_outlined, l.sheetColWidthAction)),
      ],
    );
    switch (choice) {
      case 'cut':
        _copy(cut: true);
      case 'copy':
        _copy();
      case 'paste':
        await _paste();
      case 'clear':
        _clearSelected();
      case 'rowAbove':
        _lines(rows: true, before: true);
      case 'rowBelow':
        _lines(rows: true, before: false);
      case 'rowDel':
        _lines(rows: true, before: true, delete: true);
      case 'colLeft':
        _lines(rows: false, before: true);
      case 'colRight':
        _lines(rows: false, before: false);
      case 'colDel':
        _lines(rows: false, before: true, delete: true);
      case 'fillDown':
        _fill(down: true);
      case 'fillRight':
        _fill(down: false);
      case 'sortAsc':
        _sort(ascending: true);
      case 'sortDesc':
        _sort(ascending: false);
      case 'width':
        await _colWidth();
    }
  }

  // ---------------------------------------------------------------- pestañas y gráficos

  Future<void> _tabMenu(int i, Offset at) async {
    final l = _l10n;
    final choice = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(at.dx, at.dy - 160, at.dx, at.dy),
      items: [
        PopupMenuItem(value: 'rename', child: _Row(Icons.edit_outlined, l.libRename)),
        PopupMenuItem(value: 'dup', child: _Row(Icons.copy_outlined, l.libDuplicate)),
        if (_body.tabs.length > 1) PopupMenuItem(value: 'del', child: _Row(Icons.delete_outline, l.commonDelete)),
      ],
    );
    if (!mounted) return;
    switch (choice) {
      case 'rename':
        final name = await showTextPrompt(context, title: l.sheetRenameTab, initialValue: _body.tabs[i].name);
        if (name != null && name.trim().isNotEmpty) _mutate(() => _body.tabs[i].name = name.trim());
      case 'dup':
        _mutate(() {
          final copy = SheetTab.fromJson(_body.tabs[i].toJson())..name = '${_body.tabs[i].name} (2)';
          _body.tabs.insert(i + 1, copy);
        });
      case 'del':
        final ok = await showConfirmDialog(context,
            title: l.sheetDeleteTab, message: _body.tabs[i].name, destructive: true);
        if (ok) {
          _mutate(() {
            _body.tabs.removeAt(i);
            _body.active = _body.active.clamp(0, _body.tabs.length - 1);
          });
          _switchTab(_body.active);
        }
    }
  }

  void _switchTab(int i) {
    setState(() {
      _body.active = i;
      _engine = SheetEngine(_tab);
      _anchor = (0, 0);
      _focusCell = (0, 0);
      _editing = false;
    });
    _syncInput();
    _session.changed();
  }

  void _addTab() {
    _mutate(() {
      var n = _body.tabs.length + 1;
      while (_body.tabs.any((t) => t.name == _l10n.sheetTabName(n))) {
        n++;
      }
      _body.tabs.add(SheetTab(name: _l10n.sheetTabName(n)));
    });
    _switchTab(_body.tabs.length - 1);
  }

  Future<void> _addChart() async {
    final range = _single ? null : _selLabel;
    if (range == null) {
      showSnack(context, _l10n.sheetChartSelectFirst);
      return;
    }
    final type = await showModalBottomSheet<ChartType>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.bar_chart), title: Text(context.l10n.sheetChartBar),
              onTap: () => Navigator.pop(context, ChartType.bar)),
          ListTile(leading: const Icon(Icons.show_chart), title: Text(context.l10n.sheetChartLine),
              onTap: () => Navigator.pop(context, ChartType.line)),
          ListTile(leading: const Icon(Icons.pie_chart_outline), title: Text(context.l10n.sheetChartPie),
              onTap: () => Navigator.pop(context, ChartType.pie)),
          const SizedBox(height: Spacing.sm),
        ]),
      ),
    );
    if (type == null) return;
    _mutate(() => _tab.charts.add(SheetChart(range: range, type: type)));
  }

  // ---------------------------------------------------------------- archivo

  Future<void> _rename() async {
    final name = await showTextPrompt(context, title: _l10n.noteRenameTitle, initialValue: widget.note.title);
    if (name == null || name.trim().isEmpty) return;
    setState(() => widget.note.title = name.trim());
    _session.changed();
  }

  Future<void> _export(String kind) async {
    final (bytes, ext) = kind == 'csv' ? (SheetIO.toCsv(_tab), 'csv') : (SheetIO.toXlsx(_body), 'xlsx');
    await saveOrShare(context, bytes, fileNameFor(widget.note.title, ext));
  }

  // ---------------------------------------------------------------- teclado

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (_editing || e is KeyUpEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    final shift = HardwareKeyboard.instance.isShiftPressed;
    final ctrl = HardwareKeyboard.instance.isControlPressed || HardwareKeyboard.instance.isMetaPressed;
    final (r, c) = _focusCell;
    if (ctrl) {
      if (k == LogicalKeyboardKey.keyC) _copy();
      if (k == LogicalKeyboardKey.keyX) _copy(cut: true);
      if (k == LogicalKeyboardKey.keyV) _paste();
      if (k == LogicalKeyboardKey.keyZ) shift ? _redo() : _undo();
      if (k == LogicalKeyboardKey.keyY) _redo();
      if (k == LogicalKeyboardKey.keyB) _styleSelected((x) => x.copyWith(bold: !x.bold));
      if (k == LogicalKeyboardKey.keyI) _styleSelected((x) => x.copyWith(italic: !x.italic));
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowDown) {
      _select(r + 1, c, extend: shift);
    } else if (k == LogicalKeyboardKey.arrowUp) {
      _select(r - 1, c, extend: shift);
    } else if (k == LogicalKeyboardKey.arrowLeft) {
      _select(r, c - 1, extend: shift);
    } else if (k == LogicalKeyboardKey.arrowRight || k == LogicalKeyboardKey.tab) {
      _select(r, c + 1, extend: shift);
    } else if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.f2) {
      _startEdit();
    } else if (k == LogicalKeyboardKey.delete || k == LogicalKeyboardKey.backspace) {
      _clearSelected();
    } else if (e.character != null && e.character!.isNotEmpty && e.character!.codeUnitAt(0) >= 32) {
      _startEdit(initial: e.character);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  // ---------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    final l = _l10n;
    return PopScope(
      onPopInvokedWithResult: (_, _) => _session.flush(),
      child: Scaffold(
        appBar: AppBar(
          title: GestureDetector(
            onTap: _rename,
            child: Text(displayTitle(l, widget.note.title), overflow: TextOverflow.ellipsis),
          ),
          actions: [
            IconButton(tooltip: l.tbUndo, icon: const Icon(Icons.undo), onPressed: _past.isEmpty ? null : _undo),
            IconButton(tooltip: l.tbRedo, icon: const Icon(Icons.redo), onPressed: _future.isEmpty ? null : _redo),
            PopupMenuButton<String>(
              tooltip: l.expExport,
              icon: const Icon(Icons.ios_share),
              onSelected: _export,
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'xlsx', child: _Row(Icons.grid_on, 'Excel (.xlsx)')),
                PopupMenuItem(value: 'csv', child: _Row(Icons.notes, 'CSV')),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
            _formulaBar(),
            _formatBar(),
            Expanded(child: _grid()),
            if (_tab.charts.isNotEmpty) _charts(),
            _tabsBar(),
          ],
        ),
      ),
    );
  }

  Widget _formulaBar() {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: Spacing.xs),
        child: Row(
          children: [
            Container(
              width: 84,
              padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: colors.surfaceContainerHighest, borderRadius: Radii.smAll),
              child: Text(_selLabel, style: context.text.labelLarge, overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: Spacing.sm),
            Icon(Icons.functions, color: colors.onSurfaceVariant, size: 20),
            const SizedBox(width: Spacing.sm),
            Expanded(
              child: TextField(
                controller: _input,
                focusNode: _barFocus,
                style: const TextStyle(fontFamily: 'SourceCodePro', fontSize: 15),
                decoration: InputDecoration(isDense: true, hintText: _l10n.sheetFormulaHint, border: InputBorder.none),
                onTap: () {
                  if (!_editing || _inCell) {
                    setState(() {
                      _editing = true;
                      _inCell = false;
                    });
                  }
                },
                onChanged: (_) => setState(() => _editing = true),
                onSubmitted: (_) => _commit(),
              ),
            ),
            if (_editing) ...[
              IconButton(tooltip: _l10n.commonCancel, icon: const Icon(Icons.close), onPressed: _cancelEdit),
              IconButton(tooltip: _l10n.commonOk, icon: const Icon(Icons.check), onPressed: () => _commit(dr: 0)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _formatBar() {
    final l = _l10n;
    final colors = context.colors;
    final cell = _tab.cell(_focusCell.$1, _focusCell.$2) ?? const Cell('');
    Widget btn(IconData icon, String tip, VoidCallback onTap, {bool on = false}) => IconButton(
          tooltip: tip,
          isSelected: on,
          style: IconButton.styleFrom(backgroundColor: on ? colors.secondaryContainer : null),
          icon: Icon(icon),
          onPressed: onTap,
        );
    Widget colorMenu(IconData icon, String tip, int? current, List<Color> palette, void Function(int?) pick) =>
        PopupMenuButton<int>(
          tooltip: tip,
          icon: Icon(icon, color: current != null ? Color(current) : null),
          onSelected: (v) => pick(v == 0 ? null : v),
          itemBuilder: (_) => [
            PopupMenuItem(value: 0, child: _Row(Icons.format_color_reset_outlined, l.docAutoColor)),
            for (final c in palette)
              PopupMenuItem(
                value: c.toARGB32(),
                child: Container(height: 24, decoration: BoxDecoration(color: c, borderRadius: Radii.smAll)),
              ),
          ],
        );
    return Material(
      color: colors.surface,
      elevation: Elevations.bar,
      child: SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Spacing.xs),
          children: [
            btn(Icons.format_bold, l.textEditBold, () => _styleSelected((x) => x.copyWith(bold: !cell.bold)),
                on: cell.bold),
            btn(Icons.format_italic, l.textEditItalic, () => _styleSelected((x) => x.copyWith(italic: !cell.italic)),
                on: cell.italic),
            colorMenu(Icons.format_color_text, l.docTextColor, cell.color, kDefaultPalette,
                (v) => _styleSelected((x) => v == null ? x.copyWith(clearColor: true) : x.copyWith(color: v))),
            colorMenu(Icons.format_color_fill, l.sheetFill, cell.fill, _kFills,
                (v) => _styleSelected((x) => v == null ? x.copyWith(clearFill: true) : x.copyWith(fill: v))),
            PopupMenuButton<String>(
              tooltip: l.textEditAlign,
              icon: const Icon(Icons.format_align_left),
              onSelected: (a) => _styleSelected((x) => a == 'auto' ? x.copyWith(clearAlign: true) : x.copyWith(align: a)),
              itemBuilder: (_) => [
                PopupMenuItem(value: 'auto', child: Text(l.docAutoColor)),
                const PopupMenuItem(value: 'left', child: Icon(Icons.format_align_left)),
                const PopupMenuItem(value: 'center', child: Icon(Icons.format_align_center)),
                const PopupMenuItem(value: 'right', child: Icon(Icons.format_align_right)),
              ],
            ),
            PopupMenuButton<CellFormat>(
              tooltip: l.sheetNumberFormat,
              icon: const Icon(Icons.tag),
              onSelected: (f) => _styleSelected((x) => x.copyWith(format: f)),
              itemBuilder: (_) => [
                PopupMenuItem(value: CellFormat.auto, child: Text(l.sheetFmtAuto)),
                PopupMenuItem(value: CellFormat.number, child: Text(l.sheetFmtNumber)),
                const PopupMenuItem(value: CellFormat.percent, child: Text('%')),
                PopupMenuItem(value: CellFormat.currency, child: Text(l.sheetFmtCurrency)),
                PopupMenuItem(value: CellFormat.text, child: Text(l.sheetFmtText)),
              ],
            ),
            btn(Icons.exposure_neg_1, l.sheetLessDecimals,
                () => _styleSelected((x) => x.copyWith(decimals: math.max(0, (x.decimals ?? 2) - 1)))),
            btn(Icons.exposure_plus_1, l.sheetMoreDecimals,
                () => _styleSelected((x) => x.copyWith(decimals: math.min(10, (x.decimals ?? 0) + 1)))),
            btn(Icons.functions, l.sheetAutoSum, _autoSum),
            btn(Icons.vertical_align_top, l.sheetFreeze,
                () => _mutate(() => _tab.frozenRows = _tab.frozenRows > 0 ? 0 : 1),
                on: _tab.frozenRows > 0),
            btn(Icons.insert_chart_outlined, l.sheetInsertChart, _addChart),
            Builder(
              builder: (ctx) => btn(Icons.more_horiz, l.sheetCellActions, () {
                final box = ctx.findRenderObject() as RenderBox;
                _cellMenu(box.localToGlobal(Offset(0, box.size.height)));
              }),
            ),
          ],
        ),
      ),
    );
  }

  static const _kFills = [
    Color(0xFFFFF3BF),
    Color(0xFFD3F9D8),
    Color(0xFFD0EBFF),
    Color(0xFFFFDEEB),
    Color(0xFFFFE8CC),
    Color(0xFFE5DBFF),
    Color(0xFFE9ECEF),
  ];

  Widget _grid() {
    final colors = context.colors;
    final totalW = _colX(_tab.cols);
    final totalH = _tab.rows * _rowH;
    final ((sr0, sc0), (sr1, sc1)) = _sel;
    return Focus(
      focusNode: _gridFocus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Container(
        color: colors.surfaceContainerLow,
        child: Stack(
          children: [
            // Cabecera de columnas.
            Positioned(
              left: _headW,
              right: 0,
              top: 0,
              height: _headH,
              child: SingleChildScrollView(
                controller: _hHead,
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                child: Row(children: [
                  for (var c = 0; c < _tab.cols; c++)
                    _HeaderCell(
                      width: _tab.widthOf(c),
                      label: columnName(c),
                      selected: c >= sc0 && c <= sc1,
                      onTap: () {
                        _select(0, c);
                        _select(_tab.rows - 1, c, extend: true);
                      },
                      onResize: (dx) => setState(() => _tab.colWidths[c] = (_tab.widthOf(c) + dx).clamp(32, 600)),
                      onResizeEnd: _changed,
                    ),
                  const SizedBox(width: 200),
                ]),
              ),
            ),
            // Cabecera de filas.
            Positioned(
              left: 0,
              top: _headH,
              bottom: 0,
              width: _headW,
              child: ListView.builder(
                controller: _vHead,
                physics: const NeverScrollableScrollPhysics(),
                itemExtent: _rowH,
                itemCount: _tab.rows + 6,
                itemBuilder: (_, r) => r >= _tab.rows
                    ? const SizedBox()
                    : GestureDetector(
                        onTap: () {
                          _select(r, 0);
                          _select(r, _tab.cols - 1, extend: true);
                        },
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: r >= sr0 && r <= sr1 ? colors.primaryContainer : colors.surfaceContainerHigh,
                            border: Border(
                              right: BorderSide(color: colors.outlineVariant),
                              bottom: BorderSide(color: colors.outlineVariant, width: 0.5),
                            ),
                          ),
                          child: Text('${r + 1}', style: context.text.labelMedium),
                        ),
                      ),
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              width: _headW,
              height: _headH,
              child: Container(color: colors.surfaceContainerHighest),
            ),
            // Celdas.
            Positioned(
              left: _headW,
              top: _headH,
              right: 0,
              bottom: 0,
              child: LayoutBuilder(builder: (context, box) {
                return Scrollbar(
                  controller: _v,
                  child: SingleChildScrollView(
                    controller: _h,
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      controller: _v,
                      child: SizedBox(
                        width: totalW + 200,
                        height: totalH + _rowH * 6,
                        child: Stack(children: [
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTapUp: (d) => _tapCell(d.localPosition),
                            onDoubleTapDown: (d) {
                              _tapCell(d.localPosition, fromDouble: true);
                              _startEdit();
                            },
                            onDoubleTap: () {},
                            onSecondaryTapUp: (d) {
                              _tapCell(d.localPosition, keepRange: true);
                              _cellMenu(d.globalPosition);
                            },
                            onLongPressStart: (d) => _tapCell(d.localPosition, keepRange: true),
                            onLongPressMoveUpdate: (d) {
                              final r = (d.localPosition.dy / _rowH).floor();
                              _select(r, _colAt(d.localPosition.dx), extend: true);
                            },
                            onLongPressEnd: (d) {
                              if (_single) _cellMenu(d.globalPosition);
                            },
                            child: RepaintBoundary(
                              child: CustomPaint(
                                size: Size(totalW + 200, totalH + _rowH * 6),
                                painter: _GridPainter(
                                  tab: _tab,
                                  engine: _engine,
                                  rowH: _rowH,
                                  sel: _sel,
                                  focus: _focusCell,
                                  scroll: Listenable.merge([_h, _v]),
                                  h: _h,
                                  v: _v,
                                  viewport: box.biggest,
                                  colors: context.colors,
                                  text: context.text.bodyMedium!,
                                  version: _rev,
                                ),
                              ),
                            ),
                          ),
                          if (_editing && _inCell) _inlineEditor(),
                        ]),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _inlineEditor() {
    final (r, c) = _focusCell;
    final colors = context.colors;
    return Positioned(
      left: _colX(c),
      top: r * _rowH,
      width: math.max(_tab.widthOf(c), 160),
      height: _rowH,
      child: Material(
        elevation: Elevations.popover,
        color: colors.surface,
        shape: RoundedRectangleBorder(side: BorderSide(color: colors.primary, width: 2)),
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.tab): () => _commit(dr: 0, dc: 1),
            const SingleActivator(LogicalKeyboardKey.escape): _cancelEdit,
          },
          child: TextField(
            controller: _input,
            focusNode: _inputFocus,
            autofocus: true,
            style: context.text.bodyMedium,
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _commit(),
          ),
        ),
      ),
    );
  }

  void _tapCell(Offset p, {bool fromDouble = false, bool keepRange = false}) {
    final r = (p.dy / _rowH).floor().clamp(0, _tab.rows - 1);
    final c = _colAt(p.dx);
    if (_pickingRefs && (r, c) != _focusCell) {
      _insertRef(cellRef(r, c));
      return;
    }
    if (_editing) _commit(dr: 0);
    final (sr0, sc0) = _sel.$1;
    final (sr1, sc1) = _sel.$2;
    if (keepRange && r >= sr0 && r <= sr1 && c >= sc0 && c <= sc1) return;
    final again = !fromDouble && _single && _focusCell == (r, c);
    final extend = HardwareKeyboard.instance.isShiftPressed;
    _select(r, c, extend: extend);
    _gridFocus.requestFocus();
    // Tocar otra vez la celda activa la edita (cómodo con el dedo o el lápiz).
    if (again) _startEdit();
  }

  Widget _charts() {
    final colors = context.colors;
    return SizedBox(
      height: 220,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(Spacing.sm),
        children: [
          for (final chart in _tab.charts)
            Card(
              child: SizedBox(
                width: 340,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Spacing.md, Spacing.xs, Spacing.xs, Spacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                          child: Text(chart.title.isEmpty ? chart.range : chart.title,
                              style: context.text.titleSmall, overflow: TextOverflow.ellipsis),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (v) async {
                            if (v == 'del') {
                              _mutate(() => _tab.charts.remove(chart));
                            } else if (v == 'title') {
                              final t = await showTextPrompt(context, title: _l10n.sheetChartTitle, initialValue: chart.title);
                              if (t != null) _mutate(() => chart.title = t.trim());
                            } else {
                              _mutate(() => chart.type = ChartType.parse(v));
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(value: 'title', child: Text(_l10n.sheetChartTitle)),
                            PopupMenuItem(value: 'bar', child: Text(_l10n.sheetChartBar)),
                            PopupMenuItem(value: 'line', child: Text(_l10n.sheetChartLine)),
                            PopupMenuItem(value: 'pie', child: Text(_l10n.sheetChartPie)),
                            PopupMenuItem(value: 'del', child: Text(_l10n.commonDelete)),
                          ],
                        ),
                      ]),
                      Expanded(
                        child: CustomPaint(
                          size: Size.infinite,
                          painter: SheetChartPainter(ChartData.read(_engine, chart.range), chart.type,
                              text: colors.onSurfaceVariant, grid: colors.outlineVariant, font: context.text.labelSmall),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tabsBar() {
    final colors = context.colors;
    return Material(
      color: colors.surfaceContainer,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 48,
          child: Row(children: [
            IconButton(tooltip: _l10n.sheetAddTab, icon: const Icon(Icons.add), onPressed: _addTab),
            Expanded(
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < _body.tabs.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Spacing.xxs, vertical: Spacing.xs),
                      child: GestureDetector(
                        onLongPressStart: (d) => _tabMenu(i, d.globalPosition),
                        onSecondaryTapUp: (d) => _tabMenu(i, d.globalPosition),
                        child: ChoiceChip(
                          label: Text(_body.tabs[i].name),
                          selected: i == _body.active,
                          onSelected: (_) => i == _body.active ? null : _switchTab(i),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, size: 20),
        const SizedBox(width: Spacing.md),
        Flexible(child: Text(label)),
      ]);
}

/// Letra de una columna; su borde derecho se arrastra para cambiar el ancho.
class _HeaderCell extends StatelessWidget {
  const _HeaderCell({
    required this.width,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.onResize,
    required this.onResizeEnd,
  });

  final double width;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final ValueChanged<double> onResize;
  final VoidCallback onResizeEnd;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      width: width,
      child: Stack(children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? colors.primaryContainer : colors.surfaceContainerHigh,
                border: Border(
                  right: BorderSide(color: colors.outlineVariant, width: 0.5),
                  bottom: BorderSide(color: colors.outlineVariant),
                ),
              ),
              child: Text(label, style: context.text.labelMedium),
            ),
          ),
        ),
        Positioned(
          right: 0,
          top: 0,
          bottom: 0,
          width: 14,
          child: MouseRegion(
            cursor: SystemMouseCursors.resizeColumn,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: (d) => onResize(d.delta.dx),
              onHorizontalDragEnd: (_) => onResizeEnd(),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Pinta solo las celdas visibles (la hoja puede tener miles de filas).
class _GridPainter extends CustomPainter {
  _GridPainter({
    required this.tab,
    required this.engine,
    required this.rowH,
    required this.sel,
    required this.focus,
    required Listenable scroll,
    required this.h,
    required this.v,
    required this.viewport,
    required this.colors,
    required this.text,
    required this.version,
  }) : super(repaint: scroll);

  final SheetTab tab;
  final SheetEngine engine;
  final double rowH;
  final ((int, int), (int, int)) sel;
  final (int, int) focus;
  final ScrollController h, v;
  final Size viewport;
  final ColorScheme colors;
  final TextStyle text;
  final int version;

  @override
  void paint(Canvas canvas, Size size) {
    final ox = h.hasClients ? h.offset : 0.0, oy = v.hasClients ? v.offset : 0.0;
    final visible = Rect.fromLTWH(ox, oy, viewport.width, viewport.height);
    final r0 = (visible.top / rowH).floor().clamp(0, tab.rows);
    final r1 = (visible.bottom / rowH).ceil().clamp(0, tab.rows);
    final xs = <double>[0];
    for (var c = 0; c < tab.cols; c++) {
      xs.add(xs.last + tab.widthOf(c));
    }
    var c0 = 0;
    while (c0 < tab.cols && xs[c0 + 1] < visible.left) {
      c0++;
    }
    var c1 = c0;
    while (c1 < tab.cols && xs[c1] < visible.right) {
      c1++;
    }
    final line = Paint()
      ..color = colors.outlineVariant.withValues(alpha: 0.7)
      ..strokeWidth = 0.5;
    // Fondos.
    for (var r = r0; r < r1; r++) {
      for (var c = c0; c < c1; c++) {
        final fill = tab.cell(r, c)?.fill;
        if (fill != null) {
          canvas.drawRect(Rect.fromLTRB(xs[c], r * rowH, xs[c + 1], (r + 1) * rowH), Paint()..color = Color(fill));
        }
      }
    }
    // Selección.
    final ((sr0, sc0), (sr1, sc1)) = sel;
    final selRect = Rect.fromLTRB(xs[sc0.clamp(0, tab.cols)], sr0 * rowH, xs[(sc1 + 1).clamp(0, tab.cols)], (sr1 + 1) * rowH);
    canvas.drawRect(selRect, Paint()..color = colors.primary.withValues(alpha: 0.10));
    // Cuadrícula.
    for (var r = r0; r <= r1; r++) {
      canvas.drawLine(Offset(visible.left, r * rowH), Offset(math.min(visible.right, xs.last), r * rowH), line);
    }
    for (var c = c0; c <= c1 && c < xs.length; c++) {
      canvas.drawLine(Offset(xs[c], visible.top), Offset(xs[c], math.min(visible.bottom, tab.rows * rowH)), line);
    }
    if (tab.frozenRows > 0) {
      canvas.drawLine(Offset(visible.left, tab.frozenRows * rowH), Offset(visible.right, tab.frozenRows * rowH),
          Paint()
            ..color = colors.outline
            ..strokeWidth = 2);
    }
    // Texto.
    for (var r = r0; r < r1; r++) {
      for (var c = c0; c < c1; c++) {
        final cell = tab.cell(r, c);
        if (cell == null || cell.raw.isEmpty) continue;
        final value = engine.valueAt(r, c);
        final shown = engine.display(r, c);
        if (shown.isEmpty) continue;
        final isError = value is ErrorValue;
        final style = text.copyWith(
          color: isError ? colors.error : (cell.color != null ? Color(cell.color!) : colors.onSurface),
          fontWeight: cell.bold ? FontWeight.w700 : null,
          fontStyle: cell.italic ? FontStyle.italic : null,
        );
        final w = xs[c + 1] - xs[c];
        final tp = TextPainter(
          text: TextSpan(text: shown, style: style),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '…',
        )..layout(maxWidth: math.max(0, w - 10));
        final align = cell.align ??
            (value is NumberValue ? 'right' : (value is BoolValue || isError ? 'center' : 'left'));
        final dx = switch (align) {
          'right' => xs[c + 1] - 5 - tp.width,
          'center' => xs[c] + (w - tp.width) / 2,
          _ => xs[c] + 5,
        };
        tp.paint(canvas, Offset(dx, r * rowH + (rowH - tp.height) / 2));
      }
    }
    // Borde de la selección y celda activa.
    canvas.drawRect(
        selRect,
        Paint()
          ..color = colors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    final (fr, fc) = focus;
    if (fc < tab.cols) {
      canvas.drawRect(
          Rect.fromLTRB(xs[fc], fr * rowH, xs[fc + 1], (fr + 1) * rowH).deflate(1),
          Paint()
            ..color = colors.primary
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.version != version ||
      old.sel != sel ||
      old.focus != focus ||
      old.tab != tab ||
      old.viewport != viewport ||
      old.colors != colors;
}
