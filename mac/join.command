#!/bin/bash
# Connects this computer to Nazar's Minecraft server through Cloudflare.
VERSION="@VERSION@"
PAGE="github.com/developinua/minecraft-server"
HOST="play.nndance.space"
PORT="25565"
DIR="$HOME/Library/Application Support/MinecraftJoin"
CF="$DIR/cloudflared"
LOG="$DIR/last-run.log"
SIGNIN="$DIR/signin.log"

# Each line starts on a new row, so no screen ends with an empty one.
ROW=""
say() { for TEXT in "$@"; do printf '%s%s' "$ROW" "$TEXT"; ROW=$'\n'; done; }
wipe() { clear; ROW=""; }
# Drops keys pressed earlier, so they can't end or close anything by accident.
forget_keys() { while IFS= read -r -s -n 1 -t 1 _; do :; done; }
# Closes this window. The closing runs outside the window, so Terminal has nothing
# left to ask about.
finish() {
  wipe
  # Hide the lines that Terminal prints while it closes.
  say "You can close this window."
  printf '\033[8m'
  if [ "$TERM_PROGRAM" = "Apple_Terminal" ]; then
    perl -MPOSIX=setsid -e 'fork and exit; setsid; exec @ARGV' osascript - "$(tty)" >/dev/null 2>&1 <<'END'
on run argv
  tell application "Terminal"
    repeat with w in windows
      try
        if (tty of selected tab of w) is (item 1 of argv) and (count of tabs of w) is 1 then
          repeat 20 times
            if not (busy of selected tab of w) then exit repeat
            delay 0.2
          end repeat
          close w saving no
          return
        end if
      end try
    end repeat
  end tell
end run
END
  fi
  exit "$1"
}
wait_and_finish() {
  forget_keys
  say "" "Press Return to close this window."
  read -r -s _
  finish "$1"
}
failed() {
  say "" "SOMETHING WENT WRONG" "" "$@"
  wait_and_finish 1
}
busy() { (exec 3<>"/dev/tcp/127.0.0.1/$PORT") 2>/dev/null; }

# Closing the window ends the connection too.
trap 'kill $(jobs -p) 2>/dev/null; rm -f "$NEWEST"' EXIT
trap 'exit 1' HUP INT TERM

# The build puts the version in. It shows only in the title bar.
NUMBER='^[0-9]{1,4}(\.[0-9]{1,4}){1,3}$'
[[ "$VERSION" =~ $NUMBER ]] || VERSION=""
printf '\033]0;%s\007\033[?25l' "Nazar's Minecraft Server${VERSION:+ $VERSION}"
stty -echo 2>/dev/null
wipe
say "NAZAR'S MINECRAFT SERVER"

# Asks GitHub for the newest version in the background, so it never delays joining.
# Without an answer, nothing shows.
NEWEST=$(mktemp)
if [ -n "$VERSION" ] && [ -n "$NEWEST" ]; then
  curl -sI --max-time 5 -o /dev/null -w '%{redirect_url}' "https://$PAGE/releases/latest" >"$NEWEST" 2>/dev/null &
fi
# True if version $1 is higher than version $2.
is_newer() {
  local A B I
  IFS=. read -r -a A <<<"$1"
  IFS=. read -r -a B <<<"$2"
  for I in 0 1 2 3; do
    [ "$((10#${A[I]:-0}))" -gt "$((10#${B[I]:-0}))" ] && return 0
    [ "$((10#${A[I]:-0}))" -lt "$((10#${B[I]:-0}))" ] && return 1
  done
  return 1
}

mkdir -p "$DIR" || failed "This Mac didn't let me save the connection program. Send Nazar a photo of this window."

# This app's own connection may already be running. If its window is open, it stays.
# If it lost its window, it is replaced.
for OLD in $(pgrep -U "$(id -u)" -f "$CF access tcp"); do
  if [ "$(ps -o ppid= -p "$OLD" | tr -d ' ')" != 1 ] && busy; then
    wipe
    say "NAZAR'S MINECRAFT SERVER" "" "YOU'RE ALREADY CONNECTED" "" \
      "Open Minecraft and join the server." \
      "Keep the other window open while you play. You don't need this one."
    wait_and_finish 0
  fi
  kill "$OLD" 2>/dev/null
  for _ in 1 2 3 4 5; do busy || break; sleep 1; done
