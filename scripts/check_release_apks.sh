#!/usr/bin/env bash
# Checks the set of APKs a release attaches to GitHub (what Obtainium and
# IzzyOnDroid install from) before they are published:
#
#   innerflare-<tag>-universal.apk     every ABI
#   innerflare-<tag>-arm64-v8a.apk     one ABI each, built with -PabiFilters
#   innerflare-<tag>-armeabi-v7a.apk
#   innerflare-<tag>-x86_64.apk
#
# Fails unless all four exist, share one package name, versionCode,
# versionName and signing certificate (so any of them updates any other,
# and an Obtainium user who switches between them keeps their data), each
# per-ABI APK carries native code for its own ABI only, and every APK
# passes scripts/check_release_permissions.sh.
#
# Usage: scripts/check_release_apks.sh <dir> <tag>   e.g. build/release-assets v1.6.0
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

dir="${1:?usage: $0 <dir> <tag>}"
tag="${2:?usage: $0 <dir> <tag>}"
abis=(arm64-v8a armeabi-v7a x86_64)

sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}}"
bt="$(ls -d "$sdk"/build-tools/* 2>/dev/null | sort -V | tail -1 || true)"
aapt2="${AAPT2:-$bt/aapt2}"
apksigner="${APKSIGNER:-$bt/apksigner}"
for tool in "$aapt2" "$apksigner"; do
  [[ -x "$tool" ]] || { echo "Not found: $tool. Set ANDROID_HOME, AAPT2, APKSIGNER." >&2; exit 2; }
done

fail=0
err() { echo "FAIL: $*" >&2; fail=1; }

# The ABIs an APK carries native code for, one per line.
apk_abis() { unzip -Z1 "$1" 'lib/*' 2>/dev/null | cut -d/ -f2 | sort -u; }

ref_identity=""
ref_cert=""
for variant in universal "${abis[@]}"; do
  apk="$dir/innerflare-$tag-$variant.apk"
  if [[ ! -f "$apk" ]]; then
    err "missing $apk"
    continue
  fi
  echo "== $(basename "$apk") ($(du -h "$apk" | cut -f1))"

  identity="$("$aapt2" dump badging "$apk" | sed -nE "s/^package: name='([^']+)' versionCode='([^']+)' versionName='([^']+)'.*/\1 \2 \3/p")"
  cert="$("$apksigner" verify --print-certs "$apk" 2>/dev/null | sed -nE 's/^Signer #1 certificate SHA-256 digest: //p')"
  echo "   package/versionCode/versionName: $identity"
  echo "   signer SHA-256: ${cert:-<unsigned or invalid>}"
  [[ -n "$identity" ]] || err "$apk: could not read package info"
  [[ -n "$cert" ]] || err "$apk: not signed, or signature does not verify"
  if [[ -z "$ref_identity" ]]; then
    ref_identity=$identity
    ref_cert=$cert
  else
    [[ "$identity" == "$ref_identity" ]] || err "$apk: '$identity' differs from the universal APK's '$ref_identity'"
    [[ "$cert" == "$ref_cert" ]] || err "$apk: signed with a different certificate than the universal APK"
  fi

  have="$(apk_abis "$apk" | tr '\n' ' ')"
  echo "   native code: ${have:-none}"
  if [[ "$variant" == universal ]]; then
    for abi in "${abis[@]}"; do
      [[ " $have " == *" $abi "* ]] || err "$apk: universal APK has no lib/$abi/"
    done
  else
    [[ "$have" == "$variant " ]] || err "$apk: expected native code for $variant only, found: ${have:-none}"
  fi

  scripts/check_release_permissions.sh "$apk" >/dev/null || err "$apk: permission check failed (run scripts/check_release_permissions.sh on it for details)"
done

[[ $fail -eq 0 ]] && echo "OK: universal + ${abis[*]} APKs are one release, one signer, one ABI each."
exit $fail
