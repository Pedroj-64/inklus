// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants.dart';
import '../models/document.dart';
import '../models/id.dart';
import '../models/flashcard.dart';
import '../models/note.dart';
import '../models/image_item.dart';
import '../models/page.dart';
import '../models/stroke.dart';
import '../models/template.dart';
import '../models/text_item.dart';
import '../services/error_log.dart';
import '../services/pdf_import_service.dart';
import '../services/storage_service.dart';
import '../utils/geometry_utils.dart';
import 'bucket_fill.dart';
import 'eraser.dart';
import 'lasso.dart';
import 'ruler.dart';
import 'scribble.dart';
import 'shape_detector.dart';
import 'stroke_engine.dart';
import 'undo_stack.dart';

part 'canvas_layers.dart';
part 'canvas_selection.dart';
part 'canvas_view.dart';

/// Controlador central del lienzo.
///
/// Gestiona: documento actual, herramienta/color/grosor, transformación
/// (zoom/pan), trazo en progreso, selección de imágenes y deshacer/rehacer.
/// Todo el estado mutable vive aquí y las vistas se suscriben con
/// `ListenableBuilder`. Las coordenadas de los trazos son de "mundo"
/// (independientes del zoom); la transformación solo afecta a la vista.
/// Estado y utilidades que comparten las partes del controlador
/// ([_CanvasLayers], [_CanvasView], [_CanvasSelection]); lo implementa
/// [CanvasController].
abstract class _CanvasCore extends ChangeNotifier {
  Page get page;
  Size get sheetSize;
  UndoStack get _undoStack;
  ToolType get _tool;
  set _tool(ToolType value);
  set _selectedImageId(String? value);
  VoidCallback? get _onLayerBlocked;

  // De [_CanvasLayers].
  int get _activeLayerIndex;
  bool _isLayerLocked(int layerIndex);
  bool _isLayerVisible(int layerIndex);

  // De [_CanvasView].
  double get _scale;

  // Desplazamiento continuo entre hojas fijas (implementado en
  // [CanvasController]).
  ({Page page, double dy})? _neighbor(int delta);
  void _enterNeighborPage(int delta);
  bool get continuousScroll;

  /// Cambio real del contenido: repinta y agenda guardado.
  void _touch();

  /// Cambio en vivo (arrastre): solo repinta; se guarda al confirmar.
  void _touchLive();
  void _notifyToolContext();
  void _notifyBottomBarContext();
}

/// Avisos del lienzo que la UI traduce y muestra.
enum ControllerNotice { stylusDetected, pageDeleted }

