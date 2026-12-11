# Demo recording

Skill: `.claude/skills/demo-recording/SKILL.md`. Agent: `demo-video`. Templates: `templates/video/`.
Scripts: `scripts/video/`. Media is generated into a temporary folder and never committed.

## Recording mechanisms
| Platform | Mechanism | Notes |
| --- | --- | --- |
| Android | `adb shell screenrecord --size 720x1280 /sdcard/x.mp4` then `adb pull` | 180 s cap per file; secure screens record black; delete the file on the device afterwards |
| Android | `scrcpy --record out.mp4 [--no-playback]` | needs scrcpy installed; includes no audio on older versions |
| Web | `scripts/web/run_scenario.cjs --video` (Playwright, WebM) | convert/edit with the scripts below |
| Desktop | `ffmpeg -f x11grab` (Linux/X11), `pipewire`/portal recorders on Wayland, `avfoundation` (macOS), `gdigrab` (Windows) | pick the one present; check before assuming |
| iOS | QuickTime (macOS), `xcrun simctl io <dev> recordVideo` (simulator), AirPlay receiver such as UxPlay + capture, `pymobiledevice3` developer features where the installed version offers them | discovery is part of the task; see the skill. Fallback: screenshot slideshow, labelled as such |

## Editing toolbox (`scripts/video/`)
All scripts: `--help`, `--dry-run`, safe to re-run (output overwritten), H.264/AAC/yuv420p/faststart output.

| Script | Purpose |
| --- | --- |
| `trim.sh` | cut a time range |
| `concat.sh` | join clips (normalises size, fps, adds silence for clips without audio) |
| `scale.sh` | scale/letterbox to a size and fps |
| `add_captions.sh` | burn an SRT, or one drawtext caption for a time range |
| `title_card.sh`, `outro_card.sh` | generated title / completion cards |
| `remove_audio.sh` | strip audio |
| `normalize_audio.sh` | EBU R128 loudnorm (-16 LUFS default) |
| `compress.sh` | CRF encode, optional max width / fps |
| `inspect_metadata.sh` | ffprobe summary (`--json`) |
| `thumbnail.sh` | single frame |
| `highlight_box.sh` | red box on a time range |
| `speedup_idle.sh` | speed a range, or `--detect` frozen sections |
| `build_video.py` | assemble everything from a JSON spec; writes `.srt` and `.jpg` |

Fonts are autodetected (`QA_FONT`, then `fc-match`, then common paths); no font path is hardcoded. Captions need ffmpeg with
`libass` (SRT) / `libfreetype` (drawtext). Defaults can be tuned with `QA_VIDEO_CRF`, `QA_VIDEO_PRESET`, `QA_VIDEO_FPS`.

Recommended export: MP4, H.264 (`yuv420p`), AAC 128 kbit/s 48 kHz, 1280x720 (1920x1080 for desktop-heavy content),
30 fps, CRF 20-26, `+faststart`.

## Try it with synthetic media
```bash
examples/video/make_synthetic_media.sh /tmp/qa-media
cp examples/video/tutorial.spec.json /tmp/qa-media/
scripts/video/build_video.py /tmp/qa-media/tutorial.spec.json     # writes guide.mp4/.srt/.jpg next to the spec
scripts/video/build_video.py examples/video/tutorial.spec.json --dry-run
```
`build_video.py` resolves clip paths relative to the spec file, so keep spec and media together (or use absolute paths).

## Privacy and storage
Recordings are stored locally under `output_dirs.recordings`, are git-ignored, and are never uploaded automatically.
Before handover check every frame region for credentials, tokens, emails, notifications, QR/invite links and device ids.

## Troubleshooting
- `Unknown encoder libx264` / missing filter: install an ffmpeg build with libx264, libass and libfreetype.
- Captions look wrong or tofu boxes: set `QA_FONT` to a font that covers your characters.
- Black frames from Android: the screen is `FLAG_SECURE`; this cannot be recorded, report it.
- A/V desync after trimming: re-run `trim.sh` (it re-encodes; it does not stream-copy).

## Limitations
Highlights are fixed pixel boxes. No narration/TTS. Verified on Linux with ffmpeg 6.1 and synthetic media; hardware
recording (adb, scrcpy, iOS) was not exercised here.
