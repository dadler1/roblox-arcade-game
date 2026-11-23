# Verification: batch 322 (R-0026 annex, R-0044 bumper cars, R-0051 prize shimmer)

Owner id `verifier-batch322`. Date 2026-11-23. Git HEAD at the start of Studio work: `c9888b6`. Result: no requirement reaches `verified`. R-0026, R-0044 and R-0051 stay `built`. I did not fix, save or publish anything.

The engine passes most rows. Six items stay open. They are one console warning, one mog timing row, one old room count and one missed first spark. Two more checks need Daniel or a key.

## Setup

- Studio was open but the Studio MCP showed no instance for about 10 minutes. The PO asked Daniel to connect the plugin. After that `list_roblox_studios` showed "[RELEASE] Aura Arcade" (placeId 138310403112781, Edit).
- I reset Studio to BelowNormal priority (it was Normal). I used no computer-use input. A Roblox player client (pid 105484) ran on the same machine during the stretches.
- Tool used for the push: `scripts/studio/sync-to-head.py`, last commit `98f3374` (`git log -1 -- scripts/studio/sync-to-head.py` at the start). The receiver (`backup-receiver.py`, port 34891) started fresh at 13:07.
- Offline: `lune run tests/run prizeshimmer` 26,285 checks, `wheel` 1,237, `economy` 411, `bumper` (5 spec files) 25,039, `rehearsal` 273, `ledger` 2,202: 0 failed. I did not run `scripts/check.sh --summary`.

## 1. Script push with sync-to-head.py (Backlog first-use item)

Studio was 4 scripts behind git HEAD: `client/BumperDrive`, `shared/BumperRules`, `shared/Config` and `shared/PrizeShimmer`. The tool printed the plan. With `--apply` it found that the receiver serves HEAD's bytes for all 4. The snippet ran in the Edit datamodel. Every line ended `ok`, with no `MISSING`. The re-check says `0 differ (268 scripts)`.

Studio was brought to HEAD by a script push of 4 scripts. Rojo was not running. The snippet assigned only `Source`. The place is not saved or published.

Evidence: `docs/reviews/batch-322-verify/sync-apply-output.txt`, `sync-recheck.txt`, `studio-hashes-before.txt`.

Caveat: the raw 268-line `studio-hashes.luau` answer was too long to save byte for byte. I built `studio-hashes-before.txt` from the repo hashes and put the Studio values of the 4 differing lines in it. The values come from the same call. After the push I read the raw answer again (268 lines, the 4 lines equal HEAD) and the receiver's `/sync` check said `0 differ`. A future run needs a way to save the raw answer: the Edit datamodel can post it to the receiver.

## 2. The rehearsal in 4 stretches (all with `0 differ` and a clean `restore`)

| Stretch | Run id | Lock | Real time | Calls | Result |
|---|---|---|---|---|---|
| 1 world and stations | 2026-11-23-200841 | 13:08:40 to 13:11:13 | 2.6 min | 12 | 61 of 63 rows pass; 2 console rows FAIL (one warning) |
| 2 living and regulars | 2026-11-23-201113 | 13:11:13 to 13:13:39 | 2.4 min | 11 | 25 of 26 rows pass; `zone_grades` FAILS |
| 3 casual mog (and the spark check) | 2026-11-23-201343 | 13:13:39 to 13:16:10 | 2.5 min | 13 + 12 | 24 of 25 rows pass; `mog_beats` FAILS |
| 4 tournament | 2026-11-23-201613 | 13:16:13 to 13:17:07 | 1.9 min | 10 | 23 of 23 rows pass (champion after 26 s) |

The plan estimated about 4 minutes a stretch. The real times are 1.9 to 2.6 minutes.
Rows: `docs/reviews/batch-322-verify/rehearsal-stretch1.txt` to `rehearsal-stretch4.txt`.

**The playtest cannot post its parts.** Every Server phase answered "REPORT NOT SAVED: Assistant HTTP permissions are not configured" (see `docs/studio-gotchas.md`, motion capture facts). So `finish` cannot read any phase. It filed one row `finish/stretch_unknown` (FAIL) in each stretch. This is a limit of the harness.

I copied each phase's rows by hand into the stretch files. `living` and `mog_beats` both answered inside the 60 s limit (59.9 s and 17.2 s). No call needed a retry.

## 3. Spark check after card 320 (R-0044)

In run C the client already knew the pair. 3 bumps gave 3 bursts at the contact point, with one pooled part and 0 bursts in 2 s of idle. In run B the first bump after the watcher came into range gave no burst, so that run counted 2 of 3. A watcher 378 studs away got 0 bursts and no part (correct). Details: `docs/reviews/batch-322-verify/sparks-320.txt`.

## 4. Published equals git (Backlog 300): BLOCKED

`compare-hashes.py` reads a hashes list of a place. The live place has no list: the only way to read the published scripts is an Open Cloud key, and no key exists (Needs Human). I did not look for a key and did not use `open_cloud_invoke`. Lead for the PO: the open place was 4 scripts behind HEAD before my push. Those scripts changed in commits 90e1d7b, 7ca95f3 and f48684d, after the publish at e43b332. If Daniel published the open place as it was, the live game does not hold them.

## 5. R-0051 Common star (peak 0.5) at 15 fps

Recorded 8.06 s, 750x381, Wheels list open, 121 frames, 15.0 fps, longest gap 0.078 s. I opened the sheet and the crop sheet. At 1x the 12 sheet frames show no Common star. In the 3x crops it is a white plus. It is faint for part of each 3.5 s cycle and clear at t 2.3 to 4.0 s. At peak it changes 38 pixels by more than 60 of 255 (a plus about 7 pixels wide).

