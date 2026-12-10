// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:convert';

import 'book_body.dart';
import 'doc_body.dart';
import 'flashcard.dart';
import 'page.dart';
import 'id.dart';
import 'sheet_body.dart';

/// Qué es una nota: escritura a mano (el lienzo de siempre) o uno de los
/// módulos de estudio. Las notas que no son de tinta guardan su contenido en
/// [Note.body] y conservan una página en blanco para que el resto de la app
/// (miniaturas, formato .inklus, papelera) no tenga casos especiales.
enum NoteKind {
  ink,
  document,
  sheet,
  book,

  /// Hoja matemática: una operación por línea (`body['lines']`).
  math;

  static NoteKind parse(Object? v) =>
      values.firstWhere((k) => k.name == v, orElse: () => ink);
}

/// Grabación de audio de una nota. [path] es absoluto, como
/// `ImageItem.localPath` (el respaldo completo lo re-mapea igual); las
/// grabaciones nuevas van a `AppPaths.audio(noteId)`.
class AudioRecording {
  final String id;
  final String path;
  final int startedAt; // ms desde epoch (casa con `Stroke.ts`)
  final int durationMs;

  const AudioRecording({
    required this.id,
    required this.path,
    required this.startedAt,
    required this.durationMs,
  });

  factory AudioRecording.fromJson(Map<String, dynamic> j) => AudioRecording(
        id: j['id'] as String,
        path: j['path'] as String,
        startedAt: (j['startedAt'] as num).toInt(),
        durationMs: (j['durationMs'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'path': path, 'startedAt': startedAt, 'durationMs': durationMs};

  AudioRecording withPath(String p) =>
      AudioRecording(id: id, path: p, startedAt: startedAt, durationMs: durationMs);
}

/// Un apunte (note) dentro de un cuaderno.
///
/// Equivale al modelo `Document` original. Contiene las páginas, metadatos
/// y estado de edición. Se serializa como JSON individual en
/// `<appSupport>/inklus/notes/<id>.json`.
class Note {
  /// Versión del esquema de la nota en disco. Subirla al cambiar el JSON de
  /// forma incompatible y migrar en [Note.fromJson] según `schemaVersion`.
  static const currentSchema = 1;

  final String id;
  String title;
  DateTime createdAt;
  DateTime updatedAt;
  final List<Page> pages;

  /// Grabaciones de audio sincronizadas con la escritura.
  final List<AudioRecording> recordings;

  /// Tarjetas de estudio hechas con zonas de sus páginas.
  final List<Flashcard> flashcards;

  /// Tipo de nota (tinta, documento, hoja de cálculo o libro).
  final NoteKind kind;

  /// Contenido de las notas que no son de tinta ([DocBody], [SheetBody] o
  /// [BookBody] serializados). Vacío en las de tinta.
  Map<String, dynamic> body;

  /// Archivos que la nota usa fuera de sus páginas (el EPUB de un libro, las
  /// imágenes de un documento). Rutas absolutas, como `ImageItem.localPath`:
  /// el respaldo, el .inklus y la limpieza de huérfanas los tienen en cuenta.
  final List<String> attachments;

  Note({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required this.pages,
    List<AudioRecording>? recordings,
    List<Flashcard>? flashcards,
    this.kind = NoteKind.ink,
    Map<String, dynamic>? body,
    List<String>? attachments,
  })  : recordings = recordings ?? [],
        flashcards = flashcards ?? [],
        body = body ?? {},
        attachments = attachments ?? [];

  factory Note.newBlank({
    String? id,
    String? title,
    NoteKind kind = NoteKind.ink,
    Map<String, dynamic>? body,
    List<String>? attachments,
  }) =>
      Note(
        id: id ?? newId('note'),
        title: title ?? 'Sin título',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        pages: [Page.blank()],
        kind: kind,
        body: body ??
            switch (kind) {
              NoteKind.document => DocBody.blank().toJson(),
              NoteKind.sheet => SheetBody.blank().toJson(),
              NoteKind.math => {'lines': <Map<String, dynamic>>[]},
              _ => null,
            },
        attachments: attachments,
      );

  bool get isInk => kind == NoteKind.ink;

  /// Copia independiente con id propio: conserva tipo, contenido, adjuntos,
  /// grabaciones y tarjetas (los archivos se comparten: la limpieza de
  /// huérfanos solo borra lo que ninguna nota usa).
  Note duplicate({String? title, DateTime? createdAt, DateTime? updatedAt}) => Note.fromJson({
        ...jsonDecode(jsonEncode(toJson())) as Map<String, dynamic>,
        'id': newId('note'),
        'title': ?title,
        'createdAt': ?createdAt?.toIso8601String(),
        'updatedAt': ?updatedAt?.toIso8601String(),
      });

  /// Texto de un documento, hoja o libro para la búsqueda (vacío en tinta:
  /// allí se indexa por página).
  String get bodyText => switch (kind) {
        NoteKind.ink => '',
        NoteKind.document => DocBody.fromJson(body).plainText,
        NoteKind.sheet => SheetBody.fromJson(body).plainText,
        NoteKind.book => BookBody.fromJson(body).searchText,
        NoteKind.math => mathLines(body).map((l) => l['t']).join('\n'),
      };

  /// Líneas de una hoja matemática: `{id, t (texto), g? (gráfica)}`.
  static List<Map<String, dynamic>> mathLines(Map<String, dynamic> body) => [
        for (final l in body['lines'] as List? ?? const [])
          if (l is Map<String, dynamic> && l['t'] is String) l,
      ];

  /// Crea un Note a partir de un JSON (formato de archivo individual).
  factory Note.fromJson(Map<String, dynamic> json) => Note(
        id: json['id'] as String,
        title: json['title'] as String? ?? 'Sin título',
        createdAt:
            DateTime.tryParse(json['createdAt'] as String? ?? '') ??
                DateTime.now(),
        updatedAt:
            DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
                DateTime.now(),
        pages: (json['pages'] as List? ?? [])
            .map((p) => Page.fromJson(p as Map<String, dynamic>))
            .toList(),
        recordings: [
          for (final r in json['recordings'] as List? ?? const [])
            if (r is Map<String, dynamic>) AudioRecording.fromJson(r),
        ],
        flashcards: [
          for (final c in json['flashcards'] as List? ?? const [])
            if (c is Map<String, dynamic>) Flashcard.fromJson(c),
        ],
        kind: NoteKind.parse(json['kind']),
        body: json['body'] is Map<String, dynamic>
            ? json['body'] as Map<String, dynamic>
            : null,
        attachments: [
          for (final a in json['attachments'] as List? ?? const [])
            if (a is String) a,
        ],
      );

  /// Crea un Note a partir de un Document legacy (formato antiguo).
  ///
  /// Se usa durante la migración de A3: toma el contenido intacto del
  /// Document plano y lo convierte en un Note.
  factory Note.fromLegacyDocument(Map<String, dynamic> docJson) =>
      Note.fromJson(docJson);

  Map<String, dynamic> toJson() => {
        'schemaVersion': currentSchema,
        'id': id,
        'title': title,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'pages': pages.map((p) => p.toJson()).toList(),
        if (recordings.isNotEmpty) 'recordings': [for (final r in recordings) r.toJson()],
        if (flashcards.isNotEmpty) 'flashcards': [for (final c in flashcards) c.toJson()],
        if (kind != NoteKind.ink) 'kind': kind.name,
        if (body.isNotEmpty) 'body': body,
        if (attachments.isNotEmpty) 'attachments': attachments,
      };

  /// Cambia las rutas de los adjuntos (y donde el contenido las nombre)
  /// según [map]; las que devuelven null se dejan igual. Para embeber y
  /// extraer archivos en el formato .inklus.
  void remapPaths(String? Function(String path) map) {
    if (attachments.isEmpty) return;
    final known = attachments.toSet();
    Object? walk(Object? v) => switch (v) {
          final String s when known.contains(s) => map(s) ?? s,
          final Map<String, dynamic> m => {for (final e in m.entries) e.key: walk(e.value)},
          final List<dynamic> l => [for (final x in l) walk(x)],
          _ => v,
        };
    body = walk(body) as Map<String, dynamic>;
    for (var i = 0; i < attachments.length; i++) {
      attachments[i] = map(attachments[i]) ?? attachments[i];
    }
  }

  /// Marca el updatedAt como ahora.
  void touch() => updatedAt = DateTime.now();
}
