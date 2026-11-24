# Build note: nice-server fixes

Owner `nice-server` · 2026-11-24 · server only, no Studio, no change to the live venue. No requirement set `built` or `verified`: the PO does that.

## Result

| Item | Card | Result | Commit |
|---|---|---|---|
| 1 Snack Drop server checks | `6af5dc6c`, `6af5dc79` | Built: one new check, spec rows, replay contract checksum refreshed | `744c398` |
| 2 Annex layout version bump | B4 (before `6afe33a5`) | NOT built: it needs a decision (see below) | none |
| 3 `reportVoids` pruning | LB4 minor | Built | `8420bd1` |
| 4 LB1 minors | LB1 review | One of two built; one left on purpose | `04b2b93` |

## Item 1: Snack Drop

- The server already did the work the two cards ask for. `SnackDrop:addSamples` drops non-numbers, NaN, old and future times, and clamps to the floor and to run speed. `tests/specs/snackdrop.spec.luau` already held the forged-sample rows (card `0562b6`). The forfeit flush is already built (card `a5a6c5`, commit `0092341`): `Main.client` sends the pending samples with the forfeit, and `tests/scenarios/snackdropforfeit.scenario.luau` proves it.
- The one gap: the loop read every entry of a message. A table of 1,000,000 junk entries cost a full scan, because the 2,000 sample cap counted only accepted samples.
- Change: `MAX_BATCH = 100` in `src/server/Games/SnackDrop.luau`. The loop counts every entry it reads, good or bad, and stops at 100. An honest client sends about 3 samples every 0.25 s, so 100 is more than 30 s of play.
- Specs (`snackdrop.spec`): a message of 5,000 samples keeps 101 times. The server skips a valid sample after 500 junk entries. The server reads a valid sample as the 100th entry. A forfeit message has the same cap and still ends the run. The honest-bot helper and the flood test now send in batches of 100, as the client does.
- `tests/specs/replaycontract.spec.luau`: only the checksum of `src/server/Games/SnackDrop.luau` and one history line changed. The client markers, Sim, Config and payout rows did not change. Score for an honest run is the same (the spec "server score matches the client" passes).
- Not done, because it is already done: a client edit for the forfeit flush, and a new L2 forfeit scenario.

## Item 2: annex layout version bump (not built)

- The layout version is `version = 3` in `src/shared/VenueLayout.luau` (redesign layout). The saved place has `LayoutVersion` 3.
- If the code goes to version 4 before the place has attribute 4, `layoutMatches` in `Venue.luau` returns "older". Then `Venue.ensure` skips the ball pit, bumper rink and annex steps. `RegularService.start` waits for ever (`status ~= "ok"`) and the regulars never walk. `DevCommands.audit` reports a problem. This breaks the venue until a Studio session sets attribute 4.
- Also, a real bump changes shared layout data (remove the leftover wall entries in `VenueLayout`, `VenueBlockout`), `tests/adapters/contract.json` (`LayoutVersion`), and the venue specs. That is outside `src/server` and the task limits.
- Proposal, for the PO to approve: make the bump part of the Studio card `6afe33a5`. One builder does these in one change. Set `version = 4`, remove the wall data, and update `contract.json` and the specs. In the same Studio stretch, delete the old walls and set `LayoutVersion` 4 (the script `scripts/studio/west-annex.luau` already sets the attribute at its step 5). Nothing publishes between the code commit and the place save.
- **Decision (2026-11-24, in chat):** the bump goes inside card `6afe33a5`, in one change with the Studio session. No code change now.
- Option B (code only, more work): `Venue.ensure` gets a one-step migration table (`[3] = function(venue)` deletes the named old wall instances and sets `LayoutVersion` 4). It needs the exact instance names from the saved place, which only a Studio read gives.

## Item 3: `reportVoids`

- `MogFlow.pruneVoids(lists, now, window)` removes lists with no void inside the window. `MogService.onRemoving` calls it. A leaver's recent voids stay, so a rejoin keeps the limit. Old lists go at the next leave. The table holds only the players that left in one window.
- Specs: `mogflow.spec` (5 rows) and a scenario in `mog.scenario` (list stays after the leave, drops after the window). The scenario sets `Config.Mog.ReportVoidWindowSeconds = 60` because 86,400 virtual seconds run more than 500,000 timers.
- `MogService.voidListCount()` is new, for the spec.

## Item 4: LB1 minors

| Minor | Result |
|---|---|
| Human who beats the bot is paid (`StationService`, board payout) | Fixed. `endMatch` reads `station.botSeat` before it frees the seat and passes `botMatch` to `payout`. A bot match pays 0 tickets. The `botseat` scenario now demands no ticket change at all. With the fix removed the scenario fails (Ann got 13 tickets in FourInRow): this was a real bug in Studio. |
| Bot match index is `#roster + 1`, not the seat number | Left on purpose. The fix changes how the roster maps to match seats for all board games (more than 20 lines, high risk). It is dev only. The rules are symmetric. |

## Checks and unverified

- `scripts/check.sh` ran in each commit hook: 225,426 checks, 0 failed, 192 spec files (before the last commit). The touched specs ran one by one.
- Not verified: nothing ran in Studio. The real client send rate against `MAX_BATCH` is a reading of the code (3 samples per message), not a measurement.
- `tests/specs/racerdriver.spec.luau` failed the StyLua format check for a short time. It belongs to another session. I did not touch it.

## Review

`docs/reviews/nice-server-fixes-code.md` (code-reviewer, Risk high for item 1).
