#!/bin/bash
# Builds Pocket Pet.app next to this script. Run: ./build.sh && open "Pocket Pet.app"
# ./build.sh --universal also builds for Intel Macs (slower; package.sh uses it for sharing).
set -euo pipefail
cd "$(dirname "$0")"

APP="Pocket Pet.app"
SIGNING="$HOME/.pocketpet/signing"     # .keychain-db, .pass, .id (made once by ./build.sh --new-signing-identity)

# A certificate of your own (it never leaves this Mac), so every build and update is the same app to macOS
# and Accessibility, Calendar and Automation stay allowed. Without one, builds are ad-hoc signed.
if [[ "${1:-}" == "--new-signing-identity" ]]; then
    [[ -f "$SIGNING.keychain-db" ]] && { echo "Already have one at $SIGNING.keychain-db"; exit 1; }
    mkdir -p "$(dirname "$SIGNING")"; chmod 700 "$(dirname "$SIGNING")"
    TMP="$(mktemp -d)"
    /usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 7300 -subj "/CN=Pocket Pet Signing" -keyout "$TMP/key" -out "$TMP/crt" \
        -addext "keyUsage=critical,digitalSignature" -addext "extendedKeyUsage=critical,codeSigning" -addext "basicConstraints=critical,CA:false" 2>/dev/null
    /usr/bin/openssl pkcs12 -export -inkey "$TMP/key" -in "$TMP/crt" -out "$TMP/id.p12" -passout pass:pocketpet
    PW="$(/usr/bin/openssl rand -hex 24)"
    BEFORE=(); while read -r k; do BEFORE+=("$(eval echo "$k")"); done < <(security list-keychains -d user)
    security create-keychain -p "$PW" "$SIGNING.keychain-db"
    security list-keychains -d user -s "${BEFORE[@]}"                    # keep it out of Keychain Access
    security set-keychain-settings "$SIGNING.keychain-db"
    security import "$TMP/id.p12" -k "$SIGNING.keychain-db" -P pocketpet -T /usr/bin/codesign >/dev/null
    security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$PW" "$SIGNING.keychain-db" >/dev/null
    printf %s "$PW" > "$SIGNING.pass"; chmod 600 "$SIGNING.pass"
    /usr/bin/openssl x509 -in "$TMP/crt" -noout -fingerprint -sha1 | sed 's/.*=//; s/://g' > "$SIGNING.id"
    rm -rf "$TMP"
    echo "Made $SIGNING.keychain-db. Back up ~/.pocketpet: without it, an update would need Accessibility switched on again."
    exit 0
fi

SOURCES=(main.swift PuffDress.swift Art.swift Pets.swift Giraffe.swift FoxPeek.swift GooseRest.swift Asleep.swift Grass.swift Cozy.swift Gear.swift ClosetArt.swift Festive.swift Countdown.swift Calls.swift TypingBox.swift NewYearMoments.swift Lantern.swift Balloons.swift FloatArt.swift FloatDown.swift FloatShow.swift FloatHeld.swift Snow.swift Habits.swift MoreHabits.swift Pet.swift ItemArt.swift World.swift StudyClock.swift StudyBook.swift Focus.swift FocusViews.swift FocusGlance.swift Google.swift MacCalendar.swift ICSCalendar.swift
         Cards.swift Record.swift AppleEvents.swift Music.swift Notifications.swift Updater.swift UI.swift Sound.swift Sheet.swift Social.swift Scenes.swift Seasons.swift Look.swift Winter.swift NewYear.swift LunarNewYear.swift Valentines.swift
         Holi.swift Hanukkah.swift Spring.swift Summer.swift Autumn.swift Eid.swift StPatricks.swift Easter.swift Tanabata.swift
         MidAutumn.swift Diwali.swift DayOfTheDead.swift Halloween.swift)

