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
| CI workflow | LOCAL ONLY | `.github/workflows/ci.yml` written; first push pending |
| GDD and M2 retrospective | DONE | `docs/GDD.md` with formal rules, evidence, M2 retrospective, Book 06 thresholds |
| Metadata draft | DONE | `docs/APP_STORE_METADATA_DRAFT.md`; counts promo 155/170, keywords 86/100, description 2,839 chars |
| GitHub repository | PENDING | planned `lm203688/three-pages` |
| GitHub Pages | PENDING | planned https://lm203688.github.io/three-pages/ |
| ASC app record | PENDING | bundle `com.lixing.compileerrorsthreepages`, SKU `threepages-ios-001` not yet registered |
| Metadata / screenshots / price / privacy / availability / age | PENDING | planned USD 3.99, 174 territories excluding CHN, Data Not Collected, expected 4+ |
| Xcode 27 / iOS 27 archive upload | PENDING | reuse archive workflow pattern with concurrency |
| Review recording | PENDING | `review/` reserved empty |
| Review submission | PENDING | not submitted |
| Post-release Windows backup | PENDING | on READY_FOR_SALE, back up into ThreePages folder of iOS game backup root (zip + extracted; exclude `.git`, `.godot`, build caches, credentials) and update manifest and verification JSON |

## Next actions

1. Push to `lm203688/three-pages`, enable Pages, verify CI and three page URLs return 200.
2. Create bundle ID and ASC app record via web; fill metadata, price, availability, privacy, screenshots.
3. Add archive workflow and upload build 1; attach review recording; submit and monitor.
4. On READY_FOR_SALE, share the App Store link and run Windows local backup.
5. Write final postmortem with real ASC metrics, then start Book 06 from GDD section 10 thresholds.