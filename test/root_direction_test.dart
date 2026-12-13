// A pushed page and a dialog both take their direction from above the Navigator, not from the
// screen that opens them. Set at the app root, every route and every dialog inherits it. Set on a
// screen, everything that screen opens falls back to the MaterialApp default, which is left to
// right: an Arabic paydays page and six Arabic dialogs shipped laid out LTR that way in a sibling
// app whose home screen was correctly RTL.
//
// This guard holds the direction where it belongs, at the root, so a later refactor cannot move it
// back down to a screen. It asserts nothing about individual pages on purpose: when the root sets
// the direction, a per-page direction test cannot fail, and a test that cannot fail is not a guard.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:awscloudpractitioner/app.dart';
import 'package:awscloudpractitioner/core/state/app_state.dart';

/// Right-to-left languages, as a set rather than a single case: the guard derives the expected
/// direction from the locale, so it never has to be edited when the app's language list changes.
const _rtl = {'ar', 'fa', 'he', 'ur'};

Future<void> _pumpWith(WidgetTester tester, String localeCode) async {
  SharedPreferences.setMockInitialValues({
    'progress_v1': jsonEncode({
      'onboarded': true,
      'disclaimerAccepted': true,
      'localeCode': localeCode,
    }),
  });
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
  // A key per language: pumpWidget reuses State when the widget type matches, so without this the
  // second language would be read through the first one's state and the case would pass without
  // ever running in its own locale. Keep it when you add a third locale.
      key: ValueKey(localeCode),
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: const CdlPrepApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the root resolves every locale it declares to that locale\'s direction',
      (tester) async {
    await _pumpWith(tester, 'en');
    // The premise comes from the app, not from this file: whatever the app says it supports is
    // what gets checked. A product decision to drop or add a language cannot leave this test
    // asserting a language the app no longer ships.
    final declared = tester
        .widget<MaterialApp>(find.byType(MaterialApp))
        .supportedLocales
        .map((l) => l.languageCode)
        .toSet();
    expect(declared, isNotEmpty,
        reason: 'the app declares no supported locale, so there is nothing to hold it to');

    for (final code in declared) {
      await _pumpWith(tester, code);
      final direction = Directionality.of(tester.element(find.byType(Navigator).first));
      expect(
        direction,
        _rtl.contains(code) ? TextDirection.rtl : TextDirection.ltr,
        reason: 'locale $code must reach the Navigator: a pushed route and a dialog both read '
            'their direction from there, not from the screen that opens them',
      );
    }
  });
}
