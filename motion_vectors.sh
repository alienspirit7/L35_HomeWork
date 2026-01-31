#!/bin/bash
# Motion Vector Visualization - generates MV overlay video and extracts frames
# Usage: ./motion_vectors.sh <input_video> [output_video]
set -e

[ -z "$1" ] && { echo "Usage: $0 <input_video> [output_video]"; exit 1; }

INPUT="$1"
BASE=$(basename "$INPUT" | sed 's/\.[^.]*$//')
OUT_DIR="output"
OUTPUT="${2:-${OUT_DIR}/${BASE}_motion_vectors.mp4}"
FRAMES="${OUT_DIR}/${BASE}_iframes_mv"

mkdir -p "$OUT_DIR"
[ ! -f "$INPUT" ] && { echo "Error: '$INPUT' not found!"; exit 1; }
command -v ffmpeg &>/dev/null || { echo "Error: FFmpeg not installed."; exit 1; }

echo "=============================================="
echo "Motion Vector Visualization"
echo "=============================================="
echo "Input: $INPUT"
echo "Output: $OUTPUT"
echo "Frames: $FRAMES/"
echo "=============================================="; echo

# Part 1: Generate video with motion vectors
echo "[1/2] Generating video with motion vectors..."
ffmpeg -y -flags2 +export_mvs -i "$INPUT" \
    -vf "codecview=mv=pf+bf+bb" \
    -c:v libx264 -preset medium -crf 18 -c:a copy "$OUTPUT"
echo "✓ Video saved: $OUTPUT"; echo

# Part 2: Extract frames with motion vectors
echo "[2/2] Extracting frames..."
mkdir -p "$FRAMES"

echo "Extracting I-frames..."
ffmpeg -y -i "$INPUT" -vf "select='eq(pict_type,I)'" -vsync vfr "${FRAMES}/iframe_%04d.png" 2>/dev/null
I_COUNT=$(ls -1 "${FRAMES}"/iframe_*.png 2>/dev/null | wc -l | tr -d ' ')
echo "✓ I-frames: $I_COUNT"

echo "Extracting P-frames with MVs..."
ffmpeg -y -flags2 +export_mvs -i "$INPUT" \
    -vf "codecview=mv=pf+bf+bb,select='eq(pict_type,P)'" -vsync vfr "${FRAMES}/pframe_mv_%04d.png" 2>/dev/null
P_COUNT=$(ls -1 "${FRAMES}"/pframe_mv_*.png 2>/dev/null | wc -l | tr -d ' ')
echo "✓ P-frames with MVs: $P_COUNT"

echo "Extracting B-frames with MVs..."
ffmpeg -y -flags2 +export_mvs -i "$INPUT" \
    -vf "codecview=mv=pf+bf+bb,select='eq(pict_type,B)'" -vsync vfr "${FRAMES}/bframe_mv_%04d.png" 2>/dev/null
B_COUNT=$(ls -1 "${FRAMES}"/bframe_mv_*.png 2>/dev/null | wc -l | tr -d ' ')
echo "✓ B-frames with MVs: $B_COUNT"

echo; echo "=============================================="
echo "Complete!"
echo "=============================================="
echo "Video: $OUTPUT"
echo "I-frames: $I_COUNT | P-frames: $P_COUNT | B-frames: $B_COUNT"
echo
echo "Motion Vector Colors:"
echo "  Green = P-frame forward MVs"
echo "  Blue  = B-frame forward MVs"
echo "  Red   = B-frame backward MVs"
echo