done
if busy; then
  OWNER=$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -Fc 2>/dev/null | sed -n 's/^c//p' | head -1)
  failed "Another program on this Mac is using the connection's place (port $PORT)." \
    "It is called: ${OWNER:-unknown}" "" \
    "If you run your own Minecraft server on this Mac, stop it. Then open Nazar's Minecraft Server again."
fi

if [ ! -x "$CF" ]; then
  say "" "Getting things ready. This happens only the first time..."
  printf '\n'
  case "$(uname -m)" in arm64) ARCH=arm64 ;; *) ARCH=amd64 ;; esac
  curl -fL --retry 3 --progress-bar -o "$DIR/cloudflared.tgz" "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-darwin-$ARCH.tgz" \
    && tar -xzf "$DIR/cloudflared.tgz" -C "$DIR" && chmod +x "$CF" \
    || failed "The download didn't finish. Check your internet connection and open Nazar's Minecraft Server again."
  rm -f "$DIR/cloudflared.tgz"
  ROW=""
fi

if ! "$CF" access token --app "https://$HOST" >/dev/null 2>&1; then
  say "" "SIGN IN" "" "Your browser is opening a sign-in page." "Enter your email, then the code you get by email." "" "Waiting for you to sign in..."
  "$CF" access login "https://$HOST" >/dev/null 2>"$SIGNIN" &
  LOGIN=$!
  SECONDS=0
  SHOWN=""
  while kill -0 "$LOGIN" 2>/dev/null; do
    sleep 1
    if [ -z "$SHOWN" ] && [ "$SECONDS" -ge 15 ] && LINK=$(grep -m1 -o 'https://[^ ]*' "$SIGNIN"); then
      say "" "No page in your browser? Copy this whole address into it:" "" "$LINK"
      SHOWN=1
    fi
  done
  wait "$LOGIN" || failed "The sign-in didn't finish. Open Nazar's Minecraft Server again." "If it happens twice, ask Nazar to check that your email is on the list." "" "Details for Nazar: $(grep -v 'https://' "$SIGNIN" | grep . | tail -1)"
  rm -f "$SIGNIN"
fi

forget_keys
wipe
say "NAZAR'S MINECRAFT SERVER" "" "READY TO PLAY" "" \
  "  1. Open Minecraft." \
  "  2. Choose Multiplayer." \
  "  3. Join the server you saved." \
  "     First time? Click Add Server and type this address:  localhost:$PORT" "" \
  "KEEP THIS WINDOW OPEN while you play." "When you finish, press Return or close this window."

"$CF" access tcp --hostname "$HOST" --url "127.0.0.1:$PORT" >"$LOG" 2>&1 &
CONNECTION=$!
SEEN=0
while kill -0 "$CONNECTION" 2>/dev/null; do
  # Waits a second for Return.
  if read -r -s -t 1 _; then finish 0; fi
  if [ -s "$NEWEST" ]; then
    LATEST=$(head -c 200 "$NEWEST")
    LATEST=${LATEST##*/v}
    : >"$NEWEST"
    if [[ "$LATEST" =~ $NUMBER ]] && is_newer "$LATEST" "$VERSION"; then
      say "" "Version $LATEST is available: $PAGE"
    fi
  fi
  COUNT=$(grep -c "failed to connect" "$LOG")
  if [ "$COUNT" -gt "$SEEN" ]; then
    SEEN=$COUNT
    say "" "The server didn't answer. It may be switched off. Try again in a minute, then ask Nazar." "  Details for Nazar: $(grep "failed to connect" "$LOG" | tail -1)"
  fi
done
failed "The connection stopped. Open Nazar's Minecraft Server again to reconnect." "If it keeps happening, send Nazar a photo of this window." "" "Details for Nazar: $(tail -1 "$LOG" 2>/dev/null)"
