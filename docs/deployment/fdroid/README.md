# F-Droid

F-Droid builds the APK itself from a tagged commit, using the recipe in
`org.healthflare.app.innerflare.yml` (this folder), and signs it with
F-Droid's key. The recipe lives in `fdroid/fdroiddata` once the merge request
is accepted; this copy is the one we keep tested.

It reads the store listing from `fastlane/metadata/android/en-US/`: title,
short and full description (copied from
`docs/deployment/play-store-listing.md`), a 512px icon (from
`docs/brand/app-icons/innerflare-app-icon.png`), the store phone set
(`screenshots/store/app_store/iphone_6_5/`, which Play also uses), the Play
10" tablet set, and `changelogs/<versionCode>.txt`. IzzyOnDroid reads the
same folder.

IzzyOnDroid and Obtainium install our own signed APKs from the GitHub
release, not F-Droid's build; that side is `../obtainium.md`.

## One build per ABI

F-Droid asks Flutter apps to follow fdroiddata's `templates/build-flutter.yml`:
one `Builds` entry per ABI, each `flutter build apk --split-per-abi
--target-platform=<one>`. Flutter's split builds set
`versionCode = abi * 1000 + build number` (armeabi-v7a 1, arm64-v8a 2,
x86_64 4), so for `version: 1.5.1+9`:

| Entry | ABI | versionCode | output |
|---|---|---|---|
| 0 | armeabi-v7a | 1009 | `app-armeabi-v7a-release.apk` |
| 1 | arm64-v8a | 2009 | `app-arm64-v8a-release.apk` |
| 2 | x86_64 | 4009 | `app-x86_64-release.apk` |

`VercodeOperation` (`%c + 1000/2000/4000`) tells F-Droid's auto update the
same thing, and `CurrentVersionCode` is the highest (x86_64's). These codes
only exist on F-Droid: our Play and GitHub builds keep the plain build number.
That's fine because F-Droid signs with its own key, so its APKs never update
ours or the other way round. It is permanent once the first version ships:
going back to one entry would need a versionCode above 4009.

The changelog needs one file per versionCode (`changelogs/1009.txt`,
`2009.txt`, `4009.txt`), same text in each.

## The build is verified, not assumed

`.github/workflows/fdroid-build.yml` has two jobs:

- **F-Droid build (fdroidserver, <abi>)**, one per Builds entry.
  `scripts/fdroid/ci_build.sh` runs in F-Droid's own
  `fdroidserver:buildserver-trixie` image (pinned by digest) and does what
  the "fdroid build" job on an fdroiddata merge request does: fetch the
  Flutter srclib, run the recipe, scan the source and pub cache for non-free
  and prebuilt binaries, build, then `fdroid lint`. It points every entry at
  the commit under test, with the version from `pubspec.yaml`, so every PR
  that touches Android, the lockfile, the listing or the recipe proves the
  next release still builds there.
- **F-Droid recipe format (rewritemeta)**: fdroiddata's MR pipeline fails if
  `fdroid rewritemeta` would reformat the file (it wraps lines over about 100
  characters and wants a trailing newline). The wrapping depends on Debian's
  `python3-ruamel.yaml`, so `scripts/fdroid/rewritemeta_check.sh` runs in
  `debian:trixie-slim`, not on a Mac. If it fails, copy the `+` side of the
  printed diff over the recipe.

The scripts are the HealthFlare app's (`Health-Flare/app`,
`scripts/fdroid/`) with the app id changed. A fix in one usually belongs in
both.

What makes the build work:

- `flutter pub get --enforce-lockfile` with `PUB_CACHE` inside the source
  tree, so the scanner sees every package, then `scandelete: .pub-cache`
  for the prebuilt files it finds there (example apps, devtools bundles,
  test archives); none of them are part of the app.
- `dart run build_runner build` in prebuild, as `android-release.yml` does,
  so F-Droid compiles the same generated code as our release.
- `--android-project-arg=unsignedRelease=true` (#116): a release build
  without our key and without the debug key.
- Flutter pinned to `FLUTTER_VERSION` from `android-release.yml`, so F-Droid
  builds with the same Flutter as our release.
- `ndk: 28.2.13676358`, the NDK this Flutter version asks for.

SQLCipher comes from Maven Central as an AAR (`net.zetetic:sqlcipher-android`,
BSD-style). The scanner accepts Maven Central; reviewers may still ask, and
the answer is that its source is public and the license is free.

## Anti-features

None expected: no ads, no tracking, no network access at all (no `INTERNET`
permission in the release manifest), no non-free dependencies.

## Submitting (needs a GitLab account)

The recipe points at `v1.5.1` (`5ed79ccf...`), the latest tag, and the first
one new enough to build unsigned. To submit a later release instead, change
`versionName`, `commit` (full hash of the tag's commit, never the tag name),
the three `versionCode`s and `CurrentVersion`/`CurrentVersionCode`, and add
the three changelog files. Only the latest version belongs in a new app
merge request.

1. Fork https://gitlab.com/fdroid/fdroiddata (the fork must be public),
   branch `org.healthflare.app.innerflare`, copy the recipe to
   `metadata/org.healthflare.app.innerflare.yml`. Commit it with git or the
   file page's Replace button: GitLab's web editor drops the final newline
   on paste, and rewritemeta then fails.
2. Check the fork's pipeline passes (it runs the same build and checks as
   ours), then open the merge request titled "New app: Inner Flare" with the
   Default template.
3. The template asks about reproducible builds. We don't have them, so
   F-Droid signs with its own key, and switching between F-Droid and the
   Play or GitHub builds means uninstalling. Uninstalling deletes the data,
   so export a backup first.
4. After that, `AutoUpdateMode: Version` + `UpdateCheckMode: Tags` means
   F-Droid picks up new `vX.Y.Z` tags itself. Per release: the three
   changelog files.
