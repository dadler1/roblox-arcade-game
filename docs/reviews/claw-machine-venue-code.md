## Code review: claw-machine slice C, claws in the Prize Hall (R-0074) (review)
Lane: Build · Risk: normal · Trends brief: current (review again by 2026-12-31). No trend changed what I checked.

**Verdict** — ready. 0 Blocker, 0 Major, 3 Minor.

**Checks** — `scripts/check.sh --summary`: 270760 checks, 0 failed, 219 spec files. All checks passed.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | src/shared/ClawHallPlan.luau:78 | The Deck sticks out 1.6 studs past the 5-stud footprint that PrizeHallPlan registers (`footprint ... size.d`). | The pack says 4 studs of clearance at the front. The Deck does not collide, so no player is blocked, but the visible clearance is 2.4. | Add the Deck overhang to the footprint depth, or move the Deck inside the footprint. |
| Minor | tests/specs/clawhall.spec.luau:168-205 | The staged path is not tested: `buildCabinet(..., staged=true)` and the `CutoverTag` attribute. Lune has no CollectionService check on the live tag either. | A change that tags staged cabinets at once would pass the spec. The rehearsal catches it only in Studio. | Add a spec that calls `buildCabinet` with `staged=true` and checks the `CutoverTag` attribute. |
| Minor | tests/specs/venuewheel.spec.luau:25 | `Rules.endAngle == nil` always passes after the function is removed. It tests nothing. | None. It cannot fail. | Delete the line. |

**Focus points**
- `ClawHallBuild.ensure` is idempotent. Every step is guarded: `remove` counts only an instance that exists, `HeroClaw` and `ClawCabinet_n` are tested before building, `wordPrompts` and `wordSigns` count only a changed value, and `ClawVersion` is set once. The spec runs it three times and compares the instance count. `ensure` uses the raw layout coordinates without the `off` shift. That is right after the cutover, because `VenueV2` resets `OffsetX` to 0 (VenueV2.luau:1208).
- Staged and cutover: `tagCabinet` and the corner use `CutoverTag`. `VenueV2.tagLandmarks` adds the tag generically (VenueV2.luau:1141), and `untag` now lists `ClawTag`. A staged venue is not found by the client.
- Client `VenueWheel`: the cabinet setup guards a stale wait with `perCabinet[model] ~= list`. The removed signal disconnects every stored connection. `wirePrompt` checks `alive()` before it keeps a connection. The hero `keep` list drops on leave through `setupId`. The nil checks on `HeroClaw`, `PrimaryPart` and the prompt are in place. Reduced motion skips the dip and holds gold without pulsing. The pulses stay under `MaxFlashHz`, and a new win cancels the old loop through `celebrations`. No leak found.
- `WheelService`, `WheelRules` and `Net` are untouched (`git status` shows none). `VenueWheelRules.shouldTurn` stays, and `WheelService` still uses it. Nothing in `src`, `tests` or `scripts` still reads the removed Config fields or `endAngle`.
- Tests that pass for the wrong reason: only the `endAngle == nil` line above. The ensure spec builds a real old hall, so its "0 changes" result is real.

**Acceptance criteria**
| Criterion | Status | Where |
| --- | --- | --- |
| C1 six cabinets, two per tier | met | ClawHallBuild.luau:205-213, `tierOfSlot`; spec. The clearance has a small overhang (Minor 1). |
| C2 wheel parts gone, one hero, tag count 1 | met | ClawHallBuild.luau:186-201; builder Studio check |
| C3 7 prompts open the list | met | VenueWheel.luau `wirePrompt`; rehearsal row `claws_prompts` |
| C4 dip, throttle, gold flash, reduced motion | met (the dip and flash in Studio, done by the builder) | ClawHallPlan.dipAt; VenueWheel.luau |
| C5 words, palette look | met | ClawHallPlan.Words; spec |
| C6 budgets | met | PrizeHallPlan.partCount includes the cabinets; check passes |
| C7 ensure 0 on boot two | met | spec and builder (24 then 0). The backup JSON is not checked here. |
| C8 walker spots | met by `aislewalkplan` spec (not read in depth) | tests/specs/aislewalkplan.spec.luau |

**Risk checks** — Risk normal. No DataService, ShopService, receipt or remote change. No remote is added.

**Missing tests** — the staged `buildCabinet` path (Minor 2).

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Venue backup JSON after the Studio stretch (C7) | Outside code review | docs/cards/claw-machine.md | `venue-backup.luau` fingerprint |
| Deck overhang vs the 4-stud front clearance | Minor, visual | docs/cards/claw-machine.md | `prizehall` spec after the fix |
