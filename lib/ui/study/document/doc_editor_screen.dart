// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../constants.dart';
import '../../../l10n/l10n.dart';
import '../../../logic/doc_ops.dart';
import '../../../models/doc_body.dart';
import '../../../models/note.dart';
import '../../../models/text_item.dart' show TextRun, adjustRunsForEdit, runAt;
import '../../../models/text_layout.dart' show textFontFamily, textFontLabel;
import '../../../services/font_library.dart';
import '../../widgets/custom_color_dialog.dart' show pickCustomColor;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';
import 'font_picker.dart';
import '../../../services/study/doc_export.dart';
import '../../../services/study_modules.dart';
import '../../theme/inklus_colors.dart';
import '../../theme/tokens.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/notebook_covers.dart' show displayTitle;
import '../../../models/graph_spec.dart';
import '../math/graph_editor.dart';
import '../math/graph_view.dart';
import '../study_files.dart';
import '../study_session.dart';
import 'block_controller.dart';

/// Editor de documentos con formato (tipo Docs/Word): títulos, listas,
/// casillas, citas, código, tablas, imágenes, líneas y gráficas de
/// funciones. Cada párrafo es un bloque; la barra de formato actúa sobre el
/// bloque y la selección donde está el cursor.
class DocEditorScreen extends StatefulWidget {
  const DocEditorScreen({super.key, required this.note, required this.notebookId});

  final Note note;
  final String notebookId;

  @override
  State<DocEditorScreen> createState() => _DocEditorScreenState();
}

class _DocEditorScreenState extends State<DocEditorScreen> {
  late DocBody _doc;
  late final StudyNoteSession _session;
  final _ctrls = <String, BlockController>{};
  final _focus = <String, FocusNode>{};
  final _keys = <String, GlobalKey>{};
  final _scroll = ScrollController();

  /// Bloque donde está (o estuvo por última vez) el cursor.
  String? _activeId;

  // Deshacer por instantáneas del documento.
  final _past = <String>[];
  final _future = <String>[];
  late String _last;
  Timer? _typingCheckpoint;

  // Buscar y reemplazar.
  bool _findOpen = false;
  final _findCtrl = TextEditingController();
  final _replaceCtrl = TextEditingController();

  AppLocalizations get _l10n => context.l10n;

  @override
  void initState() {
    super.initState();
    _doc = DocBody.fromJson(widget.note.body);
    _session = StudyNoteSession(widget.note, widget.notebookId)
      ..beforeSave = () {
        widget.note.body = _doc.toJson();
      }
      ..onSaveError = () {
        if (mounted) showSnack(context, _l10n.saveFailed);
      };
    _last = jsonEncode(_doc.toJson());
    _activeId = _doc.blocks.first.id;
    // Fuentes descargadas que usa el documento.
    FontLibrary.ensureLoaded({
      _doc.font,
      for (final b in _doc.blocks) for (final r in b.runs) if (r.font != null) r.font!,
    }).then((_) {
      if (mounted) setState(() {});
    });
  }

  /// Cambia con la selección: repinta solo la barra de herramientas.
  final _selTick = ValueNotifier(0);

  /// Formato copiado con la brocha: se aplica a la siguiente selección.
  TextRun? _painter;

  void _onSelection(String id) {
    final p = _painter;
    if (p != null && id == _activeId) {
      final b = _active;
      if (b != null && b.type.isText && !_ctrl(b).blockSelection.isCollapsed) {
        _painter = null;
        _style((r) => p.withRange(r.start, r.end));
      }
    }
    _selTick.value++;
  }

