#!/usr/bin/env bash
# Build sing-box's Libbox.xcframework (iOS device + simulator) and zip it for a
# GitHub Release. Maintainer tool — requires Go >= 1.24, Xcode.
#   scripts/build_libbox_ios.sh  ->  dist/Libbox.xcframework.zip
set -euo pipefail
SB_VERSION="${SB_VERSION:-v1.13.13}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$ROOT/.coresrc"; DIST="$ROOT/dist"
export PATH="/opt/homebrew/bin:$(go env GOPATH)/bin:$PATH"

mkdir -p "$DIST"
[ -d "$WORK/sing-box" ] || git clone --depth 1 --branch "$SB_VERSION" https://github.com/SagerNet/sing-box "$WORK/sing-box"
cd "$WORK/sing-box"
go install -v github.com/sagernet/gomobile/cmd/gomobile@v0.1.12
go install -v github.com/sagernet/gomobile/cmd/gobind@v0.1.12
go run ./cmd/internal/build_libbox -target apple -platform ios,iossimulator
rm -rf "$DIST/Libbox.xcframework"; mv Libbox.xcframework "$DIST/"
( cd "$DIST" && rm -f Libbox.xcframework.zip && zip -q -r -y Libbox.xcframework.zip Libbox.xcframework )
echo "==> $DIST/Libbox.xcframework.zip ($(du -h "$DIST/Libbox.xcframework.zip" | cut -f1)) — upload to your Release and set LIBBOX_URL"
