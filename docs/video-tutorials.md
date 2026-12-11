# Video tutorials (end-user / client guides)

Skill: `.claude/skills/video-instructions/SKILL.md`. Agent: `demo-video`.
Use this for how-to material; use `demo-recording.md` for QA evidence and demos.

## Process in short
1. Intake: audience, goal, prerequisites, platforms/apps, environment, caption language (English), narration allowed? (default no), target length.
2. Storyboard and script: `templates/video/storyboard.md`, `instructional-script.md`; shot list: `shot-list.md`.
3. Prepare: `recording-prep-checklist.md` (clean device, test accounts, no personal data, notifications off).
4. Record per shot, trim, letterbox to 16:9, highlight controls, add numbered English captions, title card, completion message.
5. Export (`compress.sh`), SRT, thumbnail, written steps.
6. Review with `video-quality-checklist.md`; deliver with `final-delivery-checklist.md`.

## Building from a spec
`scripts/video/build_video.py spec.json` performs trim, scale, mute, highlight, caption, title/outro, concat,
optional loudness normalisation and final compression. Spec fields:

| Field | Meaning |
| --- | --- |
| `output`, `size`, `fps`, `crf` | result file and encode settings |
| `title`, `outro` | `{text, subtitle, duration}` cards |
| `step_numbering` | prefix captions with `Step N:` |
| `burn_captions` | draw each clip's caption on the video (default true); the SRT is always written |
| `normalize_audio` | loudnorm the joined video |
| `clips[]` | `file`, `trim {start,end}`, `caption`, `highlight {box:"x:y:w:h", start, end, color}`, `mute` |

Highlight times are relative to the trimmed clip. Portrait phone clips are letterboxed into the target size.

## Topic checklists
- Install the app: store/TestFlight/APK source, permissions prompts, first launch.
- Setup and registration: invitation or sign-up path, verification step; use test inboxes only.
- Authentication: sign-in, MFA/magic link, sign-out; never show valid one-time codes or tokens.
- Web app setup / add to iOS Home Screen: Safari Share sheet steps; record the iOS screen with whatever mechanism the host supports, or fall back to labelled screenshots.
- Device pairing and QR flows: use short-lived test codes, invalidate afterwards or blur; show the success state.
- Onboarding: first-run screens in order, skipped vs completed paths.
- Admin flows: seeded `QA-` data, role-specific views.
- Cross-app flows: separate clips per app joined at the hand-off moment, with a caption naming the app.

## Tips
Hold each screen 1-2 s before and after an action; keep captions at 12 words or fewer; use the exact UI labels;
end with the visible final state and a completion message. Keep generated and recorded media out of git.

## Limitations
No voice-over generation; fixed highlight boxes; the editing pipeline is verified with synthetic media on Linux only.
