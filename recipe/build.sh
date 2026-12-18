#!/usr/bin/env bash
set -euxo pipefail

export CABAL_DIR="$SRC_DIR/.cabal"

cabal update hackage.haskell.org,2026-12-18T00:00:00Z

cd "$SRC_DIR"
# splitmix >= 0.1.2 needs getentropy, missing from the glibc 2.17 sysroot (same as cabal-feedstock)
cabal install pandoc-cli \
    --installdir="$PREFIX/bin" \
    --install-method=copy \
    --overwrite-policy=always \
    --enable-executable-stripping \
    --constraint="splitmix <0.1.2" \
    --jobs="${CPU_COUNT:-2}" \
    --extra-include-dirs="$PREFIX/include" \
    --extra-lib-dirs="$PREFIX/lib" \
    --ghc-options="-optl-Wl,-rpath,$PREFIX/lib"

bash "$RECIPE_DIR/collect_licenses.sh"
