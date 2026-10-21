# Not That Big Camera Company

Pixel-art mobile management game in the style of Game Dev Story: the player runs a small company that designs and sells cameras, lenses and accessories, from the 1960s film era to today.

- App name "Not That Big Camera Company" (Android label in `android/app/src/main/AndroidManifest.xml`, `MaterialApp.title`); App ID: `com.mbenzb.notthatbigcamera` (Dart package name `notthatbigcamera`)
- App icon and launch screen: `tools/app_icon.py` draws a retro pixel SLR seen from the front (`camera()`, 40 × 32: pentaprism hump with a gold badge, speed dial, red shutter button, silver plates, textured black body, big lens with a gold ring and reflections) for the launcher icons (navy `#1F2A44` background) and the native launch logo, and a 16 × 12 pixel camera for the in-game title `assets/images/logo.png`. It writes the launcher icons (`mipmap-*/ic_launcher.png`, adaptive `ic_launcher_foreground.png` + `mipmap-anydpi-v26/ic_launcher.xml` on navy `@color/ic_launcher_background`) and `drawable-nodpi/launch_logo.png`. The native launch screen (`launch_background.xml`, `values*/styles.xml`, Android 12+: `values-v31`) is the dark game colour `@color/splash_bg` with the logo; then `StartGate` (`preload_screen.dart`) plays the pixel shutter preload while the save loads
- Stack: Flutter (Android first). Plain Flutter widgets for now; add the Flame engine later only if a scene needs real game-loop rendering.
- Game UI language: Thai. Fonts are bundled: Kanit (Thai text) and Pixelify Sans (numbers, English labels) in `assets/fonts/`.
- The whole game is laid out on a fixed 390 × 844 logical board and scaled to fit the screen (`lib/office_screen.dart`, `build`). Position things in board pixels.

## Game design (summary)

- **Company name** is typed by the player when a new game starts. **Brand and model names** are typed when each product is created; brands keep their own fan base (reusing a brand = old fans remember it; a new brand starts from zero).
- **Company size rank** goes Not That Big → Kinda Big → Pretty Big → Very Big as the company grows (shown next to the company name).
- **Core loop**: choose product type + theme (target group) → pick a lead for each phase as it starts (concept, design, engineering, production test) → staff generate points in 4 stats (optic, usability, design, durability) and sometimes bugs → fix bugs → magazine review by 4 reviewers (score /40, 35+ = Hall of Fame) → monthly sales → research and next product.
- **Product types**: cameras (rangefinder, SLR, TLR, compact, digital compact, DSLR, mirrorless), lenses (standard, tele, zoom), accessories (flash, tripod), film rolls. Unlocked by era.
- **Combos**: type × theme pairs have a fit rating that levels up with use.
- **Staff jobs**: optical engineer, mechanic, designer, electronics engineer (from the 80s), marketer; secret top job "legendary camera maker".
- **Camera-specific mechanics**: lenses sell along with cameras of the same mount; a late-game big project is creating your own lens mount; accessories are quick small projects; early contract work (repairs, OEM lenses).
- **Eras and events**: yearly trade show (fictional "PhotoExpo"), year-end awards, digital replaces film, phones crash the compact market, film revival.
- Never use real camera brand names or logos, and never Kairosoft art, characters or names. All brands in the game are invented.

## Code layout

Rules live in pure Dart files (no Flutter import) so they can be tested and simulated headless: `game_state.dart`, `catalog.dart`, `specs.dart`, `sim.dart`, `owner_look.dart`, `owner_parts.dart`.

