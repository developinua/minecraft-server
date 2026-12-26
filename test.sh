#!/bin/bash
# Checks the built downloads without opening a connection.
set -euo pipefail
cd "$(dirname "$0")"
T=$(mktemp -d)
ditto -x -k build/join-minecraft-mac.zip "$T/mac"
APP="$T/mac/Nazar's Minecraft Server.app"
codesign --verify --deep --strict "$APP"
lipo "$APP/Contents/MacOS/join" -verify_arch arm64 x86_64
plutil -lint "$APP/Contents/Info.plist"
/bin/bash -n build/mac/join.command

# Run the program with a stand-in for "open", so no window or connection starts.
mkdir -p "$T/bin" "$T/home"
printf '#!/bin/bash\necho "$@" > "%s/opened"\n' "$T" > "$T/bin/open"
chmod +x "$T/bin/open"
HOME="$T/home" PATH="$T/bin:$PATH" "$APP/Contents/MacOS/join"
SAVED="$T/home/Library/Application Support/MinecraftJoin/join.command"
grep -q "Terminal $SAVED" "$T/opened"
cmp "$SAVED" build/mac/join.command
[ -x "$SAVED" ]

unzip -q build/join-minecraft-windows.zip -d "$T/windows"
cmp "$T/windows/join-windows.bat" build/windows/join-windows.bat
cmp "$T/windows/rabbit.ico" windows/rabbit.ico
VERSION=$(tr -d '[:space:]' < VERSION)
grep -q "^VERSION=\"$VERSION\"" "$SAVED"
grep -q "VERSION=$VERSION\"" "$T/windows/join-windows.bat"
echo "All checks passed."
