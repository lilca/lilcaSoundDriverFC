#!/bin/sh
set -e
cd "$(dirname "$0")"

mkdir -p build
# MMLをincに変換
tools/bin/mml2nes test/mml/etwas-mann.mml
tools/bin/mml2nes test/mml/test_pitch.mml
tools/bin/mml2nes test/mml/test_st_macro.mml
tools/bin/mml2nes test/mml/test_tie.mml
tools/bin/mml2nes test/mml/test_vibrato.mml
