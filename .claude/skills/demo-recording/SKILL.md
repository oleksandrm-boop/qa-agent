---
name: demo-recording
description: Produce QA, stakeholder, bug-reproduction, fix and feature-acceptance demo videos (single or multi-app, before/after) from Android, iOS, web or desktop, with English captions and optional narration. Use when someone asks to show, record or demo a feature, a bug or a fix.
---

# demo-recording

## Purpose
Create short, honest, reviewable demo videos that show real behaviour on a non-production environment: feature acceptance, bug reproduction, fix verification, before/after comparisons, and multi-app flows. A demo is evidence, so a failed step stops it; nothing is staged or faked.

## When to use
- "Show me the feature working", "record the bug", "demo the fix", "record before/after".
- Stakeholder or acceptance demos after a story passed.
- Not for end-user tutorials with chapters and numbered steps: use `video-instructions`.
- Not a test verdict: a demo supports a result, it does not replace running the test.

## Required inputs
- The story, bug or fix being demonstrated, with expected behaviour.
- Environment (non-production), app(s) and platform(s), role alias(es).
- Demo type: acceptance / bug repro / fix / before-after / multi-app.
- Captions: silent + English captions (default) or narration. Narration only if the user authorises it and says whose voice/TTS is allowed.
- Test data and account aliases (credentials come from env/secret store).

## Dependencies
- `ffmpeg`, `ffprobe` (post-processing; scripts in `scripts/video/`).
- Per platform (use what is present; check first, do not assume):
  - Android: `adb` with `adb shell screenrecord` (hard limit 180 s per file, chain files for longer) or `scrcpy --record file.mp4`.
  - Web: Playwright video (`scripts/web/run_scenario.cjs --video`), or a screen/window capture tool of the host OS.
  - iOS: see "iOS mechanisms" below; discover what works on this machine.
  - Desktop capture: `ffmpeg` with `x11grab`/`pipewire` (Linux), `avfoundation` (macOS), `gdigrab` (Windows), or the OS recorder.

## Supported platforms
Android device/emulator, iOS device/simulator (capability depends on host), web browsers, desktop apps. Linux is the verified host for the ffmpeg scripts; other hosts: not verified.

### iOS mechanisms (discover, do not assume)
Which method works depends on the host OS, device, iOS version and tooling. Probe in this order and record what worked in the run notes:
1. macOS host: QuickTime Player "New Movie Recording" with the device selected as camera/screen source; or `xcrun simctl io <device> recordVideo file.mp4` for simulators.
2. Any host with an AirPlay receiver: AirPlay mirroring to a receiver such as UxPlay, then record the receiver window or stream with ffmpeg. Needs the same network and a working receiver; behaviour varies by iOS version.
3. `pymobiledevice3` (developer tooling): check `pymobiledevice3 developer --help` for screenshot / screen-capture related subcommands and what the installed version supports; these need a developer-mode device, a trusted pairing and a mounted developer image, and availability changes between versions.
4. If none works: capture a series of screenshots, build a slideshow-style video with ffmpeg, and say so explicitly in the deliverable (it is not a screen recording).
Always state the mechanism and its limits in the notes. "Not verified on this machine" is a valid, honest outcome.

## Workflow
1. Understand the story, bug or fix: read the requirement, acceptance criteria and the repro steps. Separate observed facts from assumptions.
2. Define the demo goal in one sentence and the success condition (what the viewer must see).
3. Pick the demo type (acceptance, repro, fix, before/after, multi-app) and the target platform(s).
4. Choose the environment: non-production, `default_environment` from config. Refuse production.
5. Prepare accounts and test data: role aliases, `QA-` prefixed data, reset to the start state; verify credentials exist in env (BLOCKED if not, ask the user).
6. Write a short storyboard/shot list from `templates/video/storyboard.md` and `shot-list.md` (English captions <= 12 words).
7. Run the recording prep checklist (`templates/video/recording-prep-checklist.md`): notifications off, clean status bar, personal data hidden, correct build, storage space.
8. Do a dry run of the flow without recording; fix scenario problems first. For web, run `run_scenario.cjs --dry-run` and a normal run.
9. Choose the recording mechanism per platform (see Dependencies); test 10 s of it and play it back.
10. Record each shot separately, following the storyboard exactly. For a bug repro, record until the failure is visible and a few seconds after. For before/after, use the same steps, device and data, one clip per build.
11. If any step fails unexpectedly in an acceptance/fix demo, stop: that is a result (FAILED / NOT REPRODUCED / BLOCKED), report it, and do not edit it away.
12. Edit with `scripts/video/` or `build_video.py`: trim dead time (`trim.sh`, `speedup_idle.sh`), scale/letterbox to one size (`scale.sh`), add `highlight_box.sh`, English captions (`add_captions.sh`), title/outro cards (`title_card.sh`, `outro_card.sh`).
13. Audio: silent by default (`remove_audio.sh`). With authorised narration, record or synthesise it, then `normalize_audio.sh`.
14. Export: MP4, H.264 video, AAC audio, yuv420p, `+faststart`, 1280x720 (or 1920x1080), 30 fps, CRF 20-26 (`compress.sh`); extract a thumbnail (`thumbnail.sh`); write the SRT.
15. Review frame by frame at key moments against the video quality checklist; confirm the demo actually shows the claimed behaviour.
16. Check that no sensitive data is visible: credentials, tokens, emails, real customer data, QR/invite links, notifications, device identifiers. Re-record or crop/blur if any are visible.
17. Store locally in `output_dirs.recordings`, write notes (build/version, env, device/browser, date, mechanism, result vocabulary), and hand over. Never upload or share automatically; the user decides.

## Output format
Folder `<output_dirs.recordings>/<slug>-<date>/` with `demo.mp4`, `demo.srt`, `thumbnail.jpg`, `notes.md`:
```
Demo: <title>             Type: acceptance|repro|fix|before-after|multi-app
Env/build: <env> / <build>  Device/browser: <...>  Mechanism: <adb screenrecord | scrcpy | playwright | ...>
Result shown: PASSED|FAILED|REPRODUCED|NOT REPRODUCED|BLOCKED   Length: 0:42   Captions: English, burned-in + SRT
Sensitive-data check: done by <who/when>   Known gaps: <...>
```

## Restrictions
- Recordings stay local; never auto-upload, attach to trackers or share without explicit user approval of that specific action.
- Non-production only; no real customer data; no secrets on screen.
- Do not stage, fake or edit out failures; cuts may remove waiting time only and must not hide a defect. If time is cut, say so in notes.
- Narration or voice only if the user authorised it.
- No product source edits, commits or pushes.

## Example prompt
"Record a bug repro for the cart total mismatch on Android (acme-mobile) in qa: silent, English captions, 720p, then show the same steps after the fix build."

## Known limitations
- `screenrecord` stops at 180 s and may omit secure (FLAG_SECURE) screens, which appear black; this is a platform restriction to report, not bypass.
- iOS recording depends on host tooling and is not verified here; discover and document per machine.
- Highlight boxes use fixed pixel coordinates; they are placed manually per shot.
- Burned-in captions are not toggleable; the SRT is provided separately.
- Scripts verified on Linux with ffmpeg 6.1 using synthetic media only.
