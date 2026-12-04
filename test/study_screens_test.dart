import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inklus/l10n/l10n.dart';
import 'package:inklus/models/book_body.dart';
import 'package:inklus/models/note.dart';
import 'package:inklus/models/sheet_body.dart';
import 'package:inklus/services/app_paths.dart';
import 'package:inklus/ui/study/book/book_reader_screen.dart';
import 'package:inklus/ui/study/document/doc_editor_screen.dart';
import 'package:inklus/ui/study/math/math_sheet_screen.dart';
import 'package:inklus/ui/study/sheet/sheet_editor_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Abre los editores de estudio en teléfono y tablet: ningún error de
/// diseño ni excepción al usarlos.
void main() {
  late Directory tmp;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tmp = Directory.systemTemp.createTempSync('inklus_study_');
    AppPaths.rootOverride = tmp;
  });
  tearDown(() {
    AppPaths.rootOverride = null;
    tmp.deleteSync(recursive: true);
  });

  Future<void> open(WidgetTester tester, Widget screen, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: kLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: screen,
    ));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  for (final size in const [Size(400, 800), Size(1280, 800)]) {
    testWidgets('documento ${size.width}', (tester) async {
      await open(tester, DocEditorScreen(note: Note.newBlank(kind: NoteKind.document), notebookId: 'nb'), size);
      await tester.enterText(find.byType(EditableText).first, 'Hola mundo');
      await tester.pump();
      expect(tester.takeException(), isNull);
      await close(tester);
    });

    testWidgets('hoja matemática ${size.width}', (tester) async {
      await open(tester, MathSheetScreen(note: Note.newBlank(kind: NoteKind.math), notebookId: 'nb'), size);
      await tester.enterText(find.byType(EditableText).first, 'integrar(x^2)');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('x³/3 + C'), findsOneWidget);
      await tester.tap(find.text('√'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      await close(tester);
    });

    testWidgets('hoja ${size.width}', (tester) async {
      final note = Note.newBlank(kind: NoteKind.sheet);
      await open(tester, SheetEditorScreen(note: note, notebookId: 'nb'), size);
      // Escribir en A1 desde el teclado y confirmar con Enter.
      await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(tester.takeException(), isNull);
      await close(tester);
    });

    testWidgets('libro ${size.width}', (tester) async {
      final a = Archive();
      void add(String n, String v) {
        final b = utf8.encode(v);
        a.addFile(ArchiveFile(n, b.length, b));
      }

      add('META-INF/container.xml', '<container><rootfiles><rootfile full-path="c.opf"/></rootfiles></container>');
      add('c.opf', '<package><manifest><item id="a" href="a.xhtml" media-type="application/xhtml+xml"/>'
          '</manifest><spine><itemref idref="a"/></spine></package>');
      add('a.xhtml', '<html><body><h1>Uno</h1><p>${'Texto largo. ' * 200}</p></body></html>');
      final file = File('${tmp.path}/b.epub')..writeAsBytesSync(Uint8List.fromList(ZipEncoder().encode(a)));
      final note = Note.newBlank(kind: NoteKind.book, body: BookBody(file: file.path).toJson());
      await open(tester, BookReaderScreen(note: note, notebookId: 'nb'), size);
      for (var i = 0; i < 20 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump();
      }
      expect(find.textContaining('Texto largo', findRichText: true), findsWidgets);
      expect(tester.takeException(), isNull);
      await close(tester);
    });
  }

  test('una hoja nueva tiene una pestaña', () {
    expect(SheetBody.fromJson(Note.newBlank(kind: NoteKind.sheet).body).tabs, hasLength(1));
  });
}
