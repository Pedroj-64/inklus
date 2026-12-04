// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../models/note.dart';
import '../../models/page.dart' as models;
import '../../services/app_errors.dart';
import '../../services/import_service.dart';
import '../../services/pdf_import_service.dart';
import '../../services/storage_service.dart';
import '../../services/study/study_import.dart';
import '../../services/study_modules.dart';
import '../home_screen.dart';
import '../theme/inklus_colors.dart';
import '../theme/tokens.dart';
import '../widgets/dialogs.dart';
import 'book/book_reader_screen.dart';
import 'document/doc_editor_screen.dart';
import 'math/math_sheet_screen.dart';
import 'sheet/sheet_editor_screen.dart';

/// El editor que corresponde a cada tipo de nota.
Widget noteEditor(Note note, String notebookId, {int initialPage = 0}) => switch (note.kind) {
      NoteKind.ink => HomeScreen(note: note, notebookId: notebookId, initialPage: initialPage),
      NoteKind.document => DocEditorScreen(note: note, notebookId: notebookId),
      NoteKind.sheet => SheetEditorScreen(note: note, notebookId: notebookId),
      NoteKind.book => BookReaderScreen(note: note, notebookId: notebookId),
      NoteKind.math => MathSheetScreen(note: note, notebookId: notebookId),
    };

IconData noteKindIcon(NoteKind k) => switch (k) {
      NoteKind.ink => Icons.draw_outlined,
      NoteKind.document => Icons.description_outlined,
      NoteKind.sheet => Icons.table_chart_outlined,
      NoteKind.book => Icons.menu_book_outlined,
      NoteKind.math => Icons.calculate_outlined,
    };

String noteKindLabel(AppLocalizations l, NoteKind k) => switch (k) {
      NoteKind.ink => l.kindInk,
      NoteKind.document => l.kindDocument,
      NoteKind.sheet => l.kindSheet,
      NoteKind.book => l.kindBook,
      NoteKind.math => l.kindMath,
    };

/// Lo elegido en "Nueva nota": un tipo, o importar archivos.
typedef NewNoteChoice = ({NoteKind? kind, bool import});

/// Hoja "Nueva nota": solo los módulos encendidos, más "Importar archivo".
Future<NewNoteChoice?> showNewNoteSheet(BuildContext context) {
  final kinds = StudyModules.creatableKinds;
  return showModalBottomSheet<NewNoteChoice>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      final l = context.l10n;
      String subtitle(NoteKind k) => switch (k) {
            NoteKind.ink => l.kindInkHint,
            NoteKind.document => l.kindDocumentHint,
            NoteKind.sheet => l.kindSheetHint,
            NoteKind.book => l.kindBookHint,
            NoteKind.math => l.kindMathHint,
          };
      return SafeArea(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Spacing.lg, 0, Spacing.lg, Spacing.sm),
              child: Align(alignment: Alignment.centerLeft, child: Text(l.noteNew, style: context.text.titleLarge)),
            ),
            for (final k in kinds)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: context.colors.secondaryContainer,
                  child: Icon(noteKindIcon(k), color: context.colors.onSecondaryContainer),
                ),
                title: Text(noteKindLabel(l, k)),
                subtitle: Text(subtitle(k)),
                onTap: () => Navigator.pop(context, (kind: k, import: false)),
              ),
            const Divider(),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: context.colors.surfaceContainerHighest,
                child: Icon(Icons.file_open_outlined, color: context.colors.onSurfaceVariant),
              ),
              title: Text(l.importAnyTitle),
              subtitle: Text(l.importAnyHint),
              onTap: () => Navigator.pop(context, (kind: null, import: true)),
            ),
            const SizedBox(height: Spacing.sm),
          ]),
        ),
      );
    },
  );
}

