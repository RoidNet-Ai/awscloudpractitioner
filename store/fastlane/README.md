# Store metadata: where the copy lives

The listing text for this app is in `fastlane/metadata/`, one place only:

- `fastlane/metadata/android/<locale>/` — Google Play: `title.txt`,
  `short_description.txt`, `full_description.txt`. Locales: `en-US` (default),
  `ar`, `es-US`.
- `fastlane/metadata/ios/<locale>/` — App Store: `name.txt`, `subtitle.txt`,
  `description.txt`, `keywords.txt`, `privacy_url.txt`, `support_url.txt`.
  Locales: `en-US`, `ar-SA`, `es-MX`.

Nothing under `store/` holds listing copy any more: the older
`store/fastlane/metadata/` tree was a second copy of the same fields and it
disagreed with this one (two short descriptions, 61 and 64 characters, and a
third variant in `store/play_listing.md`). It was removed on 14 Dec 2026 so
nobody can paste the wrong version. `store/listing.md` maps each field to its
file and records the console answers; if it disagrees with a file under
`fastlane/metadata/`, the file is right.

Listings mention only categories that are visible in the app: categories under 10 questions are hidden.

Spanish (es-US on Play, es-MX on Apple) ships with the Spanish UI. Questions
stay English, and the Spanish listings say so.

## Which images are the shipped ones, and where they come from

No workflow uploads an image. `.github/workflows/android_release.yml` builds the AAB/APK and
publishes a GitHub Release; nothing in `.github/workflows` hands anything to Play. So the
answer to "which directory does the workflow ship" is none of them, and the sets are:

- `store/out/` is what `store/make_store_graphics.py` writes: the marketing frames and the
  feature graphic, per language. Tracked, so a regeneration shows up as a diff.
- `store/graphics/feature_graphic_<lang>.png` is the copy of those feature graphics that goes
  to Play by hand. Regenerate it in the same commit as `store/out/`, or the two disagree.
- `store/fastlane/screenshots/` is the metadata-only upload layout. It is not the generated
  set and the art has not been copied into it.
- `store/frames/` is an older marketing-frame set. `store/make_frames.py`, which this file used
  to point at, is not in the tree, so that set cannot be regenerated from what is here. It
  still shows the counts from before the bank changed.

Anything that states a number is generated from `store/make_store_graphics.py`, and
`test/store_art_count_test.dart` holds those numbers to the bank in all three languages,
including the Arabic-Indic ones the count gate cannot read.
