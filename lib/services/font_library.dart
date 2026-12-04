// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:http/http.dart' as http;

import 'app_paths.dart';
import 'file_utils.dart';

enum FontCategory { sans, serif, display, handwriting, mono }

/// Fuentes que vienen dentro de la app (id → familia registrada, categoría).
const kBundledFonts = <(String, String, FontCategory)>[
  ('sans', 'Sans', FontCategory.sans),
  ('lato', 'Lato', FontCategory.sans),
  ('serif', 'Serif', FontCategory.serif),
  ('lora', 'Lora', FontCategory.serif),
  ('playfair', 'Playfair', FontCategory.serif),
  ('oswald', 'Oswald', FontCategory.display),
  ('caveat', 'Caveat', FontCategory.handwriting),
  ('indie', 'Indie Flower', FontCategory.handwriting),
  ('pacifico', 'Pacifico', FontCategory.handwriting),
  ('sourcecode', 'Source Code', FontCategory.mono),
];

/// Catálogo de Google Fonts (todas con licencia OFL o Apache) que se pueden
/// descargar desde la app. Se guardan en `fonts/` y funcionan sin conexión.
const kGoogleFonts = <(String, FontCategory)>[
  ('Roboto', FontCategory.sans),
  ('Open Sans', FontCategory.sans),
  ('Montserrat', FontCategory.sans),
  ('Poppins', FontCategory.sans),
  ('Inter', FontCategory.sans),
  ('Raleway', FontCategory.sans),
  ('Nunito', FontCategory.sans),
  ('Nunito Sans', FontCategory.sans),
  ('Ubuntu', FontCategory.sans),
  ('Rubik', FontCategory.sans),
  ('Work Sans', FontCategory.sans),
  ('Noto Sans', FontCategory.sans),
  ('PT Sans', FontCategory.sans),
  ('Mulish', FontCategory.sans),
  ('Quicksand', FontCategory.sans),
  ('Fira Sans', FontCategory.sans),
  ('Barlow', FontCategory.sans),
  ('Karla', FontCategory.sans),
  ('Josefin Sans', FontCategory.sans),
  ('Cabin', FontCategory.sans),
  ('Manrope', FontCategory.sans),
  ('DM Sans', FontCategory.sans),
  ('Hind', FontCategory.sans),
  ('Heebo', FontCategory.sans),
  ('Arimo', FontCategory.sans),
  ('Titillium Web', FontCategory.sans),
  ('Source Sans 3', FontCategory.sans),
  ('Exo 2', FontCategory.sans),
  ('Kanit', FontCategory.sans),
  ('Mukta', FontCategory.sans),
  ('Asap', FontCategory.sans),
  ('Outfit', FontCategory.sans),
  ('Lexend', FontCategory.sans),
  ('Figtree', FontCategory.sans),
  ('Plus Jakarta Sans', FontCategory.sans),
  ('IBM Plex Sans', FontCategory.sans),
  ('Archivo', FontCategory.sans),
  ('Varela Round', FontCategory.sans),
  ('Comfortaa', FontCategory.sans),
  ('Maven Pro', FontCategory.sans),
  ('Signika', FontCategory.sans),
  ('Oxygen', FontCategory.sans),
  ('Catamaran', FontCategory.sans),
  ('Assistant', FontCategory.sans),
  ('Atkinson Hyperlegible', FontCategory.sans),
  ('Lexend Deca', FontCategory.sans),
  ('Red Hat Display', FontCategory.sans),
  ('Urbanist', FontCategory.sans),
  ('Sora', FontCategory.sans),
  ('Space Grotesk', FontCategory.sans),
  ('Merriweather', FontCategory.serif),
  ('Playfair Display', FontCategory.serif),
  ('Libre Baskerville', FontCategory.serif),
  ('EB Garamond', FontCategory.serif),
  ('Cormorant Garamond', FontCategory.serif),
  ('Crimson Text', FontCategory.serif),
  ('PT Serif', FontCategory.serif),
  ('Noto Serif', FontCategory.serif),
  ('Roboto Slab', FontCategory.serif),
  ('Bitter', FontCategory.serif),
  ('Source Serif 4', FontCategory.serif),
  ('Libre Caslon Text', FontCategory.serif),
  ('Spectral', FontCategory.serif),
  ('Cardo', FontCategory.serif),
  ('Domine', FontCategory.serif),
  ('Arvo', FontCategory.serif),
  ('Zilla Slab', FontCategory.serif),
  ('Alegreya', FontCategory.serif),
  ('Vollkorn', FontCategory.serif),
  ('Old Standard TT', FontCategory.serif),
  ('Frank Ruhl Libre', FontCategory.serif),
  ('Tinos', FontCategory.serif),
  ('Gelasio', FontCategory.serif),
  ('Literata', FontCategory.serif),
  ('Crimson Pro', FontCategory.serif),
  ('DM Serif Display', FontCategory.serif),
  ('Josefin Slab', FontCategory.serif),
  ('Rokkitt', FontCategory.serif),
  ('IBM Plex Serif', FontCategory.serif),
  ('Newsreader', FontCategory.serif),
  ('Bebas Neue', FontCategory.display),
  ('Anton', FontCategory.display),
  ('Abril Fatface', FontCategory.display),
  ('Lobster', FontCategory.display),
  ('Righteous', FontCategory.display),
  ('Alfa Slab One', FontCategory.display),
  ('Bangers', FontCategory.display),
  ('Fredoka', FontCategory.display),
  ('Archivo Black', FontCategory.display),
  ('Russo One', FontCategory.display),
  ('Passion One', FontCategory.display),
  ('Fjalla One', FontCategory.display),
  ('Permanent Marker', FontCategory.display),
  ('Bungee', FontCategory.display),
  ('Staatliches', FontCategory.display),
  ('Black Ops One', FontCategory.display),
  ('Monoton', FontCategory.display),
  ('Press Start 2P', FontCategory.display),
  ('Cinzel', FontCategory.display),
  ('Comic Neue', FontCategory.display),
  ('Luckiest Guy', FontCategory.display),
  ('Concert One', FontCategory.display),
  ('Chewy', FontCategory.display),
  ('Baloo 2', FontCategory.display),
  ('Teko', FontCategory.display),
  ('Dancing Script', FontCategory.handwriting),
  ('Great Vibes', FontCategory.handwriting),
  ('Satisfy', FontCategory.handwriting),
  ('Shadows Into Light', FontCategory.handwriting),
  ('Amatic SC', FontCategory.handwriting),
  ('Kalam', FontCategory.handwriting),
  ('Patrick Hand', FontCategory.handwriting),
  ('Sacramento', FontCategory.handwriting),
  ('Courgette', FontCategory.handwriting),
  ('Kaushan Script', FontCategory.handwriting),
  ('Cookie', FontCategory.handwriting),
  ('Gloria Hallelujah', FontCategory.handwriting),
  ('Architects Daughter', FontCategory.handwriting),
  ('Handlee', FontCategory.handwriting),
  ('Homemade Apple', FontCategory.handwriting),
  ('Nanum Pen Script', FontCategory.handwriting),
  ('Reenie Beanie', FontCategory.handwriting),
  ('Rock Salt', FontCategory.handwriting),
  ('Covered By Your Grace', FontCategory.handwriting),
  ('Just Another Hand', FontCategory.handwriting),
  ('Allura', FontCategory.handwriting),
  ('Parisienne', FontCategory.handwriting),
  ('Yellowtail', FontCategory.handwriting),
  ('Marck Script', FontCategory.handwriting),
  ('Gochi Hand', FontCategory.handwriting),
  ('Schoolbell', FontCategory.handwriting),
  ('Coming Soon', FontCategory.handwriting),
  ('Roboto Mono', FontCategory.mono),
  ('Fira Code', FontCategory.mono),
  ('JetBrains Mono', FontCategory.mono),
  ('Inconsolata', FontCategory.mono),
  ('Space Mono', FontCategory.mono),
  ('IBM Plex Mono', FontCategory.mono),
  ('Ubuntu Mono', FontCategory.mono),
  ('Courier Prime', FontCategory.mono),
  ('Anonymous Pro', FontCategory.mono),
  ('Cousine', FontCategory.mono),
  ('PT Mono', FontCategory.mono),
  ('Overpass Mono', FontCategory.mono),
];

