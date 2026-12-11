# Video quality checklist (review before delivery)

## Content
- [ ] Every storyboard step appears in order; nothing is skipped or merged
- [ ] Each step shows the result, not only the action
- [ ] The final state matches the stated goal
- [ ] No sensitive data visible in any frame (scrub the timeline, check the thumbnail too)

## Captions and text
- [ ] English, proofread, consistent control names (match the UI exactly)
- [ ] Captions readable: <= 2 lines, on screen long enough to read (about 0.3 s per word, min 1.5 s)
- [ ] Step numbers sequential; title card and completion message present

## Visual
- [ ] Highlights point at the right control and appear before the tap
- [ ] No long idle periods (trim or speed up waits > 2 s)
- [ ] Resolution and orientation consistent (letterboxing is clean)
- [ ] No black frames, flicker or cut-off first/last second

## Audio
- [ ] Silent, or narration is clear and authorized; no unintended background audio
- [ ] Loudness normalized if audio exists (about -16 LUFS)

## Technical
- [ ] MP4, H.264 video, AAC audio, yuv420p, `+faststart`
- [ ] Plays in a browser and on a phone; file size reasonable for sharing
- [ ] `inspect_metadata.sh` output reviewed (duration, resolution, fps)
