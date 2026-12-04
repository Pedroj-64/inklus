// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/l10n.dart';
import '../../models/id.dart';
import '../../services/app_paths.dart';
import '../../services/file_utils.dart';
import '../widgets/dialogs.dart';
import '../widgets/page_scaffold.dart';

/// Guarda [bytes] como adjunto de la app (`files/`) y devuelve la ruta.
Future<String> storeAttachment(Uint8List bytes, String extension) async {
  final dir = await AppPaths.files();
  await dir.create(recursive: true);
  final ext = extension.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
  final file = File('${dir.path}/${newId('att')}.${ext.isEmpty ? 'bin' : ext}');
  await writeAtomic(file, bytes);
  return file.path;
}

/// Nombre de archivo seguro a partir de un título.
String fileNameFor(String title, String extension) {
  final base = title.trim().replaceAll(RegExp(r'[\\/:*?"<>|\n\r\t]'), '_');
  return '${base.isEmpty ? 'inklus' : base}.$extension';
}

/// Pregunta si guardar el archivo en el dispositivo o compartirlo y lo hace.
Future<void> saveOrShare(BuildContext context, Uint8List bytes, String fileName) async {
  final l10n = context.l10n;
  final share = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(icon: Icons.ios_share, title: fileName),
          ListTile(
            leading: const Icon(Icons.save_alt),
            title: Text(context.l10n.commonSave),
            onTap: () => Navigator.pop(context, false),
          ),
          ListTile(
            leading: const Icon(Icons.share_outlined),
            title: Text(context.l10n.commonShare),
            onTap: () => Navigator.pop(context, true),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (share == null || !context.mounted) return;
  if (share) {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
    } catch (e) {
      if (context.mounted) showSnack(context, l10n.shareFailed('$e'));
    }
    return;
  }
  try {
    final saved = await FilePicker.saveFile(
      dialogTitle: l10n.expSaveDialog(fileName),
      fileName: fileName,
      bytes: bytes,
    );
    if (saved != null && context.mounted) showSnack(context, l10n.expDone(saved.path));
  } catch (_) {
    try {
      final folder = await AppPaths.exports();
      await folder.create(recursive: true);
      final file = File('${folder.path}/$fileName');
      await file.writeAsBytes(bytes);
      if (context.mounted) showSnack(context, l10n.expDone(file.path));
    } catch (e) {
      if (context.mounted) showSnack(context, l10n.expSaveFailed('$e'));
    }
  }
}
