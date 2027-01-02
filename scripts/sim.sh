#!/usr/bin/env bash
# Try this checkout on a disposable iOS Simulator of its own, so your other
# simulators and their data are never touched. Nothing stays running in the
# terminal: the app is installed and opened, not attached to `flutter run`.
#
# Usage: scripts/sim.sh <command>
#   check                 run integration_test/part_logged_test.dart (issue
#                         #160) and save screenshots to
#                         screenshots/raw/sim-check/. Exits non-zero on failure.
#   open [part-logged]    clean install, opened with six periods logged by
#                         first and last day only
#   open demo             same, with the demo data
#   open fresh            same, as a first install with nothing logged
#   shot <file.png>       save a screenshot of the simulator
#   delete                delete the simulator and everything on it
#
# For recording videos use scripts/video_mode.sh instead.

set -euo pipefail
cd "$(dirname "$0")/.."

sim_name="Inner Flare Test"
bundle_id="org.healthflare.app.innerflare"
app="build/ios/iphonesimulator/Runner.app"

usage() { sed -n '2,/^$/s/^# \{0,1\}//p' "$0"; }

find_sim() {
  NAME="$sim_name" python3 - <<'PY'
import json, os, subprocess
data = json.loads(subprocess.check_output(
    ["xcrun", "simctl", "list", "devices", "available", "-j"],
    stderr=subprocess.DEVNULL))["devices"]
print(next((d["udid"] for ds in data.values() for d in ds
            if d["name"] == os.environ["NAME"]), ""))
PY
}

# Newest installed iOS runtime, and the newest plain "iPhone NN" it supports.
create_sim() {
  local spec
  spec=$(python3 - <<'PY'
import json, re, subprocess, sys
runtimes = json.loads(subprocess.check_output(
    ["xcrun", "simctl", "list", "runtimes", "available", "-j"],
    stderr=subprocess.DEVNULL))["runtimes"]
ios = [r for r in runtimes if ".iOS-" in r["identifier"]]
if not ios:
    sys.exit("No iOS Simulator runtime installed. Add one in Xcode > Settings > Components.")
runtime = max(ios, key=lambda r: [int(n) for n in r["version"].split(".")])
phones = [(int(m[1]), t["identifier"]) for t in runtime["supportedDeviceTypes"]
          if (m := re.fullmatch(r"iPhone (\d+)", t["name"]))]
if not phones:
    sys.exit("No iPhone simulator type available for " + runtime["name"])
print(max(phones)[1], runtime["identifier"])
PY
)
  # shellcheck disable=SC2086  # two words on purpose: device type, runtime
  xcrun simctl create "$sim_name" $spec 2>/dev/null
}

boot_sim() {
  udid=$(find_sim)
  if [ -z "$udid" ]; then
    echo "Creating the simulator \"$sim_name\"."
    udid=$(create_sim)
  fi
  xcrun simctl boot "$udid" 2>/dev/null || true
  xcrun simctl bootstatus "$udid" -b >/dev/null 2>&1
  echo "Simulator: $sim_name ($udid)"
}

# Builds for any simulator, not for this one: after an Xcode update, builds
# aimed at one simulator (`flutter run`, a plain `flutter drive`) fail until
# someone with an admin password runs `sudo xcodebuild -runFirstLaunch`.
build_app() {
  local target="$1"
  shift
  flutter build ios --simulator --debug -t "$target" "$@" </dev/null
}

# Xcode 27 replaced Simulator.app with Device Hub.
show_sim() {
  if ! xcodebuild -checkFirstLaunchStatus >/dev/null 2>&1; then
    echo "Inner Flare is installed, but Xcode has an unfinished update, so the simulator window may not open." >&2
    echo "Run this once, then run this script again:  sudo xcodebuild -runFirstLaunch" >&2
    exit 1
  fi
  if [ -d "$(xcode-select -p)/Applications/Simulator.app" ]; then
    open -a Simulator --args -CurrentDeviceUDID "$udid"
  else
    open "devices://device/open?id=$udid" || open -b com.apple.dt.Devices
  fi
}

clean_install_state() {
  xcrun simctl terminate "$udid" "$bundle_id" >/dev/null 2>&1 || true
  xcrun simctl uninstall "$udid" "$bundle_id" >/dev/null 2>&1 || true
}

case "${1:-}" in
  check)
    boot_sim
    clean_install_state
    rm -rf screenshots/raw/sim-check
    build_app integration_test/part_logged_test.dart --dart-define=SCREENSHOT_MODE=true
    SCREENSHOT_DEVICE_ID=sim-check flutter drive \
      --driver=test_driver/integration_test.dart \
      --target=integration_test/part_logged_test.dart \
      --use-application-binary="$app" \
      -d "$udid" </dev/null
    echo "Passed. Screenshots: $PWD/screenshots/raw/sim-check/"
    ;;
  open)
    defines=(--dart-define=SCREENSHOT_MODE=true --dart-define=VIDEO_ONLY_IF_EMPTY=true)
    case "${2:-part-logged}" in
      part-logged|demo) defines+=(--dart-define=VIDEO_DATASET="${2:-part-logged}") ;;
      fresh) defines+=(--dart-define=VIDEO_FRESH=true) ;;
      *) echo "Unknown data: $2 (use part-logged, demo or fresh)" >&2; exit 2 ;;
    esac
    boot_sim
    build_app tool/video_mode.dart "${defines[@]}"
    clean_install_state
    xcrun simctl install "$udid" "$app"
    xcrun simctl launch "$udid" "$bundle_id" >/dev/null
    show_sim
    echo "Inner Flare is open. Tap Unlock; there is no Face ID prompt."
    ;;
  shot)
    [ -n "${2:-}" ] || { usage >&2; exit 2; }
    udid=$(find_sim)
    [ -n "$udid" ] || { echo "No simulator yet. Run: scripts/sim.sh open" >&2; exit 1; }
    xcrun simctl io "$udid" screenshot "$2"
    ;;
  delete)
    udid=$(find_sim)
    [ -n "$udid" ] || { echo "Nothing to delete."; exit 0; }
    xcrun simctl shutdown "$udid" 2>/dev/null || true
    xcrun simctl delete "$udid"
    echo "Deleted \"$sim_name\"."
    ;;
  -h|--help|help) usage ;;
  *) usage >&2; exit 2 ;;
esac