/// Crea una nota de documento u hoja (pide el nombre) o importa un EPUB
/// (libro). Devuelve la nota creada.
Future<Note?> createStudyNote(
  BuildContext context,
  StorageService storage,
  String notebookId,
  NoteKind kind,
) async {
  final l = context.l10n;
  if (kind == NoteKind.book) {
    final notes = await importFiles(context, storage, notebookId, extensions: const ['epub']);
    return notes.lastOrNull;
  }
  final name = await showTextPrompt(
    context,
    title: noteKindLabel(l, kind),
    hint: l.createName,
    initialValue: noteKindLabel(l, kind),
  );
  if (name == null || name.trim().isEmpty) return null;
  return storage.createNote(notebookId, title: name.trim(), kind: kind);
}

/// Importa uno o varios archivos de cualquier tipo soportado y devuelve las
/// notas creadas en [notebookId]. Los `.inklus` crean su propio cuaderno.
Future<List<Note>> importFiles(
  BuildContext context,
  StorageService storage,
  String notebookId, {
  List<String>? extensions,
}) async {
  final l = context.l10n;
  final mobile = Platform.isAndroid || Platform.isIOS;
  final files = await FilePicker.pickFiles(
    type: extensions == null || mobile ? FileType.any : FileType.custom,
    allowedExtensions: extensions == null || mobile ? null : extensions,
  );
  if (files.isEmpty || !context.mounted) return const [];
  final created = <Note>[];
  final failed = <String>[];
  var otherNotebooks = 0;
  await runWithLoading(context, () async {
    for (final f in files) {
      try {
        final note = await importOneFile(storage, notebookId, f.name, await f.xFile.readAsBytes(), path: f.path);
        note == null ? otherNotebooks++ : created.add(note);
      } catch (_) {
        failed.add(f.name);
      }
    }
  });
  if (!context.mounted) return created;
  final parts = [
    if (created.isNotEmpty) l.importAnyDone(created.length),
    if (otherNotebooks > 0) l.importAnyNotebooks(otherNotebooks),
    if (failed.isNotEmpty) l.importAnyFailed(failed.join(', ')),
  ];
  if (parts.isNotEmpty) showSnack(context, parts.join(' · '));
  return created;
}

/// Importa un archivo ya leído. Devuelve la nota creada en [notebookId]
/// (null con un `.inklus`, que crea su propio cuaderno). Lanza si el
/// archivo no se reconoce o no se puede leer.
Future<Note?> importOneFile(StorageService storage, String notebookId, String name, Uint8List bytes,
    {String? path}) async {
  final kind = StudyImport.detect(name, bytes) ?? (throw const FormatException('unknown file'));
  switch (kind) {
    case StudyFileKind.inklus:
      await ImportService.importBytes(bytes, storage: storage);
      return null;
    case StudyFileKind.pdf:
      return await _importPdf(storage, notebookId, name, path, bytes) ?? (throw const FormatException('empty pdf'));
    default:
      return StudyImport.importNote(storage, notebookId, name, bytes, kind);
  }
}

Future<Note?> _importPdf(StorageService storage, String notebookId, String name, String? path, Uint8List bytes) async {
  if (!PdfImportService.isSupported) throw const AppError(AppErrorCode.notInklus);
  File? temp;
  if (path == null) {
    temp = File('${Directory.systemTemp.path}/inklus_import_${DateTime.now().microsecondsSinceEpoch}.pdf');
    await temp.writeAsBytes(bytes);
    path = temp.path;
  }
  try {
    final pages = <models.Page>[];
    await for (final p in PdfImportService.importPages(path)) {
      pages.add(models.Page.background(name: '${pages.length + 1}', path: p.path, width: p.widthPx, height: p.heightPx));
    }
    if (pages.isEmpty) return null;
    final dot = name.lastIndexOf('.');
    return await storage.createNote(notebookId, title: dot > 0 ? name.substring(0, dot) : name, pages: pages);
  } finally {
    await temp?.delete().catchError((_) => temp!);
  }
}
