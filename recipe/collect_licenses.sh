#!/usr/bin/env bash
# Collect license files of all cabal dependency tarballs into
# $SRC_DIR/library_licenses/<pkg>-<ver>/. Called by build.sh.
set -euo pipefail

if command -v cygpath >/dev/null 2>&1; then
    CABAL_DIR="$(cygpath -u "$CABAL_DIR")"
    SRC_DIR="$(cygpath -u "$SRC_DIR")"
fi

out="$SRC_DIR/library_licenses"
mkdir -p "$out"

for f in "$CABAL_DIR"/packages/hackage.haskell.org/*/*/*.tar.gz; do
    [ -f "$f" ] || continue
    pkg="$(basename "$f" .tar.gz)"
    dest="$out/$pkg"
    mkdir -p "$dest"
    members=$(tar -tzf "$f" 2>/dev/null | grep -E "^${pkg}/(LICEN[CS]E|COPYING)[^/]*\$" || true)
    if [[ -n "$members" ]]; then
        tar -xzf "$f" -C "$dest" --strip-components=1 $members 2>/dev/null || true
    fi
    rmdir "$dest" 2>/dev/null || true
done

if [ -z "$(find "$out" -type f | head -n 1)" ]; then
    echo "ERROR: no dependency licenses collected" >&2
    exit 1
fi
