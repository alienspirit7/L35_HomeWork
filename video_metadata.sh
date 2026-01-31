#!/bin/bash
# Video Metadata Extraction - extracts comprehensive stats using FFprobe
# Usage: ./video_metadata.sh <input_video>
set -e

[ -z "$1" ] && { echo "Usage: $0 <input_video>"; exit 1; }

INPUT="$1"
BASE=$(basename "$INPUT" | sed 's/\.[^.]*$//')
OUT_DIR="output"
REPORT="${OUT_DIR}/${BASE}_video_report.txt"
JSON="${OUT_DIR}/${BASE}_video_report.json"

mkdir -p "$OUT_DIR"
[ ! -f "$INPUT" ] && { echo "Error: '$INPUT' not found!"; exit 1; }
command -v ffprobe &>/dev/null || { echo "Error: FFprobe not installed."; exit 1; }

echo "=============================================="
echo "Video Metadata Extraction"
echo "=============================================="
echo "Input: $INPUT"
echo "Output: $REPORT, $JSON"
echo "=============================================="

# Start report
{
echo "VIDEO METADATA REPORT"
echo "Generated: $(date)"
echo "Input: $INPUT"; echo
} > "$REPORT"

# 1. Basic Properties
echo "Extracting basic properties..."
echo "=== BASIC VIDEO PROPERTIES ===" >> "$REPORT"
INFO=$(ffprobe -v error -select_streams v:0 \
    -show_entries stream=codec_name,profile,width,height,pix_fmt,r_frame_rate,duration,bit_rate,nb_frames \
    -of default=noprint_wrappers=1 "$INPUT" 2>/dev/null)
echo "$INFO" >> "$REPORT"; echo >> "$REPORT"

WIDTH=$(echo "$INFO" | grep "width=" | cut -d= -f2)
HEIGHT=$(echo "$INFO" | grep "height=" | cut -d= -f2)
FPS=$(echo "$INFO" | grep "r_frame_rate=" | cut -d= -f2)
CODEC=$(echo "$INFO" | grep "codec_name=" | cut -d= -f2)
PROFILE=$(echo "$INFO" | grep "profile=" | cut -d= -f2)
echo "  Resolution: ${WIDTH}x${HEIGHT} | FPS: $FPS | Codec: $CODEC ($PROFILE)"

# 2. Container Info
echo "Extracting container info..."
echo "=== CONTAINER INFO ===" >> "$REPORT"
ffprobe -v error -show_entries format=format_name,duration,size,bit_rate,nb_streams \
    -of default=noprint_wrappers=1 "$INPUT" >> "$REPORT" 2>/dev/null
echo >> "$REPORT"

# 3. Color Info
echo "Extracting color info..."
echo "=== COLOR INFO ===" >> "$REPORT"
ffprobe -v error -select_streams v:0 \
    -show_entries stream=color_space,color_primaries,color_transfer,color_range,bits_per_raw_sample \
    -of default=noprint_wrappers=1 "$INPUT" >> "$REPORT" 2>/dev/null
echo >> "$REPORT"

# 4. GOP/Frame Analysis
echo "Analyzing frames..."
echo "=== FRAME ANALYSIS ===" >> "$REPORT"
FRAMES=$(ffprobe -v error -select_streams v:0 -show_frames \
    -show_entries frame=pict_type -of csv=p=0 "$INPUT" 2>/dev/null)
I_COUNT=$(echo "$FRAMES" | grep -c "^I" 2>/dev/null || true)
P_COUNT=$(echo "$FRAMES" | grep -c "^P" 2>/dev/null || true)  
B_COUNT=$(echo "$FRAMES" | grep -c "^B" 2>/dev/null || true)
[ -z "$I_COUNT" ] && I_COUNT=0
[ -z "$P_COUNT" ] && P_COUNT=0
[ -z "$B_COUNT" ] && B_COUNT=0
echo "I-frames: $I_COUNT | P-frames: $P_COUNT | B-frames: $B_COUNT" >> "$REPORT"
echo "GOP (first 30): $(echo "$FRAMES" | head -30 | tr '\n' ' ')" >> "$REPORT"
echo >> "$REPORT"
echo "  I-frames: $I_COUNT | P-frames: $P_COUNT | B-frames: $B_COUNT"

# 5. Audio Info
echo "Extracting audio info..."
echo "=== AUDIO INFO ===" >> "$REPORT"
ffprobe -v error -select_streams a:0 \
    -show_entries stream=codec_name,sample_rate,channels,channel_layout,bit_rate \
    -of default=noprint_wrappers=1 "$INPUT" >> "$REPORT" 2>/dev/null || echo "No audio" >> "$REPORT"
echo >> "$REPORT"

# 6. All Streams
echo "=== STREAMS ===" >> "$REPORT"
STREAM_COUNT=$(ffprobe -v error -show_entries format=nb_streams -of default=noprint_wrappers=1:nokey=1 "$INPUT" 2>/dev/null)
for i in $(seq 0 $((STREAM_COUNT - 1))); do
    ffprobe -v error -select_streams "$i" \
        -show_entries stream=index,codec_type,codec_name \
        -of default=noprint_wrappers=1 "$INPUT" >> "$REPORT" 2>/dev/null
    echo >> "$REPORT"
done

# 7. JSON Report
echo "Generating JSON..."
ffprobe -v error -print_format json -show_format -show_streams "$INPUT" > "$JSON" 2>/dev/null

# 8. Scene Changes
echo "Detecting scenes..."
echo "=== SCENE CHANGES ===" >> "$REPORT"
ffmpeg -ss 0 -t 30 -i "$INPUT" -vf "select='gt(scene,0.3)',showinfo" -f null - 2>&1 | \
    grep "showinfo" | head -10 >> "$REPORT" || echo "None detected" >> "$REPORT"

# Summary
{
echo; echo "=== SUMMARY ==="
echo "Resolution: ${WIDTH}x${HEIGHT} | FPS: $FPS"
echo "Codec: $CODEC ($PROFILE)"
echo "I: $I_COUNT | P: $P_COUNT | B: $B_COUNT"
} >> "$REPORT"

echo; echo "=============================================="
echo "Complete!"
echo "=============================================="
echo "TXT: $REPORT"
echo "JSON: $JSON"
echo
