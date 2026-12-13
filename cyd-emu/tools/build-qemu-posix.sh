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
        OUTPUT="$SOURCE/build/libqemu-xtensa.dylib"
        OUTPUT_KIND="dylib"
        ;;
    Linux)
        OUTPUT="$SOURCE/build/libqemu-xtensa.so"
        OUTPUT_KIND="so"
        ;;
    *)
        echo "QEMU source supports only Linux and macOS in this script." >&2
        exit 1
        ;;
esac

if [ ! -f "$OUTPUT" ]; then
    python3 - "$SOURCE/build" "$OUTPUT_KIND" "$OUTPUT" <<'PY'
import pathlib
import shlex
import subprocess
import sys

build_dir = pathlib.Path(sys.argv[1])
kind = sys.argv[2]
output = pathlib.Path(sys.argv[3])
rsp = (build_dir / "qemu-system-xtensa_.rsp").read_text()
lines = (
    line.split("] ", 1)[-1]
    for line in rsp.splitlines()
    if " -o qemu-system-xtensa-" in line
)
link_line = next(
    (line for line in lines if "system_main.c.o" in line),
    None,
)
if link_line is None:
    raise SystemExit("Could not find the QEMU Xtensa link command")

arguments = [
    argument
    for argument in shlex.split(link_line)
    if not argument.endswith("system_main.c.o")
]
output_index = arguments.index("-o")
if kind == "dylib":
    arguments[output_index : output_index + 2] = ["-dynamiclib", "-o", str(output)]
else:
    arguments[output_index : output_index + 2] = ["-shared", "-o", str(output)]
subprocess.run(arguments, cwd=build_dir, check=True)
PY
fi

cp "$OUTPUT" "$QEMU_DEST/$(basename "$OUTPUT")"

echo "Installed native libqemu-xtensa in $QEMU_DEST"
