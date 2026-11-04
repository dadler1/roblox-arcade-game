## Code review: scoreboards-all (review)
Lane: client UI + small server publish · Risk: normal (low) · Trends brief: current (review by 2026-12-31). No trend changed what I checked (no pets, perks, duels or analytics in this diff). Quality lessons applied: signs fit their mesh, readability at 750x381, palette tokens.

**Verdict** — ready (no Blocker or Major; 4 Minor).

**Checks** — `scripts/check.sh --summary`: 104552 checks, 0 failed, 117 spec files, all passed. `scoreboardplan.spec`: 91 checks pass.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | src/client/TableBoards.luau:164-169 | Seat `Occupant` connections are made only for seats that exist when the board is built. | If a station is not Atomic-streamed and a seat arrives after the board is built, "WAITING FOR A PLAYER" lags until the next attribute change. I found no `ModelStreamingMode` set on stations. | Set stations Atomic, or hook `model.ChildAdded` for Seat1/Seat2. |
| Minor | src/client/Boards.luau:337-345 and 123-127 | `Boards.step` counts a pick that `anchorFor` rejected (shell not yet streamed) against `MaxStationBoards`. | A nearer cabinet with no shell takes one of the 4 slots, so a farther cabinet gets no board until the shell streams in. This heals itself and is cosmetic. | Pass `ScoreboardPlan.pick` only candidates for which `anchorFor` is non-nil. |
| Minor | src/client/Boards.luau:289-294 | `track` reads `GameType` once, when the tag is added. | A cabinet whose `GameType` attribute replicates after its tag never gets a board. Attributes normally arrive with the instance, so this is unlikely. | Also listen to `GetAttributeChangedSignal("GameType")`, or re-scan in `step`. |
| Minor | src/shared/ScoreboardPlan.luau:117-123 and 20 | Each face canvas is only 312x234 px (60 px per stud). The title and status strips are about 33 px tall. | At 750x381 and 20+ studs the 21-character "SIT AT AN END TO PLAY" is about 12 px per character. The scores are large, but the status line is borderline. The spec only checks the numbers. | Needs a Studio look. If it is too small, raise PixelsPerStud to 90, or shorten the status text. |

**Server authority and stale state (checked, no finding)**
- The attributes are written only by the server through `ctx.publish`. A client cannot write attributes.
- Only strings, numbers and booleans are accepted (StationService.luau:339-347).
- `ctx.publish` is gated on `station.matchId == matchId` (:484-489), so a finished or old match cannot write.
- Names are `DisplayName`, which is public and already filtered by Roblox.
- No clashing `Phase`, `Winner`, `Goal` or `Score1` attributes on station models. The other `Phase` users are crowd and dance models.
- Leave and forfeit go through `endMatch`, which calls `finishBoard` first (:376). The winner is `3 - matchIndex` with `forfeit` true, so a forfeit is shown correctly.
- A new match during the 8 s "over" window publishes in `SpellVolley:start`, which bumps `boardToken`. The late clear then returns early (:361-363). A start without a publish is covered by the `station.match` check.
- `Winner = 0` and `Forfeit = false` are reset at the start of each match, so a stale winner never carries over.
- `station.match = nil` is set in only one place, so no end path skips `finishBoard`.

**Client cleanup, orientation and budgets (checked)**
- Cabinet boards: `remove`, `step` and the removed signal destroy both the gui (in `PlayerGui`) and the part. The old `Destroying` connection is gone, and the one `Heartbeat` loop is permanent and single.
- Table boards: connections are disconnected and the part, with its guis, is destroyed on stream-out, on being dropped from the nearest 3, and when quality is 3 or below (`enabled=false` leaves empty `items`, so all boards are removed).
- Face orientation: the cabinet board uses `Face = Back` on a part whose CFrame is the Body rotation, so +Z is the front. This is correct. The table block shows all four faces.
- Budgets: the venue gui count is unchanged. The client makes at most 4 + 12 guis, within the card's 16 cap.
- Palette: `Ink`, `Peach`, `Mist`, `Pearl`, `Sun`, `Cyan` and `Coral` tokens go through `VenuePalette.color`, with a Pearl fallback. `Boards.luau` still uses its existing `UI.Colors`.
- Table block placement: `TableBase` top plus 5.8 studs clearance. I did not check head clearance in Studio.

**Acceptance criteria** — the card has no formal criteria list. Against "What was built":
- Cabinet boards for Snake, Snack Drop, Run and Escape: met by `anchorFor` (Boards.luau:60-76).
- Air hockey live board: met (`TableBoards`).
- Pooling and the quality gate: met (`step`, `ScoreboardPlan.pick` and `enabled`).
- Publish and clear: met, see above.
- A board visible on the real dressed cabinets, and the `Shell:GetBoundingBox` height (it could include oversized parts such as light cones): **needs Studio**. The card's L3 row is still unfilled.

**Missing or untestable criteria** — no numeric acceptance criteria. The pooling, the board height over the dressed cabinets and the readability at 750x381 can only be seen in Studio. `finishBoard` and `publishBoard` have no Lune scenario. They are testable with a fake station, but I did not find one in `tests/scenarios`. Suggest a small spec for the token and clear race.

**Missing tests** — `publishBoard`/`finishBoard` (stale clear, forfeit winner). Both are local functions inside `StationService`.

**Test plan**
| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| scoreboardplan.spec | L1 | yes | yes (91 checks) |
| scripts/check.sh | L0 | yes | yes |
| Studio pass (every station type, air hockey idle, live and over, budgets) | L3 | pending (Results section empty) | not run |
