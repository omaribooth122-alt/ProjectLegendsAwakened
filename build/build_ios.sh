#!/usr/bin/env bash
# Build & export automation script for PROJECT: LEGENDS AWAKENED (iOS Xcode / IPA).
# Run on macOS with Xcode 16+ and Godot 4.8 iOS export templates installed.
# Usage:
#   ./build/build_ios.sh /Applications/Godot.app/Contents/MacOS/Godot debug
#   ./build/build_ios.sh /Applications/Godot.app/Contents/MacOS/Godot release

set -euo pipefail

GODOT_BIN="${1:-godot}"
TARGET="${2:-debug}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
OUTPUT_DIR="${PROJECT_ROOT}/build/output/ios"

mkdir -p "${OUTPUT_DIR}"

echo "=== PROJECT: LEGENDS AWAKENED | iOS Build (${TARGET}) ==="
echo "Project Root : ${PROJECT_ROOT}"
echo "Godot Binary : ${GODOT_BIN}"

"${GODOT_BIN}" --version

echo "[1/4] Importing project resources..."
"${GODOT_BIN}" --headless --path "${PROJECT_ROOT}" --import

echo "[2/4] Running automated Godot test suite..."
"${GODOT_BIN}" --headless --path "${PROJECT_ROOT}" "res://tests/test_runner.tscn"

if [[ "${TARGET}" == "release" ]]; then
  PRESET="iOS Release (App Store)"
  FLAG="--export-release"
  OUT_PATH="${OUTPUT_DIR}/ProjectLegendsAwakened_release.ipa"
else
  PRESET="iOS Debug (Xcode)"
  FLAG="--export-debug"
  OUT_PATH="${OUTPUT_DIR}/ProjectLegendsAwakened_debug.xcodeproj"
fi

echo "[3/4] Exporting preset '${PRESET}' -> ${OUT_PATH}..."
"${GODOT_BIN}" --headless --path "${PROJECT_ROOT}" "${FLAG}" "${PRESET}" "${OUT_PATH}"

echo "[4/4] iOS export complete: ${OUT_PATH}"
echo "Next: Open the Xcode project or upload the signed .ipa via Xcode Organizer / Transporter."
