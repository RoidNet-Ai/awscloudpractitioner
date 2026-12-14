# Play Data Safety answers, and the rule that keeps them true

ACTIVE: ads-on

`test/store_answers_match_code_test.dart` fails if `AppConfig.adsEnabled` in
`lib/core/config/app_config.dart` does not match the ACTIVE line above. Flipping
ads off is therefore two edits in one commit: the flag, and this line plus the
answers under it. A comment in a file is not a check; this is.

`adsEnabled` is true here, the SDK is initialised in `main()` behind Google's
UMP consent form, and a banner is live on Home and Practice, which the emulator
run `49100860501` shows on a device. So the truthful answer set is the ads-on
one, and it is the one in force below.

securityplusprep is in the same state: its `adsEnabled` is true too, and its
own `docs/store/data-safety.md` records the same ads-on answer set. An earlier
version of this paragraph said securityplusprep shipped with ads off and did
not collect the advertising ID; that was true before its ads were turned on and
is not true now.

## Answers in force now (ads on)

Data collected or shared:

- Advertising ID. Collected: yes. Shared: yes, with Google (AdMob) as an
  advertising partner. Purpose: Advertising or marketing. Optional: yes where
  consent is required, and the app asks first: the UMP consent form runs before
  the SDK starts, and on iOS the App Tracking Transparency prompt decides
  whether a personalised ad may be requested at all.
- Financial info > Purchase history. Collected: yes. Shared: no. Purpose: App
  functionality. Optional: no. One subscription through RevenueCat.
- Device or other IDs > Device or other IDs. Collected: yes. Shared: no.
  Purpose: App functionality. The anonymous app user ID RevenueCat creates so a
  purchase can be restored on another device. It is not an advertising ID.
- App activity > Other actions. NOT collected. Progress, answers and the exam
  clock stay in the device's preferences file. There is no account and no
  server of ours holding study data.

Everything else:

- Location, Personal info, Messages, Photos and videos, Audio (the read-aloud
  voice is the device's own text-to-speech engine, nothing is recorded or sent),
  Files and docs, Calendar, Contacts, Health, Web browsing, App info and
  performance, In-app search history: NOT collected.

Security practices:

- Data is encrypted in transit: yes. Billing and ad traffic use HTTPS.
- Users can request deletion: yes. The purchase record is held by Google Play
  and RevenueCat under their policies; the app's own study data can be cleared
  from the device, and the support address in the listing answers requests.
- Collection is optional beyond what the app needs: the app works offline with
  no account; only a purchase and an ad request send anything.

## Answers with ads off (use these only after the flag flips)

Same as above, except:

- Advertising ID: NOT collected. No advertising or marketing purpose declared.
  The library stays linked and the permission stays in the merged manifest, but
  `adsEnabled` is false, so `main()` never initialises the SDK and no ad request
  is made.
- Under Apple's App Privacy the flip removes Identifiers > Device ID for
  Third-Party Advertising, and Tracking becomes no.

## Permission by permission, and why it is declared

Declared in `android/app/src/main/AndroidManifest.xml`:

| Permission | What uses it | Leaves the device |
| --- | --- | --- |
| INTERNET | Billing, ads, and opening external links in the browser | Yes, for those |
| POST_NOTIFICATIONS | The opt-in daily study reminder | No |
| RECEIVE_BOOT_COMPLETED | Re-arms the reminder after a restart | No |

Added by a linked library rather than by this manifest, so the table is read
from the resolved dependencies and still has to be confirmed against the merged
release manifest (see the last section):

| Permission | What uses it | Leaves the device |
| --- | --- | --- |
| AD_ID, ACCESS_ADSERVICES_AD_ID / _ATTRIBUTION / _TOPICS | Play Services Ads, live in this app because `adsEnabled` is true | The advertising ID |
| BILLING | RevenueCat and Play Billing for the subscription | Purchase with Google, identifier with RevenueCat |
| ACCESS_NETWORK_STATE | Billing and ads libraries checking connectivity | No |
| WAKE_LOCK | Scheduling the local reminder | No |
| VIBRATE | Haptics | No |
| DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION | androidx.core internal, carried by every recent Flutter app | No |

## Not collected, and the reason it is worth saying

No crash reporting SDK is linked: no Crashlytics, Sentry, Bugsnag or Datadog in
the dependencies. No analytics SDK either. No location, camera, microphone,
contacts, SMS, call log or storage permission is declared, and no
`uses-feature` entry exists.

## What this document does not prove

It is a reading of the source, the dependencies and the manifest the app
declares. The merged release manifest for this app has not been read yet: the
release build stops at `:app:requireAdmobAppIdForRelease` because the AdMob app
ID is not in the build yet, and that step runs before the artifact is uploaded.
The first release build with a real AdMob ID should be used to read
`merged_manifests/release/processReleaseManifest/AndroidManifest.xml` and to
correct the second table above if it disagrees. No network capture has been made
on a device either; the device evidence is the screenshots in the emulator
artifact, which show the banner rendering.
