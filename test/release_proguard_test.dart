// 1.0.0+2 crashed on every release launch (debug was fine):
//   FATAL EXCEPTION: Unable to get provider
//   androidx.startup.InitializationProvider: Failed to create an instance
//   of androidx.work.impl.WorkDatabase
// Room creates WorkDatabase_Impl reflectively; R8 full mode renamed it.
// These keeps are the fix, so losing one must fail a test, not a user.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('proguard keeps Room/WorkManager/Startup reflective surface', () {
    final rules = File('android/app/proguard-rules.pro').readAsStringSync();
    for (final keep in [
      '-keep class * extends androidx.room.RoomDatabase',
      '-keep class androidx.room.**',
      '-keep class androidx.work.**',
      '-keep class androidx.startup.**',
      '-keep class com.google.gson.**',
      '-keep class com.revenuecat.**',
    ]) {
      expect(rules, contains(keep), reason: 'missing R8 keep: $keep');
    }
  });

  test('main guards optional init so runApp always runs', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('runZonedGuarded'));
    expect(main, contains('catchError'));
    expect(main, contains('runApp('));
  });
}
