# Storyboard: <video title>

| Field | Value |
| --- | --- |
| Audience | <e.g. new store manager, first-time user> |
| Goal | <what the viewer can do after watching> |
| Platform(s) | <web / iOS / Android> and app(s): <acme-web, acme-mobile> |
| Environment | <qa / staging; never production> |
| Account / role | <role alias only, no credentials> |
| Target length | <e.g. 2-4 minutes> |
| Language / captions | English, burned-in captions + SRT; narration: <none / authorized voice> |

## Prerequisites (shown to the viewer)
- <e.g. an invitation email, the app installed, a phone running OS version X>

## Scenes

| # | Scene / chapter | On screen (what is shown) | Caption (English, <= 12 words) | Duration | Source (device / app) | Highlight |
| --- | --- | --- | --- | --- | --- | --- |
| 0 | Title | Title card | <video title> | 3 s | generated | - |
| 1 | <chapter> | <screen + action> | <caption> | <s> | <phone / browser> | <control to box> |
| 2 | | | | | | |
| N | Outro | Completion message | You are all set | 4 s | generated | - |

## Notes
- Sensitive areas to avoid or blur: <emails, tokens, QR codes that grant access, notifications>
- Data to create beforehand (prefix `QA-`): <accounts, records>
- Cleanup after recording: <what to delete or reset>
