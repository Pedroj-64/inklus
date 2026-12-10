// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';

/// Botones físicos de un lápiz. [tail] es el del extremo (USI 2.0, Android 14).
enum PenButton { primary, secondary, tail }

/// Lo que puede hacer un botón del lápiz.
enum PenAction { none, eraser, previousTool, nextPen, highlighter, lasso, undo, redo }

/// Acciones que tienen sentido al **mantener pulsado y escribir** (herramienta
/// temporal para ese trazo).
const kHoldActions = [PenAction.none, PenAction.eraser, PenAction.lasso];

/// Gesto con el botón de un lápiz.
enum PenGesture { hold, click, doubleClick }

/// Acciones de un botón.
@immutable
class PenButtonActions {
  const PenButtonActions({
    this.hold = PenAction.eraser,
    this.click = PenAction.none,
    this.doubleClick = PenAction.eraser,
  });

  final PenAction hold;
  final PenAction click;
  final PenAction doubleClick;

  PenAction operator [](PenGesture g) => switch (g) {
        PenGesture.hold => hold,
        PenGesture.click => click,
        PenGesture.doubleClick => doubleClick,
      };

  PenButtonActions copyWith(PenGesture g, PenAction a) => PenButtonActions(
        hold: g == PenGesture.hold ? a : hold,
        click: g == PenGesture.click ? a : click,
        doubleClick: g == PenGesture.doubleClick ? a : doubleClick,
      );

  Map<String, dynamic> toJson() => {'hold': hold.name, 'click': click.name, 'double': doubleClick.name};

  factory PenButtonActions.fromJson(Map<String, dynamic> j) {
    const d = PenButtonActions();
    PenAction read(String key, PenAction fallback) =>
        PenAction.values.where((a) => a.name == j[key]).firstOrNull ?? fallback;
    final hold = read('hold', d.hold);
    return PenButtonActions(
      hold: kHoldActions.contains(hold) ? hold : d.hold,
      click: read('click', d.click),
      doubleClick: read('double', d.doubleClick),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PenButtonActions &&
      other.hold == hold &&
      other.click == click &&
      other.doubleClick == doubleClick;

  @override
  int get hashCode => Object.hash(hold, click, doubleClick);
}

/// Botones pulsados según la máscara de un evento de puntero del lápiz.
/// `PenInput.kt` ya unificó lo que manda cada marca a estos dos.
Set<PenButton> penButtonsFrom(int buttons) => {
      if (buttons & kPrimaryStylusButton != 0) PenButton.primary,
      if (buttons & kSecondaryStylusButton != 0) PenButton.secondary,
    };

/// Presión del lápiz en 0–1 según el rango que declara el dispositivo. Hay
/// digitalizadores que informan por encima de 1: antes se descartaban.
double normalizedPressure(PointerEvent e) {
  final range = e.pressureMax - e.pressureMin;
  if (range <= 0 || e.pressure <= e.pressureMin) return 0;
  return ((e.pressure - e.pressureMin) / range).clamp(0.0, 1.0);
}

// Códigos de tecla de Android (KeyEvent.KEYCODE_*).
const _pageUp = 92, _pageDown = 93, _stylusPrimary = 308, _stylusTail = 311;

/// Qué botón es una tecla enviada por un lápiz, si se sabe sin enseñárselo:
/// las estándar de Android 14, Re Pág/Av Pág (lápices Bluetooth de dos
/// botones) y, en un lápiz, cualquier otro código propio de la marca (p. ej.
/// 718, el doble toque del M-Pencil de Huawei).
PenButton? penButtonForKey(int code) => switch (code) {
      >= _stylusPrimary && <= _stylusTail =>
        PenButton.values[(code - _stylusPrimary).clamp(0, PenButton.values.length - 1)],
      _pageDown => PenButton.secondary,
      _ => PenButton.primary,
    };

/// true si la tecla avisa al pulsar y al soltar (se puede mantener). Las de
/// cada marca solo avisan «hubo un toque».
bool penKeyHolds(int code) =>
    code == _pageUp || code == _pageDown || (code >= _stylusPrimary && code <= _stylusTail);

/// Convierte pulsaciones en gestos: clic, doble clic o mantener.
///
/// Un botón puede llegar por dos vías (máscara del puntero y tecla); se
/// cuenta una sola vez. Si se escribe con el botón pulsado, al soltarlo **no**
/// hay clic.
class PenButtonDecoder {
  PenButtonDecoder({
    required this.onGesture,
    required this.actionsFor,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final void Function(PenButton button, PenGesture gesture) onGesture;
  final PenButtonActions Function(PenButton) actionsFor;
  final DateTime Function() _now;

  static const doubleWindow = Duration(milliseconds: 350);

  /// Más tiempo pulsado no es un clic: se iba a escribir y no se escribió.
  static const clickMax = Duration(milliseconds: 600);

  Set<PenButton> _pointer = const {};
  final Set<PenButton> _keys = {};
  final Map<PenButton, DateTime> _downAt = {};
  final Set<PenButton> _used = {};
  final Map<PenButton, Timer> _waiting = {};

  Set<PenButton> get held => {..._pointer, ..._keys};

  /// Botones según el último evento de puntero del lápiz.
  void pointer(Set<PenButton> now) {
    if (setEquals(now, _pointer)) return;
    _change(() => _pointer = now);
  }

  void key(PenButton b, {required bool down}) => _change(() => down ? _keys.add(b) : _keys.remove(b));

  /// Se empezó a escribir con los botones pulsados: ya no son un clic.
  void markUsed() => _used.addAll(held);

  void _change(void Function() apply) {
    final before = held;
    apply();
    final after = held;
    for (final b in after.difference(before)) {
      _downAt[b] = _now();
    }
    for (final b in before.difference(after)) {
      final at = _downAt.remove(b);
      if (_used.remove(b) || at == null || _now().difference(at) > clickMax) continue;
      tap(b);
    }
  }

  /// Una pulsación completa (también la de lápices que solo avisan «toque»).
  void tap(PenButton b) {
    final pending = _waiting.remove(b);
    if (pending != null) {
      pending.cancel();
      onGesture(b, PenGesture.doubleClick);
    } else if (actionsFor(b).doubleClick == PenAction.none) {
      onGesture(b, PenGesture.click); // sin doble clic no hay que esperar
    } else {
      _waiting[b] = Timer(doubleWindow, () {
        _waiting.remove(b);
        onGesture(b, PenGesture.click);
      });
    }
  }

  /// Olvida lo pulsado (la app perdió el foco: puede no llegar el «soltar»).
  void reset() {
    for (final t in _waiting.values) {
      t.cancel();
    }
    _waiting.clear();
    _pointer = const {};
    _keys.clear();
    _downAt.clear();
    _used.clear();
  }
}
