#!/usr/bin/env bash
# Usage: tools/build.sh [debug|release]
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
variant="${1:-debug}"
case "$variant" in
  debug) task=assembleDebug ;;
  release) task=assembleRelease ;;
  *) echo "Use debug or release." >&2; exit 2 ;;
esac
mkdir -p "$root/android/app/src/main/assets"
godot --headless --editor --path "$root/game" --import
godot --headless --path "$root/game" --script "$root/tests/combat.gd"
godot --headless --path "$root/game" --script "$root/tests/havoc.gd"
godot --headless --path "$root/game" --script "$root/tests/endless.gd"
godot --headless --path "$root/game" --script "$root/tests/balance.gd"
godot --headless --path "$root/game" --script "$root/tests/story.gd"
godot --headless --path "$root/game" --script "$root/tests/assets.gd"
godot --headless --path "$root/game" --script "$root/tests/recovery.gd"
godot --headless --path "$root/game" --script "$root/tests/defeat.gd"
godot --headless --path "$root/game" --script "$root/tests/arsenal.gd"
godot --headless --path "$root/game" --export-pack "Android game pack" "$root/android/app/src/main/assets/watch.pck"
(cd "$root/android" && ./gradlew ":app:$task")
