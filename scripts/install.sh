#!/bin/bash
# Builds F.IT UP and puts it on your iPhone, over cable or Wi-Fi. Progress on the phone is kept.
# Usage: scripts/install.sh        (set FITUP_DEVICE=<name or id> if you have more than one iPhone)
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

out=.build/install
local_config=Config/Local.xcconfig
project=FitUp.xcodeproj/project.pbxproj
app_id=com.dccabao.fitup
mkdir -p "$out"

fail() { printf '\n✗ %s\n' "$1" >&2; shift; for line in "$@"; do printf '  %s\n' "$line" >&2; done; exit 1; }

# --- Signing team -----------------------------------------------------------
# A team picked in Xcode lands in the project file. Move it out, because the repo is public.
picked=$(sed -nE 's/^[[:space:]]*"?DEVELOPMENT_TEAM[^=]*"? = "?([A-Z0-9]{10})"?;$/\1/p' "$project" | sort -u | head -1)
if [ -n "$picked" ]; then
    echo "DEVELOPMENT_TEAM = $picked" > "$local_config"
    sed -i '' -E '/^[[:space:]]*"?DEVELOPMENT_TEAM[^=]*= /d' "$project"
fi
if ! grep -qE '^DEVELOPMENT_TEAM = [A-Z0-9]{10}' "$local_config" 2>/dev/null; then
    teams=$(defaults export com.apple.dt.Xcode - 2>/dev/null | python3 -c '
import plistlib, sys
try: found = plistlib.loads(sys.stdin.buffer.read()).get("IDEProvisioningTeamByIdentifier", {})
except Exception: found = {}
print("\n".join(sorted({t["teamID"] for group in found.values() for t in group if t.get("teamID")})))')
    case $(printf '%s' "$teams" | grep -c .) in
        1) echo "DEVELOPMENT_TEAM = $teams" > "$local_config" ;;
        0) fail "No signing team yet." \
            "Open Xcode > Settings > Accounts, press +, and sign in with your Apple ID. Then run this again." ;;
        *) fail "Your Apple ID has more than one team." \
            "Open FitUp.xcodeproj, pick one under Signing & Capabilities, then run this again." ;;
    esac
fi

# --- iPhone -----------------------------------------------------------------
xcrun devicectl list devices --json-output "$out/devices.json" > "$out/devices.log" 2>&1 \
    || fail "Could not look for iPhones." "Details: $out/devices.log"
found=$(FITUP_DEVICE="${FITUP_DEVICE:-}" python3 - "$out/devices.json" <<'PY'
import json, os, sys
want = os.environ["FITUP_DEVICE"]
phones = []
for d in json.load(open(sys.argv[1]))["result"]["devices"]:
    hw, props, link = (d.get(k, {}) for k in ("hardwareProperties", "deviceProperties", "connectionProperties"))
    if hw.get("deviceType") != "iPhone" or hw.get("reality") == "simulated": continue
    if want and want not in (props.get("name"), hw.get("udid"), d.get("identifier")): continue
    state = "unpaired" if link.get("pairingState") != "paired" else \
            "away" if link.get("tunnelState") == "unavailable" else \
            "devmode" if props.get("developerModeStatus") == "disabled" else "ready"
    phones.append((state, hw.get("udid", ""), d.get("identifier", "")))
ready = [p for p in phones if p[0] == "ready"]
if len(ready) > 1: print("many - -")
elif ready: print(*ready[0])
else:
    order = ["devmode", "unpaired", "away"]
    print(*(sorted(phones, key=lambda p: order.index(p[0]))[0] if phones else ("none", "-", "-")))
PY
) || fail "Could not read the list of iPhones." "Details: $out/devices.json"
read -r state udid device <<< "$found"
case $state in
    ready) ;;
    many) fail "More than one iPhone is connected." "Run: FITUP_DEVICE=\"name of the iPhone\" scripts/install.sh" ;;
    devmode) fail "Developer Mode is off on the iPhone." \
        "On the iPhone: Settings > Privacy & Security > Developer Mode. It restarts the phone. Then run this again." ;;
    unpaired) fail "The iPhone does not trust this Mac yet." \
        "Connect it with a cable, unlock it, tap Trust, then run this again." ;;
    *) fail "No iPhone found." \
        "First time: connect it with a cable, unlock it and tap Trust." \
        "Later over Wi-Fi: unlock it and keep it on the same Wi-Fi as this Mac." ;;
esac

# --- Build, install, open ---------------------------------------------------
echo "Building..."
if ! xcodebuild -project FitUp.xcodeproj -scheme FitUp -configuration Debug -destination "id=$udid" \
    -derivedDataPath .build/DerivedData -allowProvisioningUpdates -allowProvisioningDeviceRegistration \
    build > "$out/build.log" 2>&1; then
    log=$(cat "$out/build.log")
    case $log in
        *"No Accounts"*|*"No Account for Team"*|*"session has expired"*|*"Unable to log in"*)
            fail "Xcode is not signed in to your Apple ID." "Open Xcode > Settings > Accounts and sign in, then run this again." ;;
        *"Developer Mode disabled"*|*"enable Developer Mode"*)
            fail "Developer Mode is off on the iPhone." "Turn it on in Settings > Privacy & Security, then run this again." ;;
        *"is locked"*|*"Unlock "*) fail "The iPhone is locked." "Unlock it and run this again." ;;
        *"requires a development team"*) fail "No signing team is set." "Pick your team in Xcode under Signing & Capabilities, then run this again." ;;
    esac
    grep -E 'error:' "$out/build.log" | sort -u | head -5 >&2
    fail "The build failed." "Details: $out/build.log"
fi

explain() { # log file, what failed
    local log; log=$(cat "$1")
    case $log in
        *"not been explicitly trusted"*|*"invalid code signature"*)
            fail "The app is installed, but the iPhone does not trust your developer certificate yet." \
                "On the iPhone: Settings > General > VPN & Device Management, tap your Apple ID, tap Trust. Then open F.IT UP." ;;
        *"eveloper Mode"*) fail "Developer Mode is off on the iPhone." "Turn it on in Settings > Privacy & Security, then run this again." ;;
        *"Locked"*|*"locked"*|*"nlock"*) fail "$2 because the iPhone is locked." "Unlock it and run this again." ;;
    esac
    fail "$2." "Details: $1"
}

echo "Installing..."
xcrun devicectl device install app --device "$device" .build/DerivedData/Build/Products/Debug-iphoneos/FitUp.app \
    > "$out/install.log" 2>&1 || explain "$out/install.log" "Could not install the app"
xcrun devicectl device process launch --device "$device" "$app_id" \
    > "$out/launch.log" 2>&1 || explain "$out/launch.log" "The app is installed, but it did not open"
echo "✓ F.IT UP is on your iPhone and open."
