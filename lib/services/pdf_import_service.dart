// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import 'app_errors.dart';
import 'app_paths.dart';
import 'file_utils.dart';
import 'image_service.dart';

/// Importa PDF como páginas para escribir encima: una imagen por hoja en
/// `inklus/pdf_imports/`.
///
/// En Android las dibuja `PdfPages.kt` de una en una, directas a disco; en
/// escritorio, PDFium (incluido en `printing`).
class PdfImportService {
  const PdfImportService._();

  static const _channel = MethodChannel('inklus/pdf');

  /// Si la plataforma soporta renderizado de PDF.
  static bool get isSupported => !kIsWeb;

  /// Nombre de las imágenes de páginas importadas (ver [isPdfPage]).
  static String _fileName(int stamp, int page) => 'pdf_${stamp}_p$page.png';

  /// true si [path] es una página de un PDF importado: contenido de **esa**
  /// hoja, no un papel que deba heredar la siguiente. El nombre del archivo se
  /// conserva en las copias `.inklus` y en Drive.
  static bool isPdfPage(String? path) =>
      path != null && RegExp(r'pdf_\d+_p\d+\.png$').hasMatch(path);

  /// ¿Son los bytes de un PDF? La cabecera puede ir precedida de basura
  /// (hasta 1024 bytes, como aceptan todos los lectores).
  static bool looksLikePdf(Uint8List bytes) =>
      String.fromCharCodes(bytes.take(1024)).contains('%PDF-');

  /// Emite cada página ya guardada. [onPage] informa (hechas, total; total
  /// null si aún no se sabe). Si algo falla borra lo que hubiera guardado.
  ///
  /// Lanza [AppError]: `pdfLocked` (tiene contraseña) o `pdfUnreadable`.
  static Stream<PdfPageImage> importPages(
    String pdfPath, {
    void Function(int done, int? total)? onPage,
  }) async* {
    if (!isSupported) return;
    final out = await AppPaths.pdfImports();
    await out.create(recursive: true);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final written = <File>[];
    var complete = false;
    try {
      final pages = Platform.isAndroid ? _android(pdfPath, out, stamp, written) : _desktop(pdfPath, out, stamp, written);
      await for (final (page, total) in pages) {
        onPage?.call(written.length, total);
        yield page;
      }
      if (written.isEmpty) throw const AppError(AppErrorCode.pdfUnreadable);
      complete = true;
    } on AppError {
      rethrow;
    } catch (e) {
      debugPrint('PdfImportService.importPages: $e');
      final locked = (e is PlatformException && e.code == 'locked') || '$e'.toLowerCase().contains('password');
      throw AppError(locked ? AppErrorCode.pdfLocked : AppErrorCode.pdfUnreadable);
    } finally {
      if (!complete) {
        for (final f in written) {
          await f.delete().catchError((_) => f);
        }
      }
    }
  }

  static Stream<(PdfPageImage, int?)> _android(String path, Directory out, int stamp, List<File> written) async* {
    try {
      final total = await _channel.invokeMethod<int>('open', {'path': path}) ?? 0;
      for (var i = 0; i < total; i++) {
        final file = File('${out.path}/${_fileName(stamp, i + 1)}');
        written.add(file);
        final size = await _channel.invokeListMethod<int>(
            'page', {'index': i, 'maxSide': kCanvasImageMaxSide, 'out': file.path});
        yield (PdfPageImage(file.path, size![0], size[1]), total);
      }
    } finally {
      await _channel.invokeMethod<void>('close');
    }
  }

  static Stream<(PdfPageImage, int?)> _desktop(String path, Directory out, int stamp, List<File> written) async* {
    final bytes = await File(path).readAsBytes();
    // 216 ppp: una hoja A4 sale a ~2525 px de alto, el máximo del lienzo.
    await for (final raster in Printing.raster(bytes, dpi: 216)) {
      final file = File('${out.path}/${_fileName(stamp, written.length + 1)}');
      written.add(file);
      await writeAtomic(file, await raster.toPng());
      yield (PdfPageImage(file.path, raster.width, raster.height), null);
    }
  }
}

/// Una página de PDF ya rasterizada y guardada en disco.
class PdfPageImage {
  const PdfPageImage(this.path, this.widthPx, this.heightPx);
  final String path;
  final int widthPx;
  final int heightPx;
}
