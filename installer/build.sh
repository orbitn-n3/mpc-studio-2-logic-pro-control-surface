#!/bin/bash
# Packs the script into an installer in dist/.
# Optional: SIGN_PKG="Developer ID Installer: ..." NOTARY_PROFILE=<notarytool profile>
set -euo pipefail
cd "$(dirname "$0")/.."; NAME=MPC-Studio-2-Control-Surface
V=$(sed -nE 's/^-- Version ([0-9.]+)$/\1/p' "MIDI Device Scripts/Akai Professional/MPC Studio.device/config.lua")
W=$(mktemp -d "${TMPDIR:-/tmp}/mpc-pkg.XXXXXX"); trap 'rm -rf "$W"' EXIT
mkdir -p dist "$W/root" "$W/pkgs"
ditto --norsrc --noextattr "MIDI Device Scripts/Akai Professional/MPC Studio.device" "$W/root/MPC Studio.device"
cp LICENSE THIRD_PARTY_NOTICES.txt "$W/root/MPC Studio.device/"
chmod +x installer/scripts/*
pkgbuild --root "$W/root" --scripts installer/scripts --identifier com.orbitn-n3.mpc-studio-2-logic --version "$V" --install-location "/Music/Audio Music Apps/MIDI Device Scripts/Akai Professional" "$W/pkgs/main.pkg" >/dev/null
cp -R installer/resources "$W/res"; sed "s/@VERSION@/$V/g" installer/distribution.xml > "$W/distribution.xml"
find "$W/res" -name '*.html' -exec sed -i '' "s/@VERSION@/$V/g" {} +
P="dist/$NAME-$V.pkg"
if [ -n "${SIGN_PKG:-}" ]; then productbuild --distribution "$W/distribution.xml" --resources "$W/res" --package-path "$W/pkgs" --sign "$SIGN_PKG" "$P" >/dev/null
else productbuild --distribution "$W/distribution.xml" --resources "$W/res" --package-path "$W/pkgs" "$P" >/dev/null; fi
if [ -n "${NOTARY_PROFILE:-}" ]; then xcrun notarytool submit "$P" --keychain-profile "$NOTARY_PROFILE" --wait; xcrun stapler staple "$P"; fi
(cd dist && shasum -a 256 "$NAME-$V.pkg" | tee "$NAME-$V.pkg.sha256")
