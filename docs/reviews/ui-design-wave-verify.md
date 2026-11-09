# UI design wave: verification (wave `ui-design-wave`)

Verifier `verifier-ui-design`, 2026-11-09, Sonnet, HEAD `e562270`. Requirements R-0037, R-0039, R-0040, R-0041. Evidence: `ui-design-wave-verify/offline-check.txt`, `ui-design-wave-verify/offline-specs.txt`.

## Result

| Requirement | Result | Why |
| --- | --- | --- |
| R-0037 window family | **blocked** | Every criterion names measured engine output (lit face centre, Close X, Results tab, emoji scan of live TextLabels); Studio could not be brought to the committed code |
| R-0039 art and content | **blocked** | Same: wheel list, Style chips, Shop footer, list snapping and Aura columns need the Studio audit |
| R-0040 board games table shell | **blocked** | Same: touch zones on tablets, Leave two taps, Done lit, board sizes need the real client screens |
| R-0041 arcade follow-ups | **blocked** | Same: share and fill per game and device, the 42 px Leave key in its 48 px tab, phone-upright bands |

No requirement is set `verified`. Each ledger entry got a one-line `notes` addition; no other field changed.

## Why Studio did not run

1. `list_roblox_studios` showed The Mog Arcade open (it got a new `studio_id` once during the session), with Config at 99,401 bytes against 106,728 in the repo and none of the new modules present (`WindowLayout`, `TableShell`, `TableLayout`, `TableArt`, `ListSnap`, `ListSettle`, `CameraModeCopy`). Studio holds none of the four tickets' code: 38 files differ (`git diff ad47b2e^ HEAD -- src`, 300,135 bytes).
2. `rojo serve` started fine, but the Rojo plugin was not connected (Studio restart; Connect needs a click). Studio's `HttpService` refuses 127.0.0.1 on both 8765 and 34891 ("not in the Assistant HTTP allowlist"), so neither `push-scripts.py` nor a loader could pull the files.
3. I asked for computer-use access to Roblox Studio to click Connect; it was denied. The remaining route, pasting about 300 KB of diffs into `execute_luau`, is not safe (the first two verifier runs only patched six small files) and would measure my own patch rather than the build.

So I stopped, as the task says, rather than loop. Nothing was changed in Studio. The Studio lock was taken once for the sync check and released; the helper servers (rojo, the file server) are stopped; no temporary instances exist; the device simulator was never touched.

## Offline (no Studio): all green

| Command | Result |
| --- | --- |
| `scripts/check.sh --summary` | 117,097 checks, 0 failed, 138 spec files, all checks passed |
| `lune run tests/run <name>` windowlayout / menulayout / quests / drawnicons / wheellayout | 1,144 / 199 / 1,217 / 92 / 728 checks, 0 failed |
| stylemenulayout / listsnap / tablelayout / gamelayout / arcadelayout | 130 / 515 / 851 / 16,044 / 2,556 checks, 0 failed |
| arcadescreens / replaycontract / arcadescore / arcadescore3d / judgerubric | 619 / 77 / 368 / 99 / 196 checks, 0 failed |

Replay contract and score specs pass, so the R-0041 claim "no rule or replay change" holds at the spec layer. The Basket Toss HUD score against the Results score was not run in the engine.

## Static greps (done, not enough to verify)

| Id | Check | Seen |
| --- | --- | --- |
| R-0037 criterion 2 | emoji and arrow glyph scan of `src/client` and `src/shared` (comments skipped) | The named items are drawn icons now (no glyph in Snacks, the Buy button or the Wheels link). Still in code: the `Icons.luau` glyph fallback table; gift emoji in `Gift.luau` captions (lines 492, 494, 499, 628); a lock emoji in the `Quests.luau` locked caption (line 944); `▼` pointers in `FirstHint`, `Pointer` and `UIArcade:928`. These match the known gaps (gift and lock glyphs) the builders listed as Backlog; whether any of them shows on a TextLabel on the listed screens needs the live scan |
| R-0039 criterion 2 | Shop footer word count | `SHOP_FOOTER` in `Menus.luau:970` has 11 words, under 12 (the pack's own comment says the same) |
| R-0040 criterion 2 | portrait box and ring face in GameShell, TableShell, Checkers, FourInRow, Mancala | no portrait or ring-face code remains; only comments saying they were removed (`GameShell.luau:4`, `TableShell.luau:5`). Needs the screen to confirm |

## Findings

None new: nothing could be seen in the engine. Known gaps (Backlog, not failures): Wheels plate not on `UI.window`; Quests and Aura layouts not re-flowed to the mockup; odds chips as built; flame, gift and lock glyphs; judged-line gaps to the anchor.

## What a re-run needs

1. Studio connected to Rojo (Daniel clicks Connect with `rojo serve` running), or Daniel allows computer-use on Roblox Studio so a session can click it, then the sync check (`studio-hashes.luau` and `compare-hashes.py`: 0 differ).
2. Then the Studio stretches of the task, batched per device (750x381, 401x778, 1375x1032, 1032x1375): the compact audit kit (overlap, tap, text size, contrast; as in `ui-wave1-followups-verify/audit-output.md`), the real server game modules for the board games, measured touch zones on the tablets, one screenshot per ticket on the worst device and a contact sheet per changed screen family. Judged lines stay for Daniel's eyes.

## Hand-off
- Done: offline checks green (117,097 checks and 15 filtered specs); static greps; Studio state found stale and documented; ledger `notes` updated on R-0037, R-0039, R-0040, R-0041 (status unchanged, `built`).
- Unverified: every Studio criterion of all four requirements (lit face centre, Close X, Results tab, Aura wording, drawn-icon scan on live screens; wheel list and odds, Style chips, Shop footer, list snapping, Aura columns; board-game shell, touch zones, Leave two taps, Done lit; arcade share and fill, 42 px Leave key, Brick wall dim, phone-upright bands, Basket Toss score equality).
- Files held: none, released
- Next session needs: a connected Rojo (or Daniel's go-ahead for computer-use on Studio), then the Studio verification stretches above; read this report and `ui-wave1-followups-verify/audit-output.md` for the method.
- Outstanding items: "Daniel: connect Rojo in Studio (click Connect with `rojo serve` running) so verifiers can test current code"; "Verify UI design wave in Studio (R-0037, R-0039, R-0040, R-0041)"; "Studio MCP: plugin HTTP allowlist blocks the local file server, so out-of-sync Studio cannot be patched by a session"; "Gift and Quests lock emoji and the glyph fallback table" (known Backlog)
