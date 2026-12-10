// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../constants.dart';
import '../l10n/l10n.dart';
import '../logic/canvas_controller.dart';
import '../logic/palm_rejection.dart';
import '../logic/pen_buttons.dart';
import '../logic/stroke_engine.dart';
import '../models/stroke.dart';
import '../services/pen_service.dart';
import 'theme/inklus_colors.dart';
import 'theme/tokens.dart';
import 'widgets/dialogs.dart';
import 'widgets/page_scaffold.dart';

/// «Lápiz»: qué lápiz se ha detectado, probarlo, qué hace cada botón y cómo
/// se comporta la escritura. Es el único sitio con estos ajustes.
class PenScreen extends StatefulWidget {
  const PenScreen({super.key, this.canvas, this.service});

  /// Editor desde el que se abre (null = desde Configuración: los ajustes de
  /// escritura se cambian con una nota abierta).
  final CanvasController? canvas;
  final PenService? service;

  @override
  State<PenScreen> createState() => _PenScreenState();
}

class _PenScreenState extends State<PenScreen> {
  late final PenService _pen = widget.service ?? PenService.instance;

  // Mientras esta pantalla está delante, los botones se prueban: no tocan la nota.
  void _ignore(PenAction _) {}

  @override
  void initState() {
    super.initState();
    _pen.attach(_ignore);
  }

  @override
  void dispose() {
    if (_pen.isLearning) _pen.learn(null);
    _pen.detach(_ignore);
    super.dispose();
  }

