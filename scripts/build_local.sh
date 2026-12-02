#!/bin/bash
set -e

cd "$(dirname "$0")/.."

if ! command -v xcodegen >/dev/null 2>&1; then
  brew install xcodegen
fi

xcodegen generate

xcodebuild -project WorkLog.xcodeproj \
  -scheme WorkLog \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGN_ENTITLEMENTS="" \
  build

rm -rf Payload WorkLog-unsigned.ipa
mkdir -p Payload
cp -R build/Build/Products/Release-iphoneos/WorkLog.app Payload/
zip -qr WorkLog-unsigned.ipa Payload
shasum -a 256 WorkLog-unsigned.ipa > SHA256SUMS.txt

echo "OK: WorkLog-unsigned.ipa"
