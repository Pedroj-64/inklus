// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../logic/graph_plot.dart';
import '../../../models/graph_spec.dart';
import '../../theme/inklus_colors.dart';
import '../../theme/tokens.dart';
import 'graph_view.dart';

/// Abre el editor de gráficas a pantalla completa. Devuelve la gráfica
/// terminada, o null si se cancela. [initialText] precarga una expresión
/// (p. ej. la escritura reconocida de un lazo).
Future<GraphSpec?> showGraphEditor(BuildContext context, GraphSpec? spec, {String? initialText}) {
  final start = spec?.copy() ??
      GraphSpec(exprs: [GraphExpr(initialText ?? '', color: GraphSpec.palette.first)]);
  if (spec != null && initialText != null) {
    start.exprs.add(GraphExpr(initialText,
        color: GraphSpec.palette[start.exprs.length % GraphSpec.palette.length]));
  }
  return Navigator.of(context).push<GraphSpec>(MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => _GraphEditor(spec: start),
  ));
}

class _GraphEditor extends StatefulWidget {
  const _GraphEditor({required this.spec});
  final GraphSpec spec;

  @override
  State<_GraphEditor> createState() => _GraphEditorState();
}

class _GraphEditorState extends State<_GraphEditor> {
  late final GraphSpec _spec = widget.spec;
  final _ctrls = <TextEditingController>[];
  final _focus = <FocusNode>[];
  PlotResult? _plot;
  int _activeField = 0;

  @override
  void initState() {
    super.initState();
    if (_spec.exprs.isEmpty) _spec.exprs.add(GraphExpr('', color: GraphSpec.palette.first));
    for (final e in _spec.exprs) {
      _addField(e.text);
    }
    _replot();
  }