- `lib/main.dart` – app entry, portrait lock, theme; opens `StartGate`
- `lib/preload_screen.dart` – `StartGate`: pixel focal-plane shutter preload. Closed curtain of 10 metal blades with a turning pixel aperture, 12-block loading bar and LOADING % while the save loads (≥1.4 s); blades fly up bottom-first with a cream exposure flash revealing the title (logo, NOT THAT BIG / CAMERA COMPANY); tap or wait 1.6 s → second curtain drops and the office (or owner creator) opens behind it. Tap during loading skips the wait
- `lib/new_game_screen.dart` – step 2 of a new game (company name / random name)
- `lib/owner_screen.dart` – step 1 of a new game: create the owner (name, gender, hair, skin, top, bottoms, shoes and colours, randomise)
- `lib/owner_look.dart` – PURE `OwnerLook` (indexes into the part lists); staff use it too
- `lib/owner.dart` – `OwnerSprite` (paints the layered 16 × 32 character at any whole scale); re-exports owner_look
- `lib/worker_sprite.dart` – `workerSprite(worker, scale)`: special characters use `sp_<id>.png`, everyone else the layered `OwnerSprite`; use it wherever staff are drawn
- `lib/owner_parts.dart` – GENERATED pixel layers and colour lists. Edit `tools/owner_parts.py` and run it; never edit the Dart file by hand
- `lib/storage.dart` – save / load / delete with shared_preferences (key `ntbcc-save-v4`; older saves are ignored)
- `lib/theme.dart` – colours, text styles (`thai()`, `pixel()`), `GameBoard`, `PixelPanel`, `PixelButton`, `PixelImage`, `ScreenHeader`, `MessageDialog`, `confirmDialog`
- `lib/game_state.dart` – all saved data (workers with energy/away days and looks, project with a lead per phase, released products, brands, research in progress, trophies, combos, debt), staff names, calendar helpers
- `lib/catalog.dart` – product types (cost, months, profit, research), themes, combo fit, phases, research items (with months), recruit channels, rival brands, PhotoExpo booths, market factors, era news
- `lib/specs.dart` – product specs: option groups per type (focal length, lens mount, colour, weight, special features; film: format, kind, ISO), their effects (cost, profit per unit, review, theme fit, points multiplier, bug rate, demand), era/research locks and `onlyWith` rules, mount synergy, film market share, model-name hints
- `lib/sim.dart` – the rules: `simulateDay` (work, energy, going home, bugs, challenges, research countdown, month end, awards/expo triggers), start project, phase leads, challenges, review, launch, sequels, monthly sales, research, job ads and hiring, PhotoExpo voting, Camera of the Year. Balance constants at the top
- `lib/office_scene.dart` – animated office (Ticker), one `OfficeLayout` per office (picture, seats, routes built from desk rows): owner at the CEO desk, staff walk in through the door, sit and work, walk out when tired, walk to the CEO desk for challenges; bubbles; pauses with the game
- `lib/office_screen.dart` – main screen: HUD, scene, project card (phase lead, time left, bugs), bottom menu, day timer, dialog queue (phase lead picks, challenges, review, news, expo, awards), month end, bankruptcy. Every menu pauses time
- `lib/dialogs.dart` – `staffFace`, phase lead picker, challenge dialog, PhotoExpo dialog, awards dialog
- `lib/develop_screen.dart` – step 1: pick type + theme, or a sequel to a Hall of Fame product
- `lib/spec_screen.dart` – step 2: pick the spec, with running totals (budget, profit per unit, review bonus for the theme); sequels start from the original's spec
- `lib/name_product_screen.dart` – step 3: brand + model name, returns the Project. Lenses and film get a descriptive suggestion from the spec ("85mm", "Color 400", "Pan 400 120", "Cine 500T"); The model name is suggested from the last product of that type one number up (`nextModelName`: SR-1 → SR-2, D10 → D11, names without a trailing whole number get " Mk2"); sequels keep the brand and do the same
- `lib/review_dialog.dart` – magazine review popup; its button launches the product
- `lib/sales_screen.dart` – every launched product with monthly bars and totals
- `lib/repair_screen.dart` – this month's repair job board (3 offers with skill, points, deadline, pay, difficulty)
- `lib/staff_screen.dart` – staff (status, energy, stats, training, item shop paid with idea points, let go) and job ads by channel → 3 applicants → hire, or hire in place of someone when desks are full
- `lib/research_screen.dart` – start one research item at a time; progress bar while it runs
- `lib/company_screen.dart` – rank, office (move to the next one), monthly costs, results, trophy cabinet, start over
- `test/` – unit tests (`game_state_test.dart`, pure) and widget tests (`flutter test`)
- `assets/images/` – pixel art: `scene.png` (4 desks), `scene_modern.png` (6 desks), `scene_luxury.png` (8 desks): offices 195 × 177 drawn at 2×, all with the door top middle and the CEO desk on the right in the same spot, product icons (incl. `ic_film`) and avatars 16 × 16, HUD icons 8 × 8 (coin, heart, idea = idea points box on the HUD, tap opens the staff screen), stat icons `stat_<stat>.png` and `bug.png` 10 × 10 (float over staff heads with no box: points, new bug)
- `tools/draw_pixel_art.py` – Pillow script that draws the office and icons; run `python tools/draw_pixel_art.py`
- `tools/special_staff.py` – pixel rows for the 12 special characters (monkey, robot, wizard, hero, alien, ninja, cat, dino, ghost, astronaut, panda, vampire); writes `assets/images/sp_<id>.png` 16 × 32 and `tools/special_preview.png`
- `tools/owner_parts.py` – character parts; rewrites `lib/owner_parts.dart` and saves `tools/owner_preview.png`
- `tools/sim_check.dart` – headless auto-player that prints a year-by-year balance table: `dart tools/sim_check.dart <years> <seed>`

