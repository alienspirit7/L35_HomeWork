# Video Processing Assignment

A comprehensive video processing toolkit for video compression analysis, motion vector visualization, and frame manipulation using **FFmpeg** and **Python/OpenCV**.

---

## Requirements

### ⚠️ System Dependencies (Install First!)

FFmpeg is required for Tasks 1 and 2. Install it before running the scripts:

**macOS (using Homebrew):**
```bash
brew install ffmpeg
```

**Linux (Debian/Ubuntu):**
```bash
sudo apt update && sudo apt install ffmpeg
```

**Verify installation:**
```bash
ffmpeg -version
ffprobe -version
```

### Python Dependencies
```bash
pip install -r requirements.txt
```

---

## Project Structure

```
L35_HomeWork/
├── README.md                  # This documentation
├── requirements.txt           # Python dependencies
├── video_metadata.sh          # Task 1: Metadata extraction (116 lines)
├── motion_vectors.sh          # Task 2: Motion vector visualization (64 lines)
├── moving_rectangle.py        # Task 3: Moving rectangle overlay (142 lines)
├── input/                     # Place input videos here
│   └── gemini_created_video_for_analysis.mp4
├── output/                    # All outputs are saved here
│   ├── *_video_report.txt     # Metadata reports
│   ├── *_video_report.json    # JSON metadata
│   ├── *_motion_vectors.mp4
│   ├── *_iframes_mv/          # Extracted frames with MVs
│   ├── opaque.mp4             # Task 3 output
│   └── transparent.mp4        # Task 3 output
└── screenshots/               # Example images for documentation
```

> **Note:** All scripts are kept under 150 lines for readability.

---

# Task 1: Video Statistics & Metadata Extraction

## Purpose
Extract comprehensive metadata and statistics from a video file, including GOP structure, frame types, codec information, and more.

## Usage
```bash
./video_metadata.sh input/<video_file>
```

## Example
```bash
./video_metadata.sh input/gemini_created_video_for_analysis.mp4
```

## Key FFmpeg Commands Used

### Complete Stream and Format Info (JSON)
```bash
ffprobe -v error -print_format json -show_format -show_streams input.mp4
```
This extracts all metadata in structured JSON format for programmatic processing.

### Basic Video Properties
```bash
ffprobe -v error -select_streams v:0 \
    -show_entries stream=width,height,r_frame_rate,codec_name,profile,pix_fmt,bit_rate \
    -of default=noprint_wrappers=1 input.mp4
```

### GOP Structure and Frame Types
```bash
ffprobe -v error -select_streams v:0 -show_frames \
    -show_entries frame=pict_type,pkt_size,key_frame \
    -of csv=p=0 input.mp4
```

### Scene Change Detection
```bash
ffmpeg -i input.mp4 -vf "select='gt(scene,0.3)',showinfo" -f null - 2>&1 | grep showinfo
```

---

## Output Files

Reports are saved to the `output/` folder:
- `output/<basename>_video_report.txt` - Human-readable report
- `output/<basename>_video_report.json` - Structured JSON

---

## Extracted Metadata Explained

Based on our analysis of `gemini_created_video_for_analysis.mp4`:

### 1. Basic Video Properties

| Property | Value | Meaning |
|----------|-------|---------|
| `codec_name` | h264 | Video codec (H.264/AVC) - most common web video codec |
| `profile` | High | H.264 profile - "High" offers best compression/quality ratio |
| `width` | 1280 | Horizontal resolution in pixels |
| `height` | 720 | Vertical resolution in pixels (720p HD) |
| `pix_fmt` | yuv420p | Pixel format - YUV color space with 4:2:0 chroma subsampling |
| `r_frame_rate` | 24/1 | Frame rate - 24 frames per second |
| `duration` | 22.0 | Video length in seconds |
| `bit_rate` | 7,475,711 | ~7.5 Mbps - data rate of video stream |
| `nb_frames` | 528 | Total number of frames (24 fps × 22 sec) |

### 2. Container & Format Information

| Property | Value | Meaning |
|----------|-------|---------|
| `format_name` | mov,mp4 | Container format - MP4/QuickTime |
| `nb_streams` | 2 | Number of streams (1 video + 1 audio) |
| `size` | 20,922,137 | File size in bytes (~20 MB) |
| `bit_rate` | 7,608,049 | ~7.6 Mbps - total bitrate including audio |

### 3. Color Information

| Property | Value | Meaning |
|----------|-------|---------|
| `bits_per_raw_sample` | 8 | 8-bit color depth (256 levels per channel) |
| `color_range` | unknown | Color range not specified (likely limited/TV range) |
| `chroma_location` | center | Location of chroma samples relative to luma |

### 4. Audio Stream Information

