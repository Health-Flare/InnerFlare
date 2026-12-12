# Obtainium (GitHub release APKs)

[Obtainium](https://github.com/ImranR98/Obtainium) installs and updates
Android apps straight from a project's GitHub releases. There is nothing to
submit and no listing to keep: it reads `releases/latest`, picks an `.apk`
asset, and compares the release tag with the installed `versionName`. Our job
is to attach APKs it can pick from and keep them predictable.

## What each release attaches

`android-release.yml` (`release-bundle` job, on a `v*.*.*` tag):

| Asset | What it is |
|---|---|
| `innerflare-vX.Y.Z-universal.apk` | Every ABI, ~70 MB. Works on any phone. |
| `innerflare-vX.Y.Z-arm64-v8a.apk` | Almost every phone from the last decade, ~26 MB. Also the one IzzyOnDroid takes (30 MB cap). |
| `innerflare-vX.Y.Z-armeabi-v7a.apk` | Older 32 bit phones. |
| `innerflare-vX.Y.Z-x86_64.apk` | Emulators, Chromebooks. |
| `SHA256SUMS.txt` | `sha256sum` of every APK. |
| `app-release.aab` | The Play bundle. Obtainium ignores it. |

All four APKs are one release: same versionCode, same versionName, same
signing key. They're built with `-PabiFilters=<abi>`
(`android/app/build.gradle.kts`), not `--split-per-abi`, which would give each
ABI its own versionCode. So any of them installs over any other and keeps the
data. `scripts/check_release_apks.sh` checks exactly that (plus one ABI per
split APK and the no network permission rule) before the release is created.

Obtainium's "Filter APKs by architecture" setting (on by default for the
config below) matches the device ABI against the file name, puts the matching
APK last (its default pick) and keeps any file with `universal` in the name as
the alternative. That's why the names look the way they do. **Renaming an
asset breaks existing Obtainium installs' picks**; if you must, keep the ABI
strings and `universal` in the new names.

Releases up to v1.5.1 attach a single `app-release.apk`. With only one APK,
Obtainium's arch filter leaves it alone, so the same config works for old and
new releases.

## Signing: GitHub vs Play

The GitHub APKs are signed with our upload key:

```
SHA-256: FF:48:10:A9:C8:EE:34:6C:4B:D1:20:24:D3:3F:1E:ED:D3:DB:90:3A:94:0D:FD:66:1A:87:22:D4:84:7A:C4:78
```

(`apksigner verify --print-certs` on v1.5.0 and v1.5.1 `app-release.apk`.)
Play installs are signed by Google's app signing key, which Play App Signing
holds and new apps can't opt out of. Android refuses to update an app with a
different signer, so moving between the Play build and the GitHub/Obtainium
build means uninstalling, and uninstalling deletes everything Inner Flare
stores. Export a backup first and restore it after. The README says this to
users; keep it there.

F-Droid will sign with its own key too (see `fdroid/README.md`), so the same
applies to switching between F-Droid and either of the others.

## The Obtainium config

Users can paste `https://github.com/Health-Flare/InnerFlare` into Obtainium's
Add App screen and get the right result with default settings. For a one tap
import (healthflare.org download page, QR code) use the app link:

```json
{"id":"org.healthflare.app.innerflare","url":"https://github.com/Health-Flare/InnerFlare","author":"Health-Flare","name":"Inner Flare","additionalSettings":"{\"includePrereleases\":false,\"autoApkFilterByArch\":true}"}
```

URL encoded:

```
obtainium://app/%7B%22id%22%3A%22org.healthflare.app.innerflare%22%2C%22url%22%3A%22https%3A%2F%2Fgithub.com%2FHealth-Flare%2FInnerFlare%22%2C%22author%22%3A%22Health-Flare%22%2C%22name%22%3A%22Inner%20Flare%22%2C%22additionalSettings%22%3A%22%7B%5C%22includePrereleases%5C%22%3Afalse%2C%5C%22autoApkFilterByArch%5C%22%3Atrue%7D%22%7D
```

No `apkFilterRegEx`: a filter on the new names would find nothing on
releases up to v1.5.1.

Why the README has no "Get it on Obtainium" badge: GitHub strips
`obtainium://` links from Markdown, and Obtainium's suggested
`apps.obtainium.imranr.dev/redirect?...` wrapper loads that site's analytics
and ad script. Neither fits an app whose pitch is no tracking. The website can
use the bare `obtainium://` link with its own fallback text.

## Checking a release

After the tag's `Android build & release` run:

```bash
gh release view vX.Y.Z -R Health-Flare/InnerFlare --json assets -q '.assets[].name'
gh release download vX.Y.Z -R Health-Flare/InnerFlare -p '*.apk' -p SHA256SUMS.txt -D /tmp/if
(cd /tmp/if && shasum -a 256 -c SHA256SUMS.txt)
scripts/check_release_apks.sh /tmp/if vX.Y.Z
```

Then in Obtainium on a phone: the app shows the new version, and the APK it
offers is the `arm64-v8a` one.