class CanvasController extends _CanvasCore
    with _CanvasLayers, _CanvasView, _CanvasSelection {
  final StorageService _storage;

  // ignore: prefer_final_fields (se reemplaza al restaurar desde la nube)
  Note _note;
  String _notebookId;
  int _pageIndex = 0;

  // ---- Herramientas ----
  @override
  ToolType _tool = ToolType.pen;
  Color _color = kDefaultStrokeColor;
  final Map<ToolType, double> _toolSizes = Map.of(kDefaultToolSizes);
  bool _fingerDrawingEnabled = true;
  ShapeMode _shapeMode = ShapeMode.hold;

  // ---- Ajustes de presión / streamline por herramienta ----
  final Map<ToolType, double> _thinning = Map.of(kDefaultThinning);

  /// Sensibilidad del lápiz por herramienta (-1 firme … 0 lineal … 1 suave).
  final Map<ToolType, double> _pressureCurve = {};
  final Map<ToolType, double> _smoothing = Map.of(kDefaultSmoothing);
  final Map<ToolType, double> _streamline = Map.of(kDefaultStreamline);

  // ---- Trazo en progreso ----
  // El trazo activo comparte esta lista mutable: añadir un punto es O(1)
  // (antes se copiaba la lista entera en cada evento → O(n²) por trazo).
  List<StrokePoint> _activePoints = [];
  Stroke? _activeStroke;
  List<Offset> _activeEraserPath = [];
  bool _isDrawing = false;

  // ---- Selección de imágenes ----
  @override
  String? _selectedImageId;

  // ---- Guías magnéticas (snap) ----
  List<double> _snapVerticalGuides = [];
  List<double> _snapHorizontalGuides = [];
  List<double> get snapVerticalGuides => _snapVerticalGuides;
  List<double> get snapHorizontalGuides => _snapHorizontalGuides;

  void setSnapGuides(List<double> vertical, List<double> horizontal) {
    _snapVerticalGuides = vertical;
    _snapHorizontalGuides = horizontal;
    notifyListeners();
  }

  void clearSnapGuides() {
    _snapVerticalGuides = [];
    _snapHorizontalGuides = [];
  }

  // ---- Regla virtual ----
  bool _rulerEnabled = false;
  RulerType _rulerType = RulerType.straight;
  Offset _rulerCenter = Offset.zero;
  double _rulerAngle = 0; // radianes

  /// Borde/arco al que se engancha el trazo en curso (null = trazo libre).
  RulerSnap? _rulerSnap;

  // ---- Lupa ----
  bool _magnifierEnabled = false;
  Offset _magnifierPosition = Offset.zero;
  double _magnifierZoom = kMagnifierDefaultZoom;

  /// Historial de deshacer **por página**: cambiar de página (a mano o al
  /// desplazarse de forma continua) ya no pierde lo que se podía deshacer.
  final Map<String, UndoStack> _undoStacks = {};
  @override
  UndoStack get _undoStack =>
      _undoStacks.putIfAbsent(page.id, () => UndoStack(maxDepth: kMaxUndoDepth));

  // ---- Notificadores granulares ----
  // Permiten que la barra del editor y sus popovers solo se reconstruyan cuando
  // cambia lo que realmente les importa, en vez de en cada trazo.
  /// Cambia cuando: tool, rulerEnabled, magnifierEnabled.
  final ValueNotifier<int> _toolContextNotifier = ValueNotifier<int>(0);
  ValueListenable<int> get toolContextNotifier => _toolContextNotifier;

  /// Cambia cuando: tool, color, toolSize, shapeDetection, fingerDrawing,
  /// selectedStrokes, hasClipboard.
  final ValueNotifier<int> _bottomBarContextNotifier = ValueNotifier<int>(0);
  ValueListenable<int> get bottomBarContextNotifier => _bottomBarContextNotifier;

  int _toolContextVersion = 0;
  int _bottomBarContextVersion = 0;

  /// Notifica solo a los listeners del tool rail.
  @override
  void _notifyToolContext() {
    _toolContextNotifier.value = ++_toolContextVersion;
  }

  /// Notifica solo a los listeners de la bottom bar.
  @override
  void _notifyBottomBarContext() {
    _bottomBarContextNotifier.value = ++_bottomBarContextVersion;
  }

  int? _lastToolKey;
  int? _lastBottomBarKey;

  /// Además de avisar a los listeners generales, avisa a los notificadores
  /// granulares **solo si cambió lo que ellos muestran**. Así el tool rail y
  /// la bottom bar se mantienen correctos sin que la pantalla entera tenga
  /// que reconstruirse en cada punto del trazo.
  @override
  void notifyListeners() {
    final toolKey = Object.hash(_tool, _rulerEnabled, _rulerType, _magnifierEnabled);
    if (toolKey != _lastToolKey) {
      _lastToolKey = toolKey;
      _notifyToolContext();
    }
    final bottomKey = Object.hash(
      _tool,
      _color,
      toolSize,
      _shapeMode,
      _fingerDrawingEnabled,
      selectionCount,
      hasClipboard,
    );
    if (bottomKey != _lastBottomBarKey) {
      _lastBottomBarKey = bottomKey;
      _notifyBottomBarContext();
    }
    super.notifyListeners();
  }

  /// Versión del contenido (trazos/imágenes/plantilla). La capa confirmada
  /// del lienzo la usa para saber cuándo debe repintar de verdad.
  int _contentVersion = 0;
  int get contentVersion => _contentVersion;

  /// Modo presentación / pizarra: oculta todas las barras.
  bool _presentationMode = false;
  bool get presentationMode => _presentationMode;

  /// Háptica habilitada (vibración sutil al escribir).
  bool _hapticEnabled = true;
  bool get hapticEnabled => _hapticEnabled;

  /// Callback opcional invocado en cada guardado automático. La UI lo usa
  /// para replicar el Note en Google Drive cuando hay sesión.
  Future<void> Function(Note note)? onRemoteSync;

  /// Callback invocado cuando se intenta editar en una capa bloqueada.
  @override
  VoidCallback? _onLayerBlocked;

  /// Registra el callback de capa bloqueada.
  set onLayerBlocked(VoidCallback? cb) => _onLayerBlocked = cb;

  Timer? _saveTimer;

  CanvasController(this._storage, {Note? initial, String? notebookId})
      : _note = initial ?? Note.newBlank(),
        _notebookId = notebookId ?? '' {
    _loadInputPrefs();
  }

  /// Espera tras el último cambio antes de guardar en disco. Es corta a
  /// propósito: antes era configurable (hasta 30 min) y, como cada trazo
  /// reinicia la espera, un cierre inesperado podía perder minutos de trabajo.
  Duration get autosaveDebounce => kSaveDebounce;

  /// Acota el desplazamiento de una **hoja fija** (centrada en el origen del
  /// mundo) para que no se pierda de vista: si la hoja en pantalla es mayor
  /// que el viewport, sus bordes no pueden entrar más de [margin] px; si es
  /// menor, se mueve libremente pero sin salir del viewport.
  @visibleForTesting
  static Offset clampSheetTranslate(
    Offset translate,
    double scale,
    Size sheet,
    Size viewport, {
    double margin = 48,
  }) =>
      clampToWorldRect(
        translate,
        scale,
        Rect.fromCenter(center: Offset.zero, width: sheet.width, height: sheet.height),
        viewport,
        margin: margin,
      );

  /// Como [clampSheetTranslate] para cualquier rectángulo del mundo (la hoja
  /// actual más sus vecinas en el desplazamiento continuo).
  static Offset clampToWorldRect(
    Offset translate,
    double scale,
    Rect world,
    Size viewport, {
    double margin = 48,
  }) {
    double axis(double t, double lo, double hi, double viewLen) {
      final a = margin - lo * scale; // borde inicial en el margen
      final b = viewLen - margin - hi * scale; // borde final en el margen
      return t.clamp(min(a, b), max(a, b));
    }

    return Offset(
      axis(translate.dx, world.left, world.right, viewport.width),
      axis(translate.dy, world.top, world.bottom, viewport.height),
    );
  }

  // ------------------------------------------------------------------
  // Desplazamiento continuo entre hojas fijas
  // ------------------------------------------------------------------

  /// Separación (mundo) entre hojas apiladas.
  static const double pageGap = 48;

  static const _prefContinuousScroll = 'continuous_scroll';
  bool _continuousScroll = true;

  /// Las hojas fijas se apilan en vertical y se pasa de una a otra
  /// desplazándose (como GoodNotes/Notability). Se recuerda.
  @override
  bool get continuousScroll => _continuousScroll;

  static const _prefTwoFingerUndo = 'two_finger_undo';
  static const _prefScribbleErase = 'scribble_erase';

  /// Estilo de línea de la pluma: null (continua), `dash` o `dot`.
  String? _lineStyle;
  String? get lineStyle => _lineStyle;

  void setLineStyle(String? value) {
    if (value == _lineStyle) return;
    _lineStyle = value;
    notifyListeners();
  }
  bool _scribbleErase = true;

  /// Tachar para borrar: un garabato en zigzag sobre la escritura la borra.
  bool get scribbleErase => _scribbleErase;

  void setScribbleErase(bool value) {
    if (value == _scribbleErase) return;
    _scribbleErase = value;
    notifyListeners();
    SharedPreferences.getInstance()
        .then((p) => p.setBool(_prefScribbleErase, value))
        .catchError((_) => false);
  }

  /// Si [scribble] es un tachón sobre trazos, los borra (una acción de
  /// deshacer) y devuelve true; el tachón no se dibuja.
  bool _eraseUnderScribble(Stroke scribble) {
    const writing = {ToolType.pen, ToolType.pencil, ToolType.calligraphy, ToolType.brush, ToolType.marker};
    if (!_scribbleErase || !writing.contains(scribble.tool)) return false;
    final pts = [for (final p in scribble.points) p.offset];
    if (!Scribble.isScribble(pts)) return false;
    final candidates = [
      for (final s in page.strokes)
        if (_isLayerVisible(s.layerIndex) && !_isLayerLocked(s.layerIndex) && s.tool != ToolType.tape) s,
    ];
    final hit = Scribble.covered(pts, [for (final s in candidates) [for (final p in s.points) p.offset]]);
    if (hit.isEmpty) return false;
    final gone = Set<Stroke>.identity()..addAll(hit.map((i) => candidates[i]));
    final before = List<Stroke>.of(page.strokes);
    page.strokes.removeWhere(gone.contains);
    _undoStack.push(CanvasAction.strokeDiff(before, page.strokes));
    return true;
  }
  static const _prefEraserAutoRevert = 'eraser_auto_revert';
  static const _prefStrictPalm = 'strict_palm_rejection';
  static const _prefHaptic = 'pen_haptic';
  bool _twoFingerUndo = false;
  bool _strictPalmRejection = false;
  bool _eraserAutoRevert = true;
  ToolType _toolBeforeEraser = ToolType.pen;

  /// Toque rápido con dos dedos = deshacer (apagado por defecto: al
  /// desplazar la página borraba el último trazo).
  bool get twoFingerUndo => _twoFingerUndo;

  /// Con el lápiz flotando cerca, el dedo no hace nada (tampoco desplazar ni
  /// hacer zoom). Apagado por defecto: en modo solo lápiz el dedo navega.
  bool get strictPalmRejection => _strictPalmRejection;

  void setStrictPalmRejection(bool value) {
    if (value == _strictPalmRejection) return;
    _strictPalmRejection = value;
    notifyListeners();
    SharedPreferences.getInstance()
        .then((p) => p.setBool(_prefStrictPalm, value))
        .catchError((_) => false);
  }

  /// Tras un trazo de borrador se vuelve a la herramienta anterior.
  bool get eraserAutoRevert => _eraserAutoRevert;

  void setTwoFingerUndo(bool value) {
    if (value == _twoFingerUndo) return;
    _twoFingerUndo = value;
    notifyListeners();
    SharedPreferences.getInstance()
        .then((p) => p.setBool(_prefTwoFingerUndo, value))
        .catchError((_) => false);
  }

  void setEraserAutoRevert(bool value) {
    if (value == _eraserAutoRevert) return;
    _eraserAutoRevert = value;
    notifyListeners();
    SharedPreferences.getInstance()
        .then((p) => p.setBool(_prefEraserAutoRevert, value))
        .catchError((_) => false);
  }

  void setContinuousScroll(bool value) {
    if (value == _continuousScroll) return;
    _continuousScroll = value;
    notifyListeners();
    SharedPreferences.getInstance()
        .then((p) => p.setBool(_prefContinuousScroll, value))
        .catchError((_) => false);
  }

  /// Página vecina ([delta] = ±1) y su desplazamiento vertical (mundo)
  /// respecto a la actual, o null si no hay o alguna no es hoja fija.
  @override
  ({Page page, double dy})? _neighbor(int delta) {
    if (!_continuousScroll || !page.template.isFinite) return null;
    final i = _pageIndex + delta;
    if (i < 0 || i >= pageCount) return null;
    final other = _note.pages[i];
    if (!other.template.isFinite) return null;
    final dy = page.template.sheetSize.height / 2 +
        pageGap +
        other.template.sheetSize.height / 2;
    return (page: other, dy: delta > 0 ? dy : -dy);
  }

  /// Hojas vecinas visibles para pintarlas alrededor de la actual.
  List<({Page page, double dy})> get stackedNeighbors => [
        ?_neighbor(-1),
        ?_neighbor(1),
      ];

  /// Pasa a la página vecina conservando lo que se ve en pantalla (la vista
  /// se desplaza lo mismo que el origen del mundo).
  @override
  void _enterNeighborPage(int delta) {
    final n = _neighbor(delta);
    if (n == null) return;
    _pageIndex += delta;
    _resetPageState();
    _translate += Offset(0, n.dy * _scale);
    _notifyBottomBarContext();
  }

  /// Si [world] cae en una hoja vecina, la convierte en la actual y
  /// devuelve el punto en las coordenadas de esa hoja.
  Offset _adoptPageAt(Offset world) {
    for (final delta in const [-1, 1]) {
      final n = _neighbor(delta);
      if (n == null) continue;
      final size = n.page.template.sheetSize;
      final rect = Rect.fromCenter(
          center: Offset(0, n.dy), width: size.width, height: size.height);
      if (rect.contains(world)) {
        _enterNeighborPage(delta);
        notifyListeners();
        return world - Offset(0, n.dy);
      }
    }
    return world;
  }

  // ------------------------------------------------------------------
  // Accesores
  // ------------------------------------------------------------------

  Note get note => _note;
  String get notebookId => _notebookId;

  List<Page> get pages => _note.pages;
  @override
  Page get page => _note.pages[_pageIndex];
  int get pageIndex => _pageIndex;
  int get pageCount => _note.pages.length;

  ToolType get tool => _tool;
  Color get color => _color;
  double get toolSize => _toolSizes[_tool] ?? kDefaultToolSizes[ToolType.pen]!;
  bool get fingerDrawingEnabled => _fingerDrawingEnabled;

  /// true si la herramienta actual escribe tinta (plumas; no resaltador).
  bool get isInkTool => const {
        ToolType.pen,
        ToolType.pencil,
        ToolType.calligraphy,
        ToolType.brush,
        ToolType.marker,
        ToolType.spray,
      }.contains(_tool);

  /// Rango de tamaño permitido para la herramienta actual.
  (double, double) get sizeRange => kToolSizeRanges[_tool] ?? (2, 14);

  Stroke? get activeStroke => _activeStroke;
  bool get isDrawing => _isDrawing || _lassoPath.isNotEmpty;
  List<Offset> get activeEraserPath => _activeEraserPath;
  String? get selectedImageId => _selectedImageId;
  bool get canUndo => _undoStack.canUndo;
  bool get canRedo => _undoStack.canRedo;

  // ---- Regla ----
  bool get rulerEnabled => _rulerEnabled;
  RulerType get rulerType => _rulerType;
  Offset get rulerCenter => _rulerCenter;
  double get rulerAngle => _rulerAngle;

  /// Geometría actual de la regla (depende del zoom: tamaño fijo en pantalla).
  RulerGeometry get rulerGeometry => RulerGeometry(
        type: _rulerType,
        center: _rulerCenter,
        angle: _rulerAngle,
        scale: _scale,
      );

  // ---- Lupa ----
  bool get magnifierEnabled => _magnifierEnabled;
  Offset get magnifierPosition => _magnifierPosition;
  double get magnifierZoom => _magnifierZoom;
  double get magnifierRadius => kMagnifierRadius;

  /// Radio (mundo) del círculo de borrado actual.
  double get eraserRadius => _toolSizes[ToolType.eraser]! / 2;

  /// Tamaño de la hoja finita actual (sheet o custom sin relleno).
  @override
  Size get sheetSize => page.template.sheetSize;

  // ------------------------------------------------------------------
  // Herramientas
  // ------------------------------------------------------------------

  /// Herramienta usada antes de la actual (botón del lápiz: «anterior»).
  ToolType get previousTool => _previousTool;
  ToolType _previousTool = ToolType.pen;

  void setTool(ToolType tool) {
    if (_tool == tool) return;
    if (tool == ToolType.eraser) _toolBeforeEraser = _tool;
    _previousTool = _tool;
    _tool = tool;
    _selectedImageId = null;
    // Con otra herramienta la selección ya no se puede mover: no se deja a medias.
    if (tool != ToolType.lasso && tool != ToolType.select) {
      _selectedStrokes = [];
      _clearItemSelection();
    }
    _notifyToolContext();
    _notifyBottomBarContext();
    notifyListeners();
  }

  void setColor(Color color) {
    _color = color;
    _notifyBottomBarContext();
    notifyListeners();
  }

  void setToolSize(double size) {
    final range = kToolSizeRanges[_tool];
    if (range != null) {
      _toolSizes[_tool] = size.clamp(range.$1, range.$2);
    }
    _notifyBottomBarContext();
    notifyListeners();
  }

  /// Activa/desactiva dibujar con el dedo. Si lo cambia el usuario
  /// ([byUser]), su elección se recuerda y la detección automática del
  /// lápiz deja de tocarla.
  void setFingerDrawing(bool enabled, {bool byUser = true}) {
    _fingerDrawingEnabled = enabled;
    if (byUser) _fingerDrawingUserSet = true;
    _notifyBottomBarContext();
    notifyListeners();
    _saveInputPrefs();
  }

  static const _prefFingerDrawing = 'finger_drawing';
  static const _prefFingerDrawingUserSet = 'finger_drawing_user_set';
  bool _fingerDrawingUserSet = false;

  /// Mensajes informativos para la UI (p. ej. "Lápiz detectado").
  void Function(ControllerNotice notice)? onNotice;

  /// Lo llama el lienzo al ver un lápiz. La primera vez (si el usuario no
  /// eligió otra cosa) pasa a modo *solo lápiz*: el dedo desplaza la página
  /// y la palma no puede rayar. Es el comportamiento de GoodNotes/Notability.
  void onStylusDetected() {
    if (_fingerDrawingUserSet || !_fingerDrawingEnabled) return;
    _fingerDrawingEnabled = false;
    _fingerDrawingUserSet = true; // solo una vez; luego manda el usuario
    _notifyBottomBarContext();
    notifyListeners();
    _saveInputPrefs();
    onNotice?.call(ControllerNotice.stylusDetected);
  }

  Future<void> _loadInputPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _fingerDrawingUserSet = prefs.getBool(_prefFingerDrawingUserSet) ?? false;
      _continuousScroll = prefs.getBool(_prefContinuousScroll) ?? true;
      _twoFingerUndo = prefs.getBool(_prefTwoFingerUndo) ?? false;
      _scribbleErase = prefs.getBool(_prefScribbleErase) ?? true;
      _strictPalmRejection = prefs.getBool(_prefStrictPalm) ?? false;
      _eraserAutoRevert = prefs.getBool(_prefEraserAutoRevert) ?? true;
      _hapticEnabled = prefs.getBool(_prefHaptic) ?? _hapticEnabled;
      _loadStrokeSettings(prefs);
      final saved = prefs.getBool(_prefFingerDrawing);
      if (saved != null && saved != _fingerDrawingEnabled && !_disposed) {
        _fingerDrawingEnabled = saved;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _saveInputPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefFingerDrawing, _fingerDrawingEnabled);
      await prefs.setBool(_prefFingerDrawingUserSet, _fingerDrawingUserSet);
    } catch (_) {}
  }

  ShapeMode get shapeMode => _shapeMode;

  /// Compatibilidad: true si se enderezan figuras de algún modo.
  bool get shapeDetectionEnabled => _shapeMode != ShapeMode.off;

  void setShapeMode(ShapeMode mode) {
    _shapeMode = mode;
    notifyListeners();
  }

  /// Compatibilidad: true = [ShapeMode.always], false = [ShapeMode.off].
  void setShapeDetection(bool enabled) =>
      setShapeMode(enabled ? ShapeMode.always : ShapeMode.off);

  // ---- Mantener para enderezar ----
  Timer? _holdTimer;
  Offset? _holdAnchor;

  /// Figura en curso, dónde estaba el lápiz al aparecer y lo dibujado a mano.
  ({DetectedShape shape, Offset at, List<StrokePoint> ink})? _held;
  bool _heldMoved = false;

  /// Tiempo quieto al final del trazo para enderezar la figura.
  static const holdToShapeDelay = Duration(milliseconds: 650);

  /// Longitud mínima (px en pantalla) para poder enderezar: la escritura
  /// pequeña con una pausa no debe convertirse en figura.
  static const holdToShapeMinLength = 60.0;

  void _trackHold(Offset worldPoint) {
    if (_shapeMode != ShapeMode.hold || _held != null) return;
    final anchor = _holdAnchor;
    // Movimiento real (> ~3 px en pantalla): reinicia la cuenta.
    if (anchor == null || (worldPoint - anchor).distance * _scale > 3) {
      _holdAnchor = worldPoint;
      _holdTimer?.cancel();
      _holdTimer = Timer(holdToShapeDelay, _onHold);
    }
  }

  void _onHold() {
    final active = _activeStroke;
    if (!_isDrawing || active == null || _held != null) return;
    if (_activePoints.length < 10) return;
    if (pathLength(_activePoints) * _scale < holdToShapeMinLength) return;
    final shape = ShapeDetector.detect(_activePoints,
        lineOnly: active.tool == ToolType.highlighter, open: true);
    if (shape == null) return;
    _held = (
      shape: shape,
      at: _holdAnchor ?? _activePoints.last.offset,
      ink: List<StrokePoint>.unmodifiable(_activePoints),
    );
    _activePoints
      ..clear()
      ..addAll(shape.normalizedPoints);
    if (_hapticEnabled) HapticFeedback.lightImpact();
    notifyListeners();
  }

  void _resetHold() {
    _holdTimer?.cancel();
    _holdTimer = null;
    _holdAnchor = null;
    _held = null;
    _heldMoved = false;
  }

  // ---- Puntero láser ----
  bool _laserMode = false;
  bool get laserMode => _laserMode;

  /// Estela del láser: puntos con su instante (ms). Se desvanece sola.
  final List<({Offset point, int t})> _laserTrail = [];
  List<({Offset point, int t})> get laserTrail => _laserTrail;
  Timer? _laserTicker;

  /// Duración de la estela del láser.
  static const laserFade = Duration(milliseconds: 750);

  void toggleLaser() {
    _laserMode = !_laserMode;
    if (!_laserMode) _laserTrail.clear();
    notifyListeners();
  }

  void _addLaserPoint(Offset p) {
    _laserTrail.add((point: p, t: DateTime.now().millisecondsSinceEpoch));
    _laserTicker ??= Timer.periodic(const Duration(milliseconds: 16), (_) {
      final cutoff = DateTime.now().millisecondsSinceEpoch - laserFade.inMilliseconds;
      _laserTrail.removeWhere((e) => e.t < cutoff);
      if (_laserTrail.isEmpty && !_isDrawing) {
        _laserTicker?.cancel();
        _laserTicker = null;
      }
      if (!_disposed) notifyListeners();
    });
  }

  // ---- Regla virtual ----

  /// Muestra/oculta la regla. Al mostrarla se coloca en el centro de la
  /// vista, horizontal.
  void toggleRuler() {
    _rulerEnabled = !_rulerEnabled;
    if (_rulerEnabled) _placeRulerAtViewCenter();
    _notifyToolContext();
    notifyListeners();
  }

  /// Botón de la barra: apagada → regla → transportador → apagada.
  void cycleRuler() {
    if (!_rulerEnabled) {
      _rulerType = RulerType.straight;
      _rulerEnabled = true;
      _placeRulerAtViewCenter();
    } else if (_rulerType == RulerType.straight) {
      _rulerType = RulerType.protractor;
    } else {
      _rulerEnabled = false;
    }
    _notifyToolContext();
    notifyListeners();
  }

  /// Compatibilidad: cambia el tipo (la activa si estaba apagada).
  void cycleRulerType() => cycleRuler();

  void _placeRulerAtViewCenter() {
    _rulerCenter = viewportToWorld(
      Offset(viewportSize.width / 2, viewportSize.height / 2),
      viewportSize,
    );
    _rulerAngle = 0;
  }

  /// Mueve/rota la regla (gestos con los dedos). El ángulo tiene imán a
  /// múltiplos de 45°.
  void setRulerTransform(Offset center, double angle) {
    _rulerCenter = center;
    _rulerAngle = RulerGeometry.snapAngle(angle);
    notifyListeners();
  }

  /// Borde/arco al que se está enganchando el trazo en curso (para
  /// resaltarlo en pantalla); null si no hay trazo con regla.
  RulerSnap? get activeRulerSnap => _isDrawing ? _rulerSnap : null;

  /// true si [worldPoint] cae sobre la regla visible (para arrastrarla).
  bool hitsRuler(Offset worldPoint) =>
      _rulerEnabled && rulerGeometry.hitTest(worldPoint);

  // ---- Lupa ----

  void toggleMagnifier() {
    _magnifierEnabled = !_magnifierEnabled;
    _notifyToolContext();
    notifyListeners();
  }

  /// Actualiza la posición de la lupa (llamado en cada frame del stylus).
  void updateMagnifierPosition(Offset worldPoint) {
    _magnifierPosition = worldPoint;
    notifyListeners();
  }

  void setMagnifierZoom(double zoom) {
    _magnifierZoom = zoom.clamp(kMagnifierMinZoom, kMagnifierMaxZoom);
    notifyListeners();
  }

  // ---- Ajustes de presión / streamline ----

  double get thinning => _thinning[_tool] ?? 0;
  double get smoothing => _smoothing[_tool] ?? 0.5;
  double get streamline => _streamline[_tool] ?? 0.5;
  double get pressureCurve => _pressureCurve[_tool] ?? 0;

  /// Aplica la curva de presión de la herramienta actual a la presión cruda
  /// del lápiz: p^(2^-curva). Suave = más tinta con poca presión.
  double curvePressure(double p) {
    final c = pressureCurve;
    if (c == 0 || p <= 0) return p;
    return pow(p.clamp(0.0, 1.0), pow(2, -c)).toDouble();
  }

  void setPressureCurve(double value) {
    if (_tool == ToolType.eraser || _tool == ToolType.select) return;
    _pressureCurve[_tool] = value.clamp(-1, 1);
    notifyListeners();
    _saveStrokeSettings();
  }

  void setThinning(double value) {
    if (_tool == ToolType.eraser || _tool == ToolType.select) return;
    _thinning[_tool] = value.clamp(-1, 1);
    notifyListeners();
    _saveStrokeSettings();
  }

  void setSmoothing(double value) {
    if (_tool == ToolType.eraser || _tool == ToolType.select) return;
    _smoothing[_tool] = value.clamp(0, 1);
    notifyListeners();
    _saveStrokeSettings();
  }

  void setStreamline(double value) {
    if (_tool == ToolType.eraser || _tool == ToolType.select) return;
    _streamline[_tool] = value.clamp(0, 1);
    notifyListeners();
    _saveStrokeSettings();
  }

  /// Devuelve presión, suavizado y estabilizador de la herramienta actual a
  /// sus valores por defecto.
  void resetStrokeSettings() {
    if (_tool == ToolType.eraser || _tool == ToolType.select) return;
    _thinning[_tool] = kDefaultThinning[_tool] ?? 0;
    _smoothing[_tool] = kDefaultSmoothing[_tool] ?? 0.5;
    _streamline[_tool] = kDefaultStreamline[_tool] ?? 0.5;
    _pressureCurve.remove(_tool);
    notifyListeners();
    _saveStrokeSettings();
  }

  static const _prefStrokeSettings = 'stroke_settings';

  Timer? _strokeSettingsTimer;

  /// Persiste los ajustes por herramienta (JSON {tool: [thin, smooth, stream, curva]}).
  /// Con debounce: los sliders notifican en cada frame del arrastre.
  void _saveStrokeSettings() {
    _strokeSettingsTimer?.cancel();
    _strokeSettingsTimer = Timer(const Duration(milliseconds: 300), _writeStrokeSettings);
  }

  void _writeStrokeSettings() {
    final data = {
      for (final t in _thinning.keys)
        t.name: [_thinning[t], _smoothing[t], _streamline[t], _pressureCurve[t] ?? 0],
    };
    SharedPreferences.getInstance()
        .then((p) => p.setString(_prefStrokeSettings, jsonEncode(data)))
        .catchError((_) => false);
  }

  void _loadStrokeSettings(SharedPreferences prefs) {
    final raw = prefs.getString(_prefStrokeSettings);
    if (raw == null) return;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    for (final t in ToolType.values) {
      final v = data[t.name];
      if (v is! List || v.length < 3) continue;
      _thinning[t] = (v[0] as num).toDouble().clamp(-1, 1);
      _smoothing[t] = (v[1] as num).toDouble().clamp(0, 1);
      _streamline[t] = (v[2] as num).toDouble().clamp(0, 1);
      if (v.length > 3) _pressureCurve[t] = (v[3] as num).toDouble().clamp(-1, 1);
    }
  }

  void togglePresentationMode() {
    _presentationMode = !_presentationMode;
    notifyListeners();
  }

  void setHapticEnabled(bool enabled) {
    _hapticEnabled = enabled;
    notifyListeners();
    SharedPreferences.getInstance()
        .then((p) => p.setBool(_prefHaptic, enabled))
        .catchError((_) => false);
  }

  // ------------------------------------------------------------------
  // Captura de trazo (llamado desde el Listener del lienzo)
  // ------------------------------------------------------------------

  /// Comienza un trazo en coordenadas de mundo.
  ///
  /// [tool] normalmente es la herramienta activa, pero puede sobrescribirse
  /// (p. ej. `invertedStylus` fuerza borrador automático).
  void beginStroke(
    Offset worldPoint,
    double pressure, {
    required ToolType tool,
  }) {
    if (tool == ToolType.select) return;
    if (tool != ToolType.text) commitEditingText();
    // Empezar a escribir en una hoja vecina visible la hace la actual.
    worldPoint = _adoptPageAt(worldPoint);
    if (tool == ToolType.lasso) {
      beginLasso(worldPoint);
      return;
    }
    if (tool == ToolType.bucket) {
      _bucketFill(worldPoint);
      return;
    }
    if (tool == ToolType.text) {
      final hit = textItemAt(worldPoint);
      if (hit != null) {
        beginEditingText(hit);
      } else {
        commitEditingText();
        addTextItem(worldPoint);
      }
      return;
    }
    // Láser: estela efímera, nunca se guarda ni pasa por deshacer.
    if (_laserMode && tool != ToolType.eraser) {
      _isDrawing = true;
      _activeStroke = null;
      _activeEraserPath = [];
      _addLaserPoint(worldPoint);
      return;
    }
    // Hoja fija: no se empieza a escribir fuera del papel (se guardaría un
    // trazo invisible, recortado por la hoja).
    if (tool != ToolType.eraser && page.template.isFinite) {
      final sheet = Rect.fromCenter(
        center: Offset.zero,
        width: sheetSize.width,
        height: sheetSize.height,
      );
      if (!sheet.inflate(4).contains(worldPoint)) return;
    }
    // Bloquear escritura si la capa activa está bloqueada.
    if (_isLayerLocked(_activeLayerIndex) && tool != ToolType.eraser) {
      _onLayerBlocked?.call();
      return;
    }
    _isDrawing = true;
    // Háptica sutil al empezar a escribir.
    if (_hapticEnabled && tool != ToolType.eraser) {
      HapticFeedback.selectionClick();
    }
    _selectedImageId = null;

    // Regla: el trazo se engancha solo si EMPIEZA cerca de un borde (o del
    // arco del transportador); si no, se dibuja libremente.
    _rulerSnap = (_rulerEnabled && tool != ToolType.eraser)
        ? rulerGeometry.snapFor(worldPoint)
        : null;
    final constrainedPoint = _rulerSnap != null
        ? rulerGeometry.project(_rulerSnap!, worldPoint)
        : worldPoint;

    if (tool == ToolType.eraser) {
      _activeEraserPath = [worldPoint];
      _activeStroke = null;
      // Borrado en vivo: instantánea para un único deshacer al soltar.
      _eraserBefore = List.of(page.strokes);
      _eraseLive([worldPoint]);
    } else {
      _startPressureUnknown = !_validPressure(pressure);
      _activePoints = [
        StrokePoint.fromOffset(constrainedPoint, _pressure(pressure)),
      ];
      _activeStroke = Stroke(
        id: newId('st'),
        points: _activePoints,
        tool: tool,
        colorValue: _color.toARGB32(),
        size: _toolSizes[tool] ?? 3.5,
        layerIndex: _activeLayerIndex,
        // Solo se guardan los ajustes si difieren del valor por defecto:
        // así los trazos existentes/por defecto no cambian de forma.
        thinning: _customOption(_thinning, kDefaultThinning, tool),
        smoothing: _customOption(_smoothing, kDefaultSmoothing, tool),
        streamline: _customOption(_streamline, kDefaultStreamline, tool),
        ts: recordingStartedAt == null ? null : DateTime.now().millisecondsSinceEpoch,
        dash: tool == ToolType.highlighter || tool == ToolType.tape ? null : _lineStyle,
      );
      _activeEraserPath = [];
    }
    notifyListeners();
  }

  void addStrokePoint(Offset worldPoint, double pressure) {
    if (_lassoPath.isNotEmpty) {
      addLassoPoint(worldPoint);
      return;
    }
    if (!_isDrawing) return;
    if (_laserMode && _activeStroke == null && _activeEraserPath.isEmpty) {
      _addLaserPoint(worldPoint);
      return;
    }
    if (_activeStroke != null) {
      // Figura ya enderezada al mantener: se ajusta moviendo el lápiz (con
      // un margen, para que el temblor al soltar no la cambie).
      final held = _held;
      if (held != null) {
        if (!_heldMoved && (worldPoint - held.at).distance * _scale < 8) return;
        _heldMoved = true;
        _activePoints
          ..clear()
          ..addAll(held.shape.follow(held.at, worldPoint));
        notifyListeners();
        return;
      }
      // Si la regla está activa, proyecta el punto sobre su borde.
      final snap = _rulerSnap;
      final constrained =
          snap != null ? rulerGeometry.project(snap, worldPoint) : worldPoint;
      _addInkPoint(constrained, pressure);
      if (snap == null) _trackHold(worldPoint);
    } else {
      final last = _activeEraserPath.last;
      _activeEraserPath = [worldPoint]; // solo el cursor; el borrado ya se aplicó
      // Interpola para no dejar huecos si el lápiz va rápido.
      final step = eraserRadius;
      final n = ((worldPoint - last).distance / step).ceil().clamp(1, 200);
      _eraseLive([
        for (var i = 1; i <= n; i++) Offset.lerp(last, worldPoint, i / n)!,
      ]);
    }
    // Actualiza posición de la lupa si está activa.
    if (_magnifierEnabled) {
      _magnifierPosition = worldPoint;
    }
    notifyListeners();
  }

  /// Distancia mínima en pantalla entre puntos guardados: por debajo solo hay
  /// ruido del digitalizador (temblor en reposo), que ensucia y engorda el trazo.
  static const _minPointDistance = 0.35;

  /// El lápiz apoyó sin informar presión: se corrige con la primera real.
  bool _startPressureUnknown = false;

  void _addInkPoint(Offset point, double pressure) {
    final last = _activePoints.last;
    if (_startPressureUnknown && _validPressure(pressure)) {
      for (var i = 0; i < _activePoints.length; i++) {
        _activePoints[i] = StrokePoint(_activePoints[i].x, _activePoints[i].y, pressure);
      }
      _startPressureUnknown = false;
    }
    if ((point - last.offset).distance * _scale < _minPointDistance) return;
    // Sin dato (p. ej. al levantar): sigue con la última presión, no salta a 0,5.
    _activePoints.add(StrokePoint.fromOffset(
        point, _validPressure(pressure) ? pressure : _activePoints.last.pressure));
  }

  void endStroke() {
    if (_lassoPath.isNotEmpty) {
      endLasso();
      return;
    }
    if (!_isDrawing) return;
    _isDrawing = false;
    final held = _held;
    _resetHold();
    if (_laserMode && _activeStroke == null && _activeEraserPath.isEmpty) {
      notifyListeners(); // la estela se desvanece sola
      return;
    }
    final active = _activeStroke;
    _activeStroke = null;
    final activePoints = _activePoints;
    _activePoints = [];
    final eraserPath = _activeEraserPath;
    _activeEraserPath = [];

    if (active != null && active.tool == ToolType.tape) {
      final a = activePoints.first.offset, b = activePoints.last.offset;
      if ((b - a).distance < 8 / _scale) {
        toggleTapeAt(a); // un toque con la cinta la destapa / la tapa
      } else {
        // Recta con puntos cada medio grosor: el borrador (parcial) y el lazo
        // la tratan como cualquier trazo.
        final steps = max(1, ((b - a).distance / (active.size / 2)).ceil());
        final pts = [
          for (var i = 0; i <= steps; i++)
            StrokePoint(a.dx + (b.dx - a.dx) * i / steps, a.dy + (b.dy - a.dy) * i / steps, 0.5),
        ];
        final tape = active.copyWith(points: List<StrokePoint>.unmodifiable(pts));
        page.strokes.add(tape);
        _undoStack.push(CanvasAction(strokesAdded: [tape], strokesAddedAt: [page.strokes.length - 1]));
        _touch();
      }
      return;
    }
    // Un toque sin mover es un punto (el de la «i», un punto final): se guarda
    // con dos puntos casi iguales, lo que espera el resto de la app.
    final isDot = active != null && activePoints.length == 1;
    if (isDot) {
      final p = activePoints.single;
      activePoints.add(StrokePoint(p.x + 0.01, p.y, p.pressure));
    }
    if (active != null && activePoints.isNotEmpty) {
      // Congela los puntos: a partir de aquí el trazo es inmutable.
      Stroke finalStroke = active.copyWith(
        points: List<StrokePoint>.unmodifiable(activePoints),
      );
      // Figuras: si ya se enderezó al mantener, solo se etiqueta; en modo
      // "siempre" se detecta ahora al soltar. Lo dibujado a mano se guarda
      // como paso previo: deshacer una vez lo recupera.
      Stroke? ink;
      if (held != null) {
        ink = active.copyWith(points: held.ink);
        finalStroke = finalStroke.copyWith(shapeType: held.shape.type.name);
      } else if (!isDot && _shapeMode == ShapeMode.always && active.tool != ToolType.eraser) {
        final shape = ShapeDetector.detect(finalStroke.points,
            lineOnly: active.tool == ToolType.highlighter);
        if (shape != null) {
          ink = finalStroke;
          // copyWith conserva capa, ajustes y demás atributos.
          finalStroke = finalStroke.copyWith(
            points: shape.normalizedPoints,
            shapeType: shape.type.name,
          );
        }
      }
      if (ink == null && _eraseUnderScribble(finalStroke)) {
        _touch();
        return;
      }
      page.strokes.add(finalStroke);
      _undoStack.push(CanvasAction(
        strokesAdded: [ink ?? finalStroke],
        strokesAddedAt: [page.strokes.length - 1],
      ));
      if (ink != null) _undoStack.push(CanvasAction(strokesRemoved: [ink], strokesAdded: [finalStroke]));
    } else if (eraserPath.isNotEmpty) {
      _commitEraser();
    }
    _touch();
    // Borrador de la barra: tras el trazo se vuelve a la herramienta anterior.
    if (_eraserAutoRevert && eraserPath.isNotEmpty && _tool == ToolType.eraser) {
      setTool(_toolBeforeEraser);
    }
  }

  /// Destapa o vuelve a tapar la cinta de más arriba bajo [world]. Entra en
  /// el deshacer: el historial reconoce los trazos por instancia.
  bool toggleTapeAt(Offset world) {
    for (var i = page.strokes.length - 1; i >= 0; i--) {
      final s = page.strokes[i];
      if (s.tool != ToolType.tape || !_isLayerVisible(s.layerIndex)) continue;
      if (!s.paintBounds.contains(world) || !StrokeEngine.pathFor(s).contains(world)) continue;
      final toggled = StrokeEngine.isTapeOpen(s)
          ? s.copyWith(clearShapeType: true)
          : s.copyWith(shapeType: 'tapeOpen');
      page.strokes[i] = toggled;
      _undoStack.push(CanvasAction(strokesRemoved: [s], strokesAdded: [toggled]));
      _touch();
      return true;
    }
    return false;
  }

  /// Enlaza la zona de la selección del lazo con la página [pageIndex]
  /// (sustituye los enlaces que se solapen). null = quitar el enlace.
  void linkSelectionTo(int? pageIndex) {
    if (!hasLassoSelection) return;
    // Una línea recta tiene alto 0: el margen la hace tocable.
    final rect = selectionBoundsAll.inflate(6);
    page.links.removeWhere((l) => l.rect.overlaps(rect));
    if (pageIndex != null && pageIndex >= 0 && pageIndex < pageCount) {
      page.links.add(PageLink(rect, _note.pages[pageIndex].id));
    }
    clearLassoSelection();
    _touch();
  }

  // ---- Tarjetas de estudio ----

  /// Pregunta elegida que espera su respuesta (segunda selección).
  ({String pageId, Rect rect})? _pendingFront;
  bool get hasPendingFlashcard => _pendingFront != null;

  /// Primera llamada: la selección es la pregunta (queda pendiente).
  /// Segunda: la selección es la respuesta y se crea la tarjeta.
  /// Devuelve true si creó la tarjeta.
  bool flashcardFromSelection() {
    if (!hasLassoSelection) return false;
    final rect = selectionBoundsAll.inflate(8);
    clearLassoSelection();
    final front = _pendingFront;
    if (front == null) {
      _pendingFront = (pageId: page.id, rect: rect);
      notifyListeners();
      return false;
    }
    _pendingFront = null;
    _note.flashcards.add(Flashcard(id: newId('card'), pageId: front.pageId, front: front.rect, back: rect));
    _touch();
    return true;
  }

  /// Guarda la pregunta pendiente como tarjeta sin respuesta aparte (p. ej.
  /// la respuesta está bajo una cinta dentro de la misma zona).
  void finishFlashcardWithoutBack() {
    final front = _pendingFront;
    if (front == null) return;
    _pendingFront = null;
    _note.flashcards.add(Flashcard(id: newId('card'), pageId: front.pageId, front: front.rect));
    _touch();
  }

  void cancelPendingFlashcard() {
    _pendingFront = null;
    notifyListeners();
  }

  int dueFlashcards(DateTime now) => _note.flashcards.where((c) => c.isDue(now)).length;

  void reviewFlashcard(String id, ReviewGrade grade) {
    final i = _note.flashcards.indexWhere((c) => c.id == id);
    if (i < 0) return;
    _note.flashcards[i] = reviewCard(_note.flashcards[i], grade, DateTime.now());
    _touch();
  }

  void removeFlashcard(String id) {
    _note.flashcards.removeWhere((c) => c.id == id);
    _touch();
  }

  /// Sigue el enlace bajo [world]. true si saltó de página.
  bool followLinkAt(Offset world) {
    for (final l in page.links.reversed) {
      if (!l.rect.contains(world)) continue;
      final i = _note.pages.indexWhere((p) => p.id == l.toPageId);
      if (i < 0) return false;
      goToPage(i);
      return true;
    }
    return false;
  }

  /// Estado de los trazos al empezar el gesto del borrador (null = no borrando).
  List<Stroke>? _eraserBefore;

  /// Borra en vivo con [eraserPath] conservando el orden de los trazos (los
  /// fragmentos ocupan el lugar del original) y sin tocar capas bloqueadas.
  void _eraseLive(List<Offset> eraserPath) {
    final before = page.strokes;
    final after = <Stroke>[];
    var changed = false;
    final pathBounds = StrokeEraser.bounds(eraserPath); // una vez, no por trazo
    for (final s in before) {
      final skip = _isLayerLocked(s.layerIndex) ||
          (_eraserMode == EraserMode.highlighterOnly &&
              s.tool != ToolType.highlighter);
      if (skip) {
        after.add(s);
        continue;
      }
      var fragments = StrokeEraser.eraseStroke(s, eraserPath, eraserRadius,
          pathBounds: pathBounds);
      // Modo trazo completo: si se tocó, desaparece entero.
      if (fragments != null && _eraserMode == EraserMode.stroke) {
        fragments = const [];
      }
      if (fragments == null) {
        after.add(s);
      } else {
        after.addAll(fragments);
        changed = true;
      }
    }
    if (!changed) return;
    page.strokes
      ..clear()
      ..addAll(after);
    _touchLive();
  }

  /// Al soltar: una sola acción de deshacer con todo lo borrado en el gesto.
  void _commitEraser() {
    final before = _eraserBefore;
    _eraserBefore = null;
    if (before == null) return;
    final action = CanvasAction.strokeDiff(before, page.strokes);
    if (action.strokesRemoved.isEmpty && action.strokesAdded.isEmpty) return;
    _undoStack.push(action);
  }

  EraserMode _eraserMode = EraserMode.partial;
  EraserMode get eraserMode => _eraserMode;

  void setEraserMode(EraserMode mode) {
    if (_eraserMode == mode) return;
    _eraserMode = mode;
    notifyListeners();
  }

  /// Valor de un ajuste de trazo solo si el usuario lo cambió.
  double? _customOption(
    Map<ToolType, double> current,
    Map<ToolType, double> defaults,
    ToolType tool,
  ) {
    final v = current[tool];
    if (v == null || v == defaults[tool]) return null;
    return v;
  }

  void cancelStroke() {
    _resetHold();
    _lassoPath = [];
    _isDrawing = false;
    _activeStroke = null;
    _activePoints = [];
    _activeEraserPath = [];
    final eraserBefore = _eraserBefore;
    if (eraserBefore != null) {
      // Cancelado (p. ej. palma): se deshace lo borrado en el gesto.
      _eraserBefore = null;
      page.strokes
        ..clear()
        ..addAll(eraserBefore);
      _touchLive();
    }
    notifyListeners();
  }

  /// Presión de entrada: mouse/touch no reportan presión real, así que se
  /// simula una presión media constante (0.5); el stylus reporta la suya.
  double _pressure(double p) => _validPressure(p) ? p : 0.5;

  static bool _validPressure(double p) => p > 0 && p <= 1;

  // ------------------------------------------------------------------
  // Deshacer / rehacer
  // ------------------------------------------------------------------

  void undo() {
    final action = _undoStack.undo();
    if (action == null) return;
    _applyAction(action, undo: true);
    _touch();
  }

  void redo() {
    final action = _undoStack.redo();
    if (action == null) return;
    _applyAction(action, undo: false);
    _touch();
  }

  void _applyAction(CanvasAction action, {required bool undo}) {
    final p = page;
    applyOrderedSwap<Stroke>(
      p.strokes,
      remove: undo ? action.strokesAdded : action.strokesRemoved,
      add: undo ? action.strokesRemoved : action.strokesAdded,
      addAt: undo ? action.strokesRemovedAt : action.strokesAddedAt,
      idOf: (s) => s.id,
    );
    applyOrderedSwap<ImageItem>(
      p.images,
      remove: undo ? action.imagesAdded : action.imagesRemoved,
      add: undo ? action.imagesRemoved : action.imagesAdded,
      idOf: (i) => i.id,
    );
    applyOrderedSwap<TextItem>(
      p.textItems,
      remove: undo ? action.textItemsAdded : action.textItemsRemoved,
      add: undo ? action.textItemsRemoved : action.textItemsAdded,
      idOf: (t) => t.id,
    );
    // La selección apuntaría a instancias que ya no existen.
    _selectedStrokes = [];
    _clearItemSelection();
    _selectedImageId = null;
  }

  void setTitle(String title) {
    if (title.trim().isEmpty || title == _note.title) return;
    _note.title = title.trim();
    _touch();
  }

  // ------------------------------------------------------------------
  // Páginas
  // ------------------------------------------------------------------

  void addPage() {
    final newPage = Page.blank(
      name: 'Página ${pageCount + 1}',
      // Hereda el papel actual; tras una hoja de un PDF, papel en blanco del
      // mismo tamaño (antes se repetía la hoja del PDF).
      template: PdfImportService.isPdfPage(page.template.imagePath)
          ? PageTemplate(
              type: TemplateType.sheet,
              customWidth: page.template.customWidth,
              customHeight: page.template.customHeight,
            )
          : page.template,
    );
    _note.pages.add(newPage);
    _pageIndex = pageCount - 1;
    _resetPageState();
    _viewInitialized = false; // re-ajusta la vista en el siguiente layout
    _touch();
  }

  void goToPage(int index) {
    if (index < 0 || index >= pageCount || index == _pageIndex) return;
    _pageIndex = index;
    _resetPageState();
    _viewInitialized = false;
    notifyListeners();
  }

  /// Limpia el estado ligado a la página actual (selecciones, deshacer,
  /// capa activa) al cambiar de página o de nota.
  void _resetPageState() {
    _selectedImageId = null;
    _selectedStrokes = [];
    _clearItemSelection();
    _lassoPath = [];
    _editingTextId = null;
    _editingTextBefore = null;
    _activeLayerIndex = 0;
  }

  /// Aviso con acción de deshacer (la UI lo muestra como snackbar).
  void Function(ControllerNotice notice, VoidCallback undo)? onUndoableNotice;

  bool get canGoNext => _pageIndex < pageCount - 1;
  bool get canGoPrevious => _pageIndex > 0;

  void nextPage() {
    if (canGoNext) goToPage(_pageIndex + 1);
  }

  void previousPage() {
    if (canGoPrevious) goToPage(_pageIndex - 1);
  }

  /// Marca / desmarca la página actual.
  /// Título de una página (aparece en el índice del panel de páginas).
  void renamePage(int index, String name) {
    final n = name.trim();
    if (n.isEmpty || index < 0 || index >= pageCount) return;
    _note.pages[index].name = n;
    _touch();
  }

  void toggleBookmark() {
    page.bookmarked = !page.bookmarked;
    _touch();
  }

  void deleteCurrentPage() {
    if (pageCount <= 1) return;
    final index = _pageIndex;
    final removed = _note.pages.removeAt(index);
    _pageIndex = min(_pageIndex, pageCount - 1);
    _resetPageState();
    _viewInitialized = false;
    _touch();
    onUndoableNotice?.call(ControllerNotice.pageDeleted, () => _restorePage(removed, index));
  }

  void _restorePage(Page removed, int index) {
    if (_note.pages.contains(removed)) return;
    _note.pages.insert(index.clamp(0, _note.pages.length), removed);
    _pageIndex = index.clamp(0, _note.pages.length - 1);
    _resetPageState();
    _viewInitialized = false;
    _touch();
  }

  /// Borra todo el contenido de la página. Se puede deshacer (Ctrl+Z /
  /// dos dedos) como cualquier otra acción.
  void clearPage() {
    final action = CanvasAction(
      strokesRemoved: List.of(page.strokes),
      strokesRemovedAt: [for (var i = 0; i < page.strokes.length; i++) i],
      imagesRemoved: List.of(page.images),
      textItemsRemoved: List.of(page.textItems),
    );
    page.strokes.clear();
    page.images.clear();
    page.textItems.clear();
    _undoStack.push(action);
    _selectedImageId = null;
    _selectedStrokes = [];
    _editingTextId = null;
    _touch();
  }

  /// Duplica la página actual y la inserta justo después.
  void duplicatePage() {
    final src = page;
    // Trazos, imágenes y textos son inmutables: basta con copiar las listas.
    // Las capas son mutables, así que se clonan.
    final dup = Page(
      id: newId('pg'),
      name: '${src.name} (copia)',
      strokes: List<Stroke>.of(src.strokes),
      images: List<ImageItem>.of(src.images),
      textItems: List<TextItem>.of(src.textItems),
      layers: [for (final l in src.layers) l.copyWith()],
      template: src.template,
    );
    _note.pages.insert(_pageIndex + 1, dup);
    _pageIndex++;
    _resetPageState();
    _viewInitialized = false;
    _touch();
  }

  /// Inserta páginas de un PDF importado (una página de la nota por página
  /// del PDF, como hoja FIJA con el PDF de fondo). Se escalan a ancho A4 en
  /// unidades de mundo para que la escritura tenga el mismo tamaño que en el
  /// resto de la libreta. Si la página actual está vacía, se reutiliza.
  void insertPdfPages(List<({String path, int width, int height})> pdfPages) {
    if (pdfPages.isEmpty) return;
    final pagesToAdd = [
      for (var i = 0; i < pdfPages.length; i++)
        Page.background(
          name: 'PDF ${i + 1}',
          path: pdfPages[i].path,
          width: pdfPages[i].width,
          height: pdfPages[i].height,
        ),
    ];
    final current = page;
    // Una hoja con imagen de fondo (otro PDF) no está vacía: no se reemplaza.
    final currentEmpty = current.template.imagePath == null &&
        current.strokes.isEmpty &&
        current.images.isEmpty &&
        current.textItems.isEmpty;
    if (currentEmpty) {
      current.template = pagesToAdd.first.template;
      current.name = pagesToAdd.first.name;
      _note.pages.insertAll(_pageIndex + 1, pagesToAdd.skip(1));
    } else {
      _note.pages.insertAll(_pageIndex + 1, pagesToAdd);
      _pageIndex++;
    }
    _resetPageState();
    _viewInitialized = false;
    _touch();
  }

  /// Reordena las páginas moviendo la página en [oldIndex] a [newIndex].
  void reorderPage(int oldIndex, int newIndex) {
    if (oldIndex == newIndex) return;
    if (oldIndex < 0 || oldIndex >= pageCount) return;
    if (newIndex < 0 || newIndex >= pageCount) return;
    final page = _note.pages.removeAt(oldIndex);
    _note.pages.insert(newIndex, page);
    // Actualiza el índice de la página activa para que siga apuntando a la misma.
    if (_pageIndex == oldIndex) {
      _pageIndex = newIndex;
    } else if (oldIndex < _pageIndex && newIndex >= _pageIndex) {
      _pageIndex--;
    } else if (oldIndex > _pageIndex && newIndex <= _pageIndex) {
      _pageIndex++;
    }
    _touch();
  }

  // ------------------------------------------------------------------
  // Plantillas
  // ------------------------------------------------------------------

  void setTemplate(PageTemplate template) {
    page.template = template;
    _touch();
  }

  // ------------------------------------------------------------------
  // Imágenes
  // ------------------------------------------------------------------

  void addImage(ImageItem item) {
    if (_isLayerLocked(item.layerIndex)) return;
    page.images.add(item);
    _selectedImageId = item.id;
    _undoStack.push(CanvasAction(imagesAdded: [item]));
    _touch();
  }

  void updateImage(ImageItem oldItem, ImageItem newItem) {
    if (_isLayerLocked(oldItem.layerIndex)) return;
    final index = page.images.indexWhere((i) => i.id == oldItem.id);
    if (index < 0) return;
    page.images[index] = newItem;
    _undoStack.push(
      CanvasAction(imagesRemoved: [oldItem], imagesAdded: [newItem]),
    );
    _touch();
  }

  /// Actualiza la posición/tamaño de una imagen en vivo (durante el arrastre)
  /// sin empujar acciones de deshacer por cada frame.
  void updateImageLive(ImageItem updated) {
    if (_isLayerLocked(updated.layerIndex)) return;
    final index = page.images.indexWhere((i) => i.id == updated.id);
    if (index < 0) return;
    page.images[index] = updated;
    _touchLive();
  }

  /// Confirma el cambio de una imagen al soltar el dedo: reemplaza el item y
  /// registra una única acción de deshacer ([before] → [after]).
  void commitImageChange(ImageItem before, ImageItem after) {
    if (_isLayerLocked(before.layerIndex)) return;
    final index = page.images.indexWhere((i) => i.id == after.id);
    if (index >= 0) page.images[index] = after;
    _undoStack.push(
      CanvasAction(imagesRemoved: [before], imagesAdded: [after]),
    );
    _touch();
  }

  void removeImage(ImageItem item) {
    if (_isLayerLocked(item.layerIndex)) return;
    page.images.removeWhere((i) => i.id == item.id);
    if (_selectedImageId == item.id) _selectedImageId = null;
    _undoStack.push(CanvasAction(imagesRemoved: [item]));
    _touch();
  }

  void selectImage(String? id) {
    if (_selectedImageId == id) return;
    _selectedImageId = id;
    notifyListeners();
  }

  // ------------------------------------------------------------------
  // TextItems (cajas de texto)
  // ------------------------------------------------------------------

  String? _editingTextId;

  /// Estado de la caja al empezar a editarla (null = caja nueva). Con él se
  /// empuja UNA acción de deshacer al terminar, no una por tecla.
  TextItem? _editingTextBefore;

  String? get editingTextId => _editingTextId;

  /// Caja de texto visible y editable bajo [worldPoint] (la de más arriba).
  TextItem? textItemAt(Offset worldPoint) {
    for (final t in page.textItems.reversed) {
      if (_isLayerVisible(t.layerIndex) &&
          !_isLayerLocked(t.layerIndex) &&
          t.contains(worldPoint)) {
        return t;
      }
    }
    return null;
  }

  /// Crea una caja vacía y la pone en edición. No entra en deshacer hasta
  /// que [commitEditingText] confirme que tiene contenido.
  void addTextItem(Offset worldPoint) {
    final item = TextItem(
      id: newId('txt'),
      x: worldPoint.dx,
      y: worldPoint.dy,
      width: kDefaultTextWidth,
      text: '',
      colorValue: _color.toARGB32(),
      layerIndex: _activeLayerIndex,
    );
    page.textItems.add(item);
    _editingTextId = item.id;
    _editingTextBefore = null;
    _touch();
  }

  /// Pone una caja existente en edición.
  void beginEditingText(TextItem item) {
    if (_isLayerLocked(item.layerIndex)) return;
    commitEditingText();
    _editingTextId = item.id;
    _editingTextBefore = item;
    notifyListeners();
  }

  void updateTextItem(TextItem item) {
    final index = page.textItems.indexWhere((t) => t.id == item.id);
    if (index >= 0) {
      page.textItems[index] = item;
      // Repinta; el guardado se agenda con el debounce normal (no por tecla).
      _touch();
    }
  }

  /// Termina la edición en curso: una caja vacía se descarta y el resto
  /// empuja una sola acción de deshacer (añadir o reemplazar). Idempotente.
  void commitEditingText() {
    final id = _editingTextId;
    if (id == null) return;
    final before = _editingTextBefore;
    _editingTextId = null;
    _editingTextBefore = null;
    final index = page.textItems.indexWhere((t) => t.id == id);
    if (index < 0) return;
    final current = page.textItems[index];
    if (current.text.trim().isEmpty) {
      page.textItems.removeAt(index);
      if (before != null) _undoStack.push(CanvasAction(textItemsRemoved: [before]));
    } else if (before == null) {
      _undoStack.push(CanvasAction(textItemsAdded: [current]));
    } else if (jsonEncode(before.toJson()) != jsonEncode(current.toJson())) {
      _undoStack.push(CanvasAction(
        textItemsRemoved: [before],
        textItemsAdded: [current],
      ));
    }
    _touch();
  }

  /// Elimina la caja en edición (o la indicada).
  void removeTextItem(TextItem item) {
    if (_isLayerLocked(item.layerIndex)) return;
    final before = _editingTextId == item.id ? _editingTextBefore : item;
    final wasEditing = _editingTextId == item.id;
    page.textItems.removeWhere((t) => t.id == item.id);
    if (wasEditing) {
      _editingTextId = null;
      _editingTextBefore = null;
    }
    if (before != null) _undoStack.push(CanvasAction(textItemsRemoved: [before]));
    _touch();
  }

  // ------------------------------------------------------------------
  // Bucket fill (relleno de áreas)
  // ------------------------------------------------------------------

  /// Rellena el área más cercana al punto con el color actual.
  void _bucketFill(Offset worldPoint) {
    if (_isLayerLocked(_activeLayerIndex)) {
      _onLayerBlocked?.call();
      return;
    }
    // --- Paso 1: buscar un trazo individual cuyo contorno encierre el punto ---
    Stroke? enclosingStroke;
    var bestDistance = double.infinity;

    for (final stroke in page.strokes) {
      if (!_isLayerVisible(stroke.layerIndex)) continue;
      if (!stroke.paintBounds.contains(worldPoint)) continue;
      final outline = StrokeEngine.outlineFor(stroke);
      if (outline.length < 3) continue;
      if (pointInPolygon(worldPoint, outline)) {
        final center = polygonCenter(outline);
        final dist = (worldPoint - center).distance;
        if (dist < bestDistance) {
          bestDistance = dist;
          enclosingStroke = stroke;
        }
      }
    }

    if (enclosingStroke != null) {
      // Rellena el trazo encontrado directamente.
      final fillStroke = enclosingStroke.copyWith(
        id: newId('st'),
        fillColorValue: _color.toARGB32(),
        layerIndex: _activeLayerIndex,
      );
      page.strokes.add(fillStroke);
      _undoStack.push(CanvasAction(strokesAdded: [fillStroke]));
      _touch();
      return;
    }

    // --- Paso 2: buscar entre trazos agrupados (forma cerrada por
    //     múltiples trazos). Agrupa trazos cercanos en componentes
    //     conectados y comprueba si el punto está dentro del bounding
    //     polygon de cada componente. ---
    final visibleStrokes =
        page.strokes.where((s) => _isLayerVisible(s.layerIndex)).toList();
    if (visibleStrokes.isEmpty) return;

    // Agrupar trazos cercanos en componentes conectados.
    final components = groupStrokesIntoComponents(visibleStrokes, 80.0);

    for (final component in components) {
      // Calcular el polígono delimitador de todos los trazos del componente.
      final allPoints = <Offset>[];
      for (final s in component) {
        for (final p in s.points) {
          allPoints.add(p.offset);
        }
      }
      if (allPoints.length < 3) continue;

      // Convex hull como polígono aproximado.
      final hull = convexHull(allPoints);
      if (hull.length < 3) continue;

      if (pointInPolygon(worldPoint, hull)) {
        // El punto está dentro del componente: crea un fill que cubra
        // el área usando el polígono convexo como referencia.
        final fillStroke = component.first.copyWith(
          id: newId('st'),
          fillColorValue: _color.toARGB32(),
          layerIndex: _activeLayerIndex,
        );
        page.strokes.add(fillStroke);
        _undoStack.push(CanvasAction(strokesAdded: [fillStroke]));
        _touch();
        return;
      }
    }
  }

  // ------------------------------------------------------------------
  // Persistencia
  // ------------------------------------------------------------------

  /// Marca el documento como modificado y agenda guardado automático
  /// (debounced) para no perder trazos ante cierres inesperados.
  @override
  void _touch() {
    _note.updatedAt = DateTime.now();
    _dirty = true;
    _contentVersion++;
    notifyListeners();
    _scheduleSave();
  }

  /// Repinta la capa confirmada sin agendar guardado (arrastres en vivo).
  /// El cambio se persiste con el `_touch()` del commit al soltar.
  @override
  void _touchLive() {
    _contentVersion++;
    notifyListeners();
  }

  // ---- Audio sincronizado ----

  /// Inicio de la grabación en curso (la pone la UI). Mientras no es null,
  /// cada trazo nuevo guarda su instante (`Stroke.ts`).
  int? recordingStartedAt;

  /// Reproducción: los trazos grabados después de este instante se pintan
  /// tenues (la escritura «se reproduce» con el audio). null = normal.
  int? get replayUntil => _replayUntil;
  int? _replayUntil;

  void setReplayUntil(int? ms) {
    if (ms == _replayUntil) return;
    _replayUntil = ms;
    _touchLive();
  }

  /// Toque corto del dedo sobre el lienzo (la barra de audio lo usa para
  /// saltar al momento de un trazo). Devuelve true si lo consumió.
  bool Function(Offset world)? onCanvasTap;

  /// Trazo bajo [world] (tolerancia constante en pantalla).
  Stroke? strokeAt(Offset world) =>
      StrokeEngine.findStrokeAt(world, page.strokes, maxDistance: 12 / _scale);

  void addRecording(AudioRecording rec) {
    _note.recordings.add(rec);
    _touch();
  }

  void removeRecording(String id) {
    _note.recordings.removeWhere((r) => r.id == id);
    _touch();
  }

  /// Grabación que contiene el instante [ts] de un trazo (para saltar a él).
  ({AudioRecording rec, Duration at})? recordingAtStroke(Stroke s) {
    final ts = s.ts;
    if (ts == null) return null;
    for (final r in _note.recordings) {
      if (ts >= r.startedAt && ts <= r.startedAt + r.durationMs) {
        return (rec: r, at: Duration(milliseconds: ts - r.startedAt));
      }
    }
    return null;
  }

  /// Hay cambios sin guardar.
  bool _dirty = false;
  bool _disposed = false;

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(kSaveDebounce, () async {
      await saveNow();
      // Replica a la nube si la UI registró un callback (sesión iniciada).
      // La UI decide con qué frecuencia sube realmente (debounce propio).
      final sync = onRemoteSync;
      if (!_disposed && sync != null) unawaited(sync(_note));
    });
  }

  /// Reemplaza el note completo (tras restaurar desde la nube).
  void replaceNote(Note note, {String? notebookId}) {
    _note = note;
    if (notebookId != null) _notebookId = notebookId;
    _pageIndex = 0;
    _undoStacks.clear(); // otra nota: lo anterior ya no aplica
    _resetPageState();
    _viewInitialized = false;
    _touch();
  }

  /// Cambia a otra nota ya guardada (pestañas) **sin** marcarla como
  /// modificada: su `updatedAt` decide quién gana al sincronizar con Drive.
  void openNote(Note note) {
    _note = note;
    _pageIndex = 0;
    _pendingFront = null;
    _replayUntil = null;
    onCanvasTap = null;
    _resetPageState();
    _viewInitialized = false;
    _contentVersion++;
    notifyListeners();
  }

  /// Compatibilidad: acepta un Document y lo convierte a Note interno.
  void replaceDocument(Document doc) {
    replaceNote(
      Note(
        id: doc.id,
        title: doc.title,
        createdAt: doc.createdAt,
        updatedAt: doc.updatedAt,
        pages: doc.pages,
      ),
    );
  }

  /// Guarda de inmediato si hay cambios pendientes. Seguro de llamar varias
  /// veces: si no hay cambios no escribe nada.
  Future<void> saveNow() async {
    _saveTimer?.cancel();
    if (!_dirty || _notebookId.isEmpty) return;
    _dirty = false;
    try {
      await _storage.saveNote(_notebookId, _note);
      _saveFailing = false;
    } catch (e, st) {
      _dirty = true; // se reintentará en el siguiente guardado
      debugPrint('CanvasController.saveNow: $e');
      // Avisa una sola vez por racha de fallos (no en cada reintento).
      if (!_saveFailing) {
        _saveFailing = true;
        unawaited(ErrorLog.record(e, st, context: 'guardar nota'));
        if (!_disposed) onSaveError?.call(e);
      }
    }
  }

  /// Hay una racha de guardados fallidos (ya avisada a la UI).
  bool _saveFailing = false;

  /// La UI muestra el aviso cuando el guardado local falla (disco lleno…).
  void Function(Object error)? onSaveError;

  /// Cancela el autoguardado pendiente y guarda lo que falte. La UI debe
  /// esperar este Future antes de cerrar el editor.
  Future<void> flush() => saveNow();

  @override
  void dispose() {
    _disposed = true;
    _saveTimer?.cancel();
    _holdTimer?.cancel();
    _laserTicker?.cancel();
    if (_strokeSettingsTimer?.isActive ?? false) {
      _strokeSettingsTimer!.cancel();
      _writeStrokeSettings(); // no perder el último ajuste al salir
    }
    // Red de seguridad: si la UI no llamó a flush(), guardar lo pendiente.
    if (_dirty) unawaited(saveNow());
    _toolContextNotifier.dispose();
    _bottomBarContextNotifier.dispose();
    super.dispose();
  }
}