/// Id de una fuente descargada: `g:<Familia>`.
String googleFontId(String family) => 'g:$family';
String? googleFamilyOf(String id) => id.startsWith('g:') ? id.substring(2) : null;

/// Nombre con el que se registra en el motor (prefijado: descargar «Roboto»
/// no debe cambiar la fuente de la interfaz).
String registeredFamily(String family) => 'gf_$family';

/// Descarga, guarda y registra fuentes de Google Fonts. Solo se conecta
/// cuando el usuario elige descargar una (a `fonts.googleapis.com` y
/// `fonts.gstatic.com`, sin datos personales).
abstract final class FontLibrary {
  /// Familias descargadas.
  static final ValueNotifier<Set<String>> installed = ValueNotifier({});
  static final _loaded = <String>{};
  static bool _ready = false;

  static const _maxFileBytes = 6 * 1024 * 1024;

  static String _dirName(String family) => family.replaceAll(RegExp(r'[^A-Za-z0-9]'), '_');

  static Future<Directory> _dir(String family) => AppPaths.dir('fonts/${_dirName(family)}');

  /// Lee qué fuentes hay descargadas (no las carga en memoria).
  static Future<void> load() async {
    if (_ready) return;
    _ready = true;
    try {
      final root = await AppPaths.dir('fonts');
      if (!await root.exists()) return;
      final names = {for (final (f, _) in kGoogleFonts) _dirName(f): f};
      installed.value = {
        await for (final e in root.list())
          if (e is Directory && names.containsKey(e.uri.pathSegments.where((s) => s.isNotEmpty).last))
            names[e.uri.pathSegments.where((s) => s.isNotEmpty).last]!,
      };
    } catch (e) {
      debugPrint('FontLibrary.load: $e');
    }
  }