Daniel judges whether this reads. The recording rate does not hide the star. Evidence: `r0051-common-star.txt`, `chips-750-basic.png`, `shimmer-commons-750.sheet.png`, `shimmer-commons-750.strip.png`, `common-star-luminance.txt`, `star-pixel-diff.txt`.

## Requirement table

| Req | Criterion | Check run | Result | Evidence |
|---|---|---|---|---|
| R-0026 | 1 old names gone | `west_sealed` (3 probes), `old_names` (230 texts), `sky_door_open` | pass in the open place; the published game is BLOCKED | rehearsal-stretch1.txt |
| R-0026 | 2 annex seats and pays | `seats_registered` 94 of 94; `station_BasketToss_1`, `station_SpellVolley_1` seat; `economy` 411 | partial: one seat per type, no match start on all 5 annex stations | rehearsal-stretch1.txt |
| R-0026 | 3 routes keep working | `reachability` 110 of 110, `sky_door_open`, `contract` | pass; `door-clearance.luau` not run | rehearsal-stretch1.txt |
| R-0026 | 4 DJ and dancers off, no data effect | none run | not run (offline code and the profile fixture were not in this batch) | none |
| R-0026 | 5 plates and budget | `budgets` 36 of 36 within limits | pass for the budget; design-review lens not run | rehearsal-stretch1.txt |
| R-0044 | 1 drivable rink on 4 devices | `bumper_prompts` (6 bays), `bumper_bounce` (0.07 s, upright 1.00), `bumper_avatar`, `bumper_park`; sparks | partial: no real keyboard, touch or gamepad, no 4-device run, no two real players | rehearsal-stretch1.txt, sparks-320.txt |
| R-0044 | 2 no rewards | `bumpernoreward` spec 0 failed | pass offline | spec run |
| R-0044 | 3 placement approved, original | not in this batch | not run | none |
| R-0044 | sparks (3 bumps, 3 bursts) | probe, 3 runs | pass warm (3 of 3); first bump after entering range missed (finding 5) | sparks-320.txt |
| R-0051 | 1 every tile shimmers, rarer stronger | 15 fps strip, crops | Epic, Legendary and Rare read; Common peak 0.5 is faint (Daniel's call) | r0051-common-star.txt |
| R-0051 | 2 flash-safe, reduced motion | `prizeshimmer` spec 26,285 checks | pass offline; WCAG 2.3.1 cited in 90e1d7b; no official Roblox rule exists | spec run |
| R-0051 | 3 odds, costs, payouts unchanged | `wheel` 1,237, `economy` 411 | pass | spec run |

## Findings (nothing fixed; the PO makes the tickets)

| # | Req | What was seen | Evidence |
|---|---|---|---|
| 1 | rig | Playtest datamodels cannot post parts, so `finish` files `finish/stretch_unknown` and the rows are copied by hand. The task expected `finish` to post the Phases filed. Daniel can allow the domain for playtests. | rehearsal-stretch1.txt |
| 2 | R-0044 / mog | `mog_beats` FAILS: 13 beats, worst offset 33 ms, 2 over 25 ms (`sweep` +32, `sweep` +33). Studio ran at BelowNormal with a player client open, so a load effect is possible. Not re-run. | rehearsal-stretch3.txt |
| 3 | R-0026 | `zone_grades` FAILS only on the count: 13 rooms checked, none off its brightness, but `tests/adapters/rehearsal.luau:2014` demands 14. The count is out of date after the lounge and jam rooms went. | rehearsal-stretch2.txt |
| 4 | console | Stretch 1: `console_server` and `console_client` FAIL on `[Warning] ContentId: rbxassetid://128534018977593 failed due to: Asset content representation is being generated` (the CandyUfo texture). Stretches 2 to 4: 0 errors, 1 allowlisted warning. A one-time asset warning, not on `console-allowlist.json`. | rehearsal-stretch1.txt |
| 5 | R-0044 | The first bump after a watcher comes into range gave no spark (1 case, run B). Cause not investigated. | sparks-320.txt |
| 6 | R-0026 / published | Published equals git is BLOCKED (no key). The open place was 4 scripts behind HEAD (section 4). | sync-apply-output.txt |

## Not verified

- Real keyboard, touch and gamepad.
- Two real players and the audible thud.
- Daniel's walk of the annex (Backlog 282) and his look at the spin menu (Backlog 298).
- The 4-device UI pass, `door-clearance.luau` and the design-review lens.
- The R-0049 windows pass (skipped on order).

## Hand-off
- Done: a 4-script push (`0 differ`), the 4 rehearsal stretches, the spark check, the Common star recording, this report, the evidence and the ledger notes. The commit hash is in the chat report.
- Unverified: published equals git (needs an Open Cloud key). Real input and two real players. Daniel's walk and look. Whether the Common star reads (Daniel).
- Files held: none. I release the claims after the commit. I released the Studio lock.
- Next session needs: this report and `docs/reviews/batch-322-verify/`. Read findings 2 to 5 first. The open place holds the 4 pushed scripts and is NOT saved or published.
- Outstanding items: the PO logs these as Backlog cards.
  1. Allow HTTP in playtests so `finish` files the parts.
  2. Update the `zone_grades` room count in the adapter.
  3. Check `mog_beats` timing at normal priority.
  4. CandyUfo texture warning on first load.
  5. First spark after a watcher enters range.
  6. Published equals git (Needs Human: Open Cloud key, Backlog 300).
