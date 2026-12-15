# AWS Cloud Practitioner: listing copy, and where every field lives

Written 14 Dec 2026. The copy itself lives in `fastlane/metadata/`, one file per field, and that is the only copy in this repo. This sheet maps each field to its file and records the console answers. If a value here disagrees with a file under `fastlane/metadata/`, the file is right and this sheet is stale.

Default language on both stores: English (United States). Arabic is an additional language with a full listing of its own, not a translation stub.

## Google Play

| Field | Value | Characters |
| --- | --- | --- |
| App name, en-US (limit 30) | `AWS Cloud Practitioner CLF-C02` | 30 / 30 |
| Short description, en-US (limit 80) | `AWS Cloud Practitioner: practice questions, timed tests and answer review.` | 74 / 80 |
| Full description, en-US (limit 4,000) | `fastlane/metadata/android/en-US/full_description.txt` | 3585 / 4,000 |
| App name, ar (limit 30) | `اختبار أساسيات سحابة أمازون` | 27 / 30 |
| Short description, ar (limit 80) | `اختبار أساسيات سحابة أمازون: تدرب على الأسئلة وراجع الشروح بعد الحل.` | 68 / 80 |
| Full description, ar (limit 4,000) | `fastlane/metadata/android/ar/full_description.txt` | 2786 / 4,000 |
| App name, es-US (limit 30) | `AWS Cloud Practitioner` | 22 / 30 |
| Short description, es-US (limit 80) | `Tests de práctica AWS CLF-C02 con explicaciones.` | 48 / 80 |
| Full description, es-US (limit 4,000) | `fastlane/metadata/android/es-US/full_description.txt` | 521 / 4,000 |
| Category | Education |  |
| Contains ads | yes. Every ad answer on both stores is the ads-on set (see `docs/store/store-forms.md`) |  |
| In-app purchases | **yes**. One subscription through RevenueCat with four products (`pro_weekly`, `pro_monthly`, `pro_yearly`, `pro_lifetime`). A build without the RevenueCat key shows no paywall and sells nothing. |  |
| Privacy policy | https://roidnet-ai.github.io/roidnet-dashboard/legal/app-privacy.html |  |
| Terms of use | https://roidnet-ai.github.io/roidnet-dashboard/legal/app-terms.html |  |
| Support email | info@roidnet.com |  |

## App Store

| Field | en-US | ar-SA | es-MX |
| --- | --- | --- | --- |
| Name | `AWS Cloud Practitioner` (22 / 30) | `تحضير AWS Cloud Practitioner` (28 / 30) | `AWS Cloud Practitioner` (22 / 30) |
| Subtitle | `CLF-C02 practice questions` (26 / 30) | `اختبارات CLF-C02` (16 / 30) | `Preguntas CLF-C02` (17 / 30) |
| Keywords | `aws,cloud,clf-c02,certification,practice test,exam,iam,s3,ec2,billing,security,mock exam` (88 / 100) | `aws,سحابة,اختبار,شهادة,تدريب,clf` (32 / 100) | `aws,cloud,clf-c02,certificacion,nube,practica,examen,iam,s3,ec2` (63 / 100) |
| Description | `description.txt` (394 / 4,000) | `description.txt` (433 / 4,000) | `description.txt` (521 / 4,000) |

| App Store record | Value |
| --- | --- |
| Category | Education |
| Age rating | 4+ |
| Privacy policy URL | https://roidnet-ai.github.io/roidnet-dashboard/legal/app-privacy.html |
| Support URL | https://roidnet.com/ |
| Default language | English (United States) |

## Contact in the listing

- Privacy policy: https://roidnet-ai.github.io/roidnet-dashboard/legal/app-privacy.html (English and Arabic on one page, written for these ten apps).
- Terms of use: https://roidnet-ai.github.io/roidnet-dashboard/legal/app-terms.html (English and Arabic, same page pair).
- Support email: info@roidnet.com, the address the app itself shows in Settings.
- Support URL for the App Store record: https://roidnet.com/ (the company site, which carries the contact address).
- No phone number goes in any listing field. The app shows +963 933 025 098 in Settings; the listing still does not print it, because the stores take a support email and not a number.

## Claims in this copy, and where each was checked

| Claim | Checked against |
| --- | --- |
| 1,247 questions | `assets/questions/*.json`, four category files (billing 270, concepts 213, security 293, services 471) |
| four categories | `assets/questions/manifest.json`; the app hides any category under 10 questions |
| works offline | the bank ships in the app |

## Language

The UI is in English, Spanish and Arabic. The questions and explanations are in English.

## Ads

The app carries a live Google AdMob banner. The app id and the banner unit are in `lib/core/ads/ad_config.dart`, and the SDK starts on launch behind Google's UMP consent form. The Play "contains ads" answer and every data-safety and App Privacy answer about the advertising identifier are the ads-on set, recorded in `docs/store/store-forms.md`.
