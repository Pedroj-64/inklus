// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../models/note.dart';
import '../../services/drive_sync_service.dart';
import '../../services/search_service.dart';
import '../../services/storage_service.dart';
import '../../services/version_history_service.dart';

/// Lo que comparten los editores de documento, hoja y libro con el lienzo:
/// autoguardado (600 ms), copia en Drive agrupada (como mucho cada 20 s y al
/// salir), instantánea en el historial local al abrir e índice de búsqueda
/// al salir. El editor cambia `note.body` y llama a [changed].
class StudyNoteSession {
  StudyNoteSession(this.note, this.notebookId, {StorageService? storage})
      : _storage = storage ?? StorageService.instance {
    unawaited(VersionHistoryService().snapshot(note));
  }

  final Note note;
  final String notebookId;
  final StorageService _storage;

  /// Avisa de un fallo al guardar (la UI muestra un aviso).
  VoidCallback? onSaveError;

  /// Vuelca el estado del editor en `note.body` justo antes de guardar (así
  /// no se serializa el documento en cada tecla).
  VoidCallback? beforeSave;

  Timer? _saveTimer;
  Timer? _remoteTimer;
  bool _dirty = false;
  bool _remotePending = false;
  Future<void>? _saving;

  static const _saveDelay = Duration(milliseconds: 600);
  static const _remoteDelay = Duration(seconds: 20);

  bool get isDirty => _dirty;

  /// El contenido cambió: se guardará en breve.
  void changed() {
    _dirty = true;
    _saveTimer?.cancel();
    _saveTimer = Timer(_saveDelay, () => unawaited(_save()));
  }

  Future<void> _save() async {
    _saveTimer?.cancel();
    if (!_dirty) return _saving;
    _dirty = false;
    beforeSave?.call();
    final previous = _saving;
    final run = () async {
      await previous;
      try {
        await _storage.saveNote(notebookId, note);
        _remotePending = true;
        _remoteTimer ??= Timer(_remoteDelay, () => unawaited(_runRemote()));
      } catch (e) {
        debugPrint('StudyNoteSession: guardado falló: $e');
        _dirty = true;
        onSaveError?.call();
      }
    }();
    _saving = run;
    return run;
  }

  Future<void> _runRemote() async {
    _remoteTimer?.cancel();
    _remoteTimer = null;
    if (!_remotePending) return;
    _remotePending = false;
    final sync = DriveSyncService.instance;
    if (!sync.isSignedIn) return;
    try {
      final meta = (await _storage.loadIndex()).where((m) => m.id == notebookId).firstOrNull;
      if (meta != null && !meta.isSyncEnabled) return;
      await sync.backupNote(note, notebookId: notebookId, notebookTitle: meta?.title);
    } catch (e) {
      debugPrint('StudyNoteSession: sync falló: $e');
    }
  }

  /// Guarda lo pendiente (antes de salir del editor).
  Future<void> flush() => _save();

  /// Al cerrar: guarda, indexa para la búsqueda y sube lo pendiente.
  Future<void> close() async {
    await flush();
    await SearchService.instance.indexNote(notebookId, note);
    unawaited(_runRemote());
  }
}
