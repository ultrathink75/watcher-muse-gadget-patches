#!/bin/sh
set -eu

HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SDK_ESP32=${1:-"$HOME/muse-gadget-work/muse-gadget-sdk/esp32"}
DEST="$SDK_ESP32/components/muse/fonts/muse_font_cjk_noto_16.c"
BUILD_SDKCONFIG="$SDK_ESP32/build-muse-sensecap-watcher-gadget-cjk/sdkconfig"

if [ ! -f "$DEST" ]; then
    echo "Muse Gadget SDK font file not found: $DEST" >&2
    echo "Usage: $0 [path-to-muse-gadget-sdk/esp32]" >&2
    exit 1
fi

if [ ! -f "$DEST.sc.bak" ]; then
    cp "$DEST" "$DEST.sc.bak"
    echo "Backed up the original Noto Sans SC font to $DEST.sc.bak"
fi

cp "$HERE/muse_font_cjk_noto_16.c" "$DEST"
echo "Installed Noto Sans JP font data: $DEST"

if [ -f "$BUILD_SDKCONFIG" ]; then
    python3 - "$BUILD_SDKCONFIG" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text()
text = text.replace(
    "# CONFIG_MUSE_CJK_FONT_NOTO is not set",
    "CONFIG_MUSE_CJK_FONT_NOTO=y",
)
if "CONFIG_MUSE_CJK_FONT_NOTO=y" not in text:
    text += "\nCONFIG_MUSE_CJK_FONT_NOTO=y\n"
path.write_text(text)
PY
    echo "Enabled CONFIG_MUSE_CJK_FONT_NOTO in $BUILD_SDKCONFIG"
else
    echo "Build sdkconfig not found; enable CONFIG_MUSE_CJK_FONT_NOTO after the first build."
fi

grep -E '^CONFIG_MUSE_CJK_FONT(_NOTO)?=' "$BUILD_SDKCONFIG" 2>/dev/null || true
