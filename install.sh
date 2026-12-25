#!/usr/bin/env bash
# DisplayX installer for macOS and Linux: one command from a computer on the same Wi-Fi as the TV.
#   bash install.sh <tv ip>:<port>
# On the TV first: Settings > System > About > press Build 7 times; then Developer options > Wireless debugging: on.
#   Android TV 8 to 10 has no Wireless debugging: turn on USB debugging and Network debugging there, use <tv ip>:5555,
#   and choose "Always allow" when the TV asks.
# Four optional choices (wallpapers, name, weather, update notes), each showing its cost. Enter keeps each off, or as it
# already is on a TV that has DisplayX.
# Set QUIET=1 to skip them, or answer them ahead: WALLPAPERS=<folder> NAME=<name> WEATHER=<lat,lon> UPDATE_NOTICE=yes|no
# Pairing can be answered ahead too: PAIR_AT=<address on the pairing screen> PAIR_CODE=<code>
# The newest release is downloaded each run, so running this again updates. APK=<file> installs your own build.
# Undo: UNINSTALL=1 bash install.sh <tv ip>:<port>, or on the TV, Settings > Apps > DisplayX > Uninstall. Your previous Home comes back.
# DISPLAYX_SHA256=<value from the release notes> makes the installer compare the app file with it and stop if they differ.
set -euo pipefail
# Git Bash on Windows would rewrite /sdcard/... into C:/Program Files/Git/sdcard/...; with that off, this computer's own
# paths are converted by hand where adb and curl need them.
export MSYS_NO_PATHCONV=1
loc() { if command -v cygpath > /dev/null 2>&1; then cygpath -w "$1"; else printf '%s' "$1"; fi; }

TV="${1:-}"
[ -n "$TV" ] || { echo "Usage: bash install.sh <address shown under Wireless debugging, e.g. 192.168.1.50:41234>"; exit 1; }
case "$TV" in *:*) ;; *) TV="$TV:5555" ;; esac   # no port given: the fixed one of Android TV 8 to 10
# The questions are asked on the terminal itself, so without one the answers have to come ahead.
if [ "${UNINSTALL:-}" = 1 ] && ! { : < /dev/tty; } 2> /dev/null; then QUIET=1; fi   # removing asks nothing
if [ "${QUIET:-}" != 1 ] && ! { : < /dev/tty; } 2> /dev/null; then
    echo 'No terminal to ask on: set QUIET=1 (answers ahead, if any: WALLPAPERS= NAME= WEATHER= UPDATE_NOTICE= PAIR_AT= PAIR_CODE=) and run this again.'; exit 1
fi
PKG="${PACKAGE:-tv.displayx.home}"
REPO="${REPO:-Vansh-Wason/DisplayX}"
CLS=com.gathin.tvhome            # the code's own package; class names don't change with the app ID
HERE="$(cd "$(dirname "$0")" && pwd)"
WALLPAPERS="${WALLPAPERS:-}"; NAME="${NAME:-}"; WEATHER="${WEATHER:-}"; UPDATE_NOTICE="${UPDATE_NOTICE:-}"
step() { printf '\n\033[36m>> %s\033[0m\n' "$1"; }
warn() { printf '\033[33m%s\033[0m\n' "$1"; }
nl='
'
# adb's own reason out of what it printed: the line that says Failure, else the last line.
reason() { local r; r="$(printf '%s\n' "$1" | tr -d '\r' | grep -E 'Failure|failed|error' | tail -n 1 || true)"; printf '%s' "${r:-$(printf '%s\n' "$1" | tr -d '\r' | tail -n 1)}"; }
ask() { local a; read -r -p "$1: " a < /dev/tty; printf '%s' "$a" | sed 's/^ *//; s/ *$//'; }

# Prints the chosen number (1 = first, also for Enter). QUIET=1 always picks 1.
choose() {
    local title="$1"; shift
    [ "${QUIET:-}" = 1 ] && { echo 1; return; }
    printf '\n%s\n' "$title" > /dev/tty
    local i=1; for o in "$@"; do printf '  %d. %s\n' "$i" "$o" > /dev/tty; i=$((i + 1)); done
    local n; read -r -p "Choose 1-$# (Enter = 1): " n < /dev/tty
    case "$n" in ''|*[!0-9]*) echo 1 ;; *) if [ "$n" -ge 1 ] && [ "$n" -le $# ]; then echo "$n"; else echo 1; fi ;; esac
}

