#!/bin/bash
set -e

SAVER_NAME="LiveWallpaperSaver"
BUNDLE="$SAVER_NAME.saver"
VIDEO_PATH="$1"

if [ -z "$VIDEO_PATH" ]; then
    echo "Usage: ./build.sh /path/to/wallpaper.mov"
    exit 1
fi

if [ ! -f "$VIDEO_PATH" ]; then
    echo "File not found: $VIDEO_PATH"
    exit 1
fi

echo "==> Cleaning previous build"
rm -rf "$BUNDLE"
mkdir -p "$BUNDLE/Contents/MacOS"
mkdir -p "$BUNDLE/Contents/Resources"

echo "==> Embedding video into bundle"
cp "$VIDEO_PATH" "$BUNDLE/Contents/Resources/wallpaper.mov"
cp Info.plist "$BUNDLE/Contents/Info.plist"

echo "==> Compiling"
swiftc -emit-library \
    -o "$BUNDLE/Contents/MacOS/$SAVER_NAME" \
    LiveWallpaperSaverView.swift \
    -framework Cocoa -framework AVFoundation -framework ScreenSaver \
    -module-name "$SAVER_NAME"

echo "==> Ad-hoc signing"
codesign --force --deep --sign - "$BUNDLE"

echo "==> Installing to ~/Library/Screen Savers"
mkdir -p ~/Library/"Screen Savers"
rm -rf ~/Library/"Screen Savers"/"$BUNDLE"
cp -R "$BUNDLE" ~/Library/"Screen Savers"/

echo ""
echo "Done. Open System Settings > Screen Saver > Other, and select $SAVER_NAME."
echo "If it doesn't appear right away, quit and reopen System Settings."
