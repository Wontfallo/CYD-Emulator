#!/bin/sh
set -eu

HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

case "$(uname -s)" in
    Darwin)
        OUTPUT="$HERE/cyd_core.dylib"
        FLAGS="-dynamiclib"
        ;;
    Linux)
        OUTPUT="$HERE/cyd_core.so"
        FLAGS="-shared -Wl,--no-undefined"
        ;;
    *)
        echo "Unsupported host. Use build.bat on Windows." >&2
        exit 1
        ;;
esac

CC=${CC:-cc}
"$CC" -std=gnu11 -O2 -fPIC -fvisibility=hidden -pthread \
    $FLAGS -o "$OUTPUT" "$HERE/cyd_core.c" -ldl

echo "Built $OUTPUT"
