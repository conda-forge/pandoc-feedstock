#!/usr/bin/env bash
set -euxo pipefail

export CABAL_DIR="$SRC_DIR/.cabal"

# ghc 9.6.7 osx-arm64 ships unlit linked to a stale ghc-9.2.8 libiconv_compat path
if [[ "$(uname)" == "Darwin" ]]; then
  for u in "$BUILD_PREFIX"/lib/ghc-*/lib/bin/unlit "$BUILD_PREFIX"/lib/ghc-*/bin/unlit-ghc-*; do
    [[ -f "$u" ]] || continue
    old=$(otool -L "$u" | awk '/ghc-9\.2\.8\/lib\/libiconv_compat\.dylib/{print $1}')
    if [[ -n "$old" ]]; then
      install_name_tool -change "$old" "@rpath/ghc-9.6.7/lib/libiconv_compat.dylib" "$u"
      codesign -f -s - "$u" || true
    fi
  done
fi

if [[ "${target_platform:-}" == win-* ]]; then
  # rattler-build sets USERPROFILE to the work dir; getAppUserDataDirectory fails unless these exist
  mkdir -p "$USERPROFILE/AppData/Roaming" "$USERPROFILE/AppData/Local"
  export APPDATA="$USERPROFILE/AppData/Roaming"
  export LOCALAPPDATA="$USERPROFILE/AppData/Local"
fi

cabal update hackage.haskell.org,2026-12-18T00:00:00Z

cd "$SRC_DIR"

extra_ghc_opts=()
inst_dir="$PREFIX/bin"
inc_dir="$PREFIX/include"
lib_dir="$PREFIX/lib"
if [[ "${target_platform:-}" == win-* ]]; then
  # tag tarball symlinks are dangling on win; replace them with real copies
  for f in movie.jpg lalune.jpg; do
    rm -f "benchmark/$f"
    cp "test/$f" "benchmark/$f"
  done
  rm -f data/translations/no.yaml
  cp data/translations/nb.yaml data/translations/no.yaml
  for f in tables.native testsuite.native; do
    rm -f "pandoc-lua-engine/test/$f"
    cp "test/$f" "pandoc-lua-engine/test/$f"
  done
  inst_dir="$LIBRARY_BIN"
  inc_dir="$LIBRARY_INC"
  lib_dir="$LIBRARY_LIB"
  # ghc's windres wrapper mangles the manifest path; deps and build-tools (alex, happy) need the flag too
  printf 'package *\n  ghc-options: -fno-embed-manifest\n' >> cabal.project.local
else
  extra_ghc_opts+=(--ghc-options="-optl-Wl,-rpath,$PREFIX/lib")
fi

# splitmix >= 0.1.2 needs getentropy, missing from the glibc 2.17 sysroot (same as cabal-feedstock)
cabal install pandoc-cli \
    --installdir="$inst_dir" \
    --install-method=copy \
    --overwrite-policy=always \
    --enable-executable-stripping \
    --constraint="splitmix <0.1.2" \
    --jobs="${CPU_COUNT:-2}" \
    --extra-include-dirs="$inc_dir" \
    --extra-lib-dirs="$lib_dir" \
    "${extra_ghc_opts[@]}"

bash "$RECIPE_DIR/collect_licenses.sh"
