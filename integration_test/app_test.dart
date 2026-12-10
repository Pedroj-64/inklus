// SPDX-License-Identifier: GPL-3.0-or-later
// Flujos críticos de punta a punta sobre la app real (R5 del roadmap).
//
//   flutter test integration_test -d <tablet|emulador|linux>
//
// Usa una carpeta de datos temporal: no toca las notas del dispositivo.
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:inklus/app.dart';
import 'package:inklus/services/app_errors.dart';
import 'package:inklus/services/app_paths.dart';
import 'package:inklus/services/pdf_import_service.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:inklus/services/storage_service.dart';
import 'package:inklus/ui/canvas/drawing_canvas.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Directory data;

  setUp(() {
    data = Directory.systemTemp.createTempSync('inklus_it_');
    AppPaths.rootOverride = data;
    SharedPreferences.setMockInitialValues({}); // primer arranque
  });

  tearDown(() {
    AppPaths.rootOverride = null;
    if (data.existsSync()) data.deleteSync(recursive: true);
  });

  /// Espera a que aparezca [finder] (animaciones, E/S real).
  Future<void> waitFor(WidgetTester tester, Finder finder,
      {Duration timeout = const Duration(seconds: 15)}) async {
    final end = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isNotEmpty) {
        // Deja terminar la transición: en CI (lento) el widget ya existe
        // pero aún se está moviendo, y el tap caería fuera de él.
        await tester.pump(const Duration(milliseconds: 600));
        return;
      }
    }
    final visible = find
        .byType(Text)
        .evaluate()
        .map((e) => (e.widget as Text).data)
        .whereType<String>()
        .take(40)
        .join(' | ');
    throw TestFailure('No apareció: $finder\nEn pantalla: $visible');
  }

  testWidgets('bienvenida → crear cuaderno → escribir con lápiz → se guarda',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 720); // como en CI
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = FakeViewPadding.zero; // el teclado real de Android taparía 720 px
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const InklusApp(locale: Locale('es')));

    // 1. Primer arranque: bienvenida.
    await waitFor(tester, find.text('Saltar'));
    await tester.tap(find.text('Saltar'));
    await waitFor(tester, find.text('Mis cuadernos'));

    // 2. Crear una carpeta y entrar en ella.
    await tester.tap(find.text('Nueva carpeta'));
    await waitFor(tester, find.byType(AlertDialog));
    await tester.enterText(find.byType(TextField).last, 'Universidad');
    await tester.pump();
    await tester.tap(find.text('Guardar'));
    await waitFor(tester, find.text('Universidad'));
    await tester.tap(find.text('Universidad').first);
    await waitFor(tester, find.text('Esta carpeta está vacía'));

    // 3. Crear un cuaderno dentro con los valores por defecto: abre su primera hoja.
    await tester.tap(find.text('Nuevo cuaderno'));
    await waitFor(tester, find.text('¿Con qué empiezas?'));
    await tester.tap(find.widgetWithText(FilledButton, 'Crear cuaderno').last);
    await waitFor(tester, find.byType(DrawingCanvas));
    await tester.pumpAndSettle(const Duration(milliseconds: 300));

    // 4. Escribir un trazo con el lápiz en el centro del lienzo.
    final center = tester.getCenter(find.byType(DrawingCanvas));
    final pen = await tester.startGesture(center, kind: PointerDeviceKind.stylus);
    for (var i = 1; i <= 20; i++) {
      await pen.moveTo(center + Offset(i * 6.0, (i % 5) * 4.0));
      await tester.pump(const Duration(milliseconds: 8));
    }
    await pen.up();
    await tester.pump();

    // 5. Volver: el editor guarda antes de salir.
    await tester.tap(find.byTooltip('Volver a la biblioteca'));
    await waitFor(tester, find.text('Cuaderno 1'));

    // 6. Está en disco.
    final storage = StorageService.instance;
    final metas = await storage.loadIndex();
    expect(metas.single.title, 'Cuaderno 1');
    final nb = (await storage.loadNotebook(metas.single.id))!;
    expect(nb.notes.single.pages.first.strokes, hasLength(1));
    expect((await storage.loadFolders()).single.notebookIds, [metas.single.id]);

    // 7. Atrás: la carpeta con el cuaderno dentro; atrás otra vez: la biblioteca.
    await tester.binding.handlePopRoute();
    await waitFor(tester, find.text('1 cuaderno'));
    await tester.binding.handlePopRoute();
    await waitFor(tester, find.text('Mis cuadernos'));
    expect(find.text('Todos tus cuadernos están en carpetas'), findsOneWidget);
  });

  // El rasterizado de PDF necesita el plugin nativo: solo corre aquí.
  testWidgets('un PDF de 2 páginas se rasteriza y uno dañado avisa', (tester) async {
    final doc = pw.Document();
    for (final t in ['Uno', 'Dos']) {
      doc.addPage(pw.Page(build: (_) => pw.Center(child: pw.Text(t))));
    }
    final dir = Directory.systemTemp.createTempSync('inklus_pdf_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/t.pdf')..writeAsBytesSync(await doc.save());
    expect(PdfImportService.isSupported, isTrue);
    final pages = await PdfImportService.importPages(file.path).toList();
    expect(pages.length, 2);
    expect(File(pages.first.path).lengthSync(), greaterThan(1000)); // PNG real
    expect(pages.first.heightPx / pages.first.widthPx, closeTo(297 / 210, 0.01));

    // Un PDF dañado avisa; no cierra la app ni deja el lector atascado.
    final broken = File('${dir.path}/roto.pdf')..writeAsStringSync('%PDF-1.7 nada');
    await expectLater(PdfImportService.importPages(broken.path).toList(), throwsA(isA<AppError>()));
    expect(await PdfImportService.importPages(file.path).toList(), hasLength(2));
  });
}
