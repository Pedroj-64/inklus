// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';

import '../../l10n/l10n.dart';
import '../../services/app_errors.dart';
import '../../services/pdf_import_service.dart';
import '../../services/study/study_import.dart';
import 'dialogs.dart';

/// Páginas de fondo listas para insertar.
typedef PageImages = List<({String path, int width, int height})>;

/// Elige un archivo y dice qué es por su **contenido**. En Android no se filtra
/// por tipo: Drive o WhatsApp entregan PDF sin extensión o como «binario», y
/// con el filtro salían en gris.
Future<({String path, String name, StudyFileKind? kind})?> pickDetected(List<String> extensions) async {
  final mobile = Platform.isAndroid || Platform.isIOS;
  final file = await FilePicker.pickFile(
    type: mobile ? FileType.any : FileType.custom,
    allowedExtensions: mobile ? null : extensions,
  );
  final path = file?.path;
  if (file == null || path == null) return null;
  return (path: path, name: file.name, kind: StudyImport.detect(file.name, await File(path).readAsBytes()));
}

/// Elige un PDF y lo convierte en páginas, con avance y cancelar. null = no
/// hay nada que insertar (cancelado, o ya se avisó del error).
Future<({String name, PageImages pages})?> pickPdfPages(BuildContext context) async {
  if (!PdfImportService.isSupported) {
    showSnack(context, context.l10n.pdfUnsupported);
    return null;
  }
  final file = await pickDetected(const ['pdf']);
  if (file == null || !context.mounted) return null;
  if (file.kind != StudyFileKind.pdf) {
    showSnack(context, context.l10n.pdfNotPdf);
    return null;
  }
  final pages = await renderPdfPages(context, file.path);
  return pages == null ? null : (name: file.name, pages: pages);
}

/// Convierte el PDF de [path] en páginas, con avance y cancelar.
Future<PageImages?> renderPdfPages(BuildContext context, String path) async {
  final l10n = context.l10n;
  final status = ValueNotifier(l10n.pdfReading);
  var cancelled = false;
  try {
    final pages = await runWithLoading<PageImages>(
      context,
      () async {
        final PageImages list = [];
        final stream = PdfImportService.importPages(
          path,
          onPage: (done, total) =>
              status.value = total == null ? l10n.pdfProgress(done) : l10n.pdfProgressOf(done, total),
        );
        await for (final p in stream) {
          if (cancelled) return []; // al salir, el servicio borra lo ya hecho
          list.add((path: p.path, width: p.widthPx, height: p.heightPx));
        }
        return list;
      },
      status: status,
      onCancel: () => cancelled = true,
    );
    return cancelled ? null : pages;
  } on AppError catch (e) {
    if (context.mounted) showSnack(context, userError(l10n, e));
    return null;
  } finally {
    status.dispose();
  }
}
