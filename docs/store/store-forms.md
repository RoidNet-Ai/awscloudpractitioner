# Store record: AWS Cloud Practitioner

Written 14 Dec 2026. This is the answer sheet for Play Console and App Store Connect. Nothing here is uploaded automatically, and the listing copy is in `fastlane/metadata/`.

## Category

- Google Play: **Education**
- App Store: **Education** (primary). No secondary category.

## Links the listing carries

- Privacy policy URL: https://roidnet.com/links/app-privacy.html
- Terms of use URL: https://roidnet.com/links/app-terms.html
- Both are the RoidNet policy pages on roidnet.com, linked from the app, the paywall and every store description footer.

## Ads and purchases

- Contains ads: **yes**. Banner, rewarded and interstitial units (plus native and app-open ids) are in `lib/core/ads/ad_config.dart`; the SDK starts on launch behind Google's UMP consent form, and on iOS the ATT prompt decides personalised versus non-personalised.
- In-app purchases: **yes**. RevenueCat entitlement `pro` with six products: current offering `pro_weekly` $4.99, `pro_monthly` $9.99, `pro_yearly` $39.99, `pro_lifetime` $49.99; welcome offering `pro_yrdisc` $24.99 and `pro_lifetime_discount` $29.99. Free tier: 35% of every domain capped at 100 per domain (concepts 75, security 100, services 100, billing 95). Fail-closed: a build without the RevenueCat key keeps the free share open and the paid share locked.
- Every answer below about the advertising identifier is the ads-on set. This app has no ads-off state.

## Google Play content rating (IARC questionnaire)

Every content question is "No". The app ships no user-generated content, no user-to-user interaction, no third-party web browsing, no violence, no sexual content, no profanity, no drugs and no gambling.

| Question | Answer |
| --- | --- |
| Violence (cartoon, realistic, blood) | No |
| Sexuality, nudity, suggestive content | No |
| Profanity or crude humour | No |
| Controlled substances (drugs, alcohol, tobacco) | No |
| Gambling (real or simulated) | No |
| User-generated content, or users interacting | No |
| Shares the user's location | No |
| Shares personal information | No |
| Digital purchases | Yes |
| Contains ads | Yes |

## App Store age rating

The app rates **4+**.

| Question | Answer |
| --- | --- |
| Cartoon or fantasy violence | None |
| Realistic violence | None |
| Prolonged graphic or sadistic realistic violence | None |
| Profanity or crude humour | None |
| Mature or suggestive themes | None |
| Horror or fear themes | None |
| Medical or treatment information | None |
| Alcohol, tobacco or drug use | None |
| Simulated gambling | None |
| Sexual content or nudity | None |
| Graphic sexual content and nudity | None |
| Gambling and contests | None |
| Unrestricted web access | None |
| User-generated content | None |

## Data safety (Play) and App Privacy (Apple)

The full answer set, permission by permission, is in `docs/store/data-safety.md`. Read that file, not this summary, when filling the form. In short:

- Advertising ID: collected **yes**, shared **yes** with Google (AdMob), purpose advertising or marketing, optional yes where consent is required (the app runs Google's UMP consent form before the SDK starts).
- Purchase history: collected **yes**, shared no, purpose app functionality.
- Device or other IDs: collected **yes**, shared no, purpose app functionality (the anonymous RevenueCat app user id, so a purchase can be restored on another device).
- Everything else: not collected. No location, personal info, messages, photos or videos, audio, files, calendar, contacts, health, web browsing, app activity, crash logs or in-app search history.
- Data is encrypted in transit: **yes**.
- Users can request deletion: **yes**, by writing to info@roidnet.com; the app's own data can be cleared on the device.

Apple's App Privacy, same state:

- Identifiers > Device ID: collected, used for **third-party advertising**.
- Identifiers > User ID: collected, app functionality.
- Purchases > Purchase history: collected, app functionality.
- **Tracking: yes, with ATT.** `PrivacyInfo.xcprivacy` declares NSPrivacyTracking true with the Google advertising domains, and the app requests App Tracking Transparency authorisation before the first ad request (`lib/core/ads/ads_init.dart`). Personalised ads only when authorised; denied or restricted means non-personalised requests. SKAdNetworkItems (49 ids from the flutter skill) are declared in `Info.plist`.

## What this document does not prove

It is a reading of the source, the manifests and the app's own data on 14 Dec 2026. No network capture has been made on a device, and the Data safety form itself is filled by hand.
