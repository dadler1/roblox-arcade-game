## Code review: X2b-2, lobby board, Show me beam, confetti (review)
Lane: UI · Risk: normal · Trends brief: current (review by 2026-12-31). No trend changed what I checked.

**Verdict** — ready. No Blocker, no Major. 4 Minor.

**Checks** — `scripts/check.sh`: all passed (12517 checks, 0 failed, 41 spec files).

Server authority: nothing new trusts the client. The board is display only. The prompt only calls `openPanel`, which asks the server through the existing `QuestRequest`. Show me is client-only and reads `view`, which the server sent. No new remote.

Leaks and wiring I checked:
- Pointer: `hide()` disconnects Heartbeat and destroys beam, both attachments and the arrow. `show()` calls `hide()` first, so there is never more than one set. The tick ends the pointer when the target part leaves the workspace (`Pointer.luau:79`), when the character's root is gone, when health is 0, on sit, on arrival and on timeout. A respawn and a destroyed target are both covered.
- Venue.ensure: `QuestBoardBuild.ensure` returns the existing `Lobby.QuestBoard` (`QuestBoardBuild.luau:38`), so it never adds twice. It is called on a fresh build and on a saved venue. The tag is added before parenting.
- Prompt: it is created with the model and found by the client. If the model is streamed out and back in, there is a new prompt and a new Triggered connection. Double Triggered is harmless because `openPanel` returns early when `panelOpen`.
- SurfaceGui: one per board, destroyed on the tag-removed signal.
- Board nil safety: `drawBoard` handles `view == nil` ("Loading goals…"), locked (`view.slots` empty, weekly only read when unlocked) and fewer slots than `Q.Slots` (the row stays as a blank placeholder). `QuestRules.view` always gives `weekly` and a nonzero `target`.
- Showing the confetti: it only runs with reduced motion off, and the bits are children of the card, so they die with it.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | `src/client/Quests.luau` addBoard (about 934-962) | `boards[model]` is set after two yields (`WaitForChild("Face", 15)` and `WaitForChild("PlayerGui")`). The removed signal can fire in between, and then the SurfaceGui is created for a model that is gone. | The board streams out or is deleted during the wait. An orphan SurfaceGui stays in PlayerGui and redraws on every `QuestState`. | After the yields, check `model:IsDescendantOf(workspace)` before creating the gui. |
| Minor | `src/client/Pointer.luau:79-81` | The arrive and sit checks run on the first Heartbeat. If the player stands within 6 studs of the nearest free seat (very likely beside the cabinet they are asking about), or is already sitting, the pointer vanishes in one frame. `showMe` has already played the "Point" sound and shown no note. | The player stands at the Snake cabinet, taps Show me and hears the sound. Nothing appears. | In `showMe`, if the target is already within `ARRIVE_STUDS` of the root, show the "Nothing free to show right now" note or a "You are right here" note. Or make `Pointer.show` return false in that case. |
| Minor | `src/client/Quests.luau` drawBoard (about 800-940) | Board text sizes 40, 44, 56 and 60 (and 48 for rewards) are off the style scale (16/20/26/34/48). The 800x600 canvas is a world sign, which the style guide only lets use 20 and 26. | Style drift. The guide does not say what a 100 px per stud sign should use. | Ask the UI side to add a "board canvas" size set to the guide, or move to 48 and 34. No behaviour change. |
| Minor | `src/client/Pointer.luau` header, `Quests.luau` nearestSeat and mogTarget | Duplicates FirstHint's beam and its seat and regular search. The card pack asked for `FirstHint.pointAt`. Two pointers can show at once (FirstHint and Show me). | Two beams in different gold widths for a new player. Later changes to one look will miss the other. | Fold FirstHint onto `Pointer` and share the seat search in a later cleanup card. |

Also noted, not a finding: `Venue.ensure` returns before the lobby step when `layoutMatches` is false (`Venue.luau` around 1772). A venue on an old layout gets no board. The same holds for the other additions, so it follows the existing pattern.

**Acceptance criteria** (the board, Show me and confetti parts of the pack)
| Criterion | Status | Where |
| --- | --- | --- |
| A Model tagged `QuestBoard` in the Lobby, placed by `Venue.ensure` like `addSnackDropCabinets` | met | `QuestBoardBuild.luau:33-69`, `Venue.luau` 1767-1780 |
| The SurfaceGui is drawn per client from that player's own goals, locked before the first match | met | `Quests.luau` drawBoard and refreshBoards (called from `onState`) |
| The panel opens from the board's prompt | met in code, needs Studio for feel | prompt in `QuestBoardBuild.luau:57-64`, `Triggered` in addBoard |
| Readable from where players stand | needs Studio | 800x600 canvas at 100 px per stud, `MaxDistance` 80 |
| Optional Show me beam per goal row | met | `showMe`, `showMeTarget`, `Pointer.show`, `ShowMeSeconds` |
| "All done today" confetti, off with reduced motion | met | `showAllDone` |

**Missing or untestable criteria** — Nothing says what Show me does when the player is already at the right cabinet (see the second Minor). Nothing sets how legible the board must be at a given distance, so "readable from where players stand" cannot be checked by anyone. The board's final position was changed from the venue plan (x 40 to 47.5) and no check confirms it is free of the planters or collision.

**Risk checks** — Risk is normal, so the high-risk list was not run. No tickets, saves, receipts or remotes are touched in this diff.

**Missing tests** — None needed for the pure logic. `showMeTarget` kind-to-game mapping lives in client code. If it moves to `src/shared` it deserves a spec that every `Q.Pool` kind maps to a seat type in `Q.Arcade` or `Q.BoardGames`.
