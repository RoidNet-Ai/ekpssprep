#!/usr/bin/env python3
"""Cut over-long static holds out of the screen recording.

The external idb driver has seconds of latency per command, so the raw
walk contains many 5-13s frozen stretches (AX checkpoints, tap
round-trips). A person does not stare that long. This keeps every
motion segment untouched and caps each frozen stretch at a varied
2.3-3.6s reading hold, preserving natural pacing and order.

Usage: freeze_trim.py <input> <output> [start_sec] [end_sec]
"""
import re
import subprocess
import sys

inp, out = sys.argv[1], sys.argv[2]
start = float(sys.argv[3]) if len(sys.argv) > 3 else 0.0
end = float(sys.argv[4]) if len(sys.argv) > 4 else None

# Normalize to constant frame rate first (recordVideo output is sparse
# VFR; trim segment durations are wrong on it).
cfr = out + ".cfr.mp4"
subprocess.run(
    ["ffmpeg", "-y", "-v", "error", "-ss", str(start), "-t",
     str((end - start) if end else 99999), "-i", inp,
     "-vf", "fps=30,scale=720:-2", "-c:v", "libx264", "-preset",
     "veryfast", "-crf", "20", "-an", cfr], check=True)
inp, start, end = cfr, 0.0, None

probe = subprocess.run(
    ["ffprobe", "-v", "error", "-show_entries", "format=duration",
     "-of", "csv=p=0", inp], capture_output=True, text=True)
duration = float(probe.stdout.strip())
if end is None or end > duration:
    end = duration

det = subprocess.run(
    ["ffmpeg", "-ss", str(start), "-t", str(end - start), "-i", inp,
     "-vf", "freezedetect=n=-50dB:d=2", "-map", "0:v", "-f", "null", "-"],
    capture_output=True, text=True)
freezes = []
cur = None
for line in det.stderr.splitlines():
    m = re.search(r"freeze_start: ([\d.]+)", line)
    if m:
        cur = float(m.group(1))
    m = re.search(r"freeze_end: ([\d.]+)", line)
    if m and cur is not None:
        freezes.append((cur, float(m.group(1))))
        cur = None
if cur is not None:
    freezes.append((cur, end - start))
print("freezes:", [(round(a, 1), round(b, 1)) for a, b in freezes])

# Build keep segments (relative to start): cap long freezes.
keeps = []
pos = 0.0
total = end - start
for i, (a, b) in enumerate(freezes):
    if a > pos:
        keeps.append((pos, a))
    keep_hold = 2.0 + (i % 4) * 0.35  # 2.0 / 2.35 / 2.7 / 3.05 varied
    if b - a > keep_hold:
        keeps.append((a, a + keep_hold))
        pos = b
    else:
        keeps.append((a, b))
        pos = b
if pos < total:
    keeps.append((pos, total))
# Merge adjacent and drop slivers.
merged = []
for a, b in keeps:
    if b - a < 0.12:
        continue
    if merged and a - merged[-1][1] < 0.05:
        merged[-1] = (merged[-1][0], b)
    else:
        merged.append((a, b))
print("keep segments:", len(merged),
      "kept sec:", round(sum(b - a for a, b in merged), 1),
      "of", round(total, 1))

parts = []
labels = []
for i, (a, b) in enumerate(merged):
    parts.append(
        f"[0:v]trim=start={a:.3f}:end={b:.3f},"
        f"setpts=PTS-STARTPTS,scale=720:-2,fps=30[v{i}]")
    labels.append(f"[v{i}]")
fc = ";".join(parts) + ";" + "".join(labels) + \
    f"concat=n={len(merged)}:v=1:a=0[outv]"
subprocess.run(
    ["ffmpeg", "-y", "-ss", str(start), "-t", str(end-start), "-i", inp, "-filter_complex", fc, "-map", "[outv]",
     "-c:v", "libx264", "-preset", "medium", "-crf", "23",
     "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-an", out],
    check=True)
print("wrote", out)
