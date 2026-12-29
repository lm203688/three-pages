# Compile Errors: Three Pages - Game Design Document (v1.0, submitted for App Review)

- Series: Compile Errors: Volume II, Book 05 (source motif v12)
- Genre: rotor-alignment / cipher decipher puzzle
- Platform: iPhone and iPad, portrait, iPad also supported; iOS 16.0+, Godot 4.8 (GL Compatibility)
- Price: USD 3.99 premium, no ads, no IAP, no account
- Language: English only (all UI, comments, docs and store copy ASCII)
- Status: local M2 complete and verified; M3 store/ASC/release work follows in RELEASE_STATUS.md
- Date: 2026-12-29

## 1. Concept

Three short pages came through the wire tonight. Each page is locked by a ladder of three fictional brass rotors. The player turns three 26-position wheels until the dark ciphertext turns into readable English, page by page, and a red wax seal stamps the sheet.

The hook: three rotors, twenty-six letters, and one click brings an intercepted noise back into a sentence.

## 2. Design pillars

1. A legible mechanical ladder. Page I depends only on Rotor I. Page II requires Rotor I then Rotor II. Page III requires all three. Progress is visible live on the parchment, so every click teaches the machine.
2. No guessing, no timer. The game never asks for a blind leap: the crib word anchors one page, and the English itself guides the next wheel. There are no lives, no countdown and no fail screen.
3. A small warm world. Espresso wood, worn parchment, three brass wheels and a cafe table. No cold terminal, no neon, no sci-fi chrome. The visual language is deliberately unlike One Space (Book 04).
4. Optional help that costs only a mark, not progress. BOMBE sets one wrong rotor; the dispatch still closes as ASSISTED READ and can be replayed with RETRY CLEAN for CLEAN READ.
5. Original fiction only. Every dispatch, wheel, cafe, courier and chapter is invented for the game. Rotors are fictional puzzle mechanisms with made-up wirings, not real cipher equipment. Nothing refers to a real organization, person, event or document.

## 3. Core rules (formal specification)

### 3.1 Alphabet and rotor definition

Let A = 0, B = 1, ..., Z = 25. A rotor r is a permutation W_r of {0..25} with no fixed points, a ring letter R_r in {0..25}, and an inverse permutation W_r^-1. Each dispatch selects three rotors (r1, r2, r3) and has a three-letter solution S = s1 s2 s3 in {A..Z}^3.

### 3.2 Stepping and encryption

For a page with letters indexed k = 0, 1, 2, ... (spaces are copied unchanged and do not advance k), rotor r at window letter s_r uses the effective shift

    w_r(k) = (s_r + R_r + k) mod 26

Forward encryption of letter x through one rotor is

    E_r(x, k) = ( W_r[(x + w_r(k)) mod 26] - w_r(k) ) mod 26

and decryption is

    D_r(y, k) = ( W_r^-1[(y + w_r(k)) mod 26] - w_r(k) ) mod 26

A page p in {0, 1, 2} (PAGE I, II, III) is encrypted through rotors 0..p in order:

    C_p = E_p( ... E_1( E_0(P_p) ) ... )

and decrypted in reverse order:

    P_p' = D_0( D_1( ... D_p(C_p) ... ) )

Only rotors 0..p affect page p. Rotor r therefore affects pages r, r+1, ..., 2 and no earlier page. This is the ladder property verified exhaustively by the rule tests.

### 3.3 Solution and feedback

The dispatch is solved when, for the current dial triple (s1, s2, s3), decrypted pages satisfy P_0' = P_0, P_1' = P_1 and P_2' = P_2. The canonical solution is the unique triple that produces all three plaintexts. The UI shows:

