#!/usr/bin/env python3
"""Assemble a tutorial/demo video from a JSON spec using the scripts in this folder.

Spec (JSON):
{
  "output": "out/guide.mp4",            # required
  "size": "1280x720", "fps": 30,         # optional
  "crf": 23,                              # optional final CRF
  "title":  {"text": "...", "subtitle": "...", "duration": 3},     # optional
  "outro":  {"text": "...", "subtitle": "...", "duration": 4},     # optional
  "step_numbering": true,                 # prefix captions with "Step N: "
  "burn_captions": true,                  # draw each step caption on its clip
  "normalize_audio": true,                # loudnorm the final video
  "clips": [
    {"file": "a.mp4", "trim": {"start": 1.0, "end": 6.0},
     "caption": "Open the settings page",
     "highlight": {"box": "100:200:300:80", "start": 1, "end": 4},   # times relative to the trimmed clip
     "mute": false}
  ]
}
Relative paths in the spec resolve against the spec file's folder.
Also writes <output>.srt (step captions with cumulative timings) and <output>.jpg (thumbnail).
Usage: build_video.py SPEC.json [--workdir DIR] [--dry-run] [--keep-work]
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))


def sh(name):
    return os.path.join(HERE, name)


def fmt_ts(t):
    ms = int(round(t * 1000))
    h, ms = divmod(ms, 3600000)
    m, ms = divmod(ms, 60000)
    s, ms = divmod(ms, 1000)
    return f"{h:02d}:{m:02d}:{s:02d},{ms:03d}"


def probe_duration(path):
    try:
        out = subprocess.run(
            ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path],
            capture_output=True, text=True, check=True).stdout.strip()
        return float(out)
    except (subprocess.CalledProcessError, ValueError, FileNotFoundError):
        return None


def main():
    ap = argparse.ArgumentParser(description="Assemble a video from a JSON spec.")
    ap.add_argument("spec")
    ap.add_argument("--workdir")
    ap.add_argument("--dry-run", action="store_true", help="print the commands without running them")
    ap.add_argument("--keep-work", action="store_true", help="keep intermediate files")
    a = ap.parse_args()

    with open(a.spec, encoding="utf-8") as f:
        spec = json.load(f)
    base = os.path.dirname(os.path.abspath(a.spec))

    def rel(p):
        return p if os.path.isabs(p) else os.path.join(base, p)

    if "output" not in spec or not spec.get("clips"):
        sys.exit("error: spec needs 'output' and a non-empty 'clips' list")
    out = rel(spec["output"])
    size = spec.get("size", "1280x720")
    fps = str(spec.get("fps", 30))
    work = a.workdir or tempfile.mkdtemp(prefix="qa-video-")
    os.makedirs(work, exist_ok=True)
    dry = ["--dry-run"] if a.dry_run else []
    env = dict(os.environ, QA_VIDEO_FPS=fps)
    if "crf" in spec:
        env["QA_VIDEO_CRF"] = str(spec["crf"])

    def call(script, *args):
        cmd = [sh(script), *args, *dry]
        print("+", script, " ".join(args))
        subprocess.run(cmd, check=True, env=env)

    w, h = size.split("x")
    parts, srt, t = [], [], 0.0
    n = 0

    def add_card(kind):
        nonlocal t
        c = spec.get(kind)
        if not c:
            return
        path = os.path.join(work, f"{kind}.mp4")
        dur = c.get("duration", 3 if kind == "title" else 4)
        script = "title_card.sh" if kind == "title" else "outro_card.sh"
        extra = []
        if c.get("subtitle"):
            extra += ["--subtitle", c["subtitle"]]
        if c.get("text"):
            extra += ["--text", c["text"]]
        call(script, "-o", path, "--duration", str(dur), "--size", size, "--fps", fps, *extra)
        parts.append(path)
        t += float(dur)

    add_card("title")
    for i, clip in enumerate(spec["clips"], 1):
        src = rel(clip["file"])
        cur = src
        tr = clip.get("trim")
        if tr:
            nxt = os.path.join(work, f"c{i}_trim.mp4")
            args = ["-i", cur, "-o", nxt, "--start", str(tr.get("start", 0))]
            if "end" in tr:
                args += ["--end", str(tr["end"])]
            call("trim.sh", *args)
            cur = nxt
        nxt = os.path.join(work, f"c{i}_scaled.mp4")
        call("scale.sh", "-i", cur, "-o", nxt, "--width", w, "--height", h, "--fps", fps)
        cur = nxt
        if clip.get("mute"):
            nxt = os.path.join(work, f"c{i}_mute.mp4")
            call("remove_audio.sh", "-i", cur, "-o", nxt)
            cur = nxt
        hl = clip.get("highlight")
        if hl:
            nxt = os.path.join(work, f"c{i}_hl.mp4")
            call("highlight_box.sh", "-i", cur, "-o", nxt, "--box", hl["box"],
                 "--start", str(hl["start"]), "--end", str(hl["end"]), "--color", hl.get("color", "red"))
            cur = nxt
        cap = clip.get("caption")
        if cap:
            n += 1
            label = f"Step {n}: {cap}" if spec.get("step_numbering") else cap
            if spec.get("burn_captions", True):
                nxt = os.path.join(work, f"c{i}_cap.mp4")
                call("add_captions.sh", "-i", cur, "-o", nxt, "--text", label)
                cur = nxt
        dur = None if a.dry_run and not os.path.exists(cur) else probe_duration(cur)
        if dur is None:
            dur = 0.0
            if not a.dry_run:
                sys.exit(f"error: cannot read duration of {cur}")
        if cap:
            srt.append((t, t + dur, label))
        t += dur
        parts.append(cur)
    add_card("outro")

    joined = os.path.join(work, "joined.mp4")
    call("concat.sh", "-o", joined, "--size", size, "--fps", fps, *parts)
    final_in = joined
    if spec.get("normalize_audio"):
        norm = os.path.join(work, "normalized.mp4")
        call("normalize_audio.sh", "-i", joined, "-o", norm)
        final_in = norm
    os.makedirs(os.path.dirname(out) or ".", exist_ok=True) if not a.dry_run else None
    call("compress.sh", "-i", final_in, "-o", out)

    if srt and not a.dry_run:
        with open(os.path.splitext(out)[0] + ".srt", "w", encoding="utf-8") as f:
            for k, (s, e, text) in enumerate(srt, 1):
                f.write(f"{k}\n{fmt_ts(s)} --> {fmt_ts(e)}\n{text}\n\n")
    if not a.dry_run:
        call("thumbnail.sh", "-i", out, "-o", os.path.splitext(out)[0] + ".jpg", "--at", "1")
    if not a.keep_work and not a.workdir and not a.dry_run:
        shutil.rmtree(work, ignore_errors=True)
    print(f"done: {out}" if not a.dry_run else "dry-run complete")


if __name__ == "__main__":
    main()