  @override
  void dispose() {
    _typingCheckpoint?.cancel();
    unawaited(_session.close());
    for (final c in _ctrls.values) {
      c.dispose();
    }
    for (final f in _focus.values) {
      f.dispose();
    }
    _scroll.dispose();
    _findCtrl.dispose();
    _replaceCtrl.dispose();
    _selTick.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- estado

  BlockController _ctrl(DocBlock b) {
    final c = _ctrls[b.id];
    if (c != null) {
      if (!identical(c.block, b)) {
        c.block = b;
        c.syncFromBlock(caret: c.blockSelection.extentOffset);
      }
      return c;
    }
    return _ctrls[b.id] = BlockController(
      b,
      onEdited: () => _onEdited(b.id),
      onBackspaceAtStart: () => _onBackspaceAtStart(b.id),
    )..addListener(() => _onSelection(b.id));
  }

  FocusNode _focusOf(String id) => _focus.putIfAbsent(id, () {
        final node = FocusNode();
        node.addListener(() {
          if (node.hasFocus && _activeId != id) setState(() => _activeId = id);
        });
        return node;
      });

  int _indexOf(String id) => _doc.blocks.indexWhere((b) => b.id == id);

  DocBlock? get _active {
    final i = _activeId == null ? -1 : _indexOf(_activeId!);
    return i < 0 ? null : _doc.blocks[i];
  }

  /// Hubo un cambio: se guarda en breve.
  void _changed() => _session.changed();

  /// Instantánea para deshacer (si algo cambió desde la anterior).
  void _checkpoint() {
    _typingCheckpoint?.cancel();
    final now = jsonEncode(_doc.toJson());
    if (now == _last) return;
    _past.add(_last);
    if (_past.length > kMaxUndoDepth) _past.removeAt(0);
    _future.clear();
    _last = now;
  }

  /// Cambio estructural: instantánea antes y después, repintar y guardar.
  void _edit(void Function() change, {String? focusId, int? caret}) {
    _checkpoint();
    setState(change);
    _checkpoint();
    _changed();
    if (focusId != null) _focusBlock(focusId, caret: caret);
  }

  void _restore(String snapshot) {
    final active = _activeId;
    for (final c in _ctrls.values) {
      c.dispose();
    }
    _ctrls.clear();
    setState(() => _doc = DocBody.fromJson(jsonDecode(snapshot) as Map<String, dynamic>));
    _changed();
    if (active != null && _indexOf(active) >= 0) _focusBlock(active);
  }

  void _undo() {
    _checkpoint();
    if (_past.isEmpty) return;
    _future.add(_last);
    _last = _past.removeLast();
    _restore(_last);
  }

  void _redo() {
    if (_future.isEmpty) return;
    _past.add(_last);
    _last = _future.removeLast();
    _restore(_last);
  }

  void _focusBlock(String id, {int? caret, TextSelection? select}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final i = _indexOf(id);
      if (i < 0) return;
      final b = _doc.blocks[i];
      _activeId = id;
      if (b.type.isText) {
        _ctrl(b).syncFromBlock(caret: caret, select: select);
        _focusOf(id).requestFocus();
      }
      final ctx = _keys[id]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx,
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
            duration: Motion.fast);
      }
    });
  }

  // ---------------------------------------------------------------- tecleo

  void _onEdited(String id) {
    final i = _indexOf(id);
    if (i < 0) return;
    final b = _doc.blocks[i];
    if (b.text.contains('\n') && b.type != BlockType.code) {
      _enter(i);
      return;
    }
    final removed = applyMarkdownShortcut(b);
    if (removed > 0) {
      _edit(() {});
      if (b.type == BlockType.divider) {
        // La línea no se escribe: se sigue en un párrafo debajo.
        final next = DocBlock();
        setState(() => _doc.blocks.insert(i + 1, next));
        _focusBlock(next.id, caret: 0);
      } else {
        _focusBlock(id, caret: 0);
      }
      return;
    }
    _changed();
    _typingCheckpoint?.cancel();
    _typingCheckpoint = Timer(const Duration(milliseconds: 700), _checkpoint);
  }

  /// Enter (o varias líneas pegadas) en el bloque [i].
  void _enter(int i) {
    final b = _doc.blocks[i];
    final nl = b.text.indexOf('\n');
    // Enter en un elemento de lista vacío: sale de la lista.
    if (b.type.isList && b.text == '\n') {
      _edit(() {
        b
          ..text = ''
          ..runs = []
          ..type = BlockType.paragraph
          ..indent = 0;
      }, focusId: b.id, caret: 0);
      return;
    }
    late int last;
    _edit(() {
      last = splitLines(_doc, i);
    });
    final first = _doc.blocks[i];
    _ctrl(first).syncFromBlock(caret: nl.clamp(0, first.text.length));
    _focusBlock(_doc.blocks[last].id, caret: 0);
  }

  void _onBackspaceAtStart(String id) {
    final i = _indexOf(id);
    if (i < 0) return;
    (int, int)? r;
    _edit(() => r = mergeBackward(_doc, i));
    final res = r;
    if (res == null) {
      _ctrl(_doc.blocks[i]).syncFromBlock(caret: 0);
      return;
    }
    final target = _doc.blocks[res.$1];
    _focusBlock(target.id, caret: res.$2);
  }

  // ---------------------------------------------------------------- formato

  /// Rango del bloque activo al que se aplica el formato: la selección o,
  /// sin selección, la palabra donde está el cursor (como Word).
  (DocBlock, int, int)? _target() {
    final b = _active;
    if (b == null || !b.type.isText) return null;
    final sel = _ctrl(b).blockSelection;
    if (!sel.isCollapsed) return (b, sel.start, sel.end);
    final (a, z) = wordAt(b.text, sel.baseOffset);
    if (a == z) return null;
    return (b, a, z);
  }

  void _style(TextRun Function(TextRun) change) {
    final t = _target();
    if (t == null) return;
    final (b, a, z) = t;
    final sel = _ctrl(b).blockSelection;
    _edit(() => styleRange(b, a, z, change));
    _ctrl(b)
      ..refresh()
      ..syncFromBlock(select: sel);
    _focusOf(b.id).requestFocus();
  }

  void _toggle(bool? Function(TextRun) attr, TextRun Function(TextRun, bool) set) {
    final t = _target();
    if (t == null) return;
    final (b, a, z) = t;
    final on = !rangeHas(b, a, z, attr);
    _style((r) => set(r, on));
  }

  void _setType(BlockType type) {
    final b = _active;
    if (b == null || !b.type.isText) return;
    final caret = _ctrl(b).blockSelection.extentOffset;
    _edit(() {
      b.type = b.type == type && type != BlockType.paragraph ? BlockType.paragraph : type;
      if (!b.type.isList) b.indent = 0;
    }, focusId: b.id, caret: caret);
  }

  void _setAlign(BlockAlign a) {
    final b = _active;
    if (b == null || !b.type.isText) return;
    _edit(() => b.align = a, focusId: b.id, caret: _ctrl(b).blockSelection.extentOffset);
  }

  void _indent(int delta) {
    final b = _active;
    if (b == null) return;
    _edit(() {
      if (!b.type.isList && delta > 0) b.type = BlockType.bullet;
      b.indent = (b.indent + delta).clamp(0, DocBlock.maxIndent);
    }, focusId: b.id, caret: _ctrl(b).blockSelection.extentOffset);
  }

  void _clearFormat() {
    final t = _target();
    if (t == null) return;
    final (b, a, z) = t;
    _edit(() => b.runs = [
          for (final r in b.runs)
            if (r.end <= a || r.start >= z)
              r
            else ...[
              if (r.start < a) r.withRange(r.start, a),
              if (r.end > z) r.withRange(z, r.end),
            ],
        ]);
    _ctrl(b).refresh();
  }

  /// Tamaño del texto en el cursor (el del tramo o el del párrafo).
  double _sizeAt(DocBlock? b, TextRun at) =>
      at.size ?? (b == null ? _doc.fontSize : blockStyle(b, TextStyle(fontSize: _doc.fontSize), context.colors).fontSize!);

  static const kFontSizes = [8.0, 9, 10, 11, 12, 14, 16, 18, 20, 22, 24, 28, 32, 36, 40, 48, 56, 64, 72, 96];

  void _setSize(double v) => _style((r) => r.copyStyle(size: v.clamp(6, 160).toDouble()));

  void _stepSize(DocBlock? b, TextRun at, int dir) {
    final now = _sizeAt(b, at);
    final next = dir > 0
        ? kFontSizes.firstWhere((x) => x > now + 0.1, orElse: () => now + 8)
        : kFontSizes.lastWhere((x) => x < now - 0.1, orElse: () => (now - 1).clamp(6, 160).toDouble());
    _setSize(next.toDouble());
  }

  Future<void> _askSize(DocBlock? b, TextRun at) async {
    final v = await showTextPrompt(context,
        title: _l10n.docFontSize,
        initialValue: _sizeAt(b, at).round().toString(),
        keyboardType: const TextInputType.numberWithOptions(decimal: true));
    final n = double.tryParse((v ?? '').replaceAll(',', '.'));
    if (n != null) _setSize(n);
  }

  void _toggleScript(String script) {
    final t = _target();
    if (t == null) return;
    final (b, a, z) = t;
    final on = rangeHas(b, a, z, (r) => r.script == script);
    _style((r) => on ? r.copyStyle(clearScript: true) : r.copyStyle(script: script));
  }

  Future<void> _pickFont(TextRun at) async {
    final id = await showFontPicker(context, current: at.font ?? _doc.font);
    if (id == null) return;
    _style((r) => id == _doc.font ? r.copyStyle(clearFont: true) : r.copyStyle(font: id));
  }

  /// Normaliza un enlace escrito por el usuario (null si no es válido).
  static String? _cleanUrl(String raw) {
    var u = raw.trim();
    if (u.isEmpty) return null;
    if (RegExp(r'^[\w.+-]+@[\w-]+\.[\w.]+$').hasMatch(u)) u = 'mailto:$u';
    if (!RegExp(r'^[a-z]+:', caseSensitive: false).hasMatch(u)) u = 'https://$u';
    final uri = Uri.tryParse(u);
    if (uri == null || !const {'http', 'https', 'mailto'}.contains(uri.scheme.toLowerCase())) return null;
    if (uri.scheme != 'mailto' && uri.host.isEmpty) return null;
    return u;
  }

  Future<void> _link(TextRun at) async {
    final l = _l10n;
    if (at.link != null) {
      final choice = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              title: Text(at.link!, maxLines: 2, overflow: TextOverflow.ellipsis),
              leading: const Icon(Icons.link),
            ),
            ListTile(
                leading: const Icon(Icons.open_in_new),
                title: Text(l.docLinkOpen),
                onTap: () => Navigator.pop(context, 'open')),
            ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(l.docLinkEdit),
                onTap: () => Navigator.pop(context, 'edit')),
            ListTile(
                leading: const Icon(Icons.link_off),
                title: Text(l.docLinkRemove),
                onTap: () => Navigator.pop(context, 'remove')),
          ]),
        ),
      );
      if (choice == 'open') {
        await launchUrl(Uri.parse(at.link!), mode: LaunchMode.externalApplication);
        return;
      }
      if (choice == 'remove') {
        _linkRange(at.link!, null);
        return;
      }
      if (choice != 'edit' || !mounted) return;
    }
    final t = _target();
    if (t == null) {
      showSnack(context, l.docLinkSelectFirst);
      return;
    }
    final raw = await showTextPrompt(context,
        title: l.docLinkTitle, hint: 'https://…', initialValue: at.link ?? '', keyboardType: TextInputType.url);
    if (raw == null) return;
    final url = _cleanUrl(raw);
    if (url == null) {
      if (mounted) showSnack(context, l.docLinkInvalid);
      return;
    }
    if (at.link != null) {
      _linkRange(at.link!, url);
    } else {
      _style((r) => r.copyStyle(link: url));
    }
  }

  /// Cambia (o quita, con [to] null) todo el enlace [from] alrededor del cursor.
  void _linkRange(String from, String? to) {
    final b = _active;
    if (b == null) return;
    _edit(() => b.runs = [
          for (final r in b.runs)
            r.link == from ? (to == null ? r.copyStyle(clearLink: true) : r.copyStyle(link: to)) : r,
        ].where((r) => !r.isBlank).toList());
    _ctrl(b).refresh();
  }

  void _setLineHeight(double? v) {
    final b = _active;
    if (b == null || !b.type.isText) return;
    _edit(() => b.lineHeight = v, focusId: b.id, caret: _ctrl(b).blockSelection.extentOffset);
  }

  void _changeCase(String mode) {
    final t = _target();
    if (t == null) return;
    final (b, a, z) = t;
    final sel = _ctrl(b).blockSelection;
    String each(String s, String Function(String) f) => s.split('').map((c) {
          final x = f(c);
          return x.length == 1 ? x : c; // mismo largo: los tramos no se mueven
        }).join();
    final seg = b.text.substring(a, z);
    String out;
    switch (mode) {
      case 'upper':
        out = each(seg, (c) => c.toUpperCase());
      case 'lower':
        out = each(seg, (c) => c.toLowerCase());
      case 'title':
        out = each(seg, (c) => c.toLowerCase());
        out = out.replaceAllMapped(RegExp(r'(^|[\s(¿¡"«-])(\p{L})', unicode: true),
            (m) => '${m[1]}${each(m[2]!, (c) => c.toUpperCase())}');
      default: // oración
        out = each(seg, (c) => c.toLowerCase());
        out = out.replaceAllMapped(RegExp(r'(^\s*|[.!?]\s+)([¿¡"«]?)(\p{L})', unicode: true),
            (m) => '${m[1]}${m[2]}${each(m[3]!, (c) => c.toUpperCase())}');
    }
    if (out == seg) return;
    _edit(() => b.text = b.text.replaceRange(a, z, out));
    _ctrl(b).syncFromBlock(select: sel);
    _focusOf(b.id).requestFocus();
  }

  /// Escribe [text] en el cursor del bloque activo.
  void _insertText(String text) {
    final b = _active;
    if (b == null || !b.type.isText) return;
    final sel = _ctrl(b).blockSelection;
    final next = b.text.replaceRange(sel.start, sel.end, text);
    _edit(() {
      b.runs = adjustRunsForEdit(b.runs, b.text, next);
      b.text = next;
    }, focusId: b.id, caret: sel.start + text.length);
  }

  Future<void> _insertSymbol() async {
    const groups = [
      '± × ÷ ≠ ≈ ≡ ≤ ≥ ∞ √ ∛ ∑ ∏ ∫ ∮ ∂ ∆ ∇ ° ′ ″ ‰ ∝ ∠ ⊥ ∥',
      '∈ ∉ ⊂ ⊆ ⊃ ∪ ∩ ∅ ∀ ∃ ¬ ∧ ∨ ⇒ ⇔ → ← ↑ ↓ ↔ ↦ ℕ ℤ ℚ ℝ ℂ',
      '⁰ ¹ ² ³ ⁴ ⁵ ⁶ ⁷ ⁸ ⁹ ⁺ ⁻ ⁿ ₀ ₁ ₂ ₃ ₄ ₅ ₆ ₇ ₈ ₉ ₊ ₋ ½ ⅓ ¼ ¾',
      'α β γ δ ε ζ η θ ι κ λ μ ν ξ π ρ σ τ υ φ χ ψ ω Γ Δ Θ Λ Π Σ Φ Ψ Ω',
      '• … — – « » “ ” ‘ ’ ¿ ¡ © ® ™ § ¶ † € £ ¥ ¢ ✓ ✗ ★ ☆ ♥ ☐ ☑',
    ];
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Spacing.lg, 0, Spacing.lg, Spacing.lg),
          child: Wrap(spacing: Spacing.xs, runSpacing: Spacing.xs, children: [
            for (final c in groups.expand((g) => g.split(' ')))
              SizedBox(
                width: Sizes.minTouch,
                height: Sizes.minTouch,
                child: TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => Navigator.pop(context, c),
                  child: Text(c, style: context.text.titleLarge),
                ),
              ),
          ]),
        ),
      ),
    );
    if (picked != null) _insertText(picked);
  }

  // ---------------------------------------------------------------- insertar

  /// Inserta [block] debajo del bloque activo (o al final) y un párrafo
  /// detrás si no lo hay, para poder seguir escribiendo.
  void _insert(DocBlock block) {
    final at = (_activeId == null ? _doc.blocks.length - 1 : _indexOf(_activeId!)) + 1;
    DocBlock? after;
    _edit(() {
      final active = _active;
      // En un párrafo vacío, el bloque lo sustituye.
      if (active != null && active.type == BlockType.paragraph && active.text.isEmpty) {
        _doc.blocks[at - 1] = block;
      } else {
        _doc.blocks.insert(at, block);
      }
      final i = _indexOf(block.id);
      if (i == _doc.blocks.length - 1 || !_doc.blocks[i + 1].type.isText) {
        after = DocBlock();
        _doc.blocks.insert(i + 1, after!);
      }
    });
    final next = after ?? _doc.blocks[(_indexOf(block.id) + 1).clamp(0, _doc.blocks.length - 1)];
    _focusBlock(next.id, caret: 0);
  }

  Future<void> _insertImage() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) return;
    final bytes = await files.first.xFile.readAsBytes();
    final ext = files.first.name.split('.').last;
    final path = await storeAttachment(bytes, ext);
    widget.note.attachments.add(path);
    _insert(DocBlock(type: BlockType.image, image: path));
  }

  Future<void> _insertGraph() async {
    final spec = await showGraphEditor(context, null);
    if (spec == null) return;
    _insert(DocBlock(type: BlockType.graph, graph: spec.toJson()));
  }

  Future<void> _editGraph(DocBlock b) async {
    final spec = await showGraphEditor(context, GraphSpec.fromJson(b.graph ?? const {}));
    if (spec == null) return;
    _edit(() => b.graph = spec.toJson());
  }

  // ---------------------------------------------------------------- bloques

  void _moveBlock(DocBlock b, int delta) {
    final i = _indexOf(b.id);
    final j = i + delta;
    if (j < 0 || j >= _doc.blocks.length) return;
    _edit(() {
      _doc.blocks
        ..removeAt(i)
        ..insert(j, b);
    });
  }

  void _deleteBlock(DocBlock b) {
    final i = _indexOf(b.id);
    _edit(() {
      _doc.blocks.removeAt(i);
      if (_doc.blocks.isEmpty) _doc.blocks.add(DocBlock());
    });
    _ctrls.remove(b.id)?.dispose();
    final next = _doc.blocks[i.clamp(0, _doc.blocks.length - 1)];
    _focusBlock(next.id, caret: 0);
  }

  void _duplicateBlock(DocBlock b) {
    final i = _indexOf(b.id);
    _edit(() => _doc.blocks.insert(i + 1, b.copy()));
  }

  Future<void> _blockMenu(DocBlock b, Offset at) async {
    final l = _l10n;
    final choice = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(at.dx, at.dy, at.dx, at.dy),
      items: [
        PopupMenuItem(value: 'up', child: _MenuRow(Icons.arrow_upward, l.docMoveUp)),
        PopupMenuItem(value: 'down', child: _MenuRow(Icons.arrow_downward, l.docMoveDown)),
        PopupMenuItem(value: 'dup', child: _MenuRow(Icons.copy_outlined, l.libDuplicate)),
        if (b.type == BlockType.image) ...[
          PopupMenuItem(value: 'w33', child: _MenuRow(Icons.photo_size_select_small, l.docImageSmall)),
          PopupMenuItem(value: 'w60', child: _MenuRow(Icons.photo_size_select_large, l.docImageMedium)),
          PopupMenuItem(value: 'w100', child: _MenuRow(Icons.photo_size_select_actual, l.docImageFull)),
        ],
        if (b.type == BlockType.graph)
          PopupMenuItem(value: 'graph', child: _MenuRow(Icons.edit_outlined, l.graphEdit)),
        PopupMenuItem(value: 'del', child: _MenuRow(Icons.delete_outline, l.docDeleteBlock)),
      ],
    );
    switch (choice) {
      case 'up':
        _moveBlock(b, -1);
      case 'down':
        _moveBlock(b, 1);
      case 'dup':
        _duplicateBlock(b);
      case 'w33':
        _edit(() => b.imageWidth = 0.33);
      case 'w60':
        _edit(() => b.imageWidth = 0.6);
      case 'w100':
        _edit(() => b.imageWidth = 1);
      case 'graph':
        await _editGraph(b);
      case 'del':
        _deleteBlock(b);
    }
  }

  // ---------------------------------------------------------------- buscar

  (int, int)? _lastFound;

  void _findNext() {
    final q = _findCtrl.text;
    final from = _lastFound ?? (_activeId == null ? (0, 0) : (_indexOf(_activeId!), 0));
    final hit = findNext(_doc, q, from.$1, _lastFound == null ? from.$2 : from.$2 + 1);
    if (hit == null) {
      showSnack(context, _l10n.docFindNone);
      return;
    }
    _lastFound = hit;
    final b = _doc.blocks[hit.$1];
    _focusBlock(b.id,
        select: TextSelection(baseOffset: hit.$2, extentOffset: hit.$2 + q.length));
  }

  void _replaceAll() {
    late int n;
    _edit(() => n = replaceAll(_doc, _findCtrl.text, _replaceCtrl.text));
    for (final b in _doc.blocks) {
      _ctrls[b.id]?.syncFromBlock();
    }
    showSnack(context, _l10n.docReplaced(n));
  }

  // ---------------------------------------------------------------- archivo

  Future<void> _rename() async {
    final name = await showTextPrompt(context,
        title: _l10n.noteRenameTitle, initialValue: widget.note.title);
    if (name == null || name.trim().isEmpty) return;
    setState(() => widget.note.title = name.trim());
    _changed();
  }

  Future<void> _export(String kind) async {
    widget.note.body = _doc.toJson();
    try {
      final (bytes, ext) = await runWithLoading(context, () async {
        return switch (kind) {
          'pdf' => (await DocExport.pdf(_doc, widget.note.title), 'pdf'),
          'docx' => (await DocExport.docx(_doc, widget.note.title), 'docx'),
          'md' => (DocExport.markdown(_doc), 'md'),
          'print' => (await DocExport.pdf(_doc, widget.note.title), 'print'),
          _ => (DocExport.plainText(_doc), 'txt'),
        };
      });
      if (!mounted) return;
      if (ext == 'print') {
        await Printing.layoutPdf(onLayout: (_) async => bytes, name: widget.note.title);
        return;
      }
      await saveOrShare(context, bytes, fileNameFor(widget.note.title, ext));
    } catch (e) {
      if (mounted) showSnack(context, _l10n.commonError('$e'));
    }
  }

  Future<void> _docSettings() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) {
          void apply(void Function() f) {
            _edit(f);
            setSheet(() {});
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                  Spacing.xl, 0, Spacing.xl, Spacing.xl + MediaQuery.viewInsetsOf(context).bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.l10n.docSettings, style: context.text.titleLarge),
                  const SizedBox(height: Spacing.lg),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.font_download_outlined),
                    title: Text(context.l10n.docFont),
                    subtitle: Text(textFontLabel(_doc.font), style: TextStyle(fontFamily: textFontFamily(_doc.font))),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      final id = await showFontPicker(context, current: _doc.font);
                      if (id != null) apply(() => _doc.font = id);
                    },
                  ),
                  const SizedBox(height: Spacing.lg),
                  Text(context.l10n.docTextSize(_doc.fontSize.round()), style: context.text.labelLarge),
                  Slider(
                    value: _doc.fontSize.clamp(10, 40),
                    min: 10,
                    max: 40,
                    divisions: 30,
                    onChanged: (v) => apply(() => _doc.fontSize = v),
                  ),
                  Text(context.l10n.docWordCount(_doc.wordCount),
                      style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
                  const Divider(height: Spacing.xxl),
                  Text(context.l10n.docPageSetup, style: context.text.titleMedium),
                  const SizedBox(height: Spacing.md),
                  TextFormField(
                    initialValue: _doc.header,
                    decoration: InputDecoration(labelText: context.l10n.docHeader, border: const OutlineInputBorder()),
                    onChanged: (v) => apply(() => _doc.header = v),
                  ),
                  const SizedBox(height: Spacing.md),
                  TextFormField(
                    initialValue: _doc.footer,
                    decoration: InputDecoration(labelText: context.l10n.docFooter, border: const OutlineInputBorder()),
                    onChanged: (v) => apply(() => _doc.footer = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(context.l10n.docPageNumbers),
                    value: _doc.pageNumbers,
                    onChanged: (v) => apply(() => _doc.pageNumbers = v),
                  ),
                  Wrap(spacing: Spacing.sm, runSpacing: Spacing.sm, children: [
                    for (final size in DocBody.pageSizes)
                      ChoiceChip(
                        label: Text(switch (size) { 'letter' => 'Carta / Letter', 'legal' => 'Oficio / Legal', _ => size.toUpperCase() }),
                        selected: _doc.pageSize == size,
                        onSelected: (_) => apply(() => _doc.pageSize = size),
                      ),
                  ]),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(context.l10n.docLandscape),
                    value: _doc.landscape,
                    onChanged: (v) => apply(() => _doc.landscape = v),
                  ),
                  Text(context.l10n.docMargins(_doc.margin.round()), style: context.text.labelLarge),
                  Slider(
                    value: _doc.margin,
                    min: 5,
                    max: 50,
                    divisions: 45,
                    onChanged: (v) => apply(() => _doc.margin = v.roundToDouble()),
                  ),
                  Text(context.l10n.docColumns, style: context.text.labelLarge),
                  const SizedBox(height: Spacing.sm),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 1, label: Text('1')),
                      ButtonSegment(value: 2, label: Text('2')),
                      ButtonSegment(value: 3, label: Text('3')),
                    ],
                    selected: {_doc.columns},
                    onSelectionChanged: (v) => apply(() => _doc.columns = v.first),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ------------------------------------------------- comentarios y notas

  /// Comentario ([note] false) o nota al pie ([note] true) del texto: si el
  /// cursor ya está en uno, se edita o se quita.
  Future<void> _annotate(bool note, TextRun at) async {
    final l = _l10n;
    final existing = note ? at.note : at.comment;
    final title = note ? l.docFootnote : l.docComment;
    if (existing != null) {
      final choice = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: Icon(note ? Icons.edit_note : Icons.comment_outlined),
              title: Text(title),
              subtitle: Text(existing),
            ),
            ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(l.commonEdit),
                onTap: () => Navigator.pop(context, 'edit')),
            ListTile(
                leading: const Icon(Icons.delete_outline),
                title: Text(l.commonDelete),
                onTap: () => Navigator.pop(context, 'remove')),
          ]),
        ),
      );
      if (choice == null || !mounted) return;
      if (choice == 'remove') {
        _replaceAnnotation(note, existing, null);
        return;
      }
    }
    final t = _target();
    if (t == null && existing == null) {
      showSnack(context, l.docSelectTextFirst);
      return;
    }
    final text = await showTextPrompt(context, title: title, initialValue: existing ?? '', multiline: true);
    if (text == null || text.trim().isEmpty) return;
    if (existing != null) {
      _replaceAnnotation(note, existing, text.trim());
    } else {
      _style((r) => note ? r.copyStyle(note: text.trim()) : r.copyStyle(comment: text.trim()));
    }
  }

  void _replaceAnnotation(bool note, String from, String? to) {
    final b = _active;
    if (b == null) return;
    _edit(() => b.runs = [
          for (final r in b.runs)
            if ((note ? r.note : r.comment) != from)
              r
            else if (note)
              to == null ? r.copyStyle(clearNote: true) : r.copyStyle(note: to)
            else
              to == null ? r.copyStyle(clearComment: true) : r.copyStyle(comment: to),
        ].where((r) => !r.isBlank).toList());
    _ctrl(b).refresh();
  }

  /// Panel de revisión: todos los comentarios y notas al pie.
  void _review() {
    final items = [
      for (final b in _doc.blocks)
        if (b.type.isText)
          for (final r in [...b.runs]..sort((x, y) => x.start.compareTo(y.start)))
            if (r.comment != null || r.note != null) (b, r),
    ];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (context, scroll) => items.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(Spacing.xl),
                child: Text(_l10n.docReviewEmpty, textAlign: TextAlign.center),
              )
            : ListView(controller: scroll, children: [
                for (final (b, r) in items)
                  ListTile(
                    leading: Icon(r.note != null ? Icons.edit_note : Icons.comment_outlined),
                    title: Text(r.note ?? r.comment!),
                    subtitle: Text('«${b.text.substring(r.start.clamp(0, b.text.length), r.end.clamp(0, b.text.length))}»',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    onTap: () {
                      Navigator.pop(context);
                      _focusBlock(b.id, select: TextSelection(baseOffset: r.start, extentOffset: r.end));
                    },
                  ),
              ]),
      ),
    );
  }

  Widget _headerFooter(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(32, Spacing.sm, 0, Spacing.lg),
        child: Text(text,
            textAlign: TextAlign.center,
            style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant)),
      );

  Widget _footnotesList() {
    final notes = _doc.footnotes;
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, Spacing.xl, 0, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 120, child: Divider(color: context.colors.outline)),
        for (var k = 0; k < notes.length; k++)
          InkWell(
            onTap: () => _focusBlock(notes[k].$1.id,
                select: TextSelection(baseOffset: notes[k].$2.start, extentOffset: notes[k].$2.end)),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Spacing.xxs),
              child: Text('${k + 1}. ${notes[k].$2.note}', style: context.text.bodySmall),
            ),
          ),
      ]),
    );
  }

  /// Índice: los títulos del documento; tocar uno lleva a él.
  Widget _tocBlock() {
    final colors = context.colors;
    final hs = _doc.headings;
    return Container(
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(border: Border.all(color: colors.outlineVariant), borderRadius: Radii.mdAll),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_l10n.docToc, style: context.text.titleMedium),
        const SizedBox(height: Spacing.sm),
        if (hs.isEmpty)
          Text(_l10n.docTocEmpty, style: context.text.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
        for (final (i, level) in hs)
          InkWell(
            onTap: () => _focusBlock(_doc.blocks[i].id),
            child: Padding(
              padding: EdgeInsets.only(left: 20.0 * (level - 1), top: Spacing.xs, bottom: Spacing.xs),
              child: Text(_doc.blocks[i].text.isEmpty ? '…' : _doc.blocks[i].text,
                  style: (level == 1 ? context.text.bodyLarge : context.text.bodyMedium)
                      ?.copyWith(color: colors.primary)),
            ),
          ),
      ]),
    );
  }

  // ---------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    final mathOn = StudyModules.isOn(StudyModule.math);
    return PopScope(
      onPopInvokedWithResult: (_, _) => _session.flush(),
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyB, control: true): () =>
              _toggle((r) => r.bold, (r, on) => r.copyStyle(bold: on)),
          const SingleActivator(LogicalKeyboardKey.keyI, control: true): () =>
              _toggle((r) => r.italic, (r, on) => r.copyStyle(italic: on)),
          const SingleActivator(LogicalKeyboardKey.keyU, control: true): () =>
              _toggle((r) => r.underline, (r, on) => r.copyStyle(underline: on)),
          const SingleActivator(LogicalKeyboardKey.keyF, control: true): () =>
              setState(() => _findOpen = true),
          const SingleActivator(LogicalKeyboardKey.keyZ, control: true, shift: true): _redo,
          const SingleActivator(LogicalKeyboardKey.keyY, control: true): _redo,
          const SingleActivator(LogicalKeyboardKey.keyK, control: true): () => _link(_atCursor()),
          const SingleActivator(LogicalKeyboardKey.equal, control: true, shift: true): () => _toggleScript('sup'),
          const SingleActivator(LogicalKeyboardKey.equal, control: true): () => _toggleScript('sub'),
          const SingleActivator(LogicalKeyboardKey.bracketRight, control: true): () =>
              _stepSize(_active, _atCursor(), 1),
          const SingleActivator(LogicalKeyboardKey.bracketLeft, control: true): () =>
              _stepSize(_active, _atCursor(), -1),
        },
        child: Scaffold(
          backgroundColor: context.colors.surfaceContainerLow,
          appBar: AppBar(
            title: GestureDetector(
              onTap: _rename,
              child: Text(displayTitle(_l10n, widget.note.title), overflow: TextOverflow.ellipsis),
            ),
            actions: [
              IconButton(
                tooltip: _l10n.docFind,
                icon: const Icon(Icons.find_replace),
                onPressed: () => setState(() => _findOpen = !_findOpen),
              ),
              PopupMenuButton<String>(
                tooltip: _l10n.expExport,
                icon: const Icon(Icons.ios_share),
                onSelected: _export,
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'pdf', child: _MenuRow(Icons.picture_as_pdf_outlined, 'PDF')),
                  const PopupMenuItem(value: 'docx', child: _MenuRow(Icons.description_outlined, 'Word (.docx)')),
                  const PopupMenuItem(value: 'md', child: _MenuRow(Icons.code, 'Markdown (.md)')),
                  PopupMenuItem(value: 'txt', child: _MenuRow(Icons.notes, _l10n.docPlainText)),
                  const PopupMenuDivider(),
                  PopupMenuItem(value: 'print', child: _MenuRow(Icons.print_outlined, _l10n.docPrint)),
                ],
              ),
              IconButton(
                tooltip: _l10n.docReview,
                icon: const Icon(Icons.rate_review_outlined),
                onPressed: _review,
              ),
              IconButton(
                tooltip: _l10n.docSettings,
                icon: const Icon(Icons.tune),
                onPressed: _docSettings,
              ),
            ],
          ),
          body: Column(
            children: [
              TextFieldTapRegion(
                child: ValueListenableBuilder<int>(
                  valueListenable: _selTick,
                  builder: (_, _, _) => _toolbar(mathOn),
                ),
              ),
              if (_findOpen) TextFieldTapRegion(child: _findBar()),
              Expanded(child: _page()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _page() {
    final colors = context.colors;
    final body = TextStyle(
      fontSize: _doc.fontSize,
      height: 1.5,
      color: colors.onSurface,
      fontFamily: textFontFamily(_doc.font),
    );
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      // Tocar debajo del último bloque escribe al final.
      onTap: () {
        final last = _doc.blocks.last;
        if (last.type.isText) {
          _focusBlock(last.id);
        } else {
          final p = DocBlock();
          _edit(() => _doc.blocks.add(p));
          _focusBlock(p.id, caret: 0);
        }
      },
      child: Scrollbar(
        controller: _scroll,
        child: SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.symmetric(vertical: Spacing.xl, horizontal: Spacing.md),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Material(
                color: colors.surface,
                elevation: Elevations.raised,
                borderRadius: Radii.mdAll,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Spacing.md, Spacing.xxl, Spacing.xxl, Spacing.xxxl * 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_doc.header.isNotEmpty) _headerFooter(_doc.header),
                      for (var i = 0; i < _doc.blocks.length; i++) _block(i, body),
                      if (_doc.footnotes.isNotEmpty) _footnotesList(),
                      if (_doc.footer.isNotEmpty) _headerFooter(_doc.footer),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _block(int i, TextStyle body) {
    final b = _doc.blocks[i];
    final colors = context.colors;
    final key = _keys.putIfAbsent(b.id, GlobalKey.new);
    final active = b.id == _activeId;
    final style = blockStyle(b, body, colors);
    final content = switch (b.type) {
      BlockType.divider => Padding(
          padding: const EdgeInsets.symmetric(vertical: Spacing.md),
          child: Divider(color: colors.outlineVariant, thickness: 1.5),
        ),
      BlockType.image => _imageBlock(b),
      BlockType.pageBreak => Padding(
          padding: const EdgeInsets.symmetric(vertical: Spacing.md),
          child: Row(children: [
            Expanded(child: Divider(color: colors.outline)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.sm),
              child: Text(_l10n.docPageBreak, style: context.text.labelMedium?.copyWith(color: colors.outline)),
            ),
            Expanded(child: Divider(color: colors.outline)),
          ]),
        ),
      BlockType.table => _TableBlock(
          block: b,
          style: body,
          onChanged: _changed,
          onStructure: (f) => _edit(f),
        ),
      BlockType.toc => _tocBlock(),
      BlockType.graph => GestureDetector(
          onTap: () => _editGraph(b),
          child: GraphView(spec: GraphSpec.fromJson(b.graph ?? const {}), height: 320),
        ),
      _ => _textBlock(b, i, style),
    };
    return KeyedSubtree(
      key: key,
      child: Padding(
        padding: EdgeInsets.only(
          top: switch (b.type) {
            BlockType.h1 => Spacing.lg,
            BlockType.h2 || BlockType.h3 => Spacing.md,
            _ => Spacing.xxs,
          },
          bottom: Spacing.xxs,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Asa del bloque: menú (mover, duplicar, borrar…).
            SizedBox(
              width: 32,
              child: AnimatedOpacity(
                opacity: active || !b.type.isText ? 1 : 0,
                duration: Motion.fast,
                child: Builder(
                  builder: (ctx) => IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    iconSize: 18,
                    tooltip: _l10n.docBlockMenu,
                    color: colors.outline,
                    icon: const Icon(Icons.drag_indicator),
                    onPressed: () {
                      final box = ctx.findRenderObject() as RenderBox;
                      _blockMenu(b, box.localToGlobal(Offset(0, box.size.height)));
                    },
                  ),
                ),
              ),
            ),
            Expanded(child: content),
          ],
        ),
      ),
    );
  }

  Widget _textBlock(DocBlock b, int i, TextStyle style) {
    final colors = context.colors;
    final c = _ctrl(b)..baseStyle = style;
    final field = TextField(
      controller: c,
      focusNode: _focusOf(b.id),
      maxLines: null,
      keyboardType: TextInputType.multiline,
      textAlign: switch (b.align) {
        BlockAlign.center => TextAlign.center,
        BlockAlign.right => TextAlign.right,
        BlockAlign.justify => TextAlign.justify,
        BlockAlign.left => TextAlign.left,
      },
      style: style,
      cursorColor: colors.primary,
      // Corrector ortográfico del sistema (Android/iOS).
      spellCheckConfiguration: Platform.isAndroid || Platform.isIOS ? const SpellCheckConfiguration() : null,
      decoration: InputDecoration.collapsed(
        hintText: i == 0 && _doc.blocks.length == 1 && b.text.isEmpty
            ? _l10n.docStartHint
            : (b.id == _activeId && b.text.isEmpty && b.type == BlockType.paragraph
                ? _l10n.docEmptyLineHint
                : null),
        hintStyle: style.copyWith(color: colors.outline),
      ),
    );
    final indent = b.indent * 28.0;
    Widget? lead;
    switch (b.type) {
      case BlockType.bullet:
        lead = Text(const ['•', '◦', '▪', '•', '◦'][b.indent], style: style);
      case BlockType.numbered:
        lead = Text('${_doc.numberOf(i)}.', style: style);
      case BlockType.todo:
        lead = SizedBox(
          height: (style.fontSize ?? 16) * (style.height ?? 1.5),
          child: Checkbox(
            value: b.checked,
            visualDensity: VisualDensity.compact,
            onChanged: (v) => _edit(() => b.checked = v ?? false),
          ),
        );
      default:
        lead = null;
    }
    Widget row = lead == null
        ? field
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 28, child: Align(alignment: Alignment.topCenter, child: lead)),
              Expanded(child: field),
            ],
          );
    if (b.type == BlockType.quote) {
      row = Container(
        padding: const EdgeInsets.only(left: Spacing.md),
        decoration: BoxDecoration(border: Border(left: BorderSide(color: colors.primary, width: 3))),
        child: row,
      );
    } else if (b.type == BlockType.code) {
      row = Container(
        padding: const EdgeInsets.all(Spacing.md),
        decoration: BoxDecoration(color: colors.surfaceContainerHighest, borderRadius: Radii.smAll),
        child: row,
      );
    }
    return Padding(padding: EdgeInsets.only(left: indent), child: row);
  }

  Widget _imageBlock(DocBlock b) {
    final path = b.image;
    return LayoutBuilder(
      builder: (context, box) => Align(
        alignment: Alignment.center,
        child: SizedBox(
          width: box.maxWidth * b.imageWidth,
          child: ClipRRect(
            borderRadius: Radii.smAll,
            child: path == null || !File(path).existsSync()
                ? Container(
                    height: 120,
                    color: context.colors.surfaceContainerHighest,
                    child: Icon(Icons.broken_image_outlined, color: context.colors.outline),
                  )
                : Image.file(File(path), fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- barras

  Widget _findBar() {
    return Material(
      color: context.colors.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.xs),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _findCtrl,
                autofocus: true,
                decoration: InputDecoration(
                  isDense: true,
                  prefixIcon: const Icon(Icons.search, size: 20),
                  hintText: _l10n.docFind,
                ),
                onChanged: (_) => _lastFound = null,
                onSubmitted: (_) => _findNext(),
              ),
            ),
            IconButton(tooltip: _l10n.docFindNext, icon: const Icon(Icons.arrow_downward), onPressed: _findNext),
            const SizedBox(width: Spacing.sm),
            Expanded(
              child: TextField(
                controller: _replaceCtrl,
                decoration: InputDecoration(isDense: true, hintText: _l10n.docReplaceWith),
              ),
            ),
            TextButton(onPressed: _replaceAll, child: Text(_l10n.docReplaceAll)),
            IconButton(
              tooltip: _l10n.commonClose,
              icon: const Icon(Icons.close),
              onPressed: () => setState(() => _findOpen = false),
            ),
          ],
        ),
      ),
    );
  }

  /// Formato del texto en el cursor (o al principio de la selección).
  TextRun _atCursor() {
    final b = _active;
    final sel = b != null && b.type.isText ? _ctrl(b).blockSelection : null;
    return b != null && sel != null && b.text.isNotEmpty
        ? runAt(b.runs, (sel.isCollapsed ? sel.baseOffset - 1 : sel.start).clamp(0, b.text.length - 1))
        : const TextRun(0, 0);
  }

  Widget _toolbar(bool mathOn) {
    final b = _active;
    final l = _l10n;
    final colors = context.colors;
    final at = _atCursor();
    final fontId = at.font ?? _doc.font;
    final size = _sizeAt(b, at);

    Widget btn(IconData icon, String tip, VoidCallback? onTap, {bool on = false}) => IconButton(
          tooltip: tip,
          isSelected: on,
          style: IconButton.styleFrom(
            backgroundColor: on ? colors.secondaryContainer : null,
            foregroundColor: on ? colors.onSecondaryContainer : null,
          ),
          icon: Icon(icon),
          onPressed: onTap,
        );
    Widget sep() => SizedBox(
        height: 28, child: VerticalDivider(width: Spacing.md, color: colors.outlineVariant));

    final typeLabel = switch (b?.type) {
      BlockType.h1 => l.docH1,
      BlockType.h2 => l.docH2,
      BlockType.h3 => l.docH3,
      BlockType.quote => l.docQuote,
      BlockType.code => l.docCode,
      _ => l.docNormal,
    };

    return Material(
      color: colors.surface,
      elevation: Elevations.bar,
      child: SizedBox(
        height: Sizes.editorToolbar,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Spacing.sm),
          children: [
            btn(Icons.undo, l.tbUndo, _past.isEmpty && _last == jsonEncode(_doc.toJson()) ? null : _undo),
            btn(Icons.redo, l.tbRedo, _future.isEmpty ? null : _redo),
            sep(),
            PopupMenuButton<BlockType>(
              tooltip: l.docStyle,
              onSelected: _setType,
              itemBuilder: (_) => [
                for (final (t, label, size) in [
                  (BlockType.paragraph, l.docNormal, 15.0),
                  (BlockType.h1, l.docH1, 24.0),
                  (BlockType.h2, l.docH2, 20.0),
                  (BlockType.h3, l.docH3, 17.0),
                  (BlockType.quote, l.docQuote, 15.0),
                  (BlockType.code, l.docCode, 14.0),
                ])
                  PopupMenuItem(
                    value: t,
                    child: Text(label,
                        style: TextStyle(
                          fontSize: size,
                          fontWeight: t.index >= 1 && t.index <= 3 ? FontWeight.w700 : null,
                          fontStyle: t == BlockType.quote ? FontStyle.italic : null,
                          fontFamily: t == BlockType.code ? 'SourceCodePro' : null,
                        )),
                  ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Spacing.sm),
                child: Row(children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 72),
                    child: Text(typeLabel, style: context.text.labelLarge),
                  ),
                  const Icon(Icons.arrow_drop_down),
                ]),
              ),
            ),
            sep(),
            // Fuente y tamaño.
            Tooltip(
              message: l.docFont,
              child: TextButton(
                onPressed: () => _pickFont(at),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 130),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(
                      child: Text(textFontLabel(fontId),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontFamily: textFontFamily(fontId), color: colors.onSurface)),
                    ),
                    Icon(Icons.arrow_drop_down, color: colors.onSurfaceVariant),
                  ]),
                ),
              ),
            ),
            btn(Icons.text_decrease, l.docSmaller, () => _stepSize(b, at, -1)),
            PopupMenuButton<double>(
              tooltip: l.docFontSize,
              onSelected: (v) => v < 0 ? _askSize(b, at) : _setSize(v),
              itemBuilder: (_) => [
                for (final v in kFontSizes) PopupMenuItem(value: v.toDouble(), height: 40, child: Text('${v.round()}')),
                PopupMenuItem(value: -1, child: Text(l.docFontSizeOther)),
              ],
              child: Container(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 36),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: Spacing.sm),
                decoration: BoxDecoration(border: Border.all(color: colors.outlineVariant), borderRadius: Radii.smAll),
                child: Text(size % 1 == 0 ? '${size.round()}' : size.toStringAsFixed(1), style: context.text.labelLarge),
              ),
            ),
            btn(Icons.text_increase, l.docBigger, () => _stepSize(b, at, 1)),
            sep(),
            btn(Icons.format_bold, l.textEditBold,
                () => _toggle((r) => r.bold, (r, on) => r.copyStyle(bold: on)), on: at.bold == true),
            btn(Icons.format_italic, l.textEditItalic,
                () => _toggle((r) => r.italic, (r, on) => r.copyStyle(italic: on)), on: at.italic == true),
            btn(Icons.format_underline, l.textEditUnderline,
                () => _toggle((r) => r.underline, (r, on) => r.copyStyle(underline: on)),
                on: at.underline == true),
            PopupMenuButton<String>(
              tooltip: l.docUnderlineStyle,
              icon: const Icon(Icons.arrow_drop_down),
              onSelected: (v) => _style((r) => v == 'single'
                  ? r.copyStyle(underline: true, clearUnderlineStyle: true)
                  : r.copyStyle(underline: true, underlineStyle: v)),
              itemBuilder: (_) => [
                for (final (v, style) in const [
                  ('single', TextDecorationStyle.solid),
                  ('double', TextDecorationStyle.double),
                  ('wavy', TextDecorationStyle.wavy),
                  ('dotted', TextDecorationStyle.dotted),
                  ('dashed', TextDecorationStyle.dashed),
                ])
                  CheckedPopupMenuItem(
                    value: v,
                    checked: at.underline == true && (at.underlineStyle ?? 'single') == v,
                    child: Text('Inklus',
                        style: TextStyle(
                            decoration: TextDecoration.underline, decorationStyle: style, decorationThickness: 1.6)),
                  ),
              ],
            ),
            btn(Icons.format_strikethrough, l.textEditStrike,
                () => _toggle((r) => r.strike, (r, on) => r.copyStyle(strike: on)), on: at.strike == true),
            btn(Icons.superscript, l.docSuperscript, () => _toggleScript('sup'), on: at.script == 'sup'),
            btn(Icons.subscript, l.docSubscript, () => _toggleScript('sub'), on: at.script == 'sub'),
            _ColorMenu(
              icon: Icons.format_color_text,
              tooltip: l.docTextColor,
              current: at.color,
              colors: kDefaultPalette,
              noneLabel: l.docAutoColor,
              moreLabel: l.docMoreColors,
              fallback: colors.onSurface,
              onPick: (c) => _style((r) => c == null ? r.copyStyle(clearColor: true) : r.copyStyle(color: c)),
            ),
            _ColorMenu(
              icon: Icons.border_color_outlined,
              tooltip: l.textEditHighlight,
              current: at.highlight,
              colors: kDocHighlights,
              noneLabel: l.textEditNoHighlight,
              moreLabel: l.docMoreColors,
              fallback: kDocHighlights.first,
              onPick: (c) =>
                  _style((r) => c == null ? r.copyStyle(clearHighlight: true) : r.copyStyle(highlight: c)),
            ),
            btn(
              Icons.format_paint_outlined,
              l.docFormatPainter,
              () => setState(() => _painter = _painter == null ? at : null),
              on: _painter != null,
            ),
            btn(Icons.format_clear, l.docClearFormat, _clearFormat),
            sep(),
            PopupMenuButton<BlockAlign>(
              tooltip: l.textEditAlign,
              icon: Icon(switch (b?.align) {
                BlockAlign.center => Icons.format_align_center,
                BlockAlign.right => Icons.format_align_right,
                BlockAlign.justify => Icons.format_align_justify,
                _ => Icons.format_align_left,
              }),
              onSelected: _setAlign,
              itemBuilder: (_) => [
                for (final (a, icon) in [
                  (BlockAlign.left, Icons.format_align_left),
                  (BlockAlign.center, Icons.format_align_center),
                  (BlockAlign.right, Icons.format_align_right),
                  (BlockAlign.justify, Icons.format_align_justify),
                ])
                  PopupMenuItem(value: a, child: Icon(icon)),
              ],
            ),
            PopupMenuButton<double>(
              tooltip: l.docLineSpacing,
              icon: const Icon(Icons.format_line_spacing),
              onSelected: (v) => _setLineHeight(v == 0 ? null : v),
              itemBuilder: (_) => [
                for (final v in const [1.0, 1.15, 1.5, 2.0, 2.5, 3.0])
                  CheckedPopupMenuItem(
                    value: v,
                    checked: b?.lineHeight == v,
                    child: Text(v.toString().replaceAll('.', ',').replaceAll(RegExp(r',0$'), '')),
                  ),
                PopupMenuItem(value: 0, child: Text(l.docLineSpacingDefault)),
              ],
            ),
            btn(Icons.format_list_bulleted, l.docBullets, () => _setType(BlockType.bullet),
                on: b?.type == BlockType.bullet),
            btn(Icons.format_list_numbered, l.docNumbered, () => _setType(BlockType.numbered),
                on: b?.type == BlockType.numbered),
            btn(Icons.checklist, l.docChecklist, () => _setType(BlockType.todo), on: b?.type == BlockType.todo),
            btn(Icons.format_indent_decrease, l.docOutdent, () => _indent(-1)),
            btn(Icons.format_indent_increase, l.docIndent, () => _indent(1)),
            sep(),
            btn(Icons.link, l.docLinkTitle, () => _link(at), on: at.link != null),
            btn(Icons.add_comment_outlined, l.docComment, () => _annotate(false, at), on: at.comment != null),
            btn(Icons.edit_note, l.docFootnote, () => _annotate(true, at), on: at.note != null),
            PopupMenuButton<String>(
              tooltip: l.docChangeCase,
              icon: const Icon(Icons.text_fields),
              onSelected: _changeCase,
              itemBuilder: (_) => [
                PopupMenuItem(value: 'sentence', child: Text(l.docCaseSentence)),
                PopupMenuItem(value: 'lower', child: Text(l.docCaseLower)),
                PopupMenuItem(value: 'upper', child: Text(l.docCaseUpper)),
                PopupMenuItem(value: 'title', child: Text(l.docCaseTitle)),
              ],
            ),
            PopupMenuButton<String>(
              tooltip: l.docInsert,
              icon: const Icon(Icons.add_box_outlined),
              onSelected: (v) => switch (v) {
                'image' => _insertImage(),
                'table' => _insert(DocBlock(type: BlockType.table)),
                'divider' => _insert(DocBlock(type: BlockType.divider)),
                'graph' => _insertGraph(),
                'break' => _insert(DocBlock(type: BlockType.pageBreak)),
                'toc' => _insert(DocBlock(type: BlockType.toc)),
                'symbol' => _insertSymbol(),
                'date' => _insertText(MaterialLocalizations.of(context).formatFullDate(DateTime.now())),
                _ => null,
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'image', child: _MenuRow(Icons.image_outlined, l.docInsertImage)),
                PopupMenuItem(value: 'table', child: _MenuRow(Icons.table_chart_outlined, l.docInsertTable)),
                PopupMenuItem(value: 'divider', child: _MenuRow(Icons.horizontal_rule, l.docInsertDivider)),
                if (mathOn)
                  PopupMenuItem(value: 'graph', child: _MenuRow(Icons.show_chart, l.graphInsert)),
                PopupMenuItem(value: 'break', child: _MenuRow(Icons.insert_page_break_outlined, l.docPageBreak)),
                PopupMenuItem(value: 'toc', child: _MenuRow(Icons.toc, l.docToc)),
                PopupMenuItem(value: 'symbol', child: _MenuRow(Icons.emoji_symbols, l.docInsertSymbol)),
                PopupMenuItem(value: 'date', child: _MenuRow(Icons.today_outlined, l.docInsertDate)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Resaltados del documento (los mismos tonos suaves que las cajas de texto).
const List<Color> kDocHighlights = [
  Color(0xFFFFF176),
  Color(0xFFA5D6A7),
  Color(0xFF90CAF9),
  Color(0xFFF48FB1),
  Color(0xFFFFCC80),
  Color(0xFFCE93D8),
];

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, size: 20),
        const SizedBox(width: Spacing.md),
        Text(label),
      ]);
}

