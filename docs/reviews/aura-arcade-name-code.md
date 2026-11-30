## Code review: aura-arcade-name, commit 693195f (review)

Lane: UI · Risk: normal · Trends brief: current (review again by 2026-12-31)

**Verdict:** fix first. No player-facing "mog" or old game name stays in the code or in the saved venue after boot. One test plan row fails.

**Checks:** `scripts/check.sh --summary` passes: 231413 checks, 0 failed, 201 spec files. `src/` has no uncommitted change. `lune run tests/run playertext_nomog` passes: 40 checks.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | `docs/cards/aura-arcade-name.md:52` (match at `src/shared/VenueText.luau:9`) | The listed test for criterion 2 fails. | `grep -rn -i "mog arcade" src/` must give 0 lines. It gives 1 line, the lookup key `["MOG ARCADE"]`. The verifier gets a failed row. | Keep the code. Change the command to exclude `VenueText.luau`, and record the new result. |
| Minor | `tests/specs/playertext_nomog.spec.luau:15` and `:67` | The spec accepts the exact literal `"Mog"` and each literal that starts with `[`. | A new label `Text = "Mog"` passes the spec. Today the 5 `"Mog"` literals in `src/` are internal names, so no player sees one. | Permit `"Mog"` only at the known files, or reject it next to `Text =`. Limit the `[` rule to log tags such as `^%[%a+%]`. |

**Search for old words**

- Code: I read each string literal in `src/` that contains "mog", "hangout" or "board game". The matches are ids, instance names, log lines, retired lookup keys, or correct text such as "Board Game Café".
- Door caption: `Config.Doors.Words.mog` is "Battle". The `door_mog.png` sticker has no words.
- Saved venue (`backups/venue-2026-11-29-150835.json`): I read all text, prompt text and string attributes. Only 4 labels hold old words: 2 x `MOG ARCADE`, `MOG ARENA` and `NEXT MOG`. `VenueText.Replacements` covers all 4.
- `Venue.ensure` calls `VenueText.refresh` before each early return (`src/server/Venue.luau:1671`). `Main.server.luau:34` calls `Venue.ensure`.
- All 4 saved labels have `TextScaled`, so the longer words cannot go outside the label. Size and line wrap need a capture.
- Rojo syncs only `src/`. It syncs no image or data file.
- Images: I opened only the local `door_mog.png` and the store contact sheet.
- Not checked: words in uploaded images and mesh textures, place content outside `Workspace.Venue`, and names in Creator Hub.

**Acceptance criteria**

| Criterion | Result | Where |
|---|---|---|
| No player-facing string says "mog" | met | The spec passes. The 4 saved labels change at boot. |
| The game name shows as "Aura Arcade" | needs Studio | Code is correct: `ArcadeDressPlan.luau:175`, `Venue.luau:631`, `:1572`, `:1586`, `VenueText.luau:9`. |
| No label, sign or button clips at 3 sizes | needs Studio | `ui-reviewer` |
| A `Needs Human` card asks for the place rename | not confirmed | The repo has no card id. The pack must record it. |

**Missing or untestable criteria**

- No criterion covers the saved venue signs. The diff does this work, and the spec covers it with a stand-in tree. Only a playtest can show the real labels.

**Risk checks:** not applicable (Risk normal). The diff changes no remote, ticket, save or purchase path.

**Missing tests:** none.

**Test plan**

| Row | Layer | Exists | Passes |
|---|---|---|---|
| A1 | L1 | yes | yes |
| A2 | L0 | yes | no (1 line) |
| A3 | L4 | no captures yet | left to the Studio agents |
| A4 | manual | no card id | not confirmed |

**Trends and lessons:** the trends brief did not change the checks, because the diff adds no id. I applied these lessons: 2026-11-14 (git is not the published place) and 2026-11-25 (check each shot). The diff changes no colour or material, so the venue map rule needs no check. For the design review lens, I checked only sign fit in data. `ui-reviewer` must do the visual part.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Captures of the changed signs at 3 sizes | Needs Studio | `docs/cards/aura-arcade-name.md` | A playtest shows the facade board and the arena screen with the new words. |
| Place file keeps the old words in Edit mode | The change runs only at server boot. An Edit mode store capture shows the old words. | same | Rewrite the 4 labels in the saved venue with Daniel's approval, or take captures in Play mode. |
| Content that the export does not hold (images, textures, objects outside `Workspace.Venue`) | Needs Studio | same | A search of the open place and a visual check find no old word. |
| Place rename in Creator Hub | Only Daniel can do it. | same | The `Needs Human` card is Done, and its id is in the pack. |
| Publish | The live game keeps the old words until Daniel publishes. | same | The live game shows "AURA ARCADE". |

## Re-review: pass 1 of 2 (uncommitted fix diff)

**Verdict:** ready. The fix diff closes the Major and the Minor. No new Blocker or Major is open. The UI gate stays NOT VERIFIED.

**Checks:** `lune run tests/run playertext_nomog` passes: 43 checks. The pack command for A2 gives 0 lines. `scripts/check.sh --summary` passes: 231437 checks, 0 failed, 201 spec files.

| Previous finding | Result | Where |
|---|---|---|
| Major: the A2 grep command fails | fixed | `docs/cards/aura-arcade-name.md:52` |
| Minor: the spec accepts `"Mog"` and each literal that starts with `[` | fixed | `tests/specs/playertext_nomog.spec.luau:59-67`, tests at `:139-141` |

| New severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | `docs/cards/aura-arcade-name.md:34` | The close-out row says that each outstanding item has a card. The card table lists no card for the publish item of this report. | The publish step stays untracked, unless card 412 includes it. | Name the card for the publish item. |

**Limit of the spec fix:** the new rule reads one source line. It does not find `"Mog"` as a call argument or on a line below `Text =`. I accept this limit.

**Pack claims**

- The two reports support the commit hash, the counts, the UI result NOT VERIFIED and the B1 warning. They also support the partial status of A3.
- I ran the checks for A1 and A2. Both results agree with the pack.
- The two reports hold no card number. The builder hand-over note confirms cards 412, 424, 425 and 426. I did not confirm cards 427 to 434, because I did not read Trello.
- The checked criterion for the `Needs Human` card rests on that note, not on the two reports. Both reports are older than the card record.
- The Studio line in the hand-off agrees with the same note.

**Scope:** I did not use Studio. The diff changes no screen, so the design review lens needs no check. The trends brief is current and changed no check. I applied the lesson of 2026-11-14: this result says nothing about the published place.
