// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/inklus_colors.dart';
import '../theme/tokens.dart';

/// Stickers que se pueden pegar en carpetas y portadas (se guardan por
/// nombre: **no renombrar** los archivos de `assets/stickers/`).
const kStickers = [
  'notebook', 'book', 'library', 'pencil', 'cup', 'quill', 'crayons', 'brush',
  'idea', 'calculator', 'cube', 'ruler', 'chart', 'code', 'calendar', 'checklist',
  'clock', 'desk', 'typewriter', 'music', 'headphones', 'camera', 'movie', 'game',
  'chess', 'puzzle', 'magic', 'castle', 'wheel', 'mountain', 'plane', 'home',
  'night', 'cat', 'laptopcat', 'piggy', 'diamond', 'chest', 'balloon', 'sticker', //
];

/// Un sticker troquelado, un poco torcido si se pide: pegado a mano.
class Sticker extends StatelessWidget {
  const Sticker(this.name, {super.key, this.size = 48, this.tilt = 0});

  final String name;
  final double size;

  /// Giro en radianes.
  final double tilt;

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: tilt,
        child: Image.asset(
          'assets/stickers/$name.png',
          width: size,
          height: size,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
          // Un respaldo de una versión más nueva puede nombrar uno que aquí no está.
          errorBuilder: (_, _, _) => SizedBox.square(dimension: size),
        ),
      );
}

/// Rejilla para elegir sticker; null = ninguno.
class StickerPicker extends StatelessWidget {
  const StickerPicker({super.key, required this.selected, required this.onSelect});

  final String? selected;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: Spacing.xs,
        runSpacing: Spacing.xs,
        children: [
          for (final (i, name) in [null, ...kStickers].indexed)
            Semantics(
              button: true,
              selected: name == selected,
              label: name == null ? context.l10n.createStickerNone : context.l10n.createStickerN(i),
              child: InkWell(
                borderRadius: Radii.mdAll,
                onTap: () => onSelect(name),
                child: AnimatedContainer(
                  duration: Motion.fast,
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: name == selected ? context.inklus.marker : null,
                    borderRadius: Radii.mdAll,
                  ),
                  child: name == null
                      ? Icon(Icons.block,
                          color: selected == null ? context.inklus.onMarker : context.colors.onSurfaceVariant)
                      : Sticker(name, size: 46),
                ),
              ),
            ),
        ],
      );
}