- AS RECEIVED wire copy, five-letter groups from C_0 C_1 C_2;
- PAGE I, PAGE II and PAGE III, drawn in dark ink and decrypted live from the current dials;
- CRIB NOTE: one word known to sit in full-word position on page q, highlighted when that page decrypts to plaintext;
- three brass dials, each 26 positions, with + / - buttons and wheel upper/lower hit zones;
- a red wax seal and CLEAN READ or ASSISTED READ on success.

### 3.4 Help and ratings

- BOMBE: sets the first wrong rotor to its true letter. Each tap reveals exactly one wrong rotor; it never sets the remaining dials. Any use marks the dispatch assisted.
- CLEAN READ: solved with zero BOMBE uses.
- ASSISTED READ: solved with one or more BOMBE uses.
- RETRY CLEAN: available on any closed dispatch; resets dials and hint count; a clean replay upgrades the stored rating from ASSISTED READ to CLEAN READ. A CLEAN READ is never downgraded.

## 4. Content inventory

### 4.1 Campaign

60 intercepts across 6 chapters of 10. Every dispatch has three hand-written English pages. Chapter lengths grow from short phrases ("MEET ME / AT THE CAFE / AT NINE") to longer final lines ("READ THE THREE PAGES / KEEP THE CALL SIGN / TILL MORNING COMES").

| Chapter | Name | Subtitle | Intercepts |
|---------|------|----------|------------|
| I | THE CAFE TABLE | Short lines on a marble tabletop. | 10 |
| II | THE DRAWER WIRE | The table hides a drawer, and the drawer hides a key. | 10 |
| III | THE SUGAR BOWL | Notes folded small and tucked under porcelain. | 10 |
| IV | THE SEVEN MARKS | A coin carries the password across the room. | 10 |
| V | THE ARCHIVE ROOM | Ledgers, shelves and the copyist's quiet hand. | 10 |
| VI | THE LAST DISPATCH | Three pages that turn a convoy north. | 10 |

Campaign rotor triple for zero-based level index i is (b, (b + 5) mod 12, (b + 9) mod 12) where b = i mod 12 over rotor ids I..XII (zero-based 0..11). Campaign crib page is chapter // 2 clamped to 2 (chapters I-II page I, III-IV page II, V-VI page III); the crib is the longest word on that page.

### 4.2 Rotor Museum (12 original wheels)

| Id | Name | Ring | Bench | Writing character |
|----|------|------|-------|-------------------|
| I | THE SAUCER | K | Cafe table | A shallow wheel rescued from a saucer. |
| II | THE DRAWER WIRE | D | Drawer bench | Folded from a drawer spring. |
| III | THE SUGAR BOWL | R | Cafe table | Worn smooth under porcelain. |
| IV | THE SEVEN MARK COIN | H | Coin bench | Seven punch marks set the wiring. |
| V | THE LEDGER RIBBON | M | Archive room | Cut from a ledger binding. |
| VI | THE COLD CUP | T | Window table | A rusted contact became a feature. |
| VII | THE NYHAVN BELL | B | Harbour wall | Salvaged from a harbor bell box. |
| VIII | THE PAPERCLIP | G | Copy desk | The lightest wheel on the bench. |
| IX | THE MATCHBOX | P | Cafe table | Stored in a matchbox through wet months. |
| X | THE THERMOS | W | Harbour wall | Wrapped in a flask sleeve for night watch. |
| XI | THE COPYIST | F | Copy desk | Rebuilt from three broken wheels. |
| XII | THE WINDOW TABLE | N | Window table | The last and quietest wheel. |

Each rotor has a deterministic fixed-point-free wiring generated from seed 20261229, its inverse, a ring letter, a bench, and a short provenance line. Museum pages show 6 cards per plate (two plates). Rotor files open only for wheels seen in a solved dispatch; the ledger records which rotor ids were seen. After solving all 60 intercepts, all 12 wheels are unlocked.

### 4.3 Daily Telegram

