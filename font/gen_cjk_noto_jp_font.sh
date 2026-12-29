#!/bin/sh
# Regenerates muse_font_cjk_noto_16.c from Noto Sans JP Medium.
# Coverage: JIS X 0208, CJK punctuation/kana, small kana extensions and
# fullwidth/halfwidth forms present in the font. Needs curl, python3 and npx.
set -eu

HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
OUT=${1:-"$HERE/muse_font_cjk_noto_16.c"}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

COMMIT=f8d157532fbfaeda587e826d4cd5b21a49186f7c
SHA256=f396a3b57256e4515be9cb41f7aac54766d654890082a9f1b5c2451b5c093d8a
curl -fsSL -o "$TMP/noto.otf" \
    "https://github.com/notofonts/noto-cjk/raw/$COMMIT/Sans/SubsetOTF/JP/NotoSansJP-Medium.otf"

if command -v sha256sum >/dev/null 2>&1; then
    echo "$SHA256  $TMP/noto.otf" | sha256sum -c - >/dev/null
else
    echo "$SHA256  $TMP/noto.otf" | shasum -a 256 -c - >/dev/null
fi

CODEPOINTS=$(python3 - <<'PY'
requested = set(range(0x3000, 0x3100))
requested |= set(range(0x31F0, 0x3200))
requested |= set(range(0xFF00, 0xFFF0))

# Every character representable in JIS X 0208 (EUC-JP two-byte form).
for hi in range(0xA1, 0xFF):
    for lo in range(0xA1, 0xFF):
        try:
            char = bytes([hi, lo]).decode("euc_jp")
        except UnicodeDecodeError:
            continue
        if len(char) == 1:
            requested.add(ord(char))

# Requested code points absent from NotoSansJP-Medium.otf at the pinned
# commit. U+2252 is the only meaningful character in this list.
missing = {
    0x2252, 0x3040, 0x3097, 0x3098, 0xFF00, 0xFFA0, 0xFFBF, 0xFFC0,
    0xFFC1, 0xFFC8, 0xFFC9, 0xFFD0, 0xFFD1, 0xFFD8, 0xFFD9, 0xFFDD,
    0xFFDE, 0xFFDF, 0xFFE7, 0xFFEF,
}
print(",".join(hex(cp) for cp in sorted(requested - missing)))
PY
)

npx -y lv_font_conv@1.5.3 --font "$TMP/noto.otf" --size 16 --bpp 4 \
    --format lvgl --lv-font-name muse_font_cjk_noto_16 --no-compress \
    -r "$CODEPOINTS" -o "$TMP/font.c"

{
    cat <<'EOF'
/*
 * Noto Sans JP Medium 2.004 from Noto Sans CJK
 * (https://github.com/notofonts/noto-cjk), a Japanese subset converted for
 * LVGL by gen_cjk_noto_jp_font.sh. It replaces the SDK's Noto Sans SC data
 * while keeping the muse_font_cjk_noto_16 symbol name.
 * © 2014-2021 Adobe (http://www.adobe.com/).
 * Licensed under the SIL Open Font License 1.1; see LICENSE-noto-cjk.txt.
 */

EOF
    sed -e 's|#include "lvgl/lvgl.h"|#include "lvgl.h"|' "$TMP/font.c"
} > "$OUT"

echo "wrote $OUT"