  /// Registra en el motor las fuentes descargadas de [ids] que aún no lo
  /// estén (los ids de las fuentes incluidas se ignoran).
  static Future<void> ensureLoaded(Iterable<String> ids) async {
    await load();
    for (final id in ids.toSet()) {
      final family = googleFamilyOf(id);
      if (family == null || _loaded.contains(family) || !installed.value.contains(family)) continue;
      final files = await fileBytes(family);
      if (files.isEmpty) continue;
      final loader = FontLoader(registeredFamily(family));
      for (final b in files.values) {
        loader.addFont(Future.value(ByteData.sublistView(b)));
      }
      await loader.load();
      _loaded.add(family);
    }
  }

  /// Archivos de una familia descargada por variante (`400`, `700`, `400i`,
  /// `700i`), p. ej. para incrustarla en un PDF.
  static Future<Map<String, Uint8List>> fileBytes(String family) async {
    final dir = await _dir(family);
    final out = <String, Uint8List>{};
    for (final v in const ['400', '700', '400i', '700i']) {
      final f = File('${dir.path}/$v.ttf');
      if (await f.exists()) out[v] = await f.readAsBytes();
    }
    return out;
  }

  /// Variantes `(estilo, peso) → url` de la hoja CSS de Google Fonts.
  @visibleForTesting
  static Map<String, String> parseCss(String css) {
    final out = <String, String>{};
    for (final m in RegExp(r'@font-face\s*\{([^}]*)\}').allMatches(css)) {
      final block = m.group(1)!;
      final italic = RegExp(r'font-style:\s*italic').hasMatch(block);
      final weight = RegExp(r'font-weight:\s*(\d+)').firstMatch(block)?.group(1) ?? '400';
      final url = RegExp(r'url\((https://fonts\.gstatic\.com/[^)\s]+\.ttf)\)').firstMatch(block)?.group(1);
      if (url == null || (weight != '400' && weight != '700')) continue;
      out['$weight${italic ? 'i' : ''}'] = url;
    }
    return out;
  }

  /// Descarga [family] (normal, negrita y cursivas si existen) y la registra.
  /// Lanza si no hay conexión o la respuesta no es válida.
  static Future<void> install(String family, {http.Client? client}) async {
    if (!kGoogleFonts.any((f) => f.$1 == family)) throw ArgumentError(family);
    final c = client ?? http.Client();
    try {
      final css = await c
          .get(Uri.https('fonts.googleapis.com', '/css', {'family': '$family:400,400italic,700,700italic'}))
          .timeout(const Duration(seconds: 20));
      if (css.statusCode != 200) throw HttpException('css ${css.statusCode}');
      final variants = parseCss(utf8.decode(css.bodyBytes));
      if (variants.isEmpty) throw const FormatException('no ttf');
      final dir = await _dir(family);
      await dir.create(recursive: true);
      for (final e in variants.entries) {
        final r = await c.get(Uri.parse(e.value)).timeout(const Duration(seconds: 30));
        if (r.statusCode != 200 || r.bodyBytes.length > _maxFileBytes) throw HttpException('ttf ${r.statusCode}');
        await writeAtomic(File('${dir.path}/${e.key}.ttf'), r.bodyBytes);
      }
      installed.value = {...installed.value, family};
      _loaded.remove(family);
      await ensureLoaded([googleFontId(family)]);
    } finally {
      if (client == null) c.close();
    }
  }

  /// Borra una fuente descargada (los textos que la usan vuelven a la de
  /// por defecto hasta que se descargue otra vez).
  static Future<void> uninstall(String family) async {
    final dir = await _dir(family);
    if (await dir.exists()) await dir.delete(recursive: true);
    installed.value = {...installed.value}..remove(family);
  }
}
