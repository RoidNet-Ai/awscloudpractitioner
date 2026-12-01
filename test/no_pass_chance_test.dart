import 'dart:io';

import 'package:awscloudpractitioner/core/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The app reports the user's own practice accuracy only; it never
  // estimates or predicts a real exam result.
  final claim = RegExp(
    r'pass[- ]chance|chance of passing|pass probability|probability of passing|'
    r'likelihood of passing|we predict|predicts your|prediction of your|'
    r'فرصة النجاح|فرصة نجاح|احتمال النجاح|احتمالية النجاح|'
    r'probabilidad de aprobar|posibilidad de aprobar',
    caseSensitive: false,
  );

  test('no locale string estimates a pass chance or predicts a result', () {
    Strings.debugTable.forEach((code, table) {
      table.forEach((k, v) {
        expect(claim.hasMatch(v), isFalse, reason: '$code:$k');
      });
    });
  });

  test('store listing and README make no pass-chance claim', () {
    final files = <File>[
      if (Directory('fastlane').existsSync())
        ...Directory('fastlane')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.txt')),
      ...Directory('.')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.toLowerCase().contains('readme')),
    ];
    expect(files, isNotEmpty);
    for (final f in files) {
      expect(claim.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });
}
