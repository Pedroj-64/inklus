// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../logic/math_sheet.dart';
import '../../../models/graph_spec.dart';
import '../../../models/id.dart';
import '../../../models/note.dart';
import '../../theme/inklus_colors.dart';
import '../../theme/tokens.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/notebook_covers.dart' show displayTitle;
import '../study_session.dart';
import 'graph_editor.dart';
import 'graph_view.dart';

/// Resultado de una línea tal como se muestra ("= 14", "x = 2", error…).
String mathResultText(AppLocalizations l, MathLineResult r) => switch (r.kind) {
      MathLineKind.value || MathLineKind.expression => '= ${r.text}',
      MathLineKind.assignment || MathLineKind.function => '${r.name} = ${r.text}',
      MathLineKind.truth => r.text == 'true' ? '✓ ${l.mathTrue}' : '✗ ${l.mathFalse}',
      MathLineKind.error => switch (r.error!) {
          MathError.parse => l.mathErrParse,
          MathError.unsupported => l.mathErrUnsupported,
          MathError.noClosedForm => l.mathErrNoClosedForm,
          MathError.undefined => l.mathErrUndefined,
          MathError.tooManyUnknowns => l.mathErrUnknowns,
          MathError.noSolution => l.mathErrNoSolution,
          MathError.identity => l.mathErrIdentity,
        },
      _ => r.text,
    };

/// Hoja matemática: una operación por línea, con el resultado debajo. Las
/// líneas ven lo definido en las anteriores (variables y funciones).
class MathSheetScreen extends StatefulWidget {
  const MathSheetScreen({super.key, required this.note, required this.notebookId});
  final Note note;
  final String notebookId;

  @override
  State<MathSheetScreen> createState() => _MathSheetScreenState();
}

class _Line {
  _Line(this.id, String text, this.graph) : ctrl = TextEditingController(text: text);
  final String id;
  final TextEditingController ctrl;
  final focus = FocusNode();
  GraphSpec? graph;

  Map<String, dynamic> toJson() => {'id': id, 't': ctrl.text, if (graph != null) 'g': graph!.toJson()};

  void dispose() {
    ctrl.dispose();
    focus.dispose();
  }
}

class _MathSheetScreenState extends State<MathSheetScreen> {
  late final StudyNoteSession _session;
  final _lines = <_Line>[];
  var _results = <MathLineResult>[];
  final _engine = MathSheetEngine();
  Timer? _recalc;
  int _active = 0;

  AppLocalizations get _l10n => context.l10n;

  @override
  void initState() {
    super.initState();
    for (final l in Note.mathLines(widget.note.body)) {
      final g = l['g'];
      _lines.add(_newLine('${l['t']}', id: l['id'] as String?, graph: g is Map<String, dynamic> ? GraphSpec.fromJson(g) : null));
    }
    if (_lines.isEmpty) _lines.add(_newLine(''));
    _session = StudyNoteSession(widget.note, widget.notebookId)
      ..beforeSave = () {
        widget.note.body = {'lines': [for (final l in _lines) l.toJson()]};
      }
      ..onSaveError = () {
        if (mounted) showSnack(context, _l10n.saveFailed);
      };
    _results = _engine.run([for (final l in _lines) l.ctrl.text]);
  }

