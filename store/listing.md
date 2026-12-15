# AWS Cloud Practitioner: listing copy, and where every field lives

Written 14 Dec 2026. The copy itself lives in `fastlane/metadata/`, one file per field, and that is the only copy in this repo. This sheet maps each field to its file and records the console answers. If a value here disagrees with a file under `fastlane/metadata/`, the file is right and this sheet is stale.

Default language on both stores: English (United States). Arabic is an additional language with a full listing of its own, not a translation stub.

## Google Play

| Field | Value | Characters |
| --- | --- | --- |
| App name, en-US (limit 30) | `AWS Cloud Practitioner CLF-C02` | 30 / 30 |
| Short description, en-US (limit 80) | `AWS Cloud Practitioner: practice questions, timed tests and answer review.` | 74 / 80 |
| Full description, en-US (limit 4,000) | `fastlane/metadata/android/en-US/full_description.txt` | 3733 / 4,000 |
| App name, ar (limit 30) | `اختبار أساسيات سحابة أمازون` | 27 / 30 |
| Short description, ar (limit 80) | `اختبار أساسيات سحابة أمازون: تدرب على الأسئلة وراجع الشروح بعد الحل.` | 68 / 80 |
| Full description, ar (limit 4,000) | `fastlane/metadata/android/ar/full_description.txt` | 2920 / 4,000 |
| App name, es-US (limit 30) | `AWS Cloud Practitioner CLF` | 26 / 30 |
| Short description, es-US (limit 80) | `Preguntas CLF-C02 con explicaciones y simulacros cronometrados.` | 63 / 80 |
| Full description, es-US (limit 4,000) | `fastlane/metadata/android/es-US/full_description.txt` | 3659 / 4,000 |
| Category | Education |  |
| Contains ads | yes. Every ad answer on both stores is the ads-on set (see `docs/store/store-forms.md`) |  |
| In-app purchases | **yes**. RevenueCat entitlement `pro`, six products: `pro_weekly` $4.99, `pro_monthly` $9.99, `pro_yearly` $39.99, `pro_lifetime` $49.99, welcome `pro_yrdisc` $24.99 and `pro_lifetime_discount` $29.99. Free: 35% per domain capped at 100 (75/100/100/95). Fail-closed without a RevenueCat key. |  |
| Privacy policy | https://roidnet.com/links/app-privacy.html |  |
| Terms of use | https://roidnet.com/links/app-terms.html |  |
| Support email | info@roidnet.com |  |

## App Store

| Field | en-US | ar-SA | es-MX |
| --- | --- | --- | --- |
| Name | `AWS CLF-C02 Practice Tests` (26 / 30) | `تحضير AWS Cloud Practitioner` (28 / 30) | `AWS Cloud Practitioner` (22 / 30) |
| Subtitle | `CLF-C02 practice questions` (26 / 30) | `اختبارات CLF-C02` (16 / 30) | `Preguntas CLF-C02` (17 / 30) |
| Keywords | `certification,mock exam,iam,ec2,billing,security,certified,study,storage,computing,compliance` (93 / 100 bytes) | `سحابة,حوسبة,أمازون,شهادة,أسئلة,امتحان,تدريب,محاكاة` (93 / 100 bytes) | `aws,cloud,clf-c02,certificacion,nube,practica,examen,iam,s3,ec2,facturacion,seguridad` (85 / 100 bytes) |
| Description | `description.txt` (3539 / 4,000) | `description.txt` (2733 / 4,000) | `description.txt` (3659 / 4,000) |

| App Store record | Value |
| --- | --- |
| Category | Education |
| Age rating | 4+ |
| Privacy policy URL | https://roidnet.com/links/app-privacy.html |
| Support URL | https://roidnet.com/ |
| Default language | English (United States) |

## Contact in the listing

- Privacy policy: https://roidnet.com/links/app-privacy.html
- Terms of use: https://roidnet.com/links/app-terms.html
- Support email: info@roidnet.com, the address the app itself shows in Settings.
- Support URL for the App Store record: https://roidnet.com/ (the company site, which carries the contact address).
- Store contact phone: +905510185488 (also in every description footer with the support email). The WhatsApp number in Settings (+963933025098) is for custom-app development inquiries and is not the store contact.

## Claims in this copy, and where each was checked

| Claim | Checked against |
| --- | --- |
| 1,247 questions | `assets/questions/*.json`, four category files (billing 270, concepts 213, security 293, services 471) |
| four categories | `assets/questions/manifest.json`; the app hides any category under 10 questions |
| works offline | the bank ships in the app |

## Language

The UI is in English, Spanish and Arabic. The questions and explanations are in English.

## Ads

The app carries live Google AdMob banner, rewarded and interstitial units (native and app-open ids also configured). All ids are in `lib/core/ads/ad_config.dart`; the SDK starts on launch behind Google's UMP consent form, with the iOS ATT prompt deciding personalised versus non-personalised. The Play "contains ads" answer and every data-safety and App Privacy answer about the advertising identifier are the ads-on set, recorded in `docs/store/store-forms.md`.
