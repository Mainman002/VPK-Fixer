#!/usr/bin/env bash
set -e

export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

INPUT_VPK="$1"
OUTPUT_DIR="$2"
DELETE_ORIGINAL="$3"  # optional: "1" to delete

if [ -z "$INPUT_VPK" ] || [ -z "$OUTPUT_DIR" ]; then
    echo "Usage: $0 <input.vpk> <output_dir> [delete_original=1]"
    exit 1
fi

if [ ! -f "$INPUT_VPK" ]; then
    echo "❌ Input VPK not found: $INPUT_VPK"
    exit 1
fi

# Check for ImageMagick (Legacy 'convert' or Modern 'magick')
if command -v magick >/dev/null 2>&1; then
    IM_CONVERT="magick"
    IM_IDENTIFY="magick identify"
elif command -v convert >/dev/null 2>&1; then
    IM_CONVERT="convert"
    IM_IDENTIFY="identify"
else
    echo "❌ ImageMagick not found (install with 'brew install imagemagick')"
    exit 1
fi

if ! command -v unzip >/dev/null 2>&1; then
    echo "❌ unzip not found"
    exit 1
fi

if ! command -v zip >/dev/null 2>&1; then
    echo "❌ zip not found"
    exit 1
fi

mkdir -p "$OUTPUT_DIR"

NAME="$(basename "$INPUT_VPK" .vpk)"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
OUTPUT_VPK="${OUTPUT_DIR}/${NAME}_fixed_${TIMESTAMP}.vpk"

WORKDIR="/tmp/vita_pipeline_$RANDOM"
EXTRACT_DIR="$WORKDIR/extracted"

echo "📦 Working dir: $WORKDIR"
mkdir -p "$EXTRACT_DIR"

echo "📦 Extracting VPK..."
unzip -q "$INPUT_VPK" -d "$EXTRACT_DIR"

if [ ! -f "$EXTRACT_DIR/eboot.bin" ]; then
    echo "❌ Invalid VPK: missing eboot.bin"
    exit 1
fi

if [ ! -d "$EXTRACT_DIR/sce_sys" ]; then
    echo "❌ Invalid VPK: missing sce_sys/"
    exit 1
fi

echo "🧹 Removing backup/junk files..."
find "$EXTRACT_DIR" -type f \( -name "*.bak" -o -name ".DS_Store" -o -name "Thumbs.db" -o -name "vita_release.zip" \) -delete
find "$EXTRACT_DIR" -type d -name "__MACOSX" -exec rm -rf {} + 2>/dev/null || true

needs_fix_png8() {
    local FILE="$1"
    local W="$2"
    local H="$3"

    if [ ! -f "$FILE" ]; then
        return 1
    fi

    local INFO
    INFO="$($IM_IDENTIFY -verbose "$FILE" 2>/dev/null | head -40 || true)"

    echo "$INFO" | grep -q "Geometry: ${W}x${H}" || return 0
    echo "$INFO" | grep -q "Class: PseudoClass" || return 0
    echo "$INFO" | grep -q "Type: Palette" || return 0
    echo "$INFO" | grep -q "Depth: 8-bit" || return 0

    return 1
}

fix_png8_palette() {
    local FILE="$1"
    local W="$2"
    local H="$3"

    if [ ! -f "$FILE" ]; then
        echo "⚠ Missing: $FILE"
        return
    fi

    $IM_CONVERT "$FILE" \
        -resize "${W}x${H}!" \
        -strip \
        -colors 256 \
        PNG8:"$FILE"

    if needs_fix_png8 "$FILE" "$W" "$H"; then
        echo "🖼 Fixing (PNG8 Palette ${W}x${H}): $FILE"
        magick "$FILE" \
            -resize "${W}x${H}!" \
            -strip \
            -colors 256 \
            PNG8:"$FILE"
    else
        echo "✅ OK: $FILE"
    fi
}

echo "🎯 Fixing Vita system PNGs..."

fix_png8_palette "$EXTRACT_DIR/sce_sys/icon0.png" 128 128
fix_png8_palette "$EXTRACT_DIR/sce_sys/pic0.png" 960 544
fix_png8_palette "$EXTRACT_DIR/sce_sys/livearea/contents/bg.png" 840 500
fix_png8_palette "$EXTRACT_DIR/sce_sys/livearea/contents/startup.png" 280 158

echo "📦 Repacking VPK..."

cd "$EXTRACT_DIR"
zip -qr "$OUTPUT_VPK" . -x "*.bak" -x "__MACOSX/*" -x ".DS_Store"

echo "✅ Done!"
echo "👉 Output: $OUTPUT_VPK"

cd /
rm -rf "$WORKDIR"

if [ "$DELETE_ORIGINAL" = "1" ]; then
    echo "🗑 Deleting original VPK..."
    rm -f "$INPUT_VPK"
    echo "Deleted: $INPUT_VPK"
fi

exit 0
