#!/usr/bin/env bash
# Runs the integration tests of Tramarket on the iOS Simulator against the
# Docker server:
#
#   ./run.sh            export, server up, unit tests, integration tests, down
#   ./run.sh export     only the exports (CDN folder and bundled copy)
#   ./run.sh up         export and bring the server up on :8790
#   ./run.sh unit       the tests that need no simulator nor Docker
#   ./run.sh device     the integration tests (the server must be up)
#   ./run.sh down       take the server down
#
# DEVICE picks the simulator (default: iPhone 17), FLUTTER and DART the
# commands (default: through fvm).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
DEVICE="${DEVICE:-5D76101D-597E-4DCB-8A22-27567A6D1629}"
FLUTTER="${FLUTTER:-fvm flutter}"
DART="${DART:-fvm dart}"
SERVER="http://localhost:8790"
BOOTED_HERE=""

cd "$ROOT"

trama() { $DART run trama_cli:trama "$@"; }

step() { printf '\n==> %s\n' "$*"; }

# The CDN folder (build/cdn) is what a release pipeline publishes:
# 1. build/legacy is the manifest published before app 2.0, with the
#    market/product that app 1.0 opens;
# 2. the export of the screens keeps, with --keep-for, the newest candidate
#    of each screen for each app version still served, and fails with
#    --require-compatible before one of them loses a screen.
# The bundled copy (app/assets/trama) is the export alone, without source
# maps, checked by `dart test` in screens/. build/cdn keeps the maps, for
# the DevTools and `trama mcp`.
export_screens() {
  step "export"
  # The server mounts build/cdn: empty it, never delete the folder itself.
  rm -rf build/legacy
  mkdir -p build/cdn
  find build/cdn -mindepth 1 -delete
  (cd screens_legacy && trama export --out ../build/legacy)
  cp -R build/legacy/market build/cdn/
  (cd screens && trama export --out ../build/cdn \
    --previous ../build/legacy/market/manifest.json \
    --keep-for ../app/capabilities/app-1.0.json,../app/capabilities/app-2.0.json \
    --require-compatible --summary ../build/summary.md)
  # The bundled copy ships without source maps: the app never reads them.
  (cd screens && trama export --out ../app/assets/trama --no-source-map)
}

server_up() {
  step "server up on $SERVER"
  docker compose up --build --detach --wait
  curl -fsS "$SERVER/__control/health" >/dev/null
}

server_down() {
  step "server down"
  docker compose down
}

unit_tests() {
  step "unit and widget tests (no simulator, no Docker)"
  (cd server && $DART test)
  (cd screens && $DART test)
  (cd app && $FLUTTER test)
}

boot_simulator() {
  if ! xcrun simctl list devices booted | grep -q "$DEVICE"; then
    step "booting the simulator $DEVICE"
    xcrun simctl boot "$DEVICE"
    BOOTED_HERE=1
  fi
  xcrun simctl bootstatus "$DEVICE" -b >/dev/null
}

shutdown_simulator() {
  if [[ -n "$BOOTED_HERE" ]]; then
    step "shutting the simulator down"
    xcrun simctl shutdown "$DEVICE" || true
  fi
}

# `flutter test` builds the app in debug, which keeps every icon and takes
# no --no-tree-shake-icons. A release build of the app (flutter build ios,
# apk...) needs that flag: it builds its icons from the code points of the
# screens, so it keeps the whole icon font.
device_tests() {
  step "integration tests on $DEVICE"
  boot_simulator
  # Xcode's shared build folder breaks when another app builds at the same
  # time ("Could not build the application"): build again, up to 3 times.
  local log status attempt
  log="$(mktemp)"
  for attempt in 1 2 3; do
    set +e
    (cd app && $FLUTTER test integration_test/all_test.dart -d "$DEVICE" \
      --dart-define=MARKET_SERVER="$SERVER") 2>&1 | tee "$log"
    status=${PIPESTATUS[0]}
    set -e
    if [[ $status -eq 0 ]] || ! grep -q "Could not build the application" "$log"; then
      break
    fi
    step "the Xcode build failed (attempt $attempt), building again"
  done
  rm -f "$log"
  return "$status"
}

case "${1:-all}" in
  export) export_screens ;;
  up) export_screens && server_up ;;
  down) server_down ;;
  unit) unit_tests ;;
  device) device_tests ;;
  all)
    started=$(date +%s)
    export_screens
    trap 'server_down; shutdown_simulator' EXIT
    server_up
    unit_tests
    device_tests
    printf '\nDone in %ss\n' "$(($(date +%s) - started))"
    ;;
  *)
    sed -n '2,13p' "$0"
    exit 64
    ;;
esac
