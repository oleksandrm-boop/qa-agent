---
name: video-instructions
description: Create end-user or client tutorial videos (setup, registration, sign-in, pairing, install, onboarding, admin flows) with an English storyboard, step captions, highlights, title and completion screens. Use when someone needs a how-to video, not a QA demo.
---

# video-instructions

## Purpose
Produce clear instructional videos for people who do the task for the first time: structured by steps, with numbered English captions, highlighted controls, a title screen and a completion message, plus written steps and an SRT.

## When to use
- "Make a tutorial for ...", "video guide for ...", "how to install / pair / sign in".
- Topics: installing the app, first-time setup, registration, authentication (including MFA/magic link), web app setup, adding a web app to the iOS Home Screen, device pairing, QR flows, onboarding, admin flows, cross-app flows.
- Not for QA evidence or bug repro: use `demo-recording`.

## Required inputs
- Audience and their prior knowledge; goal (what they can do afterwards).
- Prerequisites (accounts, devices, OS versions, links) and the platform(s)/app(s).
- Environment (non-production; tutorials are recorded on QA/staging and flagged if the production UI differs).
- Language: English captions (default); narration only if authorised.
- Branding constraints (title text, outro message), target length.

## Dependencies
`ffmpeg`/`ffprobe`, `python3`; scripts in `scripts/video/`; templates in `templates/video/`; recording tools per platform as in `demo-recording` (adb screenrecord / scrcpy, Playwright video, iOS mechanisms discovered per machine, desktop capture).

## Supported platforms
Android, iOS, web, desktop; combined flows (e.g. start on web, finish on phone). Linux is the verified host for the video scripts.

## Workflow
1. Define audience, goal and prerequisites; write them at the top of the storyboard (`templates/video/storyboard.md`).
2. Walk the whole flow once without recording, noting exact control names and every decision point; capture the real expected screen after each step.
3. Write the English storyboard: chapters and one action per step (`templates/video/instructional-script.md`), with captions of at most 12 words, imperative, using UI labels exactly.
4. Build the shot list (`templates/video/shot-list.md`): one clip per step group, start/end states, device or browser, clip file names.
5. Prepare: test accounts by alias, `QA-` data, clean device/browser state, notifications off, personal data hidden (`recording-prep-checklist.md`).
6. Record shot by shot, with a 1-2 s hold before and after each action; slow, deliberate taps; no hurried typing. Re-take only failed shots. Never type real credentials on camera: use test accounts and, for password entry, trimmed/masked portions or pre-filled fields.
7. Split and trim into step clips; remove dead time with `trim.sh`; speed up waits with `speedup_idle.sh` only when the wait is not part of the lesson.
8. Normalise orientation/size: `scale.sh`; phone portrait clips are letterboxed into 16:9.
9. Highlight the control to touch with `highlight_box.sh` shortly before the tap.
10. Add the title screen (`title_card.sh`), step numbering and captions, and the completion message (`outro_card.sh`). `build_video.py` does all of this from a JSON spec (see `examples/video/tutorial.spec.json`).
11. Audio: silent by default (`remove_audio.sh`); narration only when authorised, then `normalize_audio.sh`.
12. Export with `compress.sh` (MP4, H.264/AAC, 1280x720 or 1920x1080, 30 fps, CRF 22-26), write the SRT and the written steps, extract the thumbnail.
13. Review: run `templates/video/video-quality-checklist.md`, play the whole video as the audience would, confirm the final state matches the goal; check no sensitive data is visible.
14. Deliver locally using `templates/video/final-delivery-checklist.md`; the user decides where to publish.

### Topic notes
- Add a web app to the iOS Home Screen: Safari Share sheet > Add to Home Screen; record the screen mechanism for iOS as discovered; mention iOS-version differences (screenshots only if no recording works).
- Device pairing / QR flows: never show a live pairing QR or code that grants access; generate a short-lived test code and invalidate it afterwards, or blur it.
- Authentication and registration: use test inboxes/accounts; never show tokens, one-time codes in valid state, or real emails.
- Admin flows: use seeded `QA-` data; show role differences only when the tutorial is about them.

## Output format
Folder `<output_dirs.recordings>/<slug>/`: `guide.mp4`, `guide.srt`, `guide.jpg`, `steps.md` (written steps matching the captions), `notes.md` (audience, goal, build/version, env, platforms, mechanism, review notes). Chapter list with timestamps in `notes.md`.

## Restrictions
- Local storage only; no auto-upload or sharing. Non-production data only.
- No real credentials, tokens, personal data, live QR/pairing codes or invitation links on screen.
- Captions in English; no narration/voice synthesis unless the user authorised it.
- No claims that were not shown or verified; if a step failed during recording, fix the flow or report the defect, do not edit it away.
- No product source edits, commits or pushes.

## Example prompt
"Create a client tutorial: install the acme-mobile app, sign in, and pair a device. Silent, English captions, with title and completion screens."

## Known limitations
- Highlights are fixed-position boxes placed by hand; no automatic element tracking.
- No text-to-speech or voice-over is generated by the framework.
- Captions are burned in at clip level; per-word timing is not supported.
- iOS screen recording depends on the host and is not verified here.
- Real-device flows (push notifications, camera QR scan) cannot be re-recorded from synthetic media; only the editing pipeline is verified.
