// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:math';
import 'dart:ui';

import 'package:perfect_freehand/perfect_freehand.dart'
    hide StrokePoint; // evita colisión con nuestro modelo StrokePoint

import '../models/stroke.dart';

/// Motor de trazado: usa `perfect_freehand` para convertir los puntos crudos
/// de un trazo en un polígono suavizado, con grosor variable según presión.
///
/// Cada herramienta tiene su propia "personalidad":
/// - lapicero: trazo uniforme (thinning 0), filo definido.
/// - lápiz: grosor variable con la presión (thinning alto) y puntas afiladas.
/// - resaltador: trazo ancho, sin variación de grosor, muy "streamlined".
class StrokeEngine {
  const StrokeEngine._();

  // Caché de polígonos y Paths de trazos confirmados, **por instancia**.
  // Un Stroke es inmutable (mover/transformar/borrar crea otra instancia),
  // así que la caché nunca queda obsoleta y el GC la libera junto con el
  // trazo: no hay que invalidar a mano ni puede crecer sin límite.
  static final Expando<List<Offset>> _outlineCache = Expando('outline');
  static final Expando<Path> _pathCache = Expando('path');

  /// Opciones de `perfect_freehand` para una herramienta dada.
  ///
  /// Si se proporcionan [thinning], [smoothing] o [streamline], se usan
  /// como overrides de los valores por defecto de cada herramienta.
  static StrokeOptions optionsFor(
    ToolType tool,
    double size, {
    double? thinning,
    double? smoothing,
    double? streamline,
  }) {
    switch (tool) {
      case ToolType.pen:
        return StrokeOptions(
          size: size,
          thinning: thinning ?? 0,
          smoothing: smoothing ?? 0.5,
          streamline: streamline ?? 0.45,
          simulatePressure: false,
        );
      case ToolType.pencil:
        return StrokeOptions(
          size: size,
          thinning: thinning ?? 0.55,
          smoothing: smoothing ?? 0.5,
          streamline: streamline ?? 0.5,
          simulatePressure: false,
          // Puntas afiladas, estilo lápiz de grafito.
          start: StrokeEndOptions.start(taperEnabled: true, customTaper: 0.35),
          end: StrokeEndOptions.end(taperEnabled: true, customTaper: 0.35),
        );
      case ToolType.highlighter:
        return StrokeOptions(
          size: size,
          thinning: thinning ?? 0,
          smoothing: smoothing ?? 0.6,
          streamline: streamline ?? 0.75,
          simulatePressure: false,
          isComplete: true,
        );
      case ToolType.calligraphy:
        return StrokeOptions(
          size: size,
          thinning: thinning ?? 0.3,
          smoothing: smoothing ?? 0.4,
          streamline: streamline ?? 0.35,
          simulatePressure: true,
          start: StrokeEndOptions.start(taperEnabled: true, customTaper: 0.2),
          end: StrokeEndOptions.end(taperEnabled: true, customTaper: 0.15),
        );
      case ToolType.marker:
        return StrokeOptions(
          size: size,
          thinning: thinning ?? 0,
          smoothing: smoothing ?? 0.65,
          streamline: streamline ?? 0.7,
          simulatePressure: false,
        );
      case ToolType.spray:
        return StrokeOptions(
          size: size * 1.8,
          thinning: thinning ?? 0,
          smoothing: smoothing ?? 0.4,
          streamline: streamline ?? 0.3,
          simulatePressure: false,
          isComplete: true,
        );
      case ToolType.brush:
        return StrokeOptions(
          size: size,
          thinning: thinning ?? 0.4,
          smoothing: smoothing ?? 0.55,
          streamline: streamline ?? 0.6,
          simulatePressure: true,
          start: StrokeEndOptions.start(taperEnabled: true, customTaper: 0.3),
          end: StrokeEndOptions.end(taperEnabled: true, customTaper: 0.25),
        );
      case ToolType.tape:
      case ToolType.eraser:
      case ToolType.select:
      case ToolType.lasso:
      case ToolType.bucket:
      case ToolType.text:
        // Herramientas que no generan trazos con getStroke.
        return StrokeOptions(size: size, thinning: 0, simulatePressure: false);
    }
  }

  /// Opciones para un trazo confirmado (respeta sus ajustes guardados).
  static StrokeOptions optionsForStroke(Stroke stroke) => optionsFor(
        stroke.tool,
        stroke.size,
        thinning: stroke.thinning,
        smoothing: stroke.smoothing,
        streamline: stroke.streamline,
      );

