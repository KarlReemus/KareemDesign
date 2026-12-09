# Sir Bill's Power Wash Challenge (Godot 4.3)

Mobile-first marketing mini-game for Sir William's Power Washing. Player sees a dirty wall in first person,
Sir Bill stands bottom-right aiming a pressure washer, a WASH button sits at the bottom. Clean the wall in
60 seconds -> enter your email -> free estimate request.

## Open it
1. Install **Godot 4.3+** (standard build, not .NET).
2. Project Manager -> Import -> select `project.godot`. First open imports the art (~30 s).
3. Press F5. On desktop: **move the mouse to aim, hold click or SPACE to spray.**
   On a phone: **hold WASH with one thumb, drag with the other to aim.**

## Before you ship (edit `scripts/config.gd`)
| Setting | What it does |
|---|---|
| `LEAD_WEBHOOK_URL` | Where emails are POSTed (empty = test mode, nothing leaves the browser) |
| `LEAD_NO_CORS` | `true` works with Make / Zapier / Apps Script. `false` needs a CORS-friendly endpoint |
| `CONSENT_TEXT` | Checkbox wording shown next to the email field. Have your lawyer approve it |
| `WEBSITE_URL`, `BUSINESS_NAME` | Used on screens and the "Visit our website" button |
| `SPRAY_RATE`, `BRUSH_RADIUS`, `WIN_THRESHOLD`, `GAME_TIME` | Difficulty |

### Quickest lead capture: Google Sheet via Apps Script
1. New Google Sheet -> Extensions -> Apps Script, paste:
```js
function doPost(e) {
  var d = JSON.parse(e.postData.contents);
  SpreadsheetApp.getActiveSheet().appendRow([new Date(), d.email, d.wall, d.time_left, d.attempts, d.page]);
  return ContentService.createTextOutput('ok');
}
```
2. Deploy -> New deployment -> Web app -> Execute as *me*, access *Anyone* -> copy the URL into `LEAD_WEBHOOK_URL`.
(Make.com / Zapier "Catch Hook" URLs work the same way.)

## Export for the website
1. Editor -> Manage Export Templates -> download 4.3 templates.
2. Project -> Export -> **Web** (preset included, single-threaded so no special server headers needed).
3. Export to `build/web/index.html`, upload the folder anywhere that serves HTTPS.
4. Embed:
```html
<iframe src="https://YOUR-HOST/sir-bill/index.html" title="Power Wash Challenge"
  style="width:100%;max-width:460px;aspect-ratio:9/16;border:0;border-radius:16px" allow="autoplay"></iframe>
```
The email form is an HTML overlay injected at runtime (reliable on iOS/Android keyboards). No custom shell needed.

## Analytics
Events go to `window.dataLayer` (GTM), `gtag()`, and `postMessage` to the host page:
`game_loaded, game_start, game_win, game_lose, lead_form_open, lead_submitted`.

## How it works
* `scripts/game/wall.gd` - the spray mask is a 270x405 CPU buffer. The same buffer drives the shader
  (`shaders/dirt_reveal.gdshader`) and the progress counter, so there is no GPU read-back (safe on mobile web).
  Each wall has up to two dirt layers with their own "spray needed" thresholds.
* `scripts/game/sir_bill.gd` - the pixel-art Bill rig (body + rotating arm/wand, foreshortened, hose). Pixel sprites are drawn at 1/8 size and scaled 8x with nearest-neighbour filtering.
* `scripts/screens/*` - title, game round, result + email capture. All UI is built in code (no fiddly .tscn files).
* `scripts/autoload/*` - audio, analytics, lead capture, session state.

## Add a wall
Drop `NAME_base.jpg`, `NAME_dirt_a.png` (and optionally `NAME_dirt_b.png`) in `assets/art/walls` (1080x1620),
add one line to `scripts/data/wall_database.gd`. Keep dirt out of the bottom-right corner (Bill) and bottom
150 px (WASH button): dirt there cannot be seen or reached. Dirt is detected by alpha, so it just works.

## Tests
```
godot --headless --fixed-fps 60 --path . tests/smoke_test.tscn
```
Builds every screen, plays all three walls with a simulated swiping player, checks win/lose flows, prints time-to-win.
(With the shipped tuning a blind full-wall sweep needs ~32 s / 44 s / 43 s; humans who target only dirt are faster.)

## Known limitations
* Written and tested headless only. **Not yet tried on a real phone or in a browser** - do a device pass on iOS Safari and Android Chrome.
* Walls, audio and the water effects are generated placeholders. Replace `assets/audio/*` and walls with real photos
  of Bill's before/after jobs for the best marketing result.
* Bill is retro pixel art matched to the logo (title pose is the logo pixelised) with a face drawn from the reference photo.
  `tools/pixel_bill.py` regenerates every Bill sprite; edit the palette or face there. Swap in hand-made art any time (same filenames in `assets/art/sir_bill/`).