  void _addField(String text) {
    final i = _ctrls.length;
    _ctrls.add(TextEditingController(text: text));
    _focus.add(FocusNode()..addListener(() => _activeField = i));
  }

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    for (final f in _focus) {
      f.dispose();
    }
    super.dispose();
  }

  void _replot() => setState(() => _plot = plotGraph(_spec, samples: 420, grid: 80));

  void _addExpr() {
    if (_spec.exprs.length >= GraphSpec.maxExprs) return;
    _spec.exprs.add(GraphExpr('', color: GraphSpec.palette[_spec.exprs.length % GraphSpec.palette.length]));
    _addField('');
    _replot();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.last.requestFocus());
  }

  void _removeExpr(int i) {
    _spec.exprs.removeAt(i);
    _ctrls.removeAt(i).dispose();
    _focus.removeAt(i).dispose();
    if (_spec.exprs.isEmpty) {
      _spec.exprs.add(GraphExpr('', color: GraphSpec.palette.first));
      _addField('');
    }
    _replot();
  }

  /// Escribe [text] donde está el cursor del campo activo (teclado de
  /// símbolos). `()` deja el cursor dentro de los paréntesis.
  void _type(String text) {
    final i = _activeField.clamp(0, _ctrls.length - 1);
    final c = _ctrls[i];
    final sel = c.selection.isValid ? c.selection : TextSelection.collapsed(offset: c.text.length);
    final caret = text.endsWith('()') ? text.length - 1 : text.length;
    c.value = TextEditingValue(
      text: c.text.replaceRange(sel.start, sel.end, text),
      selection: TextSelection.collapsed(offset: sel.start + caret),
    );
    _spec.exprs[i].text = c.text;
    _focus[i].requestFocus();
    _replot();
  }

  void _zoom(double factor, [Offset? around]) {
    final cx = around?.dx ?? (_spec.xMin + _spec.xMax) / 2;
    final cy = around?.dy ?? (_spec.yMin + _spec.yMax) / 2;
    final w = ((_spec.xMax - _spec.xMin) * factor).clamp(1e-3, 1e6);
    final h = ((_spec.yMax - _spec.yMin) * factor).clamp(1e-3, 1e6);
    final fx = (cx - _spec.xMin) / (_spec.xMax - _spec.xMin);
    final fy = (cy - _spec.yMin) / (_spec.yMax - _spec.yMin);
    _spec
      ..xMin = cx - w * fx
      ..xMax = cx + w * (1 - fx)
      ..yMin = cy - h * fy
      ..yMax = cy + h * (1 - fy);
    _replot();
  }

  void _resetView(Size size) {
    final aspect = size.height / math.max(size.width, 1);
    _spec
      ..xMin = -10
      ..xMax = 10
      ..yMin = -10 * aspect
      ..yMax = 10 * aspect;
    _replot();
  }

  // Gestos sobre la gráfica: un dedo desplaza, pellizcar o rueda acerca.
  Offset? _lastFocal;
  double _lastScale = 1;

  Widget _preview() {
    return LayoutBuilder(builder: (context, box) {
      final size = box.biggest;
      Offset toWorld(Offset local) => Offset(
            _spec.xMin + local.dx / size.width * (_spec.xMax - _spec.xMin),
            _spec.yMax - local.dy / size.height * (_spec.yMax - _spec.yMin),
          );
      return Stack(
        children: [
          Listener(
            onPointerSignal: (e) {
              if (e is PointerScrollEvent) _zoom(e.scrollDelta.dy > 0 ? 1.15 : 1 / 1.15, toWorld(e.localPosition));
            },
            child: GestureDetector(
              onScaleStart: (d) {
                _lastFocal = d.localFocalPoint;
                _lastScale = 1;
              },
              onScaleUpdate: (d) {
                final last = _lastFocal;
                if (last == null) return;
                final dx = (d.localFocalPoint.dx - last.dx) / size.width * (_spec.xMax - _spec.xMin);
                final dy = (d.localFocalPoint.dy - last.dy) / size.height * (_spec.yMax - _spec.yMin);
                _spec
                  ..xMin -= dx
                  ..xMax -= dx
                  ..yMin += dy
                  ..yMax += dy;
                _lastFocal = d.localFocalPoint;
                if (d.scale != _lastScale) {
                  final f = _lastScale / d.scale;
                  _lastScale = d.scale;
                  _zoom(f, toWorld(d.localFocalPoint));
                } else {
                  _replot();
                }
              },
              child: CustomPaint(
                size: size,
                painter: GraphPainter(_spec, _plot!, GraphColors.of(context)),
              ),
            ),
          ),
          Positioned(
            right: Spacing.sm,
            bottom: Spacing.sm,
            child: Card(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                    tooltip: context.l10n.graphZoomIn,
                    icon: const Icon(Icons.add),
                    onPressed: () => _zoom(1 / 1.4)),
                IconButton(
                    tooltip: context.l10n.graphZoomOut,
                    icon: const Icon(Icons.remove),
                    onPressed: () => _zoom(1.4)),
                IconButton(
                    tooltip: context.l10n.graphResetView,
                    icon: const Icon(Icons.center_focus_strong_outlined),
                    onPressed: () => _resetView(size)),
                IconButton(
                  tooltip: context.l10n.graphGrid,
                  isSelected: _spec.grid,
                  icon: const Icon(Icons.grid_4x4),
                  onPressed: () {
                    _spec.grid = !_spec.grid;
                    _replot();
                  },
                ),
              ]),
            ),
          ),
        ],
      );
    });
  }

  Widget _panel() {
    final l = context.l10n;
    final plot = _plot!;
    return ListView(
      padding: const EdgeInsets.all(Spacing.lg),
      children: [
        for (var i = 0; i < _spec.exprs.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: Spacing.sm),
            child: Row(
              children: [
                PopupMenuButton<int>(
                  tooltip: l.graphColor,
                  onSelected: (c) {
                    _spec.exprs[i].color = c;
                    _replot();
                  },
                  itemBuilder: (_) => [
                    for (final c in GraphSpec.palette)
                      PopupMenuItem(value: c, child: CircleAvatar(radius: 12, backgroundColor: Color(c))),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.all(Spacing.sm),
                    child: CircleAvatar(radius: 10, backgroundColor: Color(_spec.exprs[i].color)),
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _ctrls[i],
                    focusNode: _focus[i],
                    autofocus: i == 0 && _ctrls[i].text.isEmpty,
                    style: const TextStyle(fontFamily: 'SourceCodePro', fontSize: 16),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: i == 0 ? 'y = x^2' : l.graphExprHint,
                      errorText: switch (i < plot.issues.length ? plot.issues[i] : null) {
                        PlotIssue.unreadable => l.graphUnreadable,
                        PlotIssue.threeD => l.graphNo3d,
                        null => null,
                      },
                    ),
                    onChanged: (v) {
                      _spec.exprs[i].text = v;
                      _replot();
                    },
                  ),
                ),
                IconButton(
                  tooltip: l.commonDelete,
                  icon: const Icon(Icons.close),
                  onPressed: () => _removeExpr(i),
                ),
              ],
            ),
          ),
        if (_spec.exprs.length < GraphSpec.maxExprs)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(onPressed: _addExpr, icon: const Icon(Icons.add), label: Text(l.graphAddExpr)),
          ),
        const SizedBox(height: Spacing.sm),
        Wrap(
          spacing: Spacing.xs,
          runSpacing: Spacing.xs,
          children: [
            for (final (label, insert) in const [
              ('x', 'x'),
              ('y', 'y'),
              ('xⁿ', '^'),
              ('√', 'sqrt()'),
              ('π', 'pi'),
              ('( )', '()'),
              ('sin', 'sin()'),
              ('cos', 'cos()'),
              ('tan', 'tan()'),
              ('ln', 'ln()'),
              ('log', 'log()'),
              ('|x|', 'abs()'),
              ('eˣ', 'exp()'),
              ('≤', '<='),
              ('≥', '>='),
              ('=', '='),
            ])
              ActionChip(
                label: Text(label, style: const TextStyle(fontFamily: 'SourceCodePro')),
                onPressed: () => _type(insert),
              ),
          ],
        ),
        if (plot.parameters.isNotEmpty) ...[
          const SizedBox(height: Spacing.lg),
          Text(l.graphParameters, style: context.text.titleSmall),
          for (final p in plot.parameters)
            Row(
              children: [
                SizedBox(
                  width: 96,
                  child: Text('$p = ${(_spec.params[p] ?? 1).toStringAsFixed(2)}',
                      style: const TextStyle(fontFamily: 'SourceCodePro')),
                ),
                Expanded(
                  child: Slider(
                    min: -10,
                    max: 10,
                    value: (_spec.params[p] ?? 1).clamp(-10, 10),
                    onChanged: (v) {
                      _spec.params[p] = (v * 20).roundToDouble() / 20;
                      _replot();
                    },
                  ),
                ),
              ],
            ),
        ],
        const SizedBox(height: Spacing.lg),
        Text(l.graphHelp, style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.compact;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.graphTitle),
        actions: [
          FilledButton(
            onPressed: () {
              _spec.exprs.removeWhere((e) => e.text.trim().isEmpty);
              _spec.params.removeWhere((k, _) => !_plot!.parameters.contains(k));
              Navigator.pop(context, _spec.exprs.isEmpty ? null : _spec);
            },
            child: Text(l.graphDone),
          ),
          const SizedBox(width: Spacing.md),
        ],
      ),
      body: wide
          ? Row(children: [
              Expanded(flex: 3, child: _preview()),
              VerticalDivider(width: 1, color: context.colors.outlineVariant),
              SizedBox(width: 380, child: _panel()),
            ])
          : Column(children: [
              SizedBox(height: MediaQuery.sizeOf(context).height * 0.4, child: _preview()),
              Divider(height: 1, color: context.colors.outlineVariant),
              Expanded(child: _panel()),
            ]),
    );
  }
}
