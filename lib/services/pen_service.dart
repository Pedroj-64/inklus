// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/pen_buttons.dart';

/// El lápiz que se está usando, según Android.
@immutable
class PenDevice {
  const PenDevice({required this.name, this.maker = '', this.model = '', this.vendorId = 0, this.productId = 0});

  final String name;

  /// Fabricante y modelo de la tableta.
  final String maker;
  final String model;
  final int vendorId;
  final int productId;

  factory PenDevice.fromMap(Map<Object?, Object?> m) => PenDevice(
        name: m['name'] as String? ?? '',
        maker: m['maker'] as String? ?? '',
        model: m['model'] as String? ?? '',
        vendorId: (m['vendor'] as num?)?.toInt() ?? 0,
        productId: (m['product'] as num?)?.toInt() ?? 0,
      );

  /// Nombre comercial si el dispositivo lo trae (lápices Bluetooth: «Xiaomi
  /// Smart Pen», «Lenovo Precision Pen»…); null si es el nombre interno del
  /// digitalizador («sec_e-pen», «himax-pen»), que al usuario no le dice nada.
  String? get commercialName =>
      name.contains(' ') && RegExp(r'\b(pen|stylo)\b|pencil|stylus', caseSensitive: false).hasMatch(name)
          ? name.replaceFirst(RegExp(r'\s+(mouse|keyboard|consumer control)$', caseSensitive: false), '')
          : null;

  /// Marca de la tableta con mayúscula inicial («HUAWEI» → «Huawei»).
  String get brand =>
      maker.isEmpty ? '' : maker[0].toUpperCase() + maker.substring(1).toLowerCase();
}

/// Lápices: cuál es, qué botones tiene y qué hace cada uno.
///
/// `PenInput.kt` unifica lo que manda cada marca; aquí se decide la acción y
/// la ejecuta quien esté delante ([attach]): el editor o la pantalla «Lápiz».
class PenService extends ChangeNotifier {
  PenService({this.persist = true}) {
    _channel.setMethodCallHandler(_onNative);
  }

  static final instance = PenService();

  static const _channel = MethodChannel('inklus/pen');
  static const _pref = 'pen_buttons_v1';

  final bool persist;

  PenDevice? device;
  final Map<PenButton, PenButtonActions> _actions = {};

  /// Botones que se han visto funcionar (la pantalla «Lápiz» enseña esos).
  final Set<PenButton> seen = {};

  /// Teclas enseñadas a mano: 'código|dispositivo' → botón y si se mantiene.
  final Map<String, ({PenButton button, bool holds})> _learned = {};

  /// Último gesto y tecla recibidos (comprobación y diagnóstico).
  ({PenButton button, PenGesture gesture})? lastGesture;
  String? lastKey;

  late final decoder = PenButtonDecoder(onGesture: _onGesture, actionsFor: actionsFor);
  final List<void Function(PenAction)> _handlers = [];
  Future<void>? _loading;

  PenButtonActions actionsFor(PenButton b) => _actions[b] ?? const PenButtonActions();

  /// Herramienta temporal para un trazo que empieza ahora (botón pulsado).
  PenAction get holdAction {
    for (final b in PenButton.values) {
      if (!decoder.held.contains(b)) continue;
      final a = actionsFor(b).hold;
      if (a != PenAction.none) return a;
    }
    return PenAction.none;
  }

  /// [handler] recibe las acciones mientras sea el último registrado.
  void attach(void Function(PenAction) handler) {
    _handlers.add(handler);
    unawaited(_load());
    _configure();
  }

  void detach(void Function(PenAction) handler) {
    _handlers.remove(handler);
    if (_handlers.isEmpty) decoder.reset();
    _configure();
  }

  void setAction(PenButton b, PenGesture g, PenAction a) {
    _actions[b] = actionsFor(b).copyWith(g, a);
    notifyListeners();
    unawaited(_save());
  }

  void resetAll() {
    _actions.clear();
    _learned.clear();
    notifyListeners();
    _configure();
    unawaited(_save());
  }

  /// Botones pulsados según un evento de puntero del lápiz.
  void pointerButtons(int buttons) {
    final now = penButtonsFrom(buttons);
    _markSeen(now);
    decoder.pointer(now);
  }

  // ---- Enseñar un botón ----

  PenButton? _learning;
  ({String key, int code})? _learnDown;
  Timer? _learnTimer;
  bool get isLearning => _learning != null;