| Property | Value | Meaning |
|----------|-------|---------|
| `codec_name` | aac | Audio codec - Advanced Audio Coding |
| `sample_rate` | 48000 | 48 kHz - CD-quality audio sampling |
| `channels` | 2 | Stereo audio |
| `channel_layout` | stereo | Left/Right channel configuration |
| `bit_rate` | 128,088 | ~128 kbps audio bitrate |

### 5. GOP (Group of Pictures) Analysis

The GOP structure determines how frames are encoded:

| Frame Type | Description | Count (Sample Video) |
|------------|-------------|---------------------|
| **I-frame** (Intra) | Complete image, no dependencies. Acts as keyframe. | 8 |
| **P-frame** (Predicted) | Encoded as differences from previous frame | 520 |
| **B-frame** (Bidirectional) | Encoded using both past and future frames | 0 |

**GOP Pattern (first 30 frames):** `I P P P P P P P P P P P P P P P P P P P P P P P P P P P P P`

> [!NOTE]
> This video uses only I and P frames (no B-frames), which is common for low-latency encoding.

---

# Task 2: Motion Vector Visualization

## Purpose
Generate visual representations of motion vectors showing how the video encoder tracks movement between frames.

## Usage
```bash
./motion_vectors.sh input/<video_file> [output_video]
```

## Example
```bash
./motion_vectors.sh input/gemini_created_video_for_analysis.mp4
```

## Key FFmpeg Command

```bash
ffmpeg -flags2 +export_mvs -i input.mp4 \
    -vf "codecview=mv=pf+bf+bb" \
    -c:v libx264 -preset medium -crf 18 \
    output_mvs.mp4
```

### Command Breakdown:

| Flag/Filter | Purpose |
|-------------|---------|
| `-flags2 +export_mvs` | Instructs decoder to export motion vectors during decoding |
| `codecview=mv=pf+bf+bb` | Draws motion vectors on the video |
| `pf` | Forward motion vectors from **P-frames** (green arrows) |
| `bf` | Forward motion vectors from **B-frames** (blue arrows) |
| `bb` | Backward motion vectors from **B-frames** (red arrows) |

### Extracting Specific Frame Types
```bash
# Extract P-frames with motion vectors as images
ffmpeg -flags2 +export_mvs -i input.mp4 \
    -vf "codecview=mv=pf+bf+bb,select='eq(pict_type,P)'" \
    -vsync vfr output/pframe_%04d.png
```

---

## How Motion Vectors Work

Motion vectors (MVs) represent the **displacement** between a macroblock in the current frame and its matching reference block in a previous or future frame.

- **Arrows show direction**: Where the encoder found matching pixels
- **Arrow length**: Distance of the displacement
- **Clusters of arrows**: Indicate moving objects

### Motion Vector Color Legend

| Color | Type | Source Frame |
|-------|------|--------------|
| 🟢 Green | Forward MVs | P-frames |
| 🔵 Blue | Forward MVs | B-frames |
| 🔴 Red | Backward MVs | B-frames |

> [!NOTE]
> **Our sample video only shows green arrows** because it was encoded without B-frames (`has_b_frames: 0`). 
> Videos encoded with B-frames would show all three colors.
> 
> From the extraction output:
> - I-frames: 8
> - P-frames: 520 (with green MVs)
> - B-frames: 0 (no blue/red MVs)

---

## Motion Vector Examples

### Frame 50 - Motion Vectors
![Motion vectors at frame 50](screenshots/pframe_mv_0050.png)

### Frame 275 - Motion Vectors  
![Motion vectors at frame 275](screenshots/pframe_mv_0275.png)

The arrows indicate the "flow" of movement. Objects moving in a scene will have clusters of arrows pointing in the same direction, representing where the encoder found pixel matches from reference frames.

---

## Output Files

All outputs saved to `output/` folder:
- `output/<basename>_motion_vectors.mp4` - Full video with MV overlay
- `output/<basename>_iframes_mv/` folder containing:
  - `iframe_*.png` - Extracted I-frames (keyframes)
  - `pframe_mv_*.png` - P-frames with motion vectors
  - `bframe_mv_*.png` - B-frames with motion vectors

---

# Task 3: The Moving Rectangle

## Purpose
Demonstrate video decompression, pixel-level editing, and recompression by programmatically inserting a moving rectangle into a video.

## Usage
```bash
python moving_rectangle.py --input <video> --output <video> --mode <opaque|additive>
```

## Examples
```bash
# Opaque mode (solid rectangle)
python moving_rectangle.py -i input/gemini_created_video_for_analysis.mp4 -o output/opaque.mp4 -m opaque

# Additive mode (semi-transparent "milky glass" effect)
python moving_rectangle.py -i input/gemini_created_video_for_analysis.mp4 -o output/transparent.mp4 -m additive --add-value 80
```

---

## The Three-Step Process

### Step 1: Decompress (Extract Frames)

