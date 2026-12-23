#!/bin/sh
# MML コンパイラ mml2nes をビルドして tools/bin/mml2nes に置く
#   使い方: tools/build_mml2nes.sh          (release ビルド)
#           tools/build_mml2nes.sh debug    (debug ビルド)
# 必要なもの: Swift 5.9 以降 (Mac は Xcode か Command Line Tools)
set -eu

CONFIG="${1:-release}"
case "$CONFIG" in
    release|debug) ;;
    *) echo "usage: $0 [release|debug]" >&2; exit 1 ;;
esac

TOOLS_DIR="$(cd "$(dirname "$0")" && pwd)"
PKG_DIR="$TOOLS_DIR/mml2nes"
BIN_DIR="$TOOLS_DIR/bin"

if ! command -v swift >/dev/null 2>&1; then
    echo "swift が見つかりません。Xcode か Command Line Tools (xcode-select --install) を入れてください。" >&2
    exit 1
fi

echo "mml2nes を $CONFIG ビルドします..."
swift build --package-path "$PKG_DIR" -c "$CONFIG"

BUILT="$(swift build --package-path "$PKG_DIR" -c "$CONFIG" --show-bin-path)/mml2nes"
mkdir -p "$BIN_DIR"
cp "$BUILT" "$BIN_DIR/mml2nes"
echo "完了: $BIN_DIR/mml2nes"
echo "例:   $BIN_DIR/mml2nes 曲.mml   (同じフォルダに 曲.inc を出力)"