  /// La próxima tecla que llegue de un lápiz (o de lo que sea que el sistema
  /// use para él) pasa a ser [button]. null = cancelar.
  void learn(PenButton? button) {
    _learning = button;
    _learnDown = null;
    _learnTimer?.cancel();
    notifyListeners();
    _configure();
  }

  void _learnKey(String key, int code, bool down) {
    if (down) {
      if (_learnDown != null) return;
      _learnDown = (key: key, code: code);
      // Sin «soltar» en este tiempo: el lápiz solo avisa de toques.
      _learnTimer = Timer(PenButtonDecoder.clickMax, () => _finishLearning(holds: false));
    } else if (_learnDown?.key == key) {
      _finishLearning(holds: true);
    }
  }

  void _finishLearning({required bool holds}) {
    final b = _learning, k = _learnDown;
    if (b == null || k == null) return;
    _learned[k.key] = (button: b, holds: holds);
    seen.add(b);
    learn(null);
    unawaited(_save());
  }

  // ---- Android ----

  void _configure() {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    _channel.invokeMethod<void>('configure', {
      'active': _handlers.isNotEmpty,
      'capture': isLearning,
      'learned': _learned.keys.toList(),
    }).catchError((_) {});
  }

  Future<void> _onNative(MethodCall call) async {
    final m = call.arguments;
    if (m is! Map) return;
    switch (call.method) {
      case 'device':
        device = PenDevice.fromMap(m);
        notifyListeners();
      case 'key':
        onKey((m['code'] as num).toInt(), m['device'] as String? ?? '', down: m['down'] == true);
    }
  }

  /// Tecla enviada por un lápiz.
  @visibleForTesting
  void onKey(int code, String deviceName, {required bool down}) {
    final key = '$code|$deviceName';
    lastKey = key;
    if (isLearning) return _learnKey(key, code, down);
    final learned = _learned[key];
    final button = learned?.button ?? penButtonForKey(code);
    if (button == null) return;
    _markSeen({button});
    if (learned?.holds ?? penKeyHolds(code)) {
      decoder.key(button, down: down);
    } else if (down) {
      decoder.tap(button);
    }
    notifyListeners();
  }

  void _markSeen(Set<PenButton> buttons) {
    if (seen.containsAll(buttons)) return;
    seen.addAll(buttons);
    notifyListeners();
    unawaited(_save());
  }

  void _onGesture(PenButton b, PenGesture g) {
    lastGesture = (button: b, gesture: g);
    notifyListeners();
    final action = actionsFor(b)[g];
    if (action != PenAction.none && _handlers.isNotEmpty) _handlers.last(action);
  }

  // ---- Persistencia ----

  Future<void> _load() => _loading ??= () async {
        if (!persist) return;
        try {
          final raw = (await SharedPreferences.getInstance()).getString(_pref);
          if (raw == null) return;
          final j = jsonDecode(raw) as Map<String, dynamic>;
          PenButton? button(Object? name) => PenButton.values.where((b) => b.name == name).firstOrNull;
          for (final e in (j['actions'] as Map<String, dynamic>? ?? const {}).entries) {
            final b = button(e.key);
            if (b != null) _actions.putIfAbsent(b, () => PenButtonActions.fromJson(e.value as Map<String, dynamic>));
          }
          seen.addAll([for (final n in j['seen'] as List? ?? const []) ?button(n)]);
          for (final e in (j['learned'] as Map<String, dynamic>? ?? const {}).entries) {
            final v = e.value as Map<String, dynamic>;
            final b = button(v['button']);
            if (b != null) _learned.putIfAbsent(e.key, () => (button: b, holds: v['holds'] == true));
          }
          notifyListeners();
          _configure();
        } catch (e) {
          debugPrint('PenService._load: $e');
        }
      }();

  Future<void> _save() async {
    if (!persist) return;
    try {
      await _load(); // no pisar lo guardado si aún no se había leído
      await (await SharedPreferences.getInstance()).setString(
        _pref,
        jsonEncode({
          'actions': {for (final e in _actions.entries) e.key.name: e.value.toJson()},
          'seen': [for (final b in seen) b.name],
          'learned': {
            for (final e in _learned.entries) e.key: {'button': e.value.button.name, 'holds': e.value.holds},
          },
        }),
      );
    } catch (e) {
      debugPrint('PenService._save: $e');
    }
  }
}
