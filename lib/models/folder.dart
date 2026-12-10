// SPDX-License-Identifier: GPL-3.0-or-later

/// Carpeta de la biblioteca: un grupo de cuadernos con nombre, color y
/// sticker. Carpeta → cuadernos → notas.
class Folder {
  const Folder({
    required this.id,
    required this.name,
    this.colorValue,
    this.sticker,
    this.notebookIds = const [],
  });

  final String id;
  final String name;
  final int? colorValue;

  /// Nombre del sticker (`assets/stickers/<nombre>.png`).
  final String? sticker;

  /// Cuadernos que contiene. Puede nombrar alguno que está en la papelera: al
  /// restaurarlo vuelve a su carpeta.
  final List<String> notebookIds;

  Folder withNotebooks(List<String> ids) =>
      Folder(id: id, name: name, colorValue: colorValue, sticker: sticker, notebookIds: ids);

  factory Folder.fromJson(Map<String, dynamic> json) => Folder(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        colorValue: (json['color'] as num?)?.toInt(),
        sticker: json['sticker'] as String?,
        notebookIds: [
          for (final n in json['notebooks'] as List? ?? const [])
            if (n is String) n,
        ],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'color': ?colorValue,
        'sticker': ?sticker,
        'notebooks': notebookIds,
      };
}