  /// Polígono (lista de puntos) que envuelve el trazo, listo para rellenar.
  /// Cacheado por instancia de [Stroke].
  static List<Offset> outlineFor(Stroke stroke) {
    final cached = _outlineCache[stroke];
    if (cached != null) return cached;
    final outline = stroke.tool == ToolType.tape
        ? tapeOutline(stroke.points, stroke.size)
        : _inkOutline(stroke.points, optionsForStroke(stroke));
    _outlineCache[stroke] = outline;
    return outline;
  }

  /// [Path] rellenable del trazo, cacheado por instancia (evita reconstruir
  /// el Path en cada frame de pintado).
  static Path pathFor(Stroke stroke) {
    final cached = _pathCache[stroke];
    if (cached != null) return cached;
    final path = Path();
    for (final poly in outlinesFor(stroke)) {
      path.addPolygon(poly, true);
    }
    _pathCache[stroke] = path;
    return path;
  }

  /// Polígonos que forman el trazo: uno, o uno por guion/punto si la línea
  /// es discontinua o punteada.
  static List<List<Offset>> outlinesFor(Stroke stroke) {
    final dash = stroke.dash;
    if (dash == null || stroke.points.length < 2 || stroke.tool == ToolType.tape) return [outlineFor(stroke)];
    final on = dash == 'dot' ? stroke.size * 0.1 : stroke.size * 3;
    final off = dash == 'dot' ? stroke.size * 1.8 : stroke.size * 2;
    final base = optionsForStroke(stroke);
    // Sin afinar los extremos: cada guion es un trozo uniforme.
    final options = StrokeOptions(
      size: base.size,
      thinning: base.thinning,
      smoothing: base.smoothing,
      streamline: base.streamline,
      simulatePressure: base.simulatePressure,
    );
    final out = <List<Offset>>[];
    var piece = <StrokePoint>[stroke.points.first];
    var drawing = true;
    var left = on;
    for (var i = 1; i < stroke.points.length; i++) {
      var a = stroke.points[i - 1].offset;
      final b = stroke.points[i].offset;
      var d = (b - a).distance;
      while (d > 0) {
        final step = d < left ? d : left;
        final t = step / d;
        final p = Offset.lerp(a, b, t)!;
        if (drawing) piece.add(StrokePoint.fromOffset(p, stroke.points[i].pressure));
        a = p;
        d -= step;
        left -= step;
        if (left <= 1e-9) {
          if (drawing) {
            if (piece.length == 1) piece.add(StrokePoint.fromOffset(p + const Offset(0.01, 0), piece.first.pressure));
            out.add(getStroke(_vectors(piece), options: options));
          }
          drawing = !drawing;
          left = drawing ? on : off;
          piece = [StrokePoint.fromOffset(p, stroke.points[i].pressure)];
        }
      }
    }
    if (drawing && piece.length > 1) out.add(getStroke(_vectors(piece), options: options));
    return out.where((p) => p.length >= 3).toList();
  }

  /// Polígono del trazo en progreso (aún sin confirmar).
  static List<Offset> outlineForPoints(
    List<StrokePoint> points,
    ToolType tool,
    double size, {
    double? thinning,
    double? smoothing,
    double? streamline,
  }) {
    if (tool == ToolType.tape) return tapeOutline(points, size);
    return _inkOutline(
      points,
      optionsFor(
        tool,
        size,
        thinning: thinning,
        smoothing: smoothing,
        streamline: streamline,
      ),
    );
  }

  /// Contorno de tinta. Un trazo que no se mueve es un **punto**: un círculo
  /// del grosor de la pluma (`getStroke` lo dibujaba como una raya ladeada, o
  /// como nada con las puntas afiladas del lápiz).
  static List<Offset> _inkOutline(List<StrokePoint> points, StrokeOptions options) {
    if (points.isEmpty) return const [];
    final first = points.first;
    if (points.length < 4 && points.every((p) => (p.offset - first.offset).distance < 0.05)) {
      final r = options.size * (0.5 - options.thinning * (0.5 - first.pressure));
      return [
        for (var i = 0; i < 24; i++) first.offset + Offset.fromDirection(i * pi / 12, max(r, options.size * 0.3)),
      ];
    }
    // Con `isComplete` la tinta llega al último punto real. Sin él, el
    // estabilizador dejaba la punta atrás: trazos cortados al levantar y
    // sensación de retraso al escribir.
    return getStroke(_vectors(points), options: options.copyWith(isComplete: true));
  }

