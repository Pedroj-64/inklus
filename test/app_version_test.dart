// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:inklus/constants.dart';

void main() {
  test('kAppVersion coincide con pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(r'^version:\s*([0-9.]+)', multiLine: true).firstMatch(pubspec)!.group(1);
    expect(kAppVersion, version);
  });

  // Los APK por arquitectura publicados llegaron a versionCode 4018 (2018 en
  // arm64): con uno menor, Android no deja actualizar sin desinstalar.
  test('el número de compilación permite instalar sobre lo ya publicado', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final build = int.parse(RegExp(r'^version:\s*[0-9.]+\+(\d+)', multiLine: true).firstMatch(pubspec)!.group(1)!);
    expect(build, greaterThanOrEqualTo(5000));
    expect(File('android/gradle.properties').readAsStringSync(), contains('force-version-code-ignoring-abi=true'));
  });
}
