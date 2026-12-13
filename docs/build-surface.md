# What the Android build actually declares

Measured, not read from pubspec. Recorded so nobody later reads a dependency
and declares the wrong thing in Play Console or Apple's privacy form.

## How this was measured

- Merged manifest: `./gradlew :app:processReleaseManifest`, output at
  `build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml`.
  That is the merged release manifest, not the source manifest.
- SDK list: `./gradlew :app:dependencies --configuration releaseRuntimeClasspath`.
  That is Gradle's resolved release classpath, not the APK's class list.
- Class-level confirmation is unavailable: no APK can be produced on the 2GB
  build box. The kernel OOM killer takes the Gradle daemon every time, with
  heaps capped at 700m to 1200m, one worker, in-process Kotlin, release and
  debug. The app itself builds in CI.

## Permissions in the merged release manifest

INTERNET, POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED, VIBRATE,
ACCESS_NETWORK_STATE, com.android.vending.BILLING,
com.google.android.gms.permission.AD_ID, ACCESS_ADSERVICES_AD_ID,
ACCESS_ADSERVICES_ATTRIBUTION, ACCESS_ADSERVICES_TOPICS, WAKE_LOCK,
FOREGROUND_SERVICE, and the app's own DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION.

No location, camera, microphone, contacts, storage or phone-state permission.
No `uses-feature` entries.

## SDKs on the resolved release classpath

- Play Services Ads 25.5.0, with ads-api, ads-identifier and appset, plus
  androidx.privacysandbox.ads 1.0.0-beta05. The ad permissions above come from
  this library's own manifest, so ads are linked and declared, not merely a
  pubspec entry.
- Play Billing 9.1.0, and RevenueCat purchases 11.4.3 with
  purchases-hybrid-common 20.15.0.
- Amazon Appstore SDK 3.0.5, pulled in by RevenueCat's Amazon store module.
  This is why an exported `com.amazon.device.iap.ResponseReceiver` appears in
  the Play manifest; it is guarded by Amazon's own NOTIFY permission.
- play-services-location 19.0.0 arrives transitively through ads. No location
  permission is declared and the app never requests one. Do not read the
  dependency as a location declaration.
- No crash reporting SDK: no Crashlytics, Sentry, Bugsnag or Datadog. No auth
  SDK beyond a transitive play-services-auth-blockstore.

## AdMob app ID

`android/app/build.gradle.kts` takes the app ID from the
`ADMOB_APP_ID_ANDROID` environment variable and falls back to Google's test
publisher ID. A release build now refuses to run without the real ID: the
`requireAdmobAppIdForRelease` gate fails `assembleRelease` and `bundleRelease`
when the variable is missing, empty, or still Google's test ID.

## Known weight, deliberately kept

RevenueCat's Amazon store artifact can be excluded from the Play build:

```kotlin
configurations.all {
    exclude(group = "com.revenuecat.purchases", module = "purchases-store-amazon")
    exclude(group = "com.amazon.device", module = "amazon-appstoresdk")
}
```

Measured effect: both artifacts leave the resolved release classpath, the
Amazon `ResponseReceiver` and the Amazon SDK disappear from the merged
manifest, and RevenueCat's own `ProxyAmazonBillingActivity` remains (it comes
from RevenueCat, not the Amazon SDK). It is not applied, because whether the
purchase flow still works with the Amazon module removed cannot be verified on
this box: that needs a device or a CI run with a sandbox purchase. Apply it
only together with that test.
