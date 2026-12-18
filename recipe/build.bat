@echo on

set "CABAL_DIR=%SRC_DIR%\.cabal"

cabal update hackage.haskell.org,2026-12-18T00:00:00Z
if errorlevel 1 exit 1

cd /d "%SRC_DIR%"
if errorlevel 1 exit 1

rem splitmix >= 0.1.2 needs getentropy, missing from the glibc 2.17 sysroot (same as cabal-feedstock)
cabal install pandoc-cli ^
    --installdir=%LIBRARY_BIN% ^
    --install-method=copy ^
    --overwrite-policy=always ^
    --enable-executable-stripping ^
    --constraint="splitmix <0.1.2" ^
    --ghc-options=-no-embed-manifest ^
    --extra-include-dirs=%LIBRARY_INC% ^
    --extra-lib-dirs=%LIBRARY_LIB%
if errorlevel 1 exit 1

bash "%RECIPE_DIR%\collect_licenses.sh"
if errorlevel 1 exit 1
