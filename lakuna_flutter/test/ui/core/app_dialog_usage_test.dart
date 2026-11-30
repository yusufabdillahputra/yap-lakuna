import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Semua dialog dan lembar bawah lewat komponen bersama
/// `lib/ui/core/app_dialog.dart` agar area aman (status bar) dan keyboard
/// ponsel ditangani di satu tempat.
void main() {
  test(
    'dialog dan lembar memakai AppDialog / showAppDialog / showAppSheet',
    () {
      const shared = 'lib/ui/core/app_dialog.dart';
      final forbidden = RegExp(
        r'\bFDialog\(|\bshowFDialog<|\bshowFDialog\(|\bshowFSheet<|\bshowFSheet\(',
      );
      final offenders = <String>[];
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        if (entity.path == shared) continue;
        final lines = entity.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (forbidden.hasMatch(lines[i])) {
            offenders.add('${entity.path}:${i + 1}');
          }
        }
      }
      expect(offenders, isEmpty);
    },
  );
}
