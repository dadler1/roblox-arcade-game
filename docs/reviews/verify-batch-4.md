# Verifier report: Studio batch 4

Verifier: `verifier-b4`. Date: 2026-11-25. Checked HEAD: `a4a7b79`. Place: placeId 138310403112781.

## Result
| Check | Result |
|---|---|
| R-0056, criterion 1 (4th cabinet, phone, tablet, desktop) | pass |
| R-0056, criterion 2 (cost 150, shut and open cabinet) | blocked: the open cabinet needs a season item |
| R-0056 status | stays `built`. It is not `verified`. |
| Backup export, commit `25a6d6f` | pass |

Rojo did not run. A script push brought Studio to HEAD for 6 scripts: `client/Menus`, `client/UI`, `client/WheelMenu`, `shared/Config`, `shared/WheelLayout`, `shared/WheelRules`. The sync check then showed `0 differ (278 scripts)`. The check showed the same result at the end. The verifier saved the place (version 703). The verifier did not publish.

## Offline checks
| Command | Result |
|---|---|
| `lune run tests/run wheel` | 4862 checks, 0 failed, 6 spec files |
| `lune run tests/run venuebackup` | 19 checks, 0 failed |
| `lune run tests/run --layer L2 seasonwheel` | 44 checks, 0 failed |
| `scripts/check.sh --summary` | 229210 checks, 0 failed, 199 spec files |

## R-0056 in Studio
Method: the dev command `("menu", "wheels")`, `scripts/studio/measure-ui.luau` and a client script that reads rects. Evidence is in `docs/reviews/verify-batch-4/`.

| Item | 750x381 | 401x778 | 1375x1032 |
|---|---|---|---|
| Order | Basic, Epic, Super Epic, Season 1 | same | same |
| Cabinet size | 171x198 | 361x168 | 228x410 |
| Gap between cabinets | 8 | 8 | 8 |
| Pie | 72 | 92 | 208 |
| Spin | 83x44 | 247x44 | 116x52 |
| Odds | 64x44 | 90x44 | 88x52 |
| Cost stub | 75x28 | 88x30 | 88x30 |
| Smallest tap target found | 44x44 | 44x44 | 44x44 |
| Scroll | none | vertical only, canvas 702, window 615 | none |
| `measure-ui.luau` | no small-text, under-44, gap or off-screen line | same | same |

The one `ROW` line of `measure-ui.luau` passed on each device.

| Criterion (pack) | Result | Detail |
|---|---|---|
| AC3, AC4 | pass | Each cabinet is inside the body width. No cabinets overlap. At 401x778 the season cabinet ends at y 689, and the scroll window ends at y 692. |
| AC5 | pass | The stub is 75 px wide. The pack records this difference from 76 px. Landscape chip discs are 32 px. |
| AC6 | pass | Each cabinet has a pie and four chips. |
| AC7 | pass | The smallest text line on the list and on the season prize list is 16 px. The script found no clipped button text. |
| AC8 | pass | Fill transparency 0.5, veil transparency 0.60 on pie and chips, lock badge, "Coming soon", no Spin button, no goal bar. |
| AC8, taps | pass | A real tap on "Coming soon" left the list open and the balance at 1,020. A real tap on Odds opened the season prize list. The check did not record remote calls. |
| AC12 | pass | The season trim is `#ff3cc8`. |
| AC13 | pass | The season cabinet and its prize list show no countdown, date, "limited", "last chance" or "ends". |
| AC14 | pass (one manual run) | The world `WheelPrompt` opened 4 `Cabinet*` frames. The rehearsal row `wheel_list_four` does not exist. |

Overlap: the script found no overlap between buttons and labels inside a cabinet (750x381, 401x778 and 1375x1032).

Screenshots:
- `phone-landscape-750x381.jpg`, `phone-landscape-season-odds.jpg`
- `phone-portrait-401x778.jpg`, `phone-portrait-scrolled.jpg`
- `tablet-1375x1032.jpg`
- `desktop-1365x768.jpg` (device "Average Windows": four cabinets of 228x410, no scroll)
- `window-926x635-world-prompt.jpg` (Studio window without a device)

Observations (no criterion fails):
1. At 926x635 the cabinets stack and scroll. The third cabinet shows only in part before a scroll.
2. At 401x778 the season cabinet buttons are below the fold before a scroll. AC4 permits this.
3. The season prize list shows "0 prizes" and "Coming soon" for each rarity.

The console showed only the known Rojo plugin asset message.

## Backup export (commit `25a6d6f`)
File: `backups/venue-2026-11-25-143500.json`.

| Item | Result |
|---|---|
| Export | 7080 instances, hash=1769356309, skipped=0, unencoded=0 |
| `MeshPart` records with `CollisionFidelity` | 1056 of 1056 (Box 50, Default 1006). The file of 2026-11-24 12:31 had 50 records without the value. |
| Restore | 0 failed, mesh failures 0, references 51 of 51, `CollisionFidelity` 1056 of 1056 |
| Fingerprint, live and restored | equal (hash=1769356309), `diff`: 0 differ |

The first call ran the export and the restore in one request, and the request timed out. The export file was complete. A second run with a background thread did the restore in 26 s. The verifier removed `Workspace.VenueRestored`.

Finding: the receiver keeps 10 backups. This export removed the tracked file `backups/venue-2026-11-17-145611.json`. The verifier wrote it back from `HEAD`. The next export can remove a tracked backup again.

## Not verified
- The open season cabinet (criterion 2).
- The visual gate: contact sheet, mockup compare and rubric R1 to R10. No `ui-reviewer` ran.
- The list at 768x1024, 667x375 and 640x360. The spin and reveal views on a phone held upright.

## Hand-off
- Done: the commit that adds this report. R-0056 notes and the new backup file are in it.
- Unverified: the items in "Not verified".
- Files held: none, released.
- Next session needs: this report and `docs/cards/season-wheel-cabinet.md`.
- Outstanding items (each one needs a Backlog card):

| Item | Check that closes it |
|---|---|
| Capture the open season cabinet (cards A4h, A4i first). | Studio capture with `Open = true` and a full season pool. |
| Run the visual gate for the wheel list. | `ui-reviewer` contact sheet and mockup compare. |
| Measure the list at 768x1024, 667x375, 640x360, and the portrait spin and reveal views. | `measure-ui.luau` runs. |
| Write the rehearsal row `wheel_list_four`. | `studio-rehearsal` runs the row. |
| Stop the backup receiver from removal of tracked backups. | An export leaves `git status` with no deleted file in `backups/`. |