# 1. adb: on PATH, else Google's official platform-tools, downloaded once into ./tools.
step 'Finding adb'
ADB="${ADB:-}"
if [ -n "$ADB" ]; then   # an adb you named must be there: nothing is downloaded in its place
    command -v "$ADB" > /dev/null 2>&1 || { echo "No adb at $ADB."; exit 1; }
else
    ADB="$(command -v adb || true)"
fi
if [ -z "$ADB" ]; then
    ADB="$HERE/tools/platform-tools/adb"
    if [ ! -x "$ADB" ]; then
        case "$(uname -s)" in Darwin) os=darwin ;; MINGW*|MSYS*) os=windows ;; *) os=linux ;; esac
        mkdir -p "$HERE/tools"
        curl -fsSL "https://dl.google.com/android/repository/platform-tools-latest-$os.zip" -o "$(loc "$HERE/tools/pt.zip")" ||
            { echo "No adb on this computer, and Google's could not be downloaded."; exit 1; }
        unzip -qo "$HERE/tools/pt.zip" -d "$HERE/tools" && rm "$HERE/tools/pt.zip"
    fi
fi
sh_tv() { "$ADB" -s "$TV" shell "$1"; }

# 2. Connect. Android TV 8 to 10 asks "Allow debugging?" on screen; Android 11 and later want a pairing code once.
# connect succeeds once the TV lets this computer in. $said keeps adb's own words, which tell a wrong port from a TV that is off.
connect() {
    local state
    said="$("$ADB" connect "$TV" 2>&1 || true)"
    state="$("$ADB" -s "$TV" get-state 2>&1 | tr -d '\r' || true)"
    said="$said $state"
    [ "$state" = device ]
}
why() {
    case "$said" in
        *unauthorized*|*'failed to authenticate'*) echo "The TV has not allowed this computer. Choose 'Always allow' in the TV's 'Allow debugging?' box, then run this again." ;;
        *refused*|*10061*) echo "The TV is there, but nothing answers at $TV. The port changes every time Wireless debugging is switched on: read the address again under Wireless debugging (not the one on the pairing screen). Android TV 8 to 10: Network debugging on, and <tv ip>:5555." ;;
        *'timed out'*|*10060*|*'No route'*|*unreachable*)
            echo "No answer from $TV. Is the TV on, on the same Wi-Fi as this computer, and is the address right?"
            if [ "$(uname -s)" = Darwin ]; then echo "On a Mac, \"No route to host\" means macOS blocked it: System Settings > Privacy & Security > Local Network > turn on your terminal app, then run this again."; fi ;;
        *offline*) echo 'The TV shows as offline. Switch its debugging off and on again, then run this again.' ;;
        *) echo "Can't reach the TV at $TV. Same Wi-Fi? Wireless debugging still on? Its port changes each time it is switched on." ;;
    esac
}
step "Connecting to $TV"
ok=no; connect && ok=yes
case "$ok$said" in no*unauthorized*|no*'failed to authenticate'*)
    echo "The TV is asking 'Allow debugging?': choose 'Always allow' with the remote. Waiting up to a minute."
    i=0; while [ "$ok" = no ] && [ "$i" -lt 30 ]; do sleep 2; i=$((i + 1)); connect && ok=yes; done ;;
esac
if [ "$ok" = no ]; then
    case "$said" in *unauthorized*|*'failed to authenticate'*|*refused*|*10061*|*'timed out'*|*10060*|*'No route'*|*unreachable*|*offline*) why; exit 1 ;; esac
    if [ "${QUIET:-}" = 1 ] && { [ -z "${PAIR_AT:-}" ] || [ -z "${PAIR_CODE:-}" ]; }; then
        echo 'Not paired yet: set PAIR_AT and PAIR_CODE, both shown on the TV under Wireless debugging > Pair device with pairing code.'; exit 1
    fi
    pair_at="${PAIR_AT:-$(ask 'Not paired yet. On the TV open Wireless debugging > Pair device with pairing code. Address shown there')}"
    pair_code="${PAIR_CODE:-$(ask 'Pairing code')}"
    "$ADB" pair "$pair_at" "$pair_code" || true
    connect || { why; exit 1; }
