// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/note.dart';

/// Módulos de estudio que cada uno enciende o apaga en Configuración. Un
/// módulo apagado desaparece de los menús de "Nuevo" (sus notas existentes
/// se siguen abriendo: apagar nunca esconde contenido).
enum StudyModule {
  document,
  sheet,
  book,

  /// Hoja matemática y gráficas de funciones (en el lienzo y en los documentos).
  math;

  NoteKind? get kind => switch (this) {
        document => NoteKind.document,
        sheet => NoteKind.sheet,
        book => NoteKind.book,
        math => NoteKind.math,
      };
}

abstract final class StudyModules {
  static const _pref = 'study_modules_off';

  /// Módulos encendidos (todos por defecto).
  static final ValueNotifier<Set<StudyModule>> enabled =
      ValueNotifier(StudyModule.values.toSet());

  static bool isOn(StudyModule m) => enabled.value.contains(m);

  /// Tipos de nota que se pueden crear ahora (la tinta siempre).
  static List<NoteKind> get creatableKinds => [
        NoteKind.ink,
        for (final m in StudyModule.values)
          if (m.kind != null && isOn(m)) m.kind!,
      ];

  static Future<void> load() async {
    try {
      final off = (await SharedPreferences.getInstance()).getStringList(_pref) ?? const [];
      enabled.value = {
        for (final m in StudyModule.values)
          if (!off.contains(m.name)) m,
      };
    } catch (_) {}
  }

  static Future<void> set(StudyModule m, bool on) async {
    enabled.value = {...enabled.value.where((x) => x != m), if (on) m};
    try {
      await (await SharedPreferences.getInstance()).setStringList(_pref, [
        for (final x in StudyModule.values)
          if (!enabled.value.contains(x)) x.name,
      ]);
    } catch (_) {}
  }
}