# The Mac widget is an extension of its own inside the app. Widgets need macOS 14; older ones just don't offer it.
WIDGET="$APP/Contents/PlugIns/FocusWidget.appex"
WIDGET_ID="local.honk.desktopgoose.focuswidget"        # has to begin with the app's bundle id
WIDGET_SOURCES=(FocusWidget.swift FocusGlance.swift)
build_widget() {    # build_widget <arm64 or x86_64> <where to>
    swiftc -O -swift-version 5 -parse-as-library -application-extension -target "$1-apple-macos14" \
        -Xlinker -e -Xlinker _NSExtensionMain -o "$2" "${WIDGET_SOURCES[@]}" || {
        echo "The Mac widget didn't build (the errors are above), so there's no app either. It needs a macOS 14 SDK or newer; this used $SDK."
        exit 1
    }
}

# Version and update settings live in small files next to this script (release.sh sets VERSION).
VERSION="$(cat VERSION 2>/dev/null || echo 3.0)"
UPDATE_REPO="$(cat update-repo.txt 2>/dev/null || true)"            # e.g. yourname/pocket-pet on GitHub
UPDATE_KEY="$(cat update-public-key.txt 2>/dev/null || true)"       # the public half of your signing key
# Pocket Pet's own "Sign in with Google": the Desktop app OAuth client JSON from Google Cloud, kept out of the repo.
GOOGLE_CLIENT="$HOME/.pocketpet/google-client.json"
GOOGLE_ID=""; GOOGLE_SECRET=""
if [[ -f "$GOOGLE_CLIENT" ]]; then
    GOOGLE_ID="$(plutil -extract installed.client_id raw -o - "$GOOGLE_CLIENT" 2>/dev/null || true)"
    GOOGLE_SECRET="$(plutil -extract installed.client_secret raw -o - "$GOOGLE_CLIENT" 2>/dev/null || true)"
    [[ -n "$GOOGLE_ID" ]] || echo "warning: $GOOGLE_CLIENT isn't a Desktop app client, building without Google sign-in"
fi
# The newest macOS SDK the compiler can actually use. A Command Line Tools update can bring an SDK whose SwiftUI needs
# a macro plugin the tools don't ship (@State then fails to build), so step back to the newest SDK that works.
SDK_DIR="$(dirname "$(xcrun --show-sdk-path)")"
PROBE="$(mktemp -d)"; printf 'import SwiftUI\nstruct V: View { @State var a = 0; var body: some View { Text("") } }\n' > "$PROBE/p.swift"
SDK=""
for s in $(ls -d "$SDK_DIR"/MacOSX[0-9]*.sdk 2>/dev/null | sort -V -r) "$(xcrun --show-sdk-path)"; do
    if swiftc -typecheck -target arm64-apple-macos13 -sdk "$s" "$PROBE/p.swift" >/dev/null 2>&1; then SDK="$s"; break; fi
done
rm -rf "$PROBE"
[[ -n "$SDK" ]] || { echo "No macOS SDK here can build SwiftUI; install Xcode or reinstall the Command Line Tools"; exit 1; }
export SDKROOT="$SDK"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$WIDGET/Contents/MacOS"

if [[ "${1:-}" == "--universal" ]]; then
    TMP="$(mktemp -d)"
    build_widget arm64 "$TMP/widget-arm64"
    build_widget x86_64 "$TMP/widget-x86_64"
    lipo -create -output "$WIDGET/Contents/MacOS/FocusWidget" "$TMP/widget-arm64" "$TMP/widget-x86_64"
    swiftc -O -swift-version 5 -target arm64-apple-macos13 -o "$TMP/arm64" "${SOURCES[@]}"
    swiftc -O -swift-version 5 -target x86_64-apple-macos13 -o "$TMP/x86_64" "${SOURCES[@]}"
    lipo -create -output "$APP/Contents/MacOS/PocketPet" "$TMP/arm64" "$TMP/x86_64"
    rm -rf "$TMP"
else
    build_widget "$(uname -m)" "$WIDGET/Contents/MacOS/FocusWidget"
    # The target pins the lowest macOS the app asks for (LSMinimumSystemVersion below). Left out, swiftc stamps the
    # toolchain's own default, which can be newer than the macOS that's running: macOS then refuses to open the app
    # (crossed-out icon, error -10825), so it can't be started from Finder, Spotlight or Open at login.
    swiftc -O -swift-version 5 -target "$(uname -m)-apple-macos13" -o "$APP/Contents/MacOS/PocketPet" "${SOURCES[@]}"
fi

