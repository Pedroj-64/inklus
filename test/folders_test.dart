// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:inklus/models/folder.dart';
import 'package:inklus/models/note.dart';
import 'package:inklus/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;
  late StorageService storage;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('inklus_folders_');
    storage = StorageService(baseDir: Directory('${tmp.path}/a')..createSync());
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<Map<String, List<String>>> tree([StorageService? s]) async =>
      {for (final f in await (s ?? storage).loadFolders()) f.name: f.notebookIds};

  test('un cuaderno está en una sola carpeta; borrar la carpeta no lo borra', () async {
    final nb = await storage.createNotebook(title: 'Física');
    await storage.saveFolder(const Folder(id: 'a', name: 'Uni'));
    await storage.saveFolder(const Folder(id: 'b', name: 'Casa'));
    await storage.moveToFolder(nb.id, 'a');
    await storage.moveToFolder(nb.id, 'b');
    expect(await tree(), {'Uni': isEmpty, 'Casa': [nb.id]});

    await storage.saveFolder(const Folder(id: 'b', name: 'Hogar', sticker: 'home'));
    expect(await tree(), {'Uni': isEmpty, 'Hogar': [nb.id]}, reason: 'renombrar no la vacía');

    await storage.deleteFolder('b');
    expect(await tree(), {'Uni': isEmpty});
    expect((await storage.loadIndex()).map((m) => m.id), [nb.id]);
  });

  test('un archivo de carpetas dañado no impide abrir la biblioteca', () async {
    final nb = await storage.createNotebook(title: 'Física');
    File('${tmp.path}/a/folders.json').writeAsStringSync('{roto');
    expect(await storage.loadFolders(), isEmpty);
    expect((await storage.loadIndex()).single.id, nb.id);
  });

  test('el respaldo completo lleva las carpetas y las funde', () async {
    final nb = await storage.createNotebook(title: 'Física', sticker: 'cube');
    await storage.saveFolder(const Folder(id: 'a', name: 'Uni'));
    await storage.moveToFolder(nb.id, 'a');

    final other = StorageService(baseDir: Directory('${tmp.path}/b')..createSync());
    final own = await other.createNotebook(title: 'Recetas');
    await other.saveFolder(const Folder(id: 'c', name: 'Cocina'));
    await other.moveToFolder(own.id, 'c');
    await other.importFullBackup(await storage.exportFullBackup());
    expect(await tree(other), {'Cocina': [own.id], 'Uni': [nb.id]});
    expect((await other.loadIndex()).firstWhere((m) => m.id == nb.id).sticker, 'cube');
  });

  test('editar la portada se ve en el índice y conserva las notas', () async {
    final nb = await storage.createNotebook(title: 'Física', colorValue: 1, sticker: 'cat');
    await storage.updateNotebook(nb.id, title: 'Física II', coverStyle: 'waves', sticker: 'cube');
    final meta = (await storage.loadIndex()).single;
    expect((meta.title, meta.coverStyle, meta.colorValue, meta.sticker), ('Física II', 'waves', null, 'cube'));
    expect((await storage.loadNotebook(nb.id))!.notes, hasLength(1));
  });

  // Regresión: la copia salía sin portada y con los documentos en blanco.
  test('duplicar conserva portada, tipo y contenido', () async {
    final nb = await storage.createNotebook(title: 'A', coverStyle: 'waves', sticker: 'cat', kind: NoteKind.sheet);
    final note = nb.notes.single..body['marca'] = 7;
    await storage.saveNote(nb.id, note);

    final copy = await storage.duplicateNotebook(nb.id);
    final loaded = (await storage.loadNotebook(copy.id))!;
    expect((loaded.coverStyle, loaded.sticker), ('waves', 'cat'));
    expect(loaded.notes.single.kind, NoteKind.sheet);
    expect(loaded.notes.single.body['marca'], 7);
    expect(loaded.notes.single.id, isNot(note.id));

    final noteCopy = await storage.duplicateNote(nb.id, note.id);
    expect((await storage.loadNote(noteCopy.id))!.kind, NoteKind.sheet);
    expect((await storage.loadNote(noteCopy.id))!.body['marca'], 7);
  });

  test('la imagen de portada no se limpia como huérfana', () async {
    final img = File('${tmp.path}/a/images/cover.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync([1]);
    final stray = File('${tmp.path}/a/images/stray.png')..writeAsBytesSync([1]);
    await storage.createNotebook(title: 'A', coverStyle: 'custom', coverImagePath: img.path);
    await storage.collectOrphanedImages(minAge: Duration.zero);
    expect(img.existsSync(), isTrue);
    expect(stray.existsSync(), isFalse);
  });
}
