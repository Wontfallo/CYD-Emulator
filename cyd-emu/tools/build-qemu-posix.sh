#!/bin/sh
set -eu

HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$HERE/.." && pwd)
QEMU_REVISION=${QEMU_REVISION:-1d913c12dcc73f03b511d803592183382d818fd9}
SOURCE=${SOURCE:-"$ROOT/build/qemu-picsimlab"}
QEMU_DEST="$ROOT/vendor/qemu"

if [ ! -d "$SOURCE/.git" ]; then
    mkdir -p "$(dirname "$SOURCE")"
    git clone --filter=blob:none https://github.com/lcgamboa/qemu.git "$SOURCE"
fi

git -C "$SOURCE" fetch --depth 1 origin "$QEMU_REVISION"
git -C "$SOURCE" checkout --detach FETCH_HEAD

(
    cd "$SOURCE"
    ./build_libqemu-esp32.sh
)

case "$(uname -s)" in
    Darwin)
        cp "$SOURCE/build/libqemu-xtensa.dylib" "$QEMU_DEST/libqemu-xtensa.dylib"
        ;;
    Linux)
        cp "$SOURCE/build/libqemu-xtensa.so" "$QEMU_DEST/libqemu-xtensa.so"
        ;;
    *)
        echo "QEMU source supports only Linux and macOS in this script." >&2
        exit 1
        ;;
esac

echo "Installed native libqemu-xtensa in $QEMU_DEST"
