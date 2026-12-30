#!/usr/bin/env bash
# The checks CI gates a merge on (.github/workflows/ci.yml), in one command.
#
#   bash scripts/verify.sh          # everything
#   bash scripts/verify.sh --quick  # all but the tests
#
# Not included: the Android builds and the release APK permission check.
# They take minutes, and CI runs them.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Set when git runs this from a hook. In a worktree they make the flutter
# tool read this repo's git data as its own and report a bogus version.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

step() { printf '\n== %s\n' "$1"; }

# First: without packages, dart format falls back to other defaults.
step "Packages"
flutter pub get >/dev/null
step "No network access"
./scripts/check_no_network_code.sh
step "Flutter version pin"
./scripts/check_flutter_pin.sh
step "Formatting"
dart format --output=none --set-exit-if-changed .
step "Analysis"
flutter analyze

if [[ "${1:-}" != "--quick" ]]; then
  step "Tests"
  flutter test --reporter=failures-only
fi

printf '\nAll checks passed.\n'