/// Botón con menú de colores (texto o resaltado).
class _ColorMenu extends StatelessWidget {
  const _ColorMenu({
    required this.icon,
    required this.tooltip,
    required this.current,
    required this.colors,
    required this.noneLabel,
    required this.moreLabel,
    required this.fallback,
    required this.onPick,
  });

  final IconData icon;
  final String tooltip;
  final int? current;
  final List<Color> colors;
  final String noneLabel;
  final String moreLabel;

  /// Color de partida del selector RGB si no hay uno puesto.
  final Color fallback;
  final ValueChanged<int?> onPick;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      menuChildren: [
        Padding(
          padding: const EdgeInsets.all(Spacing.md),
          child: SizedBox(
            width: 6 * 40,
            child: Wrap(
              spacing: Spacing.sm,
              runSpacing: Spacing.sm,
              children: [
                for (final c in colors)
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => onPick(c.toARGB32()),
                    child: Container(
                      width: Sizes.swatch,
                      height: Sizes.swatch,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: current == c.toARGB32()
                              ? context.colors.primary
                              : context.colors.outlineVariant,
                          width: current == c.toARGB32() ? 3 : 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.palette_outlined),
          onPressed: () async {
            final c = await pickCustomColor(context, current != null ? Color(current!) : fallback);
            if (c != null) onPick(c.toARGB32());
          },
          child: Text(moreLabel),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.format_color_reset_outlined),
          onPressed: () => onPick(null),
          child: Text(noneLabel),
        ),
      ],
      builder: (context, menu, _) => IconButton(
        tooltip: tooltip,
        icon: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            Icon(icon),
            Positioned(
              bottom: 0,
              child: Container(
                width: 18,
                height: 3,
                color: current != null ? Color(current!) : Colors.transparent,
              ),
            ),
          ],
        ),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }
}

