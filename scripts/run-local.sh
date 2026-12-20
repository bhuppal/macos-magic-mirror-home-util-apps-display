#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
app="$(mktemp -d)/Calendar Photo Display.app"
mkdir -p "$app/Contents/MacOS"
plist="$app/Contents/Info.plist"
plutil -create xml1 "$plist"
plutil -insert CFBundleExecutable -string CalendarPhotoDisplay "$plist"
plutil -insert CFBundleIdentifier -string local.calendar-photo-display "$plist"
plutil -insert CFBundlePackageType -string APPL "$plist"
plutil -insert NSCalendarsFullAccessUsageDescription -string "Show events from your selected calendars." "$plist"
plutil -insert NSPhotoLibraryUsageDescription -string "Show photos and videos from your selected album." "$plist"
xcrun swiftc -swift-version 5 -parse-as-library \
    -target "$(uname -m)-apple-macos14.0" src/*.swift \
    -o "$app/Contents/MacOS/CalendarPhotoDisplay"
codesign --force --sign - "$app"
open "$app"