fi
dir="/sdcard/Android/data/$PKG/files"
helper="$PKG/$CLS.HomeKeyService"
# The TV's switched-on accessibility services without ours, colon-separated; fails when the TV did not answer.
# An empty answer or "null" is an answer: none are on. Only a failed command is "did not answer".
services() {
    local raw
    raw="$(sh_tv 'settings get secure enabled_accessibility_services' < /dev/null | tr -d '\r')" || return 1
    printf '%s\n' "$raw" | tr ':' '\n' | grep -v -e '^null$' -e '^$' -e "^$helper\$" | paste -sd: - || true
}

# What the TV's DisplayX is set to, on one line; nothing where it has none yet. Fails when the TV did not answer.
old_settings() {
    local raw
    raw="$(sh_tv "cat $dir/config.json 2>/dev/null; echo; echo displayx-end" < /dev/null | tr -d '\r' | tr '\n' ' ')" || true
    case "$raw" in *displayx-end*) printf '%s' "${raw%displayx-end*}" ;; *) return 1 ;; esac
}
# Whether the TV has a Home switched on besides DisplayX. Android's own stand-ins (a blank FallbackHome, the setup wizard) are not one.
other_home() {
    local raw
    raw="$(sh_tv 'cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.HOME' < /dev/null | tr -d '\r')" || true
    case "$raw" in */*) ;; *) echo 'The TV did not say which Homes it has, so nothing was removed. Run this again.'; exit 1 ;; esac
    printf '%s\n' "$raw" | sed 's/^ *//' | grep -E '^[A-Za-z0-9_.]+/[A-Za-z0-9_.$]+$' | grep -vE 'FallbackHome$|setupwraith/' | grep -v "^$PKG/" > /dev/null
}
# Before DisplayX goes: a TV whose own Home was switched off would be left with none. That Home is switched on again, or nothing is removed.
keep_a_home() {
    local own off
    other_home && return
    off="$(sh_tv 'pm list packages -d' < /dev/null | tr -d '\r' | sed 's/^package://')" || true
    for own in "$(printf '%s' "$1" | sed -nE 's/.*"stock_home_redirect"[[:space:]]*:[[:space:]]*"([A-Za-z0-9_.]+)".*/\1/p')" \
        com.google.android.apps.tv.launcherx com.google.android.tvlauncher com.google.android.leanbacklauncher com.mitv.tvhome; do
        [ -n "$own" ] && printf '%s\n' "$off" | grep -qxF "$own" || continue
        sh_tv "pm enable $own" > /dev/null 2>&1 < /dev/null || true
        if other_home; then echo "  The TV's own Home ($own) was switched off: it is on again."; return; fi
    done
    echo "DisplayX is the only Home switched on, and without it this TV would have none, so nothing was removed. Switch another Home on first: 'adb shell pm list packages -d' lists what is off, 'adb shell pm enable <package>' switches it on. Then run this again."
    exit 1
}

if [ "${UNINSTALL:-}" = 1 ]; then
    step 'Removing DisplayX'
    keep_a_home "$(old_settings || true)"
    # Android drops our helper from the list by itself; this only makes sure, and keeps the others.
    if others="$(services)"; then sh_tv "settings put secure enabled_accessibility_services '$others'"; fi
    said="$("$ADB" -s "$TV" uninstall "$PKG" 2>&1)" || { echo "The TV did not remove it (is DisplayX installed?): $(reason "$said")"; exit 1; }
    printf '\n\033[32mRemoved. The TV has its own Home back; the DisplayX settings and the Home-button helper are gone.\033[0m\n'
    echo "Still on the TV, all harmless: the photos in Pictures/TV_Wallpapers; the TV's accessibility switch, left on; the TV's own Home app, left enabled if the installer enabled it; this computer in the TV's list of paired debugging devices."
    echo 'When you are finished, turn debugging off on the TV.'
    exit 0
fi