  @override
  void dispose() {
    _recalc?.cancel();
    unawaited(_session.close());
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  _Line _newLine(String text, {String? id, GraphSpec? graph}) {
    final l = _Line(id ?? newId('m'), text, graph);
    l.ctrl.addListener(_onEdit);
    l.focus.addListener(() {
      if (l.focus.hasFocus) _active = _lines.indexOf(l);
    });
    l.focus.onKeyEvent = (_, e) {
      // Retroceso en una línea vacía: se borra y se sigue en la anterior.
      if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.backspace && l.ctrl.text.isEmpty && _lines.length > 1) {
        final i = _lines.indexOf(l);
        _remove(i);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    };
    return l;
  }

  String _lastTexts = '';

  void _onEdit() {
    final now = _lines.map((l) => l.ctrl.text).join('\n');
    if (now == _lastTexts) return;
    _lastTexts = now;
    _session.changed();
    _recalc?.cancel();
    _recalc = Timer(const Duration(milliseconds: 180), _recompute);
  }

  void _recompute() {
    if (!mounted) return;
    setState(() => _results = _engine.run([for (final l in _lines) l.ctrl.text]));
  }

  void _insertAfter(int i, [String text = '']) {
    final l = _newLine(text);
    setState(() => _lines.insert(i + 1, l));
    _session.changed();
    _recompute();
    WidgetsBinding.instance.addPostFrameCallback((_) => l.focus.requestFocus());
  }

  void _remove(int i) {
    if (_lines.length == 1) {
      _lines.first.ctrl.clear();
      return;
    }
    final l = _lines.removeAt(i);
    setState(() {});
    l.dispose();
    _session.changed();
    _recompute();
    final prev = _lines[(i - 1).clamp(0, _lines.length - 1)];
    prev.focus.requestFocus();
    prev.ctrl.selection = TextSelection.collapsed(offset: prev.ctrl.text.length);
  }

  /// Escribe [text] en el cursor de la línea activa; `|` marca dónde queda
  /// el cursor ("sqrt(|)").
  void _type(String text) {
    final l = _lines[_active.clamp(0, _lines.length - 1)];
    final sel = l.ctrl.selection;
    final value = l.ctrl.text;
    final start = sel.isValid ? sel.start : value.length, end = sel.isValid ? sel.end : value.length;
    final caret = text.indexOf('|');
    final clean = text.replaceAll('|', '');
    l.ctrl.value = TextEditingValue(
      text: value.replaceRange(start, end, clean),
      selection: TextSelection.collapsed(offset: start + (caret < 0 ? clean.length : caret)),
    );
    l.focus.requestFocus();
  }

  Future<void> _rename() async {
    final name = await showTextPrompt(context, title: _l10n.noteRenameTitle, initialValue: widget.note.title);
    if (name == null || name.trim().isEmpty) return;
    setState(() => widget.note.title = name.trim());
    _session.changed();
  }

  String _resultText(MathLineResult r) => mathResultText(_l10n, r);

  /// Texto para graficar la línea [i] (null si no tiene variable).
  String? _graphText(int i) {
    final r = _results[i];
    final raw = MathSheetEngine.prepare(_lines[i].ctrl.text);
    if (r.kind == MathLineKind.function) return raw;
    if (r.kind == MathLineKind.expression && r.text.contains('x')) return 'y = ${r.text.replaceAll(' + C', '')}';
    if (r.kind == MathLineKind.solutions || r.kind == MathLineKind.error) {
      return raw.contains('x') && !raw.contains('(') ? raw : null;
    }
    return null;
  }

  Future<void> _graph(int i) async {
    final l = _lines[i];
    final spec = await showGraphEditor(context, l.graph, initialText: l.graph == null ? _graphText(i) : null);
    if (spec == null || !mounted) return;
    setState(() => l.graph = spec);
    _session.changed();
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    showSnack(context, _l10n.mathCopied);
  }

  void _copyAll() {
    final b = StringBuffer();
    for (var i = 0; i < _lines.length; i++) {
      final t = _lines[i].ctrl.text.trim();
      if (t.isEmpty) continue;
      b.writeln(t);
      final r = _results[i];
      if (r.kind != MathLineKind.comment && r.kind != MathLineKind.empty) b.writeln('    ${_resultText(r)}');
    }
    _copy(b.toString());
  }

  void _help() {
    final l = _l10n;
    final groups = <(String, List<String>)>[
      (l.mathExBasic, ['2 + 3·4', '1/3 + 1/6', '2^100', '25!', '15% * 80', 'sqrt(50)', 'sin(pi/6)']),
      (l.mathExAlgebra, ['2x + 3 = 11', 'x^2 - 5x + 6 = 0', 'resolver(x + y = 10, x - y = 2)', 'expandir((x + 2)^3)', 'factorizar(x^3 - x)']),
      (l.mathExFunctions, ['a = 5', 'f(x) = x^2 + a', 'f(3)', "f'(x)"]),
      (l.mathExCalculus, ['derivar(x^3·sin(x))', 'integrar(x·e^x)', 'int(x^2, 0, 3)', 'lim(sin(x)/x, 0)', 'sum(k, 1, 100, k^2)']),
    ];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Spacing.lg, 0, Spacing.lg, Spacing.lg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.mathHelpTitle, style: context.text.titleLarge),
            const SizedBox(height: Spacing.sm),
            Text(l.mathHelpBody, style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
            for (final (title, examples) in groups) ...[
              const SizedBox(height: Spacing.lg),
              Text(title, style: context.text.titleSmall),
              const SizedBox(height: Spacing.sm),
              Wrap(spacing: Spacing.sm, runSpacing: Spacing.sm, children: [
                for (final e in examples)
                  ActionChip(
                    label: Text(e, style: const TextStyle(fontFamily: 'SourceCodePro')),
                    onPressed: () {
                      Navigator.pop(context);
                      final last = _lines.length - 1;
                      if (_lines[last].ctrl.text.trim().isEmpty) {
                        _lines[last].ctrl.text = e;
                      } else {
                        _insertAfter(last, e);
                      }
                    },
                  ),
              ]),
            ],
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = _l10n;
    return PopScope(
      onPopInvokedWithResult: (_, _) => _session.flush(),
      child: Scaffold(
        backgroundColor: context.colors.surface,
        appBar: AppBar(
          title: GestureDetector(
            onTap: _rename,
            child: Text(displayTitle(l, widget.note.title), overflow: TextOverflow.ellipsis),
          ),
          actions: [
            IconButton(tooltip: l.mathHelpTitle, icon: const Icon(Icons.help_outline), onPressed: _help),
            IconButton(tooltip: l.mathCopyAll, icon: const Icon(Icons.copy_all_outlined), onPressed: _copyAll),
          ],
        ),
        body: Column(children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: Spacing.lg),
              itemCount: _lines.length,
              itemBuilder: (context, i) => Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: _row(i),
                ),
              ),
            ),
          ),
          _keypad(),
        ]),
      ),
    );
  }

  Widget _row(int i) {
    final colors = context.colors;
    final line = _lines[i];
    final r = i < _results.length ? _results[i] : const MathLineResult(MathLineKind.empty);
    final comment = r.kind == MathLineKind.comment;
    final error = r.kind == MathLineKind.error;
    final showResult = r.kind != MathLineKind.empty && !comment;
    final mono = TextStyle(fontFamily: 'SourceCodePro', fontSize: 18, color: colors.onSurface);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.xs),
      child: Material(
        color: comment ? colors.surface.withValues(alpha: 0) : colors.surfaceContainerLow,
        borderRadius: Radii.mdAll,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.md, Spacing.xs, Spacing.xs, Spacing.sm),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              SizedBox(
                width: 28,
                child: Text('${i + 1}', style: context.text.labelMedium?.copyWith(color: colors.outline)),
              ),
              Expanded(
                child: TextField(
                  controller: line.ctrl,
                  focusNode: line.focus,
                  style: comment ? context.text.titleMedium?.copyWith(color: colors.onSurfaceVariant) : mono,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    hintText: i == 0 && _lines.length == 1 ? _l10n.mathLineHint : null,
                  ),
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _insertAfter(i),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: _l10n.commonMore,
                icon: Icon(Icons.more_vert, color: colors.onSurfaceVariant),
                onSelected: (v) => switch (v) {
                  'graph' => _graph(i),
                  'nograph' => setState(() {
                      line.graph = null;
                      _session.changed();
                    }),
                  'below' => _insertAfter(i),
                  _ => _remove(i),
                },
                itemBuilder: (_) => [
                  if (line.graph != null || _graphText(i) != null)
                    PopupMenuItem(value: 'graph', child: Text(_l10n.mathGraph)),
                  if (line.graph != null) PopupMenuItem(value: 'nograph', child: Text(_l10n.mathRemoveGraph)),
                  PopupMenuItem(value: 'below', child: Text(_l10n.mathLineBelow)),
                  PopupMenuItem(value: 'delete', child: Text(_l10n.commonDelete)),
                ],
              ),
            ]),
            if (showResult)
              Padding(
                padding: const EdgeInsets.only(left: 28, right: Spacing.md),
                child: InkWell(
                  borderRadius: Radii.smAll,
                  onTap: error ? null : () => _copy(r.text),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SelectableText(
                        _resultText(r),
                        style: error
                            ? context.text.bodyMedium?.copyWith(color: colors.error)
                            : mono.copyWith(color: colors.primary, fontWeight: FontWeight.w600),
                      ),
                      if (r.approx != null)
                        Text('≈ ${r.approx}', style: mono.copyWith(fontSize: 14, color: colors.onSurfaceVariant)),
                      if (r.numericRange)
                        Text(_l10n.mathNumericRange, style: context.text.labelMedium?.copyWith(color: colors.onSurfaceVariant)),
                    ]),
                  ),
                ),
              ),
            if (line.graph != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(28, Spacing.sm, Spacing.md, 0),
                child: GestureDetector(onTap: () => _graph(i), child: GraphView(spec: line.graph!, height: 260)),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _keypad() {
    final colors = context.colors;
    const keys = <(String, String)>[
      ('+', '+'), ('−', '-'), ('×', '·'), ('÷', '/'), ('xⁿ', '^'), ('x²', '^2'), ('√', 'sqrt(|)'), ('(', '('),
      (')', ')'), ('=', ' = '), ('x', 'x'), ('y', 'y'), ('π', 'π'), ('e', 'e'), ('!', '!'), ('%', '%'),
      ('sin', 'sin(|)'), ('cos', 'cos(|)'), ('tan', 'tan(|)'), ('ln', 'ln(|)'), ('log', 'log(|)'), ('|x|', 'abs(|)'),
      ('d/dx', 'derivar(|)'), ('∫', 'integrar(|)'), ('∫ₐᵇ', 'int(|, 0, 1)'), ('lim', 'lim(|, 0)'), ('Σ', 'sum(k, 1, 10, |)'),
      ('resolver', 'resolver(|)'), ('factorizar', 'factorizar(|)'), ('expandir', 'expandir(|)'),
    ];
    return Material(
      color: colors.surfaceContainer,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: Spacing.xs),
            children: [
              for (final (label, insert) in keys)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Spacing.xxs),
                  // Que el teclado no le quite el foco a la línea.
                  child: ExcludeFocus(
                    child: TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(Sizes.minTouch, Sizes.minTouch),
                      backgroundColor: colors.surface,
                      shape: const RoundedRectangleBorder(borderRadius: Radii.smAll),
                    ),
                    onPressed: () => _type(insert),
                    child: Text(label, style: context.text.titleMedium?.copyWith(color: colors.onSurface)),
                  ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