## Conventions

- Work in small steps the user can try right away with `flutter run` (hot reload with `r`).
- Keep pixel art crisp: whole-number scales only, `PixelImage` (FilterQuality.none).
- Balance numbers are placeholders; keep them as named constants at the top of the file that uses them.

## How the game works now

- **Start**: create the owner (sits at the big CEO desk on the right, where the workbench used to be; tap opens the company screen), then name the company. 1960, ฿500,000, three staff. Restart and bankruptcy go back to the owner creator.
- **Time**: 1 month = 28 days = 8 real seconds; one tick per day. Time stops whenever any menu or dialog is open (a "หยุดเวลา" badge shows).
- **Working at the desk**: only staff sitting at their own desk work (the office screen puts everyone walking — in from the door, to or from the CEO — into `GameState.notAtDesk` before each day; the sim skips them, without using energy).
- **Staff energy**: everyone starts at 100%. Every seated worker works each day (lead drains 2/day, helpers 1.25/day; pillows make it last 15% longer each). At 0 they walk out of the door and rest 35 days (10 real seconds), then walk back in at 100%. If nobody is in, work stalls.
- **Development**: pick type + theme (or a sequel), name it, pay the budget. At the start of each phase the player picks a lead from the staff who haven't led an earlier phase of this product (if nobody is left, everyone again); someone resting at home can be picked — they lead when they're back, helpers carry on meanwhile. A lead whose job's main stat is one of the phase's stats earns ×1.6, other leads ×1.0, helpers ×0.4 each (beyond 3 helpers they share the total of 3). Durations: cameras 18 months (compact 12, digital compact 15), lenses 24, accessories 6.
- **Specs**: every product has a spec (see `specs.dart`). Options add to the budget and profit per unit, add review points (own bonus + bonus when they suit the theme), multiply the points staff earn in some stats and the bug rate, and change demand. Cameras and lenses with the same lens mount on sale boost each other's sales (+15% per partner in the other category, max 3).
- **Film rolls** (`film`, category ฟิล์ม, 6 months, ฿40/roll, ×10 volume): never leave the market — demand settles at 15% of launch (`floor`); our rolls share one film market (each extra roll on sale takes 25%); they follow film cameras' market (fade from 2002, revival 2016). Film of the Year is an award category.
- **Phase leads** can't be changed once picked (the project card only offers "เลือก" for an empty slot, e.g. after the lead was let go).
- **Boost**: at most once per project a phase lead randomly catches fire (🔥): points ×1.5 and energy use ×2 until the phase ends or they go home. The office shows animated pixel flames engulfing them (`_FlamePainter`: a back layer rising above the head, a translucent front layer on the sides and bottom so the face stays visible).
- **Challenge**: a worker walks to the CEO desk with an idea; it can be accepted once per project (declining lets them ask again later). Chance = 20 + main stat × 3 + level × 3 (10–90%). Success: +50–300 points in their main stat. Failure: +10–80 bugs.
- **Bugs and idea points**: bugs creep in during the four phases (~1.6 a month). After the fourth phase everyone in the office fixes bugs (1 + durability/4 + level/3 a day each); each fixed bug is +1 idea point. The player can release early; each bug left costs 0.1 review points per reviewer.
- **Items** (staff screen → ไอเท็ม): bought with idea points for one worker. Iced coffee 3 (+40 energy), energy drink 8 (full energy, back from home now), neck pillow 20 (stamina, max 3), Thai food 10 (+1 to a phase's stat), books/tools 25 (+3 one stat).
- **Offices**: at month end, if money ≥ ฿10M (then ฿30M) a popup offers the next office; it can also be done later from the company screen. Modern office: 6 desks, move ฿3M, rent ×4. Luxury office: 8 desks, move ฿10M, rent ×10.
- **Repair jobs**: when no product is in development the player can take a repair job instead (never both at once). 3 offers a month (`repairTemplates`), each needs points in one skill before a deadline; every present worker adds that skill daily. On time: full pay + 20 fans; late: 30% × progress. Tuned so early on it about covers monthly costs (~฿50k/month vs ~฿47k), less than a good product later.
- **Review**: 4 reviewers /40, diminishing returns on points vs expected for the year, plus combo fit, combo level and sequel bonus, minus bugs left. 35+ = Hall of Fame, which unlocks one sequel (same brand, next model number, +1 score, ×1.3 demand).
- **Sales**: every product sells monthly; demand fades 78–92% a month; off the market below 30 units or after 36 months. Then salaries and rent.
- **Hiring**: job ads cost money per channel and bring 3 applicants: newspaper ฿5k (Lv1–2), job website ฿10k (from 1995, Lv1–3), magazine ฿20k, agency ฿60k, headhunting ฿200k, abroad ฿400k, Silicon Valley ฿1M (from 1975, Lv7–10), Andromeda Galaxy ฿10M (`andromeda`: up to 3 of the 12 `specialStaff` not yet employed — original over-the-top characters, Lv12–18, stats 25–95, some with built-in stamina, salary +฿150k/month). Hire fee = 1 month's salary. Letting someone go (staff screen → เลิกจ้าง) pays 1 month's salary as severance; at least one person must stay. When desks are full, ads still work and an applicant can be hired in place of someone (severance + hire fee, `replaceWorker`). Leaving fixes the project's stored leads (`_forgetWorker`: earlier phases they led stay used as -1, the current phase needs a new lead). Office actors follow `Worker` objects, not indexes. Staff limit = desks in the current office (4 / 6 / 8). Staff names are playful nods to camera founders and photographers.
- **Research**: costs research points + money, then runs for 6–18 months; one at a time.
- **PhotoExpo** (month 9): choose a booth (small/medium/large) and up to 3 staff (away 14 days); 5 judges vote; 1st place = trophy and fans.
- **Camera of the Year** (each new year): our best product of last year in each category (camera, lens, accessory) vs 3 rivals; winning gives a trophy, fans and a sales boost.
- **Bankruptcy**: 3 month-ends in a row below zero → save deleted.
- **Eras**: research unlocks tripod (1960), zoom (1965), compact (1975), autofocus (1985), digital (1995), DSLR (2000), mirrorless (2008). Film fades from 2002, phones hit compacts from 2010, film revival 2016.

## Next ideas

- Marketing campaigns, visible rival companies and a sales chart
- Own lens mount project (a new mount option); OEM lens contracts
