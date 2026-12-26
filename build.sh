#!/bin/bash
# Builds both downloads into build/. Needs a Mac with Go.
set -euo pipefail
cd "$(dirname "$0")"
VERSION=$(tr -d '[:space:]' < VERSION)
APP="build/Nazar's Minecraft Server.app"

mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" build/mac build/windows
# Put the version into copies of the start scripts.
cp mac/main.go mac/go.mod build/mac/
sed "s/@VERSION@/$VERSION/" mac/join.command > build/mac/join.command
sed "s/@VERSION@/$VERSION/" windows/join-windows.bat > build/windows/join-windows.bat
for ARCH in arm64 amd64; do
  (cd build/mac && CGO_ENABLED=0 GOOS=darwin GOARCH=$ARCH go build -trimpath -ldflags "-s -w" -o "../join-$ARCH" .)
done
lipo -create -output "$APP/Contents/MacOS/join" build/join-arm64 build/join-amd64
cp mac/icon.icns "$APP/Contents/Resources/"
cp mac/Info.plist "$APP/Contents/"
plutil -replace CFBundleShortVersionString -string "$VERSION" "$APP/Contents/Info.plist"
plutil -replace CFBundleVersion -string "$VERSION" "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"

rm -f build/*.zip
ditto -c -k --norsrc --noextattr --keepParent "$APP" build/join-minecraft-mac.zip
zip -jqX build/join-minecraft-windows.zip build/windows/join-windows.bat windows/rabbit.ico