# What a TV that already has DisplayX is set to, so that running this again changes nothing you do not change here.
# The three answers are kept as the TV has them, quotes and all, so nothing is decoded and encoded again.
old="$(old_settings)" || { sleep 2; old="$(old_settings)"; } || {
    echo 'The TV did not answer when asked for its settings, and going on would lose them. Nothing was changed: run this again.'; exit 1; }
plain() { local v="${1#\"}"; printf '%s' "${v%\"}"; }   # for showing one: without its outer quotes
old_val() { printf '%s\n' "$old" | sed -nE 's/.*"'"$1"'"[[:space:]]*:[[:space:]]*("([^"\\]|\\.)*").*/\1/p'; }
on_tv="$(sh_tv "ls /sdcard/Pictures/TV_Wallpapers 2>/dev/null | grep -ciE '\.(jpe?g|png|webp)\$'" < /dev/null | tr -dc '0-9' || true)"
on_tv="${on_tv:-0}"

# 3. The app: the newest release, downloaded each run so that running the installer again updates. APK=<file> installs your own build.
size() { wc -c < "$1" 2> /dev/null | tr -d ' ' || echo 0; }
is_apk() { [ "$(head -c 2 "$1" 2> /dev/null | tr -d '\000')" = PK ] && [ "$(size "$1")" -ge 102400 ]; }   # an APK is a zip: it starts with "PK"
sha() { { sha256sum "$1" 2> /dev/null || shasum -a 256 "$1"; } | cut -d' ' -f1 | tr -d '\\'; }
old_copy=no   # yes when the newest release could not be had and the copy saved by an earlier run is installed instead
APK="${APK:-}"
if [ -n "$APK" ]; then
    [ -f "$APK" ] || { echo "No APK at $APK."; exit 1; }
else
    step 'Downloading the newest DisplayX'
    mkdir -p "$HERE/apk"
    APK="$HERE/apk/displayx-latest.apk"
    [ -f "$HERE/apk/displayx.apk" ] && echo 'apk/displayx.apk is not used any more: set APK=<file> to install your own build.'
    why=""   # why the newest release could not be used, if so
    rc=0; code="$(curl -fsSL -w '%{http_code}' "https://github.com/$REPO/releases/latest/download/displayx.apk" -o "$(loc "$APK.new")")" || rc=$?
    if [ "$rc" = 0 ]; then
        is_apk "$APK.new" || why="What came back is not the app ($(size "$APK.new") bytes, not an APK): a network sign-in page, or a broken release file."
    elif [ "$code" = 404 ]; then why="GitHub answered 404: the newest release of $REPO has no file named displayx.apk. This is not a network problem."
    elif [ "$rc" = 22 ]; then why="GitHub answered with error $code."
    else why="Could not get the file from GitHub (no network, github.com blocked, or the connection broke)."
    fi
    if [ -n "$why" ]; then   # the copy saved by an earlier run is kept as it is, and used
        rm -f "$APK.new"
        [ -f "$APK" ] || { echo "Could not download DisplayX. $why"; exit 1; }
        old_copy=yes
        warn "$why${nl}Installing the copy saved by an earlier run instead: it may be an older DisplayX."
    else
        mv "$APK.new" "$APK"
    fi
    echo "  SHA-256: $(sha "$APK")"
    echo "  Compare it with the SHA-256 in the release notes: https://github.com/$REPO/releases/latest"
fi
want="$(printf '%s' "${DISPLAYX_SHA256:-}" | tr -d ' ' | LC_ALL=C tr 'A-Z' 'a-z')"
if [ -n "$want" ] && [ "$(sha "$APK")" != "$want" ]; then
    echo "SHA-256 does not match: expected $want, but $APK has $(sha "$APK"). Nothing was installed."; exit 1
fi

# 4. Four optional choices. Each says what it does and what it costs; Enter keeps it off,
#    or as it is on a TV that already has DisplayX (then the first choice is "Keep").
json_str() {   # a JSON string: backslash, quote and tab escaped, other control characters dropped
    local tab; tab="$(printf '\t')"
    printf '"%s"' "$(printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g; s/'"$tab"'/\\t/g' | tr -d '\000-\037')"
}
pictures() { find "$1" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) 2> /dev/null || true; }
add_ours=no
if [ -z "$WALLPAPERS" ]; then
    if [ "$on_tv" -gt 0 ]; then
        p="$(choose 'Wallpapers' "Keep the $on_tv already on the TV" 'Add the DisplayX wallpapers: five dark NASA photos' 'Add my own photos: pick a folder on this computer')"
    else
        p=$(( $(choose 'Wallpapers' 'DisplayX wallpapers: five dark NASA photos, nothing to set up' 'My own photos: pick a folder on this computer') + 1 ))
    fi
    case "$p" in 2) add_ours=yes ;; 3) WALLPAPERS="$(ask 'Folder of photos')" ;; esac