  /// Cinta: rectángulo recto de grosor [size] del primer al último punto.
  static List<Offset> tapeOutline(List<StrokePoint> points, double size) {
    if (points.isEmpty) return const [];
    final a = points.first.offset, b = points.last.offset;
    final d = b - a;
    final len = d.distance;
    final dir = len < 1e-6 ? const Offset(1, 0) : d / len;
    final n = Offset(-dir.dy, dir.dx) * (size / 2);
    final cap = dir * 2;
    return [a - cap + n, b + cap + n, b + cap - n, a - cap - n];
  }

  /// Cinta destapada (se ve lo de debajo).
  static bool isTapeOpen(Stroke s) => s.tool == ToolType.tape && s.shapeType == 'tapeOpen';

  static List<PointVector> _vectors(List<StrokePoint> points) => [
        for (final p in points) PointVector(p.x, p.y, p.pressure),
      ];

  /// Color con el que se pinta cada herramienta. El resaltador se dibuja
  /// translúcido para que el texto/líneas de la plantilla se vean debajo.
  static Color paintColor(Stroke stroke) {
    if (stroke.tool == ToolType.highlighter) {
      return stroke.color.withValues(alpha: 0.38);
    }
    if (stroke.tool == ToolType.marker) {
      return stroke.color.withValues(alpha: 0.55);
    }
    if (stroke.tool == ToolType.spray) {
      return stroke.color.withValues(alpha: 0.25);
    }
    if (stroke.tool == ToolType.tape) {
      return stroke.color.withValues(alpha: isTapeOpen(stroke) ? 0.15 : 1);
    }
    return stroke.color;
  }

  // ------------------------------------------------------------------
  // Hit-test de trazos (herramienta select)
  // ------------------------------------------------------------------

  /// Distancia mínima desde [worldPoint] hasta el trazo [stroke].
  ///
  /// Itera los segmentos entre puntos consecutivos y calcula la distancia
  /// perpendicular al segmento (o la distancia a los extremos). El resultado
  /// se usa como hit-test: si la distancia es menor que `stroke.size / 2`,
  /// el punto está "sobre" el trazo.
  static double distanceToStroke(Offset worldPoint, Stroke stroke) {
    if (stroke.points.isEmpty) return double.infinity;
    var minDist = double.infinity;
    for (var i = 0; i < stroke.points.length - 1; i++) {
      final a = stroke.points[i].offset;
      final b = stroke.points[i + 1].offset;
      final dist = _pointToSegmentDistance(worldPoint, a, b);
      if (dist < minDist) minDist = dist;
    }
    // También check el primer y último punto.
    final first = stroke.points.first.offset;
    final last = stroke.points.last.offset;
    final dFirst = (worldPoint - first).distance;
    final dLast = (worldPoint - last).distance;
    if (dFirst < minDist) minDist = dFirst;
    if (dLast < minDist) minDist = dLast;
    return minDist;
  }

  /// Encuentra el trazo más cercano a [worldPoint] en [strokes].
  ///
  /// Devuelve el trazo cuyo borde está más cerca del punto, o null si
  /// ningún trazo está dentro de [maxDistance].
  static Stroke? findStrokeAt(
    Offset worldPoint,
    List<Stroke> strokes, {
    double maxDistance = 20.0,
  }) {
    Stroke? closest;
    var closestDist = double.infinity;
    for (final stroke in strokes) {
      // Descarte rápido por rectángulo antes del cálculo por segmentos.
      if (!stroke.pointBounds.inflate(maxDistance).contains(worldPoint)) {
        continue;
      }
      final dist = distanceToStroke(worldPoint, stroke);
      if (dist < closestDist) {
        closestDist = dist;
        closest = stroke;
      }
    }
    if (closestDist <= maxDistance) return closest;
    return null;
  }

  /// Distancia desde un punto [p] al segmento [a]-[b].
  static double _pointToSegmentDistance(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final ap = p - a;
    final abLenSq = ab.distanceSquared;
    if (abLenSq < 1e-10) return (p - a).distance;
    final t = (ap.dx * ab.dx + ap.dy * ab.dy) / abLenSq;
    final tClamped = t.clamp(0.0, 1.0);
    final closest = a + ab * tClamped;
    return (p - closest).distance;
  }
}
