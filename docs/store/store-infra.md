# Store infrastructure (API/CI only)

Added 2026-12-15. Package/bundle: `com.roidnet.awscloudpractitioner`,
version 1.0.0. Play locales en-US / ar / es-ES (repo folder es-US maps to
Play es-ES); iOS locales en-US / ar-SA / es-MX.

Products (single USD base price, stores equalize/scale other regions;
no TRY override): pro_weekly 4.99, pro_monthly 9.99, pro_yearly 39.99,
pro_yrdisc 24.99, pro_lifetime 49.99, pro_lifetime_discount 29.99.
Apple ids are bundle-prefixed; Play ids are package-prefixed; RevenueCat
entitlement `pro`, offerings `default` + `welcome`.

Workflows (all workflow_dispatch, inspect/probe defaults where offered):
- Play: play_state, play_listings, play_images, play_products
  (create/activate subs+base plans+one-time products), play_pricing,
  play_discount (legacy fallback), play_upload (internal draft),
  play_production, play_send_review.
- Apple: ios-build (macos), ios_publish, asc_state, asc_iap_align
  (creates subscription group/products if missing), asc_review_notes,
  asc_creative_assets, asc_assets, asc_availability, asc_eula_fix,
  asc_submit.
- RevenueCat: revenuecat_align (discovers/creates project+apps,
  products, entitlement, offerings; pushes store credentials),
  revenuecat_credentials.
- AdMob: admob_state (read-only). store_inspect / store_pricing.

Secrets used (names only; org selected-repos secrets may supply several):
FIREBASE_SA_JSON (Play service account), ASC_KEY_P8, IOS_KEY_A,
IOS_KEY_B, CERT_PEM_B64, PROFILE_B64, RC_IOS_KEY, ADMOB_APP_ID_IOS
(optional; iOS AdMob id is committed in ios/Flutter/AdMob.xcconfig),
ADMOB_BANNER_IOS/ADMOB_INTERSTITIAL_IOS/ADMOB_APPOPEN_IOS/
ADMOB_REWARDED_IOS/ADMOB_NATIVE_IOS (optional dart-defines),
REVENUECAT_DEV_KEY, ASC_SUBSCRIPTION_KEY_P8, ASC_SUBSCRIPTION_KEY_ID,
ASC_SUBSCRIPTION_ISSUER_ID, ADMOB_CLIENT_ID, ADMOB_CLIENT_SECRET,
ADMOB_REFRESH_TOKEN. ASC key id/issuer and Apple vendor number 91129713
are account identifiers in the workflows, not secrets.

Nothing here submits for review by itself: play_production,
play_send_review and asc_submit submit mode are dispatched only by the
coordinator after APK approval.