fi
# The folder is checked now, before anything is installed.
while [ -n "$WALLPAPERS" ]; do
    WALLPAPERS="$(printf '%s' "$WALLPAPERS" | sed "s/^[\"' ]*//; s/[\"' ]*\$//")"
    case "$WALLPAPERS" in '~'*) WALLPAPERS="$HOME${WALLPAPERS#?}" ;; esac
    [ -d "$WALLPAPERS" ] || WALLPAPERS="$(printf '%s' "$WALLPAPERS" | sed 's/\\\(.\)/\1/g')"   # a folder dragged into the terminal: "My\ Photos"
    [ -n "$(pictures "$WALLPAPERS" | head -n 1)" ] && break
    echo "  0 pictures (jpg, png, webp) found in $WALLPAPERS"
    [ "${QUIET:-}" = 1 ] && exit 1
    WALLPAPERS="$(ask 'Folder of photos (Enter = no photos of mine)')"
done
[ -z "$WALLPAPERS" ] && [ "$on_tv" = 0 ] && add_ours=yes

name_json=""
if [ -n "$NAME" ]; then name_json="$(json_str "$NAME")"; else
    had="$(old_val greeting_name)"
    if [ -n "$had" ]; then
        n="$(choose 'Name in the greeting' "Keep: $(plain "$had")" 'No name: "Good evening."' 'Another name')"
    else
        n=$(( $(choose 'Name in the greeting' 'No name: "Good evening."' 'Add a name: "Good evening, Sam."  (stays on the TV only)') + 1 ))
    fi
    case "$n" in 1) name_json="$had" ;; 3) NAME="$(ask 'Name')"; if [ -n "$NAME" ]; then name_json="$(json_str "$NAME")"; fi ;; esac
fi

latlon() { LC_ALL=C printf '%.1f,%.1f' "$1" "$2"; }   # about 10 km
weather_json=""
if [ -z "$WEATHER" ]; then
    had="$(old_val weather_location)"
    set -- 'Off: nothing goes online for weather' \
        'On, find my city automatically: this computer asks ipwho.is once; the TV then checks open-meteo.com hourly (a few KB)' \
        'On, I will type my city: looked up once on open-meteo.com; the TV then checks hourly (a few KB)'
    title='Weather in the greeting  (without it, greetings follow the time of day)'
    if [ -n "$had" ]; then w="$(choose "$title" "Keep: on, at $(plain "$had")" "$@")"; else w=$(( $(choose "$title" "$@") + 1 )); fi
    if [ "$w" = 1 ]; then
        weather_json="$had"
    elif [ "$w" = 3 ]; then
        at="$(curl -fsS 'https://ipwho.is/?fields=success,city,latitude,longitude' || true)"
        lat="$(printf '%s' "$at" | sed -n 's/.*"latitude":\(-\{0,1\}[0-9.]*\).*/\1/p')"
        lon="$(printf '%s' "$at" | sed -n 's/.*"longitude":\(-\{0,1\}[0-9.]*\).*/\1/p')"
        if [ -n "$lat" ] && [ -n "$lon" ]; then WEATHER="$(latlon "$lat" "$lon")"; echo "  Found: $(printf '%s' "$at" | sed -n 's/.*"city":"\([^"]*\)".*/\1/p'), rounded to about 10 km."; fi
    elif [ "$w" = 4 ]; then
        city="$(ask 'City')"
        hit="$(curl -fsSG 'https://geocoding-api.open-meteo.com/v1/search' --data-urlencode "name=$city" -d count=1 || true)"
        lat="$(printf '%s' "$hit" | sed -n 's/.*"latitude":\(-\{0,1\}[0-9.]*\).*/\1/p')"
        lon="$(printf '%s' "$hit" | sed -n 's/.*"longitude":\(-\{0,1\}[0-9.]*\).*/\1/p')"
        place="$(printf '%s' "$hit" | sed -n 's/.*"name":"\([^"]*\)".*/\1/p'), $(printf '%s' "$hit" | sed -n 's/.*"country":"\([^"]*\)".*/\1/p')"
        if [ -n "$lat" ] && [ -n "$lon" ]; then WEATHER="$(latlon "$lat" "$lon")"; echo "  Found: $place."; fi
    fi
    if [ "$w" -ge 3 ] && [ -z "$WEATHER" ]; then echo '  Could not look that up; weather stays off. You can run the installer again later.'; fi
fi
if [ -n "$WEATHER" ]; then weather_json="$(json_str "$WEATHER")"; fi

update_json=""
if [ "$UPDATE_NOTICE" = yes ]; then update_json="$(json_str "$REPO")"; elif [ -z "$UPDATE_NOTICE" ]; then
    had="$(old_val update_repo)"
    on='On: once a day the TV asks GitHub if there is a newer DisplayX (about 2 KB) and says so in the greeting. It never installs anything by itself'
    if [ -n "$had" ]; then u="$(choose 'Update notes' 'Keep: on' 'Off: never checks' "$on")"; else u=$(( $(choose 'Update notes' 'Off: never checks' "$on") + 1 )); fi
    case "$u" in 1) update_json="$had" ;; 3) update_json="$(json_str "$REPO")" ;; esac