366 date keys MM-DD covering every day of 2026 plus 02-29. Each date has a unique three-page dispatch assembled deterministically from curated English phrase pools (OPENERS x MIDS x CLOSERS) using fixed modular stride indices with collision skipping until 366 unique combinations exist. Daily rotor triple for sorted date index di is (base, (base + 4) mod 12, (base + 8) mod 12) where base = (5 * di + 2) mod 12; window letters come from a private generator seeded 19410316; the daily crib page is di mod 3. Daily solves store their own date-keyed rating and unlock rotors. No streak, no timer, no penalty for a missed day.

### 4.4 Crib generation

Each dispatch chooses one page (campaign: chapter // 2 clamped to 2; daily: date index mod 3) and takes the longest word on that page as its crib. Tests assert that every campaign crib is a whole word on its named page and appears in the page plaintext, and every dispatch crib is present on its page.

## 5. Flow and screens

- TITLE: brand line, title, progress (INTERCEPTS n/60, ROTORS n/12), illustration of three parchment pages behind a brass A wheel, BEGIN/CONTINUE, DAILY TELEGRAM plus today's date, ROTOR MUSEUM, SETTINGS, HOW TO READ.
- MANUAL ("HOW TO READ"): five illustrated rules on a parchment sheet with a three-page/three-rotor diagram; START READING and TITLE.
- LEDGER: chapter selector (< >), chapter name/subtitle/progress, 5x2 brass tokens per chapter (clean gold, assisted copper, open dark), CONTINUE CHAPTER, HOW TO READ, TITLE. Any dispatch may be opened in any order.
- GAME (campaign or daily): top bar back to LEDGER or TITLE, INTERCEPT n/60 or DAILY TELEGRAM with date, chapter name, HINTS counter; parchment card with AS RECEIVED wire copy, PAGE I/II/III live text, CRIB NOTE; three brass/copper/steel dials with +/-, wheel hit zones, rotor names; BOMBE and RESET; solved overlay with wax seal, rating, NEXT or BACK TO TITLE/RETRY.
- ROTOR MUSEUM: 6 cards per plate, PREV/NEXT, TITLE; locked cards read UNSEEN and ignore taps; unlocked cards open DETAIL with large wheel, wiring alphabet, provenance, BACK TO MUSEUM/TITLE.
- SETTINGS: SOUND ON/OFF, ERASE PROGRESS (two taps within three seconds), local-save explanation, fiction statement, version v1.0, TITLE.

## 6. Visual, audio and accessibility

- Palette: espresso (#1a110d-ish), deep wood panels, brass (#f3c969 / #ffe1a3), copper (#e28b55), parchment (#f1dfbd), dark ink (#2a1c12), muted tan. Compare One Space's midnight indigo/cyan terminal: the two books share only the Compile Errors header line.
- Typography: Lato Black/Bold/Regular for titles and body, ShareTechMono for labels and wire copy (all OFL, bundled offline).
- Icon: 1024x1024 RGB, espresso gradient, three fanned parchment sheets, brass 26-tooth A rotor, THREE PAGES wordmark.
- Motion and juice: clock dials, rotating wheel tick marks, live page text, shake on invalid? No fail state; wax seal stamp, sound toggle.
- Audio: fully synthesized at runtime: click, dial ratchet, bombe settle, success chime, alarm tint. Sound defaults on and can be switched off.
- Accessibility: dark ink on cream parchment for all readable puzzle text; page identity carried by PAGE I/II/III labels and roman numerals, not colour alone; crib word is both tinted and framed; unsolved pages are labelled, solved state is written CLEAN READ/ASSISTED READ plus seal; dial positions are fixed left-to-right under engraved names; wheel controls have both buttons and large wheel zones; layout reflows for 360x640, 360x780 and 480x640.

## 7. Technical architecture

- `tools/gen_levels.py`: Python stdlib content generator. Seed 20261229. Emits `data/levels.json` with 12 rotors, 6 chapters, 60 campaign levels and 366 daily entries (117,101 bytes).
- `scripts/engine.gd`: pure static rules: char_index/index_char, rotor_defs_for, decrypt_through/encrypt_through, decrypt_page/decrypt_pages, pages_match_plain, starts_string, is_solution, initial_starts, step_rotor, bombe_reveal, rating/rating_rank, first_unsolved(_in_chapter), level_by_id, count_solved, format_cipher, page_label, word_contains.
- `scripts/main.gd`: single Control scene. Owns screens, buttons map, dial hit zones (`wheel_hits`), live decryption cache, save/load, settings and runtime audio synthesis.
- Save: `user://three_pages_save.json` with keys solved (id -> true), ratings (id -> CLEAN READ/ASSISTED READ), daily (YYYY-MM-DD -> rating), seen (rotor id -> true), settings {sound: bool}, current. Missing/corrupt data is normalized to a clean profile.
- `scripts/capture_shots.gd`: real-window deterministic capture driver. `TPG_SHOT_DIR` and `TPG_SHOT_TAG` control output; fixed today_override 2026-12-29; drives buttons and wheel zones and asserts pointer up/down/wheel plus solve CLEAN READ.
- `export_presets.cfg`: iOS preset, team 98KA35Y747, bundle com.lixing.compileerrorsthreepages, version 1.0 build 1, min iOS 16.0, targeted_device_family=0, export_project_only=true.
- CI: `.github/workflows/ci.yml` imports, boots, runs rules and UI smoke, repaints icon, captures three resolutions, recomposes store frames/web shots/contact sheet, runs check_pages and uploads artifacts.

## 8. M2 verification evidence (2026-12-29, local Windows)

| Gate | Result | Evidence |
|------|--------|----------|
| Rule and content tests | PASS 68,022 checks, 0 fails | `tests/test_rules.gd` on Godot 4.8: rotor wiring/inverse per character, chapter/data integrity, ASCII pages, cipher length/space preservation, non-plaintext, crib whole-word, encrypt-then-decrypt closure, rotor ladder property, format_cipher 5/10/11, daily uniqueness |
| UI full-flow smoke | PASS 209 checks, 0 fails | `tests/smoke_ui.gd`: boot, buttons and pointer paths, wrap at A/Z, wheel upper/lower zones, live ladder page I only, clean solve, saved state, lock after solve, BOMBE assisted, RETRY CLEAN upgrade, ledger, chapter continue, manual, museum lock/unlock/detail, daily clean/assisted/upgrade, settings sound, two-tap erase, then all 60 intercepts solved through the UI path and all 12 rotors unlocked |
| Three-resolution captures | PASS 42 PNGs | std 14 at 360x640, tall 14 at 360x780, wide 14 at 480x640; pointer_ok=true all three |
| Visual inspection | PASS | contact sheet reviewed; fixed manual title overlap, museum/detail title collision, long wheel card names, settings default sound, tall title spacing |
| Store frames | PASS 14 PNGs | iphone-01..08 1320x2868, ipad-01..06 2064x2752, reviewed sample |
| Web gallery | PASS 12 JPEGs | 360x640 q88 progressive in web/shots |
| Pages bundle | PASS | index/privacy/support + offline fonts and icon; `tools/check_pages.py` |
| ASCII guard | PASS | all HTML, GDScript, data, Python tools, docs checked for non-ASCII bytes |
| CI | PASS after first push | GitHub Actions CI run `52473539204` success; Pages build run `52473533097` success; root/privacy/support all HTTP 200 on 2026-12-29 |

## 9. Pre-release engineering retrospective (M2)

This is an engineering retrospective only. Live-user metrics (exposure, product page views, conversion, downloads, retention, sessions, crashes, ratings, refunds) do not exist yet and must not be invented. The final postmortem required by the release skill will be written after App Store review and real user data exist.

### What worked

1. Ladder-first rule design gave a one-glance mental model and a strong live demo: the first wheel visibly opens the first page while pages II and III remain noise. It also produces an exact rotor influence property that the tests can prove exhaustively rather than sample.
2. Pure static engine plus a thin Control screen kept the rule tests independent of rendering. 68,022 checks run in seconds headless, and the same functions power the live UI.
3. Deterministic capture driver exercised real pointer hit zones, not just internal methods. It caught that taps had to work on both buttons and wheel halves and proved wrap-around at A/Z.
4. Fictional framing was baked into data and copy from the start: invented rotors, invented wiring, invented cafe, no real equipment. This reduces review risk and keeps the game in puzzle fiction.
5. Three-resolution capture caught layout collisions invisible at 360x640: manual header overlapped the BACK button at 360 width, and museum/detail titles collided with their back buttons. Both were fixed before store frames were composed.

### What hurt / what to change

1. Test expectation bug on format_cipher (10-letter vs 11-letter string) was written before the test ran; the first suite reported 1 fail in 68,021. Fix was a test correction, not an engine change. Lesson: write boundary examples with input lengths next to expected groups.
2. Smoke-test assumptions about chapter continuation (expected chapter 2 but UI was on chapter 5) and initial progress count were wrong; test had to be corrected. Lesson: assert derived state from the current screen rather than hard-coded indices.
3. Museum card names truncated at 360 width; detail title risk for THE SEVEN MARK COIN was not obvious from the short title. Lesson: capture longest strings in every component; dynamic fit or display short names.
4. Settings screenshot initially showed SOUND OFF because the capture reset profile with sound off. Lesson: screenshots should show the default user state where practical.
5. First title art formula looked fine at 360x640 but left a large gap at 360x780. Lesson: art centering should respond to spare height with an explicit formula and be verified on all three targets.

### Open hypotheses to validate after release (not facts)

- H1: A $3.99 price with 60 campaign dispatches and a 366-day daily cadence is perceived as fair value. Needs real conversion and refund data.
- H2: The three-dial wheel interaction is comfortable on a phone thumb. Needs device analytics/session data and reviews.
- H3: The crib word makes early intercepts quick while later longer lines create enough depth. Needs completion distribution and drop-off by intercept from App Store Connect / game analytics only if such analytics exist; there is no in-app analytics SDK, so this stays a hypothesis unless real user reports arrive.
- H4: The warm cafe theme differentiates from the cold terminal of Book 04 in screenshots. Needs store exposure click-through comparison.

### Skill/flow learnings to carry forward

- Capture layout is part of the test matrix, not a cosmetic afterthought: 360-wide review is mandatory for every header with a back button.
- Deterministic generators should be paired with invariants in tests (permutation, inverse, no fixed points, cipher != plain, page isolation by rotor index).
- Headless UI smoke can cover the entire campaign sweep quickly and should be run before every store composition.
- All player-facing text, comments and docs must stay ASCII; run the guard after docs are written.

## 10. Book 06 (Compile Errors: The Dish, v28) - entry thresholds

Book 06 is a colony-inhibition grid-growth puzzle (90 levels, six chapters, daily dish, strain codex, minimum-drop rating). Before M1 starts, carry these gates forward:

1. Determinism and solvability: every level must be a finite deterministic grid simulation; tests must prove every shipped level reaches zero bacteria within its allowed drop/turn budget from the stored reference solution, and that the reference cost equals the minimum found by an independent brute-force or BFS/IDA* check on small boards.
2. Monotonic growth invariants: verify with property tests that the simulation is deterministic, bounded to grid cells, and that a drop can never increase the bacterial count once applied; test a no-op turn and an idempotent completed state.
3. Anti-softlock and recovery: every level must offer RESET and UNDO/RESTART; a dead board must never be the only state. UI smoke must include a board that cannot be cleared on the first placement plan and recover via RESTART.
4. Difficulty and readability: run a scripted solver across all 90 levels and report minimum drops, maximum turns, and branching factor; reject any level whose stored solution is not minimal. Ensure agar/bacteria/fungus colours remain distinguishable for deuteranopia and protanopia (shape or pattern backup, not colour alone).
5. Screenshot matrix: from M2 onward capture 360x640, 360x780 and 480x640 for all 14 screens; check every header with a back button for overlap at 360 width; test longest strain names in cards and detail before composing store frames.
6. ASCII and fiction: all copy, comments, docs, data ASCII; every organism/strain/lab named as original fiction; no real medical claims or real persons.
7. Test hygiene: write input lengths beside boundary expectations; derive smoke flow indices from current UI state; rerun rule and smoke tests after every test-only edit and report actual counts only.
8. Asset pipeline: 1024x1024 RGB icon, 14 store frames (8 iPhone 1320x2868 + 6 iPad 2064x2752), 12 web shots, pages 200 on three URLs, CI green, then ASC metadata and archive.

## 11. Next steps after this document (status as of 2026-12-29)

1. DONE: repository lm203688/three-pages pushed, Pages live, CI green, all three pages return 200.
2. DONE: ASC bundle ID and app record created via web, metadata/price/availability/privacy/screenshots filled, Xcode 27 build 1 archived and uploaded via GitHub Actions, review recording attached, submission WAITING_FOR_REVIEW. See section 12 for exact IDs and states.
3. PENDING: on READY_FOR_SALE share https://apps.apple.com/app/id6853511741, then run the Windows local backup (zip plus extracted project, excluding .git, .godot, build caches and all credentials) into the ThreePages folder of the iOS game backup directory and update that folder's backup manifest and verification JSON.
4. Postmortem recorded at submission in `references/postmortems/three-pages.md`; refresh it with real App Store Connect metrics when available, then start Book 06 using the thresholds above.
## 12. Final ship record and postmortem at submission (2026-12-29)

This closes the release engineering loop. Live-user metrics still do not exist at submission time; every statement below is a measured local/CI/ASC fact, and anything about player enjoyment, conversion or retention remains a hypothesis until real App Store Connect data exists.

### Ship facts

- App Store Connect App Apple ID `6853511741`; bundle `com.lixing.compileerrorsthreepages` (resource `CD3PRLN9GZ`); SKU `threepages-ios-001`; title `Compile Errors: Three Pages`; subtitle `Decode the Three Pages`.
- Version 1.0 `34d5b456-db7d-4940-ae00-7b1d71c3ac27`; build 1 `73aed33a-6afa-4701-8004-c2d79a62c697` VALID (minOsVersion 16.0, usesNonExemptEncryption False), bound with HTTP 204.
- Archive workflow `lm203688/followdeck-ios/.github/workflows/threepages-ios-archive.yml` commit `0ff4345d1d48477e33a60ac69cd41cd0d583ea26`; runs `52474196326`, `52475402572` and `52487405744` were auto-cancelled after 15 minutes queued; redispatch run `52489955621` completed success at 2026-12-29T09:24:03Z on runner GitHub Actions 1000104495.
- Repository `lm203688/three-pages` main `57f650ebdf3c50fd59e7507a1049eaa079d6cd79`; CI run `52473539204` success; Pages build run `52473533097` success; all three public URLs HTTP 200.
- Store metadata stored and read back: description 2,909 characters, promotional text 155, keywords 86; price USD 3.99 schedule created (201); category GAMES / GAMES_PUZZLE / GAMES_BOARD; age rating FOUR_PLUS from the truthful questionnaire; copyright `2026 Xing Li`; App Privacy Data Not Collected published via web; availability 175 territories with only CHN unavailable (174 on).
- Screenshots: 8 iPhone 1320x2868 + 6 iPad 2064x2752, all COMPLETE.
- Review recording: review-lab `x11-demo` run `52475339511` success, artifact `18126010666`; raw 115.0 s, blackdetect head 0-2.6 s and tail 110.8-114.95 s; trimmed to 108.10 s, 720x1280, 20 fps, H.264, 2,169,201 bytes, MD5 `53a312c197d49d942183a106dc4de2bb`; contact sheet inspected; ASC attachment `9b927a01-4db1-48df-ae7d-e572aeaa31e8` COMPLETE; review detail `b0434d4b-8b7e-4013-84a6-e0b00c122880` notes 3,351 characters, demoAccountRequired false.
- Submission `8c884321-2b19-4d44-a905-8fbe639372b6` submittedDate 2026-12-29T09:27:11.731Z; submission state WAITING_FOR_REVIEW; version appStoreState and appVersionState WAITING_FOR_REVIEW.

### What worked in the release phase

1. Reusing the proven One Space scripts (setup, recording attachment, submit, archive workflow) with only IDs and copy changed kept the ASC write surface small and readable.
2. The recording driver exercised the real screens end to end (title, BEGIN, two intercepts with CLEAN READ, RETRY CLEAN upgrade, ledger, daily telegram, rotor museum detail, manual, settings) and produced a clean 108.10 s portrait recording on the first review-lab run.
3. Black-frame trimming produced a recording with no black segment over the detection threshold; the contact sheet confirmed every section was visible.
4. Full read-back after each write (screenshots COMPLETE, attachment COMPLETE, notes length, availability off-list, price schedule, build VALID) caught nothing at submission because each gate was checked before moving on.
5. After the build became available, binding (204), submission creation (201), item attach (201) and submit (200) ran in one pass; submission and version both moved to WAITING_FOR_REVIEW with a submittedDate.

### What hurt and the concrete fix

1. `xcode-27` runner availability was intermittent: three dispatches (`52474196326`, `52475402572`, `52487405744`) sat queued for 15 minutes and were auto-cancelled with no steps and no runner. Redispatching the same workflow (`52489955621`) got a runner in seconds and completed green; no YAML or signing change was needed. Fix: do not rewrite the workflow or change labels for a queue-only failure; inspect `jobs` for empty steps/runner, redispatch, and keep concurrency unchanged.
2. `GET /v1/builds?filter[app]=6853511741` returned an empty list even after upload success. Fix: read `GET /v1/apps/6853511741/builds?limit=10` and then poll `GET /v1/builds/{id}`; the build was PROCESSING and turned VALID about a minute later.
3. `whatsNew` PATCH still returned 409 STATE_ERROR after binding build 1. Fix: accepted as optional for a first 1.0 release and left empty; submission succeeded.
4. Draft description length was noted as 2,839 characters while App Store Connect stored 2,909 (text itself matched after write); the checklist now records the stored value. Fix: record the server-read length, not a hand count.
5. The release notes draft said "finalize after recording attachment"; after upload the notes grew from 2,281 to 3,351 characters with an explicit recording section describing the real flow. Fix: keep notes and the actual recording content in sync and re-read both at submission.

### Scope truth and open hypotheses

- Scope shipped: 60 campaign intercepts across six chapters, 12 rotor files, 366 daily telegrams, three hand-written English pages per dispatch, offline local save, no ads, no IAP, no network, no account, no analytics. None of the 60 intercepts or 12 rotors was cut.
- H1 (price fairness at USD 3.99), H2 (three-dial thumb comfort), H3 (difficulty curve and drop-off), H4 (warm cafe theme differentiation) remain hypotheses; no live-user data exists yet.
- On READY_FOR_SALE: share https://apps.apple.com/app/id6853511741, run the Windows local backup into the ThreePages folder of the iOS game backup root on the Windows desktop (zip plus extracted; source, 23 in-app screenshots, 16 store frames, metadata, pages, release artifacts; exclude `.git`, `.godot`, build caches and all keys/tokens/credentials) and update the backup manifest and verification JSON. Then refresh the postmortem with real ASC metrics and start Book 06 from section 10 thresholds.
