// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../models/text_layout.dart' show textFontFamily, textFontLabel;
import '../../../services/font_library.dart';
import '../../theme/inklus_colors.dart';
import '../../theme/tokens.dart';
import '../../widgets/dialogs.dart';

/// Elige una fuente: las incluidas y 140+ de Google Fonts que se descargan
/// con un toque (y luego funcionan sin conexión). Devuelve el id elegido.
Future<String?> showFontPicker(BuildContext context, {String? current}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      builder: (context, scroll) => _FontPicker(current: current, scroll: scroll),
    ),
  );
}

class _FontPicker extends StatefulWidget {
  const _FontPicker({required this.current, required this.scroll});
  final String? current;
  final ScrollController scroll;

  @override
  State<_FontPicker> createState() => _FontPickerState();
}

class _FontPickerState extends State<_FontPicker> {
  String _query = '';

  /// null = todas; las categorías; 'mine' = descargadas.
  Object? _filter;
  final _busy = <String>{};

  @override
  void initState() {
    super.initState();
    FontLibrary.load().then((_) async {
      await FontLibrary.ensureLoaded(FontLibrary.installed.value.map(googleFontId));
      if (mounted) setState(() {});
    });
  }

  String _categoryLabel(AppLocalizations l, FontCategory c) => switch (c) {
        FontCategory.sans => l.fontCatSans,
        FontCategory.serif => l.fontCatSerif,
        FontCategory.display => l.fontCatDisplay,
        FontCategory.handwriting => l.fontCatHandwriting,
        FontCategory.mono => l.fontCatMono,
      };

  Future<void> _install(String family) async {
    setState(() => _busy.add(family));
    try {
      await FontLibrary.install(family);
      if (mounted) Navigator.pop(context, googleFontId(family));
    } catch (_) {
      if (mounted) showSnack(context, context.l10n.fontDownloadFailed);
    } finally {
      if (mounted) setState(() => _busy.remove(family));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final installed = FontLibrary.installed.value;
    final q = _query.trim().toLowerCase();
    bool show(String name, FontCategory cat, {required bool mine}) =>
        (q.isEmpty || name.toLowerCase().contains(q)) &&
        (_filter == null || _filter == cat || (_filter == 'mine' && mine));
    final bundled = [
      for (final (id, name, cat) in kBundledFonts)
        if (show(name, cat, mine: true)) (id, name, true),
    ];
    final google = [
      for (final (name, cat) in kGoogleFonts)
        if (show(name, cat, mine: installed.contains(name))) (googleFontId(name), name, installed.contains(name)),
    ];
    final items = [...bundled, ...google];

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(Spacing.lg, 0, Spacing.lg, Spacing.sm),
        child: TextField(
          autofocus: false,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: l.fontSearch(kBundledFonts.length + kGoogleFonts.length),
            border: const OutlineInputBorder(borderRadius: Radii.mdAll),
            isDense: true,
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
      ),
      SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
          children: [
            for (final (value, label) in <(Object?, String)>[
              (null, l.fontCatAll),
              for (final c in FontCategory.values) (c, _categoryLabel(l, c)),
              ('mine', l.fontCatDownloaded),
            ])
              Padding(
                padding: const EdgeInsets.only(right: Spacing.sm),
                child: ChoiceChip(
                  label: Text(label),
                  selected: _filter == value,
                  onSelected: (_) => setState(() => _filter = value),
                ),
              ),
          ],
        ),
      ),
      Expanded(
        child: ListView.builder(
          controller: widget.scroll,
          itemCount: items.length,
          itemBuilder: (context, i) {
            final (id, name, available) = items[i];
            final busy = _busy.contains(name);
            final family = googleFamilyOf(id);
            return ListTile(
              selected: id == widget.current || (widget.current == null && id == 'sans'),
              title: Text(
                available ? (family ?? textFontLabel(id)) : name,
                style: available ? TextStyle(fontFamily: textFontFamily(id), fontSize: 20) : null,
              ),
              subtitle: available ? null : Text(l.fontTapToDownload),
              trailing: busy
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                  : !available
                      ? Icon(Icons.download_outlined, color: context.colors.primary)
                      : family != null && _filter == 'mine'
                          ? IconButton(
                              tooltip: l.commonDelete,
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                await FontLibrary.uninstall(family);
                                if (mounted) setState(() {});
                              },
                            )
                          : null,
              onTap: busy ? null : (available ? () => Navigator.pop(context, id) : () => _install(name)),
            );
          },
        ),
      ),
    ]);
  }
}
