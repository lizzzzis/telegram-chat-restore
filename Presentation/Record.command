#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
u=${JANE_UDID:-}
v=${ALICE_UDID:-}
if [[ -z "$u" || -z "$v" || "$u" == "$v" ]]; then
    echo "Set JANE_UDID and ALICE_UDID to two different iPhone 17 Pro simulator IDs. See Presentation/README.md."
    exit 1
fi
root=$(mktemp -d "${TMPDIR:-/tmp}/RestorePair.XXXXXXXX")
w="$root/build"
mkdir -p "$w"
out=${1:-"$root/capture"}
if [[ -e "$out" ]]; then
    echo "Use a new folder for the two recordings."
    exit 1
fi
echo "Output folder: $out"
for dev in "$u" "$v";do xcrun simctl bootstatus "$dev" -b;done
xcodebuild -project ChatRestoreDemo/ChatRestoreDemo.xcodeproj -scheme ChatRestoreDemo -configuration Debug -destination "platform=iOS Simulator,id=$u" -derivedDataPath "$w/dd" -parallel-testing-enabled NO ONLY_ACTIVE_ARCH=YES ARCHS=arm64 SWIFT_OPTIMIZATION_LEVEL=-O build-for-testing > "$w/build.log" 2>&1 || { grep -E ': error:|^ERROR|fatal:|error: ' "$w/build.log"|head -10|cut -c1-231;exit 1; }; tail -2 "$w/build.log";ls "$w/dd/Build/Products/"*.xctestrun
xcrun swiftc -O -suppress-warnings Presentation/DynamicPerspective.swift -o "$w/show" > "$w/compiler.log" 2>&1 || { head -32 "$w/compiler.log"|cut -c1-168;exit 1; }
echo Ready
python3 Presentation/Pair.py "$out" "$w/dd/Build/Products" "$u" "$v"
"$w/show" "$out" "$out/01-Chat-Restore-Video.mp4" 1440 --buttons-only
echo "Recordings and presentation: $out"
