#!/usr/bin/env bash
# Runs Tramarket on this machine as a team would deploy it, and its tests:
#
#   app ──► gateway :8790 ──► trama_server ──► object storage (SeaweedFS, S3)
#                     └─────► market api
#
#   ./run.sh                 everything: up, deploy, unit tests, integration
#                            tests on the simulator, down
#   ./run.sh project         up, deploy, simulator and the app, open for you
#                            to test; it stays up after you quit the app
#   ./run.sh project --live  the same, with trama dev: a saved screen shows up
#                            in the app (the screens come from trama dev)
#   ./run.sh project-stop    takes down what project started
#
#   ./run.sh up              builds and starts the Docker services, deploys
#   ./run.sh deploy          exports the screens and publishes them to
#                            trama_server through its publish API
#   ./run.sh export          only the exports (build/ and app/assets/trama)
#   ./run.sh unit            the tests that need no simulator nor Docker
#   ./run.sh device          the integration tests (up and deployed)
#   ./run.sh down            takes the Docker services down, with their data
#
# DEVICE picks the simulator (default: iPhone 17), FLUTTER and DART the
# commands (default: through fvm).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
DEVICE="${DEVICE:-5D76101D-597E-4DCB-8A22-27567A6D1629}"
FLUTTER="${FLUTTER:-fvm flutter}"
DART="${DART:-fvm dart}"
SERVER="http://localhost:8790"
# A local test value, the same as in docker-compose.yml.
PUBLISH_KEY="tramarket-local-only-publish-key-0123456789"
# Whether this script booted the simulator, for project-stop.
BOOTED_FILE="$ROOT/build/.simulator-booted-here"
BOOTED_HERE=""

cd "$ROOT"

trama() { $DART run trama_cli:trama "$@"; }

step() { printf '\n==> %s\n' "$*"; }

# The exports, as a release pipeline makes them:
# 1. build/legacy is the release published before app 2.0, with the
#    market/product that app 1.0 opens;
# 2. the export of the screens keeps, with --keep-for, the newest candidate
#    of each screen for each app version still served, and fails with
#    --require-compatible before one of them loses a screen;
# 3. the bundled copy (app/assets/trama) is the same export without source
#    maps, checked by `dart test` in screens/.
export_screens() {
  step "export"
  rm -rf build/legacy build/cdn
  mkdir -p build
  (cd screens_legacy && trama export --out ../build/legacy)
  (cd screens && trama export --out ../build/cdn \
    --previous ../build/legacy/market/manifest.json \
    --keep-for ../app/capabilities/app-1.0.json,../app/capabilities/app-2.0.json \
    --require-compatible --summary ../build/summary.md)
  (cd screens && trama export --out ../app/assets/trama --no-source-map)
}

# Publishes the exports to trama_server with scripts/trama_publish.sh (the
# script `trama create --publish bff` writes for CI): the release of app 1.0
# first, then the current one, so the history holds both.
publish_screens() {
  step "deploy to trama_server ($SERVER/publish/market)"
  export TRAMA_SERVER_URL="$SERVER" TRAMA_PUBLISH_KEY="$PUBLISH_KEY"
  sh scripts/trama_publish.sh publish build/legacy/market
  sh scripts/trama_publish.sh publish build/cdn/market
  sh scripts/trama_publish.sh history
}

deploy() {
  export_screens
  publish_screens
}

server_up() {
  step "docker: storage, trama_server, market api, gateway on $SERVER"
  docker compose up --build --detach --wait
  curl -fsS "$SERVER/healthz" >/dev/null
}

server_down() {
  step "docker down"
  docker compose down --volumes
}

up() {
  server_up
  deploy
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
      --dart-define=MARKET_SERVER="$SERVER" \
      --dart-define=MARKET_PUBLISH_KEY="$PUBLISH_KEY") 2>&1 | tee "$log"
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

# The app for a person to test, against the same back end as the tests.
# With --live, trama dev runs from screens/ (it finds ../app): it exports
# to app/assets/trama on each save, serves it on :7357 and runs
# `flutter run`; the screens then come from trama dev, the API still from
# the gateway. r, R and q go to Flutter. Quitting the app leaves the back
# end and the simulator up: ./run.sh project-stop takes them down.
project() {
  local live=""
  [[ "${1:-}" == "--live" ]] && live=1
  up
  boot_simulator
  if [[ -n "$BOOTED_HERE" ]]; then touch "$BOOTED_FILE"; fi
  # Shows the window of the simulator; the app of the active Xcode, since
  # `open -a Simulator` misses it on machines with a beta or renamed Xcode.
  open -a "$(xcode-select -p)/Applications/Simulator.app" \
    --args -CurrentDeviceUDID "$DEVICE" 2>/dev/null ||
    echo "Could not open the Simulator window; the app still runs on $DEVICE"
  step "the app on $DEVICE (r reload, R restart, q quit)"
  cat <<EOF
Sign in with ada@tramarket.test / correct-horse-42
Look at the bucket on http://localhost:8792 (SeaweedFS admin)
Stop everything with ./run.sh project-stop
EOF
  if [[ -n "$live" ]]; then
    (cd screens && trama dev -- -d "$DEVICE" \
      --dart-define=MARKET_SERVER="$SERVER")
  else
    (cd app && $FLUTTER run -d "$DEVICE" \
      --dart-define=MARKET_SERVER="$SERVER")
  fi
}

project_stop() {
  server_down
  if [[ -f "$BOOTED_FILE" ]]; then
    BOOTED_HERE=1
    rm -f "$BOOTED_FILE"
  fi
  shutdown_simulator
}

case "${1:-all}" in
  export) export_screens ;;
  deploy) deploy ;;
  up) up ;;
  down) server_down ;;
  unit) unit_tests ;;
  device) device_tests ;;
  project) project "${2:-}" ;;
  project-stop) project_stop ;;
  all)
    started=$(date +%s)
    trap 'server_down; shutdown_simulator' EXIT
    up
    unit_tests
    device_tests
    printf '\nDone in %ss\n' "$(($(date +%s) - started))"
    ;;
  *)
    sed -n '2,24p' "$0"
    exit 64
    ;;
esac