fi

# 5. Install.
step 'Installing'
echo '  Also switched on, so that the Home button opens DisplayX: its Home-button helper (an accessibility service) and notification access for it. UNINSTALL=1 removes both.'
said="$("$ADB" -s "$TV" install -r "$(loc "$APK")" 2>&1)" || {
    case "$said" in *INSTALL_FAILED_UPDATE_INCOMPATIBLE*)
        # Signed with another key than the copy on the TV: Android will not update in place. Its answers were read above; photos stay.
        warn '  This DisplayX is signed with a different key than the one on the TV, so the old copy is removed first. Your photos and answers are kept.'
        keep_a_home "$old"
        "$ADB" -s "$TV" uninstall "$PKG" > /dev/null 2>&1 < /dev/null || true
        said="$("$ADB" -s "$TV" install -r "$(loc "$APK")" 2>&1)" || {
            echo "The old copy is off the TV, but the TV refused the new one: $(reason "$said"). The TV's own Home and your photos are there. Run this again; it will ask for your name, weather and update notes again."; exit 1; } ;;
    *) false ;; esac
} || { echo "The TV refused the install: $(reason "$said")"; exit 1; }
sh_tv "pm grant $PKG android.permission.READ_TV_LISTINGS; pm grant $PKG android.permission.READ_MEDIA_IMAGES 2>/dev/null; pm grant $PKG android.permission.READ_EXTERNAL_STORAGE 2>/dev/null; true"
sh_tv "am start -W -n $PKG/$CLS.MainActivity" > /dev/null 2>&1 || true

