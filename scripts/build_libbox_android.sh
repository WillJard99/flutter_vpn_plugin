#!/usr/bin/env bash
# Build sing-box's libbox.aar for Android and copy it to a Release-ready dist.
# Maintainer tool — requires Go, Android SDK + NDK, JDK 17.
#   scripts/build_libbox_android.sh  ->  dist/libbox.aar
set -euo pipefail
SB_VERSION="${SB_VERSION:-v1.13.13}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$ROOT/.coresrc"; DIST="$ROOT/dist"
export PATH="/opt/homebrew/bin:$(go env GOPATH)/bin:$PATH"
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
export ANDROID_NDK_HOME="${ANDROID_NDK_HOME:-$(ls -d "$ANDROID_HOME"/ndk/* 2>/dev/null | tail -1)}"
export JAVA_HOME="${JAVA_HOME:-/opt/homebrew/opt/openjdk@17}"
export PATH="$JAVA_HOME/bin:$PATH"

mkdir -p "$DIST"
[ -d "$WORK/sing-box" ] || git clone --depth 1 --branch "$SB_VERSION" https://github.com/SagerNet/sing-box "$WORK/sing-box"
cd "$WORK/sing-box"
# Drop with_naive_outbound: its prebuilt cronet-go lib doesn't link against NDK 27.
sed -i.bak 's/"with_naive_outbound", //' cmd/internal/build_libbox/main.go || true
go install -v github.com/sagernet/gomobile/cmd/gomobile@v0.1.12
go install -v github.com/sagernet/gomobile/cmd/gobind@v0.1.12
# 16 KB page-size support (Android 15+). Without this the prebuilt .so keeps Go's
# default 4 KB (0x1000) LOAD-segment alignment and fails to load on 16 KB devices.
# CGO_LDFLAGS reaches the external (NDK clang) link that produces libbox.so.
export CGO_LDFLAGS="${CGO_LDFLAGS:-} -Wl,-z,max-page-size=16384 -Wl,-z,common-page-size=16384"
go run ./cmd/internal/build_libbox -target android
cp -f libbox.aar "$DIST/libbox.aar"
echo "==> $DIST/libbox.aar ($(du -h "$DIST/libbox.aar" | cut -f1)) — upload to your Release and set -PsingboxLibboxUrl"
