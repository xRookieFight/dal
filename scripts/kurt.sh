#!/usr/bin/env bash
# Builds the pinned kurt, which web/ needs, into PREFIX/bin. The compiler has to be on PATH.
set -euo pipefail
prefix=${1:-"$HOME/.local"}
commit=05989bdd7a43930763e7827404c4033b656150a5
source="$prefix/share/kurt"
mkdir -p "$source"
git -C "$source" init -q
git -C "$source" fetch -q --depth 1 https://github.com/iyikurt/kurt.git "$commit"
git -C "$source" checkout -q "$commit"
make -C "$source" install PREFIX="$prefix" >/dev/null
"$prefix/bin/kurt" version
