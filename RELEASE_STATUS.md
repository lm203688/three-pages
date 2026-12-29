# Release Status - Compile Errors: Three Pages

Last updated: 2026-12-29

| Area | Status | Evidence / note |
|------|--------|-----------------|
| Local Godot project | DONE | `app/` Godot 4.8, `export_presets.cfg` (iOS, team 98KA35Y747, bundle `com.lixing.compileerrorsthreepages`, 1.0 build 1, min iOS 16.0, project-only export) |
| Content data | DONE | 60 campaign intercepts across 6 chapters, 12 rotors, 366 daily telegrams; 3 hand-written English pages per dispatch; 117,101 bytes |
| Rule tests | DONE | `tests/test_rules.gd`: 68,022 checks, 0 fails |
| UI smoke test | DONE | `tests/smoke_ui.gd`: 209 checks, 0 fails, includes full 60-intercept sweep and 12-rotor unlock |
| Three-resolution captures | DONE | `shots/` 14 at 360x640; `shots_tall/` 14 at 360x780; `shots_wide/` 14 at 480x640; pointer_ok and CLEAN READ solve ok at all three |
| App icon | DONE | `assets/icon.png` 1024x1024 RGB; `web/icon.png` |
| Store frames | DONE | `store/iphone-01..08.png` 1320x2868; `store/ipad-01..06.png` 2064x2752 |
| Web gallery | DONE | `web/shots/shot-01..12.jpg` |
| Contact sheet | DONE | `docs/contact_sheet.png` |
| Pages bundle | DONE | `index.html`, `privacy.html`, `support.html`; `tools/check_pages.py` PASS |
| CI workflow | DONE | GitHub Actions CI run `52473539204` success on `lm203688/three-pages`; Pages build run `52473533097` success |
| GDD and M2 retrospective | DONE | `docs/GDD.md` with formal rules, M2 evidence, pre-release retrospective, final ship record, Book 06 thresholds |
| Metadata draft | DONE | `docs/APP_STORE_METADATA_DRAFT.md`; stored counts promo 155/170, keywords 86/100, description 2,909 chars |
| GitHub repository | DONE | `lm203688/three-pages`, main commit `57f650ebdf3c50fd59e7507a1049eaa079d6cd79` |
| GitHub Pages | DONE | https://lm203688.github.io/three-pages/ , /privacy.html , /support.html all HTTP 200 on 2026-12-29 |
| ASC app record | DONE | App Apple ID `6853511741`; bundle `com.lixing.compileerrorsthreepages` (resource `CD3PRLN9GZ`); SKU `threepages-ios-001`; created via ASC web |
| Metadata / screenshots / price / privacy / availability / age | DONE | Title `Compile Errors: Three Pages`, subtitle `Decode the Three Pages`; copyright `2026 Xing Li`; category GAMES / GAMES_PUZZLE / GAMES_BOARD; USD 3.99 price schedule 201; Data Not Collected published via web; availability 175 territories with only CHN off (174 on); age rating 4+; 14 screenshots (iphone set `82111012-aa87-4625-b537-6d032999e1c4` 8 + ipad set `7c38c3e5-4dea-4164-9b2c-59edc537f438` 6) all COMPLETE |
| Xcode 27 / iOS 27 archive upload | DONE | workflow `lm203688/followdeck-ios/.github/workflows/threepages-ios-archive.yml` commit `0ff4345d1d48477e33a60ac69cd41cd0d583ea26`; runs `52474196326`, `52475402572`, `52487405744` were auto-cancelled after 15 min queued on `xcode-27`; redispatch run `52489955621` success 2026-12-29T09:24:03Z; build 1 `73aed33a-6afa-4701-8004-c2d79a62c697` VALID (minOsVersion 16.0, usesNonExemptEncryption False), bound to version 1.0 (204) |
| Review recording | DONE | review-lab `x11-demo` run `52475339511` success, artifact `18126010666`; raw 115.0 s trimmed of black head/tail to 108.10 s, 720x1280, 20 fps, H.264, 2,169,201 bytes, MD5 `53a312c197d49d942183a106dc4de2bb`; contact sheet `review/contact_record.png` inspected; ASC attachment `9b927a01-4db1-48df-ae7d-e572aeaa31e8` COMPLETE; review detail `b0434d4b-8b7e-4013-84a6-e0b00c122880` notes 3,351 chars, demoAccountRequired false |
| Review submission | DONE | submission `8c884321-2b19-4d44-a905-8fbe639372b6` state WAITING_FOR_REVIEW, submittedDate 2026-12-29T09:27:11.731Z; item `OGM4ODQzMjEtMmIxOS00ZDQ0LWE5MDUtOGZiZTYzOTM3MmI2fDZ8ODk5MjAxNjA4`; version 1.0 (`34d5b456-db7d-4940-ae00-7b1d71c3ac27`) appStoreState and appVersionState WAITING_FOR_REVIEW; `whatsNew` PATCH returned 409 and was left empty (non-blocking for first release) |
| Post-release Windows backup | PENDING | on READY_FOR_SALE, back up into `C:\Users\xing\Desktop\应用\游戏\iOS游戏备份\ThreePages` (zip + extracted; source, 23 in-app screenshots across three resolutions, 16 store frames, metadata, pages, release artifacts; exclude `.git`, `.godot`, build caches, keys/tokens/credentials) and update `备份清单.md` and `备份校验.json` |

## Next actions

1. Read-only monitor the submission and version state until Apple moves it to IN_REVIEW / READY_FOR_SALE or a rejection state.
2. If rejected, read the review detail / submission messages and ASC web submission thread, fix the concrete issue, then resubmit on the same submission (item resolved:true -> submitted:true) or with the proper replacement path.
3. On READY_FOR_SALE, share https://apps.apple.com/app/id6853511741 and run the Windows local backup into `ThreePages`, updating `备份清单.md` and `备份校验.json`.
4. Refresh `references/postmortems/three-pages.md` with real App Store Connect metrics when they exist (exposure, product page views, conversion, downloads, retention, crashes, ratings, refunds), distinguishing measured facts from hypotheses, then start Book 06 from GDD section 10 thresholds.