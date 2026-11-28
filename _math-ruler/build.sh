#!/bin/sh
# Builds the Math Ruler for the web and copies it into assets/math-ruler/.
# GitHub Pages only runs Jekyll, so the built files are committed with the site.
set -eu

cd "$(dirname "$0")"
VERSION="$(cat .swift-version)"
SDK="swift-${VERSION}-RELEASE_wasm-embedded"
OUT=".build/plugins/PackageToJS/outputs/Package"
DEST="../assets/math-ruler"

swift package --swift-sdk "$SDK" js -c release --use-cdn

mkdir -p "$DEST/platforms"
cp "$OUT/index.js" "$OUT/instantiate.js" "$OUT/runtime.js" "$OUT/bridge-js.js" "$DEST/"
cp "$OUT/platforms/browser.js" "$DEST/platforms/"

# Debug info makes up most of the binary. Prefer wasm-opt when it's installed;
# otherwise the toolchain's llvm-objcopy strips it just as well, minus the optimisation.
if command -v wasm-opt >/dev/null 2>&1; then
    wasm-opt -Os --strip-debug --enable-bulk-memory --enable-sign-ext --enable-nontrapping-float-to-int \
        "$OUT/MathRuler.wasm" -o "$DEST/MathRuler.wasm"
else
    # The active toolchain's resource dir is <toolchain>/usr/lib/swift; llvm-objcopy sits in usr/bin.
    RESOURCES="$(swift -print-target-info | sed -n 's/.*"runtimeResourcePath": "\(.*\)".*/\1/p')"
    OBJCOPY="$RESOURCES/../../bin/llvm-objcopy"
    if [ -x "$OBJCOPY" ]; then
        "$OBJCOPY" --strip-all "$OUT/MathRuler.wasm" "$DEST/MathRuler.wasm"
    else
        echo "warning: no wasm-opt or llvm-objcopy found; copying the unstripped binary" >&2
        cp "$OUT/MathRuler.wasm" "$DEST/MathRuler.wasm"
    fi
fi

SIZE=$(wc -c < "$DEST/MathRuler.wasm" | tr -d ' ')
GZIP=$(gzip -9c "$DEST/MathRuler.wasm" | wc -c | tr -d ' ')
echo "MathRuler.wasm: $SIZE bytes ($GZIP gzipped)"