# 6. Wallpapers into the TV's Pictures/TV_Wallpapers, which is one flat folder: one picture per file name. A second photo
#    of the same name, or one whose name the TV already has, is left out and said so, never written over. A copy that
#    fails is named and the install goes on.
lower() { LC_ALL=C tr 'A-Z' 'a-z'; }   # the TV's storage does not tell upper from lower case
# For the scan address: every byte as %XX (a # or % would cut the address short), which also keeps an apostrophe out of the TV's shell.
in_address() { printf '%s' "$1" | od -An -v -tx1 | tr -d ' \n' | sed 's/\(..\)/%\1/g'; }
src=""
if [ -n "$WALLPAPERS" ]; then src="$WALLPAPERS"; elif [ "$add_ours" = yes ]; then src="$HERE/wallpapers"; fi
if [ -n "$src" ]; then step 'Adding wallpapers'; else step "Keeping the $on_tv pictures already on the TV"; fi
sh_tv 'mkdir -p /sdcard/Pictures/TV_Wallpapers'
failed=0
if [ -n "$src" ]; then
    have=""
    if [ "$on_tv" -gt 0 ]; then have="$nl$(sh_tv 'ls /sdcard/Pictures/TV_Wallpapers 2>/dev/null' < /dev/null | tr -d '\r' | lower || true)$nl"; fi
    sent="$nl"; total=0; copied=0; same=0
    while IFS= read -r p; do
        [ -n "$p" ] || continue
        total=$((total + 1))
        n="$(basename "$p")"; key="$(printf '%s' "$n" | lower)"
        case "$sent" in *"$nl$key$nl"*) warn "  Left out, same file name as another photo: $p"; continue ;; esac
        sent="$sent$key$nl"
        case "$have" in *"$nl$key$nl"*) same=$((same + 1)); continue ;; esac
        # < /dev/null: adb would otherwise read the rest of the file list as its own input, and only the first photo would be copied.
        if ! "$ADB" -s "$TV" push "$(loc "$p")" "/sdcard/Pictures/TV_Wallpapers/$n" > /dev/null 2>&1 < /dev/null; then
            failed=$((failed + 1)); warn "  Could not copy: $p"; continue
        fi
        copied=$((copied + 1))
        sh_tv "am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d 'file:///sdcard/Pictures/TV_Wallpapers/$(in_address "$n")'" > /dev/null < /dev/null || true
    done <<< "$(pictures "$src")"
    echo "  Copied $copied of $total."
    if [ "$same" -gt 0 ]; then echo "  $same already on the TV under the same file name: left as they are. To add yours as well, give it another name."; fi
fi

# 7. The theme with your answers. Many TVs keep their own home for the Home button even after another is chosen:
#    if so, the key helper sends Home on to DisplayX.
# The theme's top-level "key": value pairs, one per line. Plain awk: it only tells strings and nesting apart.
theme_members() {
    awk '{ s = s $0 " " }
    function out(m) { gsub(/^[ \t\r]+|[ \t\r]+$/, "", m); if (m != "") print m }
    END {
        n = length(s); depth = 0; str = 0; cur = ""
        for (i = 1; i <= n; i++) {
            c = substr(s, i, 1)
            if (str) { cur = cur c; if (c == "\\") cur = cur substr(s, ++i, 1); else if (c == "\"") str = 0; continue }
            if (c == "\"" && depth) str = 1
            else if (c == "{" || c == "[") { if (++depth == 1) continue }
            else if (c == "}" || c == "]") { if (--depth == 0) break }
            if (depth == 1 && c == ",") { out(cur); cur = ""; continue }
            if (depth) cur = cur c
        }
        out(cur)
    }' "$HERE/theme/config.json"
}
answers=""
[ -n "$name_json" ] && answers="$answers\"greeting_name\": $name_json$nl"
[ -n "$weather_json" ] && answers="$answers\"weather_location\": $weather_json$nl"
[ -n "$update_json" ] && answers="$answers\"update_repo\": $update_json$nl"
sh_tv "cmd package set-home-activity --user 0 $PKG/$CLS.MainActivity" > /dev/null 2>&1 || true
stock="$(sh_tv 'cmd package resolve-activity --brief -c android.intent.category.HOME -a android.intent.action.MAIN' | tail -n 1 | tr -d '\r')"
case "$stock" in *[!A-Za-z0-9_.\$/]*|*/*/*) stock="" ;; */*) stock="${stock%%/*}" ;; *) stock="" ;; esac   # "No activity found" is not a package
# The theme's own stock_home_redirect wins; without one, the Home the TV still answers with is kept as it.
redirect="$(plain "$(theme_members | sed -nE 's/^"stock_home_redirect"[[:space:]]*:[[:space:]]*//p' | head -n 1)")"
case "$redirect" in null|false) redirect="" ;; esac
if [ -z "$redirect" ] && [ -n "$stock" ] && [ "$stock" != "$PKG" ] && [ "$stock" != android ]; then
    redirect="$stock"; answers="$answers\"stock_home_redirect\": $(json_str "$stock")$nl"
elif [ -z "$redirect" ]; then   # DisplayX answers now: the one found before stays
    redirect="$(plain "$(old_val stock_home_redirect)")"
    case "$redirect" in ''|*[!A-Za-z0-9_.]*) redirect="" ;; *) answers="$answers\"stock_home_redirect\": \"$redirect\"$nl" ;; esac
