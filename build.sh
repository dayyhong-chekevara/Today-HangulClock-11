#!/bin/sh
# Builds the app and starts it.
#   ./build.sh            build and run
#   ./build.sh install    also copy the app to /Applications
set -e
cd "$(dirname "$0")"

NAME="Today-HangulClock-11"
APP="build/Build/Products/Release/$NAME.app"
LOG="build/build.log"

mkdir -p build
echo "빌드 중..."
if ! xcodebuild -project "$NAME.xcodeproj" -scheme "$NAME" \
    -configuration Release -derivedDataPath build \
    HC_BUILD_DATE="$(date '+%Y-%m-%d %H:%M')" \
    HC_BUILD_COMMIT="$(git rev-parse --short HEAD 2>/dev/null)" \
    build > "$LOG" 2>&1; then
    echo "빌드 실패:"
    grep -E "error:" "$LOG" | sort -u || tail -20 "$LOG"
    exit 1
fi
echo "빌드 성공"

# the old name of the app too, both would show a clock
killall "$NAME" 2>/dev/null || true
killall "Today - Hangul Clock" 2>/dev/null || true
sleep 1

if [ "$1" = "install" ]; then
    rm -rf "/Applications/$NAME.app"
    ditto "$APP" "/Applications/$NAME.app"
    APP="/Applications/$NAME.app"
fi
open "$APP"
echo "실행: $APP"
