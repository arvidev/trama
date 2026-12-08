#!/usr/bin/env bash
# Builds an example app (examples/counter_four_ways/app: trama screens, a
# trama fragment and an app component) in release and fails when the
# binary has code that only debug and profile builds may have: the
# DevTools agent of trama and what it records. Prints the size of the
# compiled Dart code, to compare with the last run.
#
#   packages/trama_flutter/tool/release_guard.sh apk     # CI (Linux)
#   packages/trama_flutter/tool/release_guard.sh macos   # local (macOS)
#
# Set FLUTTER to the command that runs Flutter (default: flutter), as
# FLUTTER="fvm flutter".
#
# The app builds its icons from the code points of the screens, so it
# keeps the whole icon font: every build passes --no-tree-shake-icons
# (without it, flutter build stops with "This application cannot tree
# shake icons fonts").
set -euo pipefail

platform="${1:-apk}"
flutter="${FLUTTER:-flutter}"
cd "$(dirname "$0")/../../../examples/counter_four_ways/app"

case "$platform" in
  apk)
    $flutter build apk --release --no-tree-shake-icons \
      --target-platform android-arm64
    binary="$(mktemp -d)/libapp.so"
    unzip -p build/app/outputs/flutter-apk/app-release.apk \
      lib/arm64-v8a/libapp.so > "$binary"
    ;;
  macos)
    $flutter build macos --release --no-tree-shake-icons
    binary="build/macos/Build/Products/Release/counter_four_ways_app.app/Contents/Frameworks/App.framework/App"
    ;;
  *)
    echo "unknown platform \"$platform\": use apk or macos" >&2
    exit 2
    ;;
esac

# The check reads the right file: the Dart code of an app that uses trama.
if ! grep -a -q -F 'TramaSession' "$binary"; then
  echo "$binary does not look like the Dart code of the example" >&2
  exit 2
fi

status=0
# The agent and its protocol, and the in-app inspector (the key of its
# toggle, shown by apps that add the overlay in debug).
for marker in 'ext.trama' 'TramaDevToolsAgent' 'trama:log' \
  'trama-inspector-toggle'; do
  if grep -a -q -F "$marker" "$binary"; then
    echo "the release binary has \"$marker\"" >&2
    status=1
  fi
done

echo "Dart code in release: $(wc -c < "$binary" | tr -d ' ') bytes"
exit $status