  String _deviceName(AppLocalizations l) {
    final d = _pen.device;
    if (d == null) return l.penNone;
    return d.commercialName ?? (d.brand.isEmpty ? l.penGeneric : l.penOf(d.brand));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return InklusPage(
      title: l.penTitle,
      subtitle: l.penSubtitle,
      maxWidth: 820,
      slivers: [
        SliverToBoxAdapter(
          child: ListenableBuilder(
            listenable: Listenable.merge([_pen, widget.canvas]),
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionLabel(_deviceName(l)),
                SectionCard(children: [_PenTester(pen: _pen)]),
                for (final b in PenButton.values)
                  if (b == PenButton.primary || _pen.seen.contains(b)) ...[
                    SectionLabel(_buttonName(l, b)),
                    SectionCard(children: [
                      for (final g in PenGesture.values) _actionTile(l, b, g),
                    ]),
                  ],
                const SizedBox(height: Spacing.md),
                SectionCard(children: [
                  _pen.isLearning
                      ? SettingsTile(
                          icon: Icons.touch_app_outlined,
                          title: l.penLearning,
                          trailing: TextButton(onPressed: () => _pen.learn(null), child: Text(l.commonCancel)),
                        )
                      : SettingsTile(
                          icon: Icons.help_outline,
                          title: l.penTeach,
                          subtitle: l.penTeachHint,
                          onTap: _teach,
                        ),
                  SettingsTile(
                    icon: Icons.copy_outlined,
                    title: l.penDiagnostics,
                    subtitle: l.penDiagnosticsHint,
                    showChevron: false,
                    onTap: _copyDiagnostics,
                  ),
                  SettingsTile(
                    icon: Icons.restart_alt,
                    title: l.penReset,
                    showChevron: false,
                    onTap: _pen.resetAll,
                  ),
                ]),
                if (widget.canvas case final c?) ...[
                  SectionLabel(l.penWriting),
                  SectionCard(children: [
                    _switch(l.penFinger, c.fingerDrawingEnabled, c.setFingerDrawing, subtitle: l.penFingerHint),
                    _switch(l.menuScribbleErase, c.scribbleErase, c.setScribbleErase),
                    _switch(l.menuStrictPalm, c.strictPalmRejection, c.setStrictPalmRejection),
                    _switch(l.menuTwoFingerUndo, c.twoFingerUndo, c.setTwoFingerUndo),
                    _switch(l.penHaptics, c.hapticEnabled, c.setHapticEnabled),
                  ]),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _switch(String title, bool value, ValueChanged<bool> onChanged, {String? subtitle}) => SwitchListTile(
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle),
        value: value,
        onChanged: onChanged,
      );

  Widget _actionTile(AppLocalizations l, PenButton b, PenGesture g) {
    final value = _pen.actionsFor(b)[g];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              switch (g) {
                PenGesture.hold => l.penHold,
                PenGesture.click => l.penClick,
                PenGesture.doubleClick => l.penDouble,
              },
              style: context.text.titleMedium,
            ),
          ),
          const SizedBox(width: Spacing.md),
          SizedBox(
            width: 170,
            child: DropdownButton<PenAction>(
              value: value,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              items: [
                for (final a in g == PenGesture.hold ? kHoldActions : PenAction.values)
                  DropdownMenuItem(value: a, child: Text(_actionName(l, a), overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (a) => a == null ? null : _pen.setAction(b, g, a),
            ),
          ),
        ],
      ),
    );
  }

  /// Primero el botón principal; si ya funciona, el que falta.
  void _teach() =>
      _pen.learn(_pen.seen.contains(PenButton.primary) ? PenButton.secondary : PenButton.primary);

  Future<void> _copyDiagnostics() async {
    final d = _pen.device;
    final last = _pen.lastGesture;
    await Clipboard.setData(ClipboardData(
      text: [
        'Inklus $kAppVersion',
        'Device: ${d?.maker ?? '-'} ${d?.model ?? ''}',
        'Pen: ${d?.name ?? '-'} (${d?.vendorId ?? 0}:${d?.productId ?? 0})',
        'Buttons seen: ${_pen.seen.map((b) => b.name).join(', ')}',
        'Last key: ${_pen.lastKey ?? '-'}',
        'Last gesture: ${last == null ? '-' : '${last.button.name} ${last.gesture.name}'}',
      ].join('\n'),
    ));
    if (mounted) showSnack(context, context.l10n.penDiagnosticsCopied);
  }
}

String _buttonName(AppLocalizations l, PenButton b) => switch (b) {
      PenButton.primary => l.penButtonPrimary,
      PenButton.secondary => l.penButtonSecondary,
      PenButton.tail => l.penButtonTail,
    };

String _actionName(AppLocalizations l, PenAction a) => switch (a) {
      PenAction.none => l.penActNone,
      PenAction.eraser => l.toolEraser,
      PenAction.previousTool => l.penActPrevious,
      PenAction.nextPen => l.penActNextPen,
      PenAction.highlighter => l.popHighlighter,
      PenAction.lasso => l.toolLasso,
      PenAction.undo => l.tbUndo,
      PenAction.redo => l.tbRedo,
    };

/// Zona para probar el lápiz: pinta con la presión real y dice qué llega.
class _PenTester extends StatefulWidget {
  const _PenTester({required this.pen});

  final PenService pen;

  @override
  State<_PenTester> createState() => _PenTesterState();
}

class _PenTesterState extends State<_PenTester> {
  final List<List<StrokePoint>> _strokes = [];
  double _pressure = 0;
  bool _tail = false;

  void _onEvent(PointerEvent e, {bool start = false}) {
    final stylus = PalmRejection.isStylusKind(e.kind);
    if (stylus) widget.pen.pointerButtons(e.buttons);
    setState(() {
      _tail = e.kind == PointerDeviceKind.invertedStylus;
      _pressure = e is PointerHoverEvent || !stylus ? 0 : normalizedPressure(e);
      if (e is PointerHoverEvent) return;
      if (start) _strokes.add([]);
      if (_strokes.isNotEmpty) {
        _strokes.last.add(StrokePoint.fromOffset(e.localPosition, _pressure == 0 ? 0.5 : _pressure));
      }
      if (_strokes.length > 12) _strokes.removeAt(0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final held = widget.pen.decoder.held;
    final last = widget.pen.lastGesture;
    final status = [
      if (_tail) l.penTail,
      for (final b in held) _buttonName(l, b),
      if (held.isEmpty && last != null)
        '${_buttonName(l, last.button)}: ${switch (last.gesture) {
          PenGesture.doubleClick => l.penDouble,
          _ => l.penClick,
        }}',
      if (_pressure > 0) l.penPressure((_pressure * 100).round()),
    ];
    return SizedBox(
      height: 180,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerHover: _onEvent,
        onPointerDown: (e) => _onEvent(e, start: true),
        onPointerMove: _onEvent,
        // El gesto es de la prueba: la página no se desplaza mientras se pinta.
        child: RawGestureDetector(
          gestures: {
            EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
              EagerGestureRecognizer.new,
              (_) {},
            ),
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipRect(child: CustomPaint(painter: _TesterPainter(_strokes, context.colors.onSurface))),
              Padding(
                padding: const EdgeInsets.all(Spacing.lg),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Text(
                    status.isEmpty ? l.penTry : status.join(' · '),
                    style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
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

class _TesterPainter extends CustomPainter {
  const _TesterPainter(this.strokes, this.color);

  final List<List<StrokePoint>> strokes;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (final s in strokes) {
      canvas.drawPath(Path()..addPolygon(StrokeEngine.outlineForPoints(s, ToolType.pencil, 8), true), paint);
    }
  }

  @override
  bool shouldRepaint(_TesterPainter old) => true;
}