/// Tabla editable: la primera fila es la cabecera. Al tener el foco muestra
/// una barra para añadir o quitar filas y columnas.
class _TableBlock extends StatefulWidget {
  const _TableBlock({
    required this.block,
    required this.style,
    required this.onChanged,
    required this.onStructure,
  });

  final DocBlock block;
  final TextStyle style;
  final VoidCallback onChanged;
  final void Function(void Function()) onStructure;

  @override
  State<_TableBlock> createState() => _TableBlockState();
}

class _TableBlockState extends State<_TableBlock> {
  final _ctrls = <String, TextEditingController>{};
  bool _focused = false;

  List<List<String>> get _rows => widget.block.table!;

  TextEditingController _cell(int r, int c) {
    final key = '$r:$c';
    final ctrl = _ctrls[key];
    final text = _rows[r][c];
    if (ctrl != null) {
      if (ctrl.text != text) ctrl.text = text;
      return ctrl;
    }
    return _ctrls[key] = TextEditingController(text: text);
  }

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _structure(void Function() f) {
    widget.onStructure(f);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final cols = _rows.isEmpty ? 0 : _rows.first.length;
    final l = context.l10n;
    return Focus(
      onFocusChange: (f) => setState(() => _focused = f),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedSize(
            duration: Motion.fast,
            child: !_focused
                ? const SizedBox(width: double.infinity)
                : TextFieldTapRegion(
                    child: Wrap(spacing: Spacing.xs, children: [
                      ActionChip(
                        avatar: const Icon(Icons.add, size: 18),
                        label: Text(l.docTableAddRow),
                        onPressed: () => _structure(() => _rows.add(List.filled(cols, '', growable: true))),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.add, size: 18),
                        label: Text(l.docTableAddCol),
                        onPressed: () => _structure(() {
                          for (final r in _rows) {
                            r.add('');
                          }
                        }),
                      ),
                      if (_rows.length > 1)
                        ActionChip(
                          avatar: const Icon(Icons.remove, size: 18),
                          label: Text(l.docTableDelRow),
                          onPressed: () => _structure(() => _rows.removeLast()),
                        ),
                      if (cols > 1)
                        ActionChip(
                          avatar: const Icon(Icons.remove, size: 18),
                          label: Text(l.docTableDelCol),
                          onPressed: () => _structure(() {
                            for (final r in _rows) {
                              r.removeLast();
                            }
                          }),
                        ),
                    ]),
                  ),
          ),
          const SizedBox(height: Spacing.xs),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Table(
              defaultColumnWidth: const IntrinsicColumnWidth(flex: 1),
              border: TableBorder.all(color: colors.outlineVariant, borderRadius: Radii.smAll),
              children: [
                for (var r = 0; r < _rows.length; r++)
                  TableRow(
                    decoration: r == 0 ? BoxDecoration(color: colors.surfaceContainerHighest) : null,
                    children: [
                      for (var c = 0; c < cols; c++)
                        ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 120, maxWidth: 320),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: Spacing.xs),
                            child: TextField(
                              controller: _cell(r, c),
                              maxLines: null,
                              style: widget.style.copyWith(
                                fontWeight: r == 0 ? FontWeight.w700 : null,
                                fontSize: (widget.style.fontSize ?? 16) * 0.95,
                              ),
                              decoration: const InputDecoration.collapsed(hintText: ''),
                              onChanged: (v) {
                                _rows[r][c] = v;
                                widget.onChanged();
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