cp assets/fonts/*.ttf assets/fonts/*-LICENSE.txt "$APP/Contents/Resources/"          # the seasonal looks' title fonts

# The app icon is drawn by the app itself, from the same pixel art as the pets.
ICONSET="$(mktemp -d)/AppIcon.iconset"
"$APP/Contents/MacOS/PocketPet" --appicon "$ICONSET"
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$(dirname "$ICONSET")"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Pocket Pet</string>
    <key>CFBundleDisplayName</key><string>Pocket Pet</string>
    <key>CFBundleIdentifier</key><string>local.honk.desktopgoose</string>
    <key>CFBundleExecutable</key><string>PocketPet</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>PocketPetUpdateRepo</key><string>$UPDATE_REPO</string>
    <key>PocketPetUpdateKey</key><string>$UPDATE_KEY</string>
    <key>PocketPetGoogleClientID</key><string>$GOOGLE_ID</string>
    <key>PocketPetGoogleClientSecret</key><string>$GOOGLE_SECRET</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>NSHumanReadableCopyright</key><string>Copyright © 2026 d1v4nchik. Free software under the GPL-3.0.</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
    <key>CFBundleURLTypes</key><array><dict><key>CFBundleURLName</key><string>local.honk.desktopgoose</string><key>CFBundleURLSchemes</key><array><string>pocketpet</string></array></dict></array>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSCalendarsFullAccessUsageDescription</key><string>Your pet reads your calendar so it can tell you what is coming up.</string>
    <key>NSCalendarsUsageDescription</key><string>Your pet reads your calendar so it can tell you what is coming up.</string>
    <key>NSAppleEventsUsageDescription</key><string>Pocket Pet shows what's playing in Spotify, and rings a bell when a browser tab gets new messages.</string>
</dict>
</plist>
PLIST

cat > "$WIDGET/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>FocusWidget</string>
    <key>CFBundleDisplayName</key><string>Pocket Pet</string>
    <key>CFBundleIdentifier</key><string>$WIDGET_ID</string>
    <key>CFBundleExecutable</key><string>FocusWidget</string>
    <key>CFBundlePackageType</key><string>XPC!</string>
    <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
    <key>CFBundleSupportedPlatforms</key><array><string>MacOSX</string></array>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>NSExtension</key><dict><key>NSExtensionPointIdentifier</key><string>com.apple.widgetkit-extension</string></dict>
</dict>
</plist>
PLIST

# macOS only runs widgets that are sandboxed. This one may read the folder the app writes its file to, and nothing else.
ENTITLEMENTS="$(mktemp)"
cat > "$ENTITLEMENTS" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.app-sandbox</key><true/>
    <key>com.apple.security.temporary-exception.files.home-relative-path.read-only</key>
    <array><string>/Library/Application Support/PocketPet/</string></array>
</dict>
</plist>
PLIST

# What's inside is signed first: the app's signature covers the widget's.
# Bundle id kept from the Honk days so your pet, sign-ins and permissions carry over.
if [[ -f "$SIGNING.keychain-db" ]]; then
    # codesign only finds certificates on the keychain search list, so it joins the list just for this.
    BEFORE=(); while read -r k; do BEFORE+=("$(eval echo "$k")"); done < <(security list-keychains -d user)
    trap 'security list-keychains -d user -s "${BEFORE[@]}"' EXIT
    security unlock-keychain -p "$(cat "$SIGNING.pass")" "$SIGNING.keychain-db"
    security list-keychains -d user -s "${BEFORE[@]}" "$SIGNING.keychain-db"
    codesign --force --sign "$(cat "$SIGNING.id")" --entitlements "$ENTITLEMENTS" "$WIDGET" 2>&1 | grep -v "replacing existing signature" || true
    codesign --force --sign "$(cat "$SIGNING.id")" "$APP" 2>&1 | grep -v "replacing existing signature" || true
    security list-keychains -d user -s "${BEFORE[@]}"; trap - EXIT
else
    codesign --force --sign - --entitlements "$ENTITLEMENTS" "$WIDGET" >/dev/null 2>&1 || true
    codesign --force --sign - -r='designated => identifier "local.honk.desktopgoose"' "$APP" >/dev/null 2>&1 || true
fi
rm -f "$ENTITLEMENTS"
echo "Built $APP"
