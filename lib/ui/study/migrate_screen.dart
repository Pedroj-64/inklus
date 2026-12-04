// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../services/storage_service.dart';
import '../theme/inklus_colors.dart';
import '../theme/tokens.dart';
import '../widgets/page_scaffold.dart';
import 'open_note.dart';

/// "Migrar desde otra app": cómo sacar las notas de cada app y un botón que
/// importa todo de una vez (detecta cada archivo por su contenido) en un
/// cuaderno nuevo.
class MigrateScreen extends StatefulWidget {
  const MigrateScreen({super.key, required this.storage});
  final StorageService storage;

  @override
  State<MigrateScreen> createState() => _MigrateScreenState();
}

class _MigrateScreenState extends State<MigrateScreen> {
  bool _busy = false;

  Future<void> _import() async {
    setState(() => _busy = true);
    final l = context.l10n;
    try {
      final nb = await widget.storage.createNotebook(title: l.migrateNotebookName, empty: true);
      if (!mounted) return;
      final notes = await importFiles(context, widget.storage, nb.id);
      // Nada importado en el cuaderno nuevo: no dejar un cuaderno vacío.
      if (notes.isEmpty) await widget.storage.deleteNotebook(nb.id);
      if (notes.isNotEmpty && mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final apps = <(String, IconData, String)>[
      ('GoodNotes', Icons.edit_note, l.migrateGoodNotes),
      ('Notability', Icons.edit_note, l.migrateNotability),
      ('KiloNotes', Icons.edit_note, l.migrateKiloNotes),
      ('Samsung Notes', Icons.edit_note, l.migrateSamsung),
      ('Noteshelf · Nebo · Flexcil', Icons.edit_note, l.migrateGenericPdf),
      ('OneNote', Icons.description_outlined, l.migrateOneNote),
      ('Xournal++', Icons.gesture, l.migrateXournal),
      ('Word · Google Docs', Icons.description_outlined, l.migrateDocs),
      ('Excel · Google Sheets', Icons.table_chart_outlined, l.migrateSheets),
      ('Notion · Obsidian', Icons.notes, l.migrateMarkdown),
      ('EPUB', Icons.menu_book_outlined, l.migrateEpub),
    ];
    return InklusPage(
      title: l.migrateTitle,
      subtitle: l.migrateSubtitle,
      maxWidth: 820,
      slivers: [
        SliverList.list(children: [
          SectionCard(children: [
            Padding(
              padding: const EdgeInsets.all(Spacing.lg),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.migrateHowTitle, style: context.text.titleMedium),
                const SizedBox(height: Spacing.sm),
                Text(l.migrateHowBody, style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
                const SizedBox(height: Spacing.lg),
                FilledButton.icon(
                  onPressed: _busy ? null : _import,
                  icon: const Icon(Icons.file_open_outlined),
                  label: Text(l.migrateChooseFiles),
                ),
              ]),
            ),
          ]),
          SectionLabel(l.migrateByApp),
          SectionCard(children: [
            for (final (name, icon, steps) in apps)
              ExpansionTile(
                leading: Icon(icon),
                title: Text(name),
                childrenPadding: const EdgeInsets.fromLTRB(Spacing.lg, 0, Spacing.lg, Spacing.lg),
                expandedAlignment: Alignment.centerLeft,
                children: [Text(steps, style: context.text.bodyMedium)],
              ),
          ]),
        ]),
      ],
    );
  }
}
