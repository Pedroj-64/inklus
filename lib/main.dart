// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'ui/notebook_library.dart' show launchFiles;
import 'services/error_log.dart';

void main(List<String> args) {
  launchFiles = args.where((a) => a.toLowerCase().endsWith('.inklus')).toList();
  // Todo (binding + runApp) dentro de la misma zona para evitar el aviso
  // "Zone mismatch" de Flutter.
  runZonedGuarded(
    () {
      WidgetsFlutterBinding.ensureInitialized();

      // Autoría de stickers y fuentes (Configuración → Créditos y licencias).
      LicenseRegistry.addLicense(() async* {
        for (final (name, file) in const [
          ('Streamline Freehand (stickers)', 'CC-BY-streamline-freehand'),
          ('Caveat', 'OFL-caveat'),
          ('Indie Flower', 'OFL-indieflower'),
          ('Lato', 'OFL-lato'),
          ('Lora', 'OFL-lora'),
          ('Oswald', 'OFL-oswald'),
          ('Pacifico', 'OFL-pacifico'),
          ('Playfair Display', 'OFL-playfairdisplay'),
          ('Source Code Pro', 'OFL-sourcecodepro'),
        ]) {
          yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString('third_party_licenses/$file.txt'));
        }
      });

      // Errores de framework: reporte por defecto (pantalla roja en debug,
      // log en release) + registro local (ver ErrorLog; nunca sale del
      // dispositivo salvo que el usuario lo comparta).
      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        ErrorLog.record(details.exception, details.stack,
            context: details.context?.toDescription());
      };
      // Errores asíncronos del motor/plugins.
      PlatformDispatcher.instance.onError = (error, stack) {
        ErrorLog.record(error, stack, context: 'plataforma');
        return true;
      };

      runApp(const InklusApp());
    },
    (error, stackTrace) {
      debugPrint('Uncaught exception: $error');
      debugPrintStack(stackTrace: stackTrace);
      ErrorLog.record(error, stackTrace);
    },
  );
}
