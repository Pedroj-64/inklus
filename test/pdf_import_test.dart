// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:inklus/logic/canvas_controller.dart';
import 'package:inklus/models/template.dart';
import 'package:inklus/services/image_service.dart';
import 'package:inklus/services/pdf_import_service.dart';
import 'package:inklus/services/storage_service.dart';
import 'package:inklus/services/study/study_import.dart';
import 'package:inklus/ui/canvas/drawing_canvas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Uint8List bytes(String s) => Uint8List.fromList(latin1.encode(s));

  test('un PDF se reconoce por su contenido, no por el nombre', () {
    expect(StudyImport.detect('documento', bytes('%PDF-1.7\n')), StudyFileKind.pdf);
    expect(StudyImport.detect('escaneo.bin', bytes('\r\n\x00basura\n%PDF-1.4\n')), StudyFileKind.pdf);
    expect(StudyImport.detect('falso.pdf', bytes('hola')), isNot(StudyFileKind.pdf));
    expect(StudyImport.detect('apuntes.md', bytes('Un PDF empieza por %PDF-1.7')), StudyFileKind.markdown);
  });

  group('páginas', () {
    late Directory tmp;
    late CanvasController c;
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      tmp = Directory.systemTemp.createTempSync('inklus_pdf_');
      c = CanvasController(StorageService(baseDir: tmp))..setHapticEnabled(false);
    });
    tearDown(() async {
      await c.flush();
      c.dispose();
      tmp.deleteSync(recursive: true);
    });
    List<({String path, int width, int height})> pdf(int stamp, int n) =>
        [for (var i = 1; i <= n; i++) (path: '/x/pdf_${stamp}_p$i.png', width: 1000, height: 500)];

    test('importar otro PDF estando en una hoja sin anotar no la sustituye', () {
      c.insertPdfPages(pdf(1, 2));
      expect(c.pageCount, 2, reason: 'la página vacía inicial se aprovecha');
      c.insertPdfPages(pdf(2, 1));
      expect([for (final p in c.note.pages) p.template.imagePath],
          ['/x/pdf_1_p1.png', '/x/pdf_2_p1.png', '/x/pdf_1_p2.png']);
    });

    test('página nueva tras una hoja de PDF: papel en blanco del mismo tamaño', () {
      c.insertPdfPages(pdf(1, 1));
      final size = c.page.template.sheetSize;
      c.addPage();
      expect(c.page.template.type, TemplateType.sheet);
      expect(c.page.template.sheetSize, size);
    });

    test('una plantilla propia sí se hereda', () {
      c.setTemplate(PageTemplate.image('/x/img_1.png', 4000, 2000));
      expect(c.page.template.sheetSize.width, PageTemplate.sheetWidth, reason: 'tamaño de hoja, no píxeles');
      c.addPage();
      expect(c.page.template.imagePath, '/x/img_1.png');
    });
  });

  // Regresión: la hoja salía en blanco hasta que algo reconstruía el lienzo.
  testWidgets('al cambiar de plantilla se pide su imagen sin reconstruir', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final tmp = Directory.systemTemp.createTempSync('inklus_pdf_');
    final c = CanvasController(StorageService(baseDir: tmp))..setHapticEnabled(false);
    final images = _FakeImages();
    await tester.pumpWidget(MaterialApp(home: DrawingCanvas(controller: c, imageService: images)));
    c.setTemplate(PageTemplate.image('/x/img_1.png', 1000, 1400));
    expect(images.asked, ['/x/img_1.png']);
    await tester.runAsync(c.flush);
    await tester.pumpWidget(const SizedBox());
    c.dispose();
    tmp.deleteSync(recursive: true);
  });

  test('isPdfPage', () {
    expect(PdfImportService.isPdfPage('/a/pdf_imports/pdf_123_p4.png'), isTrue);
    expect(PdfImportService.isPdfPage('/a/images/img_1.png'), isFalse);
    expect(PdfImportService.isPdfPage(null), isFalse);
  });
}

class _FakeImages extends ImageService {
  final List<String> asked = [];

  @override
  Future<void> ensureCached(String path) async => asked.add(path);
}