fi
tmp="$(mktemp)"
# One object: the answers, then the theme's own keys. A key given twice is written once, the first time, so an answer
# replaces the theme's value as it does in install.ps1, and no comma is left over.
{ printf '%s' "$answers"; theme_members; } | awk '
    { match($0, /^"([^"\\]|\\.)*"/); k = substr($0, 1, RLENGTH); if (RLENGTH > 0 && seen[k]++) next; printf "%s  %s", (n++ ? ",\n" : "{\n"), $0 }
    END { print (n ? "\n}" : "{\n}") }' > "$tmp"
dir="/sdcard/Android/data/$PKG/files"
lost=""
for k in $(printf '%s' "$old" | grep -oE '"[a-z_0-9]+"[[:space:]]*:' | tr -d '": \t'); do
    case "$k" in greeting_name|weather_location|update_repo|stock_home_redirect) ;; *) grep -q "\"$k\"" "$tmp" || lost="$lost $k" ;; esac
done
if [ -n "$lost" ]; then echo "Set on the TV before, not carried over:$lost. To keep one, add it to theme/config.json and run this again."; fi
"$ADB" -s "$TV" push "$(loc "$tmp")" /data/local/tmp/dx.json > /dev/null 2>&1 || { echo 'Could not copy the theme to the TV.'; exit 1; }
rm -f "$tmp"
# Through the app itself, for a TV that keeps adb out of the app's folder; else copied there. Then the app is asked to read it back.
at="content://$PKG.theme/config.json"; back="content read --uri $at 2>/dev/null | cmp -s - /data/local/tmp/dx.json"
took="$(sh_tv "mkdir -p $dir 2>/dev/null; content write --uri $at < /data/local/tmp/dx.json 2>/dev/null; $back || cp /data/local/tmp/dx.json $dir/config.json 2>/dev/null; $back && echo theme-ok" < /dev/null || true)"
sh_tv "printf '%s' '$(date +%s)$RANDOM' > $dir/theme_revision 2>/dev/null; rm -f /data/local/tmp/dx.json"
sh_tv "am force-stop $PKG"

# 8. The Home key helper, keeping every other accessibility service (TalkBack and others) as it was.
others="$(services)" || { sleep 2; others="$(services)"; } || {
    echo "The TV did not say which accessibility services are on, so that list was left as it is. DisplayX is installed, but its Home-button helper is not on yet: run this again."; exit 1; }
sh_tv "cmd notification allow_listener $PKG/$CLS.GuardRevival" > /dev/null 2>&1 || true
sh_tv "settings put secure enabled_accessibility_services '$others'; sleep 1; settings put secure enabled_accessibility_services '${others:+$others:}$helper'; settings put secure accessibility_enabled 1"
[ -n "$redirect" ] && sh_tv "pm enable $redirect" > /dev/null 2>&1 || true

# 9. Done: step away and press Home, as you would on the remote.
sh_tv 'am start -a android.settings.SETTINGS' > /dev/null 2>&1 || true
sleep 3
sh_tv 'input keyevent KEYCODE_HOME'
sleep 5
case "$took" in *theme-ok*) ;; *) echo "DisplayX is installed, but this TV did not take its theme, so it shows a plain Home. Run this again; if it stays plain, tell us your TV's model: https://github.com/$REPO/issues"; exit 1 ;; esac
if sh_tv 'dumpsys activity activities' | grep -E 'topResumedActivity|mResumedActivity' | head -n 1 | grep -q "$PKG"; then
    printf '\n\033[32mDone. DisplayX is your Home.\033[0m\n'
else
    printf '\n\033[33mInstalled. Press Home on the remote; if your old Home appears, press it once more.\033[0m\n'
fi
if [ "$old_copy" = yes ]; then warn 'This was NOT the newest DisplayX: the download failed (see above), so the copy saved by an earlier run was installed. Run this again later to update.'; fi
if [ "$failed" -gt 0 ]; then warn "$failed of the photos could not be copied (named above). Everything else is set up; run this again to try them again."; fi
echo 'When you are finished, turn Wireless debugging (or Network debugging) off on the TV.'