```python
# Open video and read frames one by one
cap = cv2.VideoCapture(input_video)
while True:
    ret, frame = cap.read()  # Decompress each frame
    if not ret:
        break
    # frame is now a numpy array of shape (height, width, 3) - BGR format
```

OpenCV's `VideoCapture` handles the decoding of compressed video (H.264) into raw pixel data.

---

### Step 2: Edit (Apply Rectangle Overlay)

#### Mode 1: Opaque (Solid Overlay)

```python
def apply_opaque_rectangle(self, frame, x, y):
    """Completely overwrites background pixels with solid color."""
    result = frame.copy()
    
    # Draw filled rectangle using OpenCV
    # thickness=-1 means filled (not just border)
    cv2.rectangle(
        result,
        (x, y),                                    # Top-left corner
        (x + self.rect_width, y + self.rect_height),  # Bottom-right corner
        (0, 165, 255),                             # Orange color (BGR format)
        thickness=-1                               # Filled rectangle
    )
    return result
```

#### Mode 2: Additive (Semi-Transparent "Milky Glass")

```python
def apply_additive_rectangle(self, frame, x, y):
    """Adds values to existing pixels for transparency effect."""
    result = frame.copy()
    
    # Define the region of interest (ROI)
    y1, y2 = max(0, y), min(frame.shape[0], y + self.rect_height)
    x1, x2 = max(0, x), min(frame.shape[1], x + self.rect_width)
    
    # Extract ROI and convert to int16 to prevent overflow
    roi = result[y1:y2, x1:x2]
    roi_int = roi.astype(np.int16)
    
    # Add value to ALL color channels (B, G, R)
    roi_int[:, :, :] += self.add_value  # e.g., +50 or +80
    
    # Clip to valid range [0, 255] and convert back to uint8
    roi_clipped = np.clip(roi_int, 0, 255).astype(np.uint8)
    
    # Put modified ROI back
    result[y1:y2, x1:x2] = roi_clipped
    return result
```

**Key Points for RGB Handling:**
- OpenCV uses **BGR** format (Blue, Green, Red)
- Must convert to `int16` before addition to prevent overflow
- Use `np.clip(0, 255)` to ensure valid pixel values
- All three channels are modified equally for a "white/milky" effect

---

### Step 3: Recompress (Write Output Video)

```python
# Create video writer with codec
fourcc = cv2.VideoWriter_fourcc(*'mp4v')  # MP4 codec
out = cv2.VideoWriter(output_video, fourcc, fps, (width, height))

# Write each processed frame
out.write(processed_frame)  # Recompress frame

# After all frames, add audio using FFmpeg
subprocess.run([
    'ffmpeg', '-y', '-i', temp_video, '-i', input_video,
    '-c:v', 'copy', '-c:a', 'aac',
    '-map', '0:v:0', '-map', '1:a:0',
    '-shortest', output_video
])
```

**Note:** OpenCV cannot handle audio, so we use FFmpeg to copy the original audio track to the output.

---

## Rectangle Movement Logic

The rectangle moves diagonally and bounces off frame edges:

```python
def update_position(self, frame_width, frame_height):
    # Move by velocity
    self.rect_x += self.velocity_x  # e.g., +5 pixels/frame
    self.rect_y += self.velocity_y  # e.g., +3 pixels/frame
    
    # Bounce off edges
    if self.rect_x + self.rect_width >= frame_width or self.rect_x <= 0:
        self.velocity_x = -self.velocity_x
    if self.rect_y + self.rect_height >= frame_height or self.rect_y <= 0:
        self.velocity_y = -self.velocity_y
```

---

## Additional Options

| Option | Default | Description |
|--------|---------|-------------|
| `--rect-width` | 100 | Rectangle width in pixels |
| `--rect-height` | 80 | Rectangle height in pixels |
| `--add-value` | 50 | Value to add per channel in additive mode |
| `--speed-x` | 5 | Horizontal movement (pixels/frame) |
| `--speed-y` | 3 | Vertical movement (pixels/frame) |

---

## Output Examples

### Opaque Mode
Solid orange rectangle that completely covers the original content:

![Opaque rectangle example](screenshots/opaque_frame.png)

### Additive (Transparent) Mode
Semi-transparent "milky glass" effect where original content is visible:

![Transparent rectangle example](screenshots/transparent_frame.png)

---

## Quick Start

```bash
# 1. Install FFmpeg
brew install ffmpeg  # macOS

# 2. Set up Python environment
python -m venv venv
source venv/bin/activate
pip install -r requirements.txt

# 3. Place your video in input/
mv your_video.mp4 input/

# 4. Run all tasks
./video_metadata.sh input/your_video.mp4
./motion_vectors.sh input/your_video.mp4
python moving_rectangle.py -i input/your_video.mp4 -o output/opaque.mp4 -m opaque
python moving_rectangle.py -i input/your_video.mp4 -o output/transparent.mp4 -m additive

# 5. Check output folder
ls output/
```
