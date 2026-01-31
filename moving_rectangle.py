#!/usr/bin/env python3
"""
Moving Rectangle Video Processor - Decompresses video, adds moving rectangle, recompresses.
Usage: python moving_rectangle.py -i <input> -o <output> -m <opaque|additive>
"""
import argparse, os, sys, subprocess, shutil
import cv2
import numpy as np

class MovingRectangle:
    """Processes video frames to add a moving rectangle overlay."""
    
    def __init__(self, input_video, output_video, mode='opaque'):
        self.input_video, self.output_video, self.mode = input_video, output_video, mode.lower()
        if self.mode not in ['opaque', 'additive']:
            raise ValueError(f"Invalid mode '{mode}'. Use 'opaque' or 'additive'.")
        # Rectangle properties
        self.rect_width, self.rect_height = 100, 80
        self.rect_color = (0, 165, 255)  # Orange (BGR)
        self.add_value = 50
        self.velocity_x, self.velocity_y = 5, 3
        self.rect_x, self.rect_y = 50, 50
        
    def apply_opaque(self, frame, x, y):
        """Solid rectangle that overwrites pixels."""
        result = frame.copy()
        cv2.rectangle(result, (x, y), (x + self.rect_width, y + self.rect_height), 
                      self.rect_color, thickness=-1)
        return result
    
    def apply_additive(self, frame, x, y):
        """Semi-transparent 'milky glass' effect - adds to pixel values."""
        result = frame.copy()
        y1, y2 = max(0, y), min(frame.shape[0], y + self.rect_height)
        x1, x2 = max(0, x), min(frame.shape[1], x + self.rect_width)
        # Add value to RGB channels with clipping to prevent overflow
        roi = result[y1:y2, x1:x2].astype(np.int16)
        roi[:, :, :] += self.add_value
        result[y1:y2, x1:x2] = np.clip(roi, 0, 255).astype(np.uint8)
        cv2.rectangle(result, (x, y), (x + self.rect_width, y + self.rect_height), 
                      (255, 255, 255), thickness=2)
        return result
    
    def update_position(self, w, h):
        """Move rectangle diagonally, bouncing off edges."""
        self.rect_x += self.velocity_x
        self.rect_y += self.velocity_y
        if self.rect_x + self.rect_width >= w or self.rect_x <= 0:
            self.velocity_x = -self.velocity_x
            self.rect_x = max(0, min(self.rect_x, w - self.rect_width))
        if self.rect_y + self.rect_height >= h or self.rect_y <= 0:
            self.velocity_y = -self.velocity_y
            self.rect_y = max(0, min(self.rect_y, h - self.rect_height))
    
    def process(self):
        """Main processing: decompress → edit → recompress."""
        cap = cv2.VideoCapture(self.input_video)
        if not cap.isOpened():
            print(f"Error: Could not open '{self.input_video}'"); sys.exit(1)
        
        # Ensure output directory exists
        out_dir = os.path.dirname(self.output_video)
        if out_dir and not os.path.exists(out_dir):
            os.makedirs(out_dir)
        
        w, h = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH)), int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
        fps, total = cap.get(cv2.CAP_PROP_FPS), int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
        
        print(f"{'='*50}\nMoving Rectangle Processor\n{'='*50}")
        print(f"Input: {self.input_video}\nOutput: {self.output_video}\nMode: {self.mode}")
        print(f"Resolution: {w}x{h}, FPS: {fps}, Frames: {total}\n{'='*50}\n")
        
        fourcc = cv2.VideoWriter_fourcc(*'mp4v')
        out = cv2.VideoWriter(self.output_video, fourcc, fps, (w, h))
        
        frame_count = 0
        while True:
            ret, frame = cap.read()
            if not ret: break
            frame_count += 1
            # Apply rectangle based on mode
            processed = self.apply_opaque(frame, self.rect_x, self.rect_y) if self.mode == 'opaque' \
                       else self.apply_additive(frame, self.rect_x, self.rect_y)
            out.write(processed)
            self.update_position(w, h)
            if frame_count % 30 == 0:
                print(f"\rProcessed: {frame_count}/{total} ({100*frame_count/total:.1f}%)", end="")
        
        print(f"\rProcessed: {frame_count}/{total} (100.0%)")
        cap.release(); out.release()
        self._add_audio()
        print(f"\n{'='*50}\nComplete! Output: {self.output_video}\n{'='*50}\n")
    
    def _add_audio(self):
        """Copy audio from original video using FFmpeg."""
        if not shutil.which('ffmpeg'): 
            print("\nNote: FFmpeg not found, no audio."); return
        try:
            result = subprocess.run(['ffprobe', '-v', 'error', '-select_streams', 'a:0',
                '-show_entries', 'stream=codec_type', '-of', 'csv=p=0', self.input_video],
                capture_output=True, text=True)
            if 'audio' not in result.stdout: 
                print("\nNote: No audio in source."); return
        except: return
        
        print("\nAdding audio...")
        temp = self.output_video + ".temp.mp4"
        os.rename(self.output_video, temp)
        try:
            subprocess.run(['ffmpeg', '-y', '-i', temp, '-i', self.input_video,
                '-c:v', 'copy', '-c:a', 'aac', '-map', '0:v:0', '-map', '1:a:0',
                '-shortest', self.output_video], capture_output=True, check=True)
            print("✓ Audio added!")
        except Exception as e:
            print(f"Warning: Audio failed: {e}")
            os.rename(temp, self.output_video)
        finally:
            if os.path.exists(temp): os.remove(temp)

def main():
    parser = argparse.ArgumentParser(description="Add moving rectangle overlay to video.")
    parser.add_argument('-i', '--input', required=True, help='Input video path')
    parser.add_argument('-o', '--output', required=True, help='Output video path')
    parser.add_argument('-m', '--mode', choices=['opaque', 'additive'], default='opaque',
                        help='opaque (solid) or additive (semi-transparent)')
    parser.add_argument('--rect-width', type=int, default=100)
    parser.add_argument('--rect-height', type=int, default=80)
    parser.add_argument('--add-value', type=int, default=50)
    parser.add_argument('--speed-x', type=int, default=5)
    parser.add_argument('--speed-y', type=int, default=3)
    args = parser.parse_args()
    
    if not os.path.isfile(args.input):
        print(f"Error: '{args.input}' not found!"); sys.exit(1)
    
    proc = MovingRectangle(args.input, args.output, args.mode)
    proc.rect_width, proc.rect_height = args.rect_width, args.rect_height
    proc.add_value, proc.velocity_x, proc.velocity_y = args.add_value, args.speed_x, args.speed_y
    proc.process()

if __name__ == '__main__':
    main()
