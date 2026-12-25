#!/bin/sh
set -e
cd "$(dirname "$0")"

mkdir -p build
# ライブラリビルド
ca65 src/lib_sound.s -o build/lib_sound.o
ar65 r build/lsdfc.lib build/lib_sound.o
# テストロムビルド
ca65 src/test_rom.s -o build/test_rom.o
ld65 -C cfg/lsdfc_asm.cfg -o build/test_rom.nes \
      build/test_rom.o build/lsdfc.lib