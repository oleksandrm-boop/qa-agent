# Recording preparation checklist

## Environment and data
- [ ] Target is the QA / staging environment; production is not used
- [ ] Test accounts exist for every role in the storyboard (referenced by alias; credentials stay out of the video)
- [ ] Test data uses the `QA-` prefix and is reset to the start state
- [ ] Network is stable; backend is up (a smoke scenario passes)

## Device (phone)
- [ ] Battery > 50 % or plugged in; Do Not Disturb on (no notifications)
- [ ] Status bar clean (demo mode on Android where available; time/battery not distracting)
- [ ] Personal data hidden: no personal notifications, contacts, wallpaper, account names
- [ ] Screen lock / timeout extended for the session; screen brightness fixed
- [ ] Correct app build installed (version noted: <x.y.z / build>)
- [ ] Recording mechanism tested for 10 s (video and, if needed, audio) and the file plays back

## Browser / desktop
- [ ] Fresh profile or private window; no bookmarks bar, extensions or personal tabs visible
- [ ] Viewport fixed (e.g. 1280x720), zoom 100 %
- [ ] Autofill and password managers disabled
- [ ] Other windows and notifications closed

## Content safety
- [ ] No real customer data, tokens, API keys, invitation links or QR codes that grant access on screen
- [ ] Storyboard and shot list reviewed; the English captions are final
- [ ] Output folder is local and outside version control
