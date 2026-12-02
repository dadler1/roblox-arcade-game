# Build notes: Pet Book milestones (R-0084)

Builder: `pet-book-milestones` (subagent of PO 11), 2026-12-02. Pack: `docs/cards/pet-book-milestones.md`.
Status: built and committed, not pushed, not published. No Studio run.

## What is built
- `src/shared/PetMilestones.luau` (new, pure): goal list, next goal, progress, claimable goals, stub states, header meter, claim order and `sanitize`.
- `src/server/PetMilestoneService.luau` (new): the `PetMilestoneClaim` remote. The server counts the pets from its own inventory. It pays through one `DataService.addTickets` call with the SKU `PetBook_<id>`. A failed payment clears the flag.
- `Config.PetBook`: `Milestones` (10/30, 25/60, 50/100, 100/200), `MilestoneWords`, `MilestoneToast` and the motion numbers. `Config.RemoteGuard.PetMilestoneClaim = { PerSecond = 1, Burst = 4 }`.
- `Net`: `PetMilestoneClaim` (client to server, the id only) and `PetMilestoneResult` (server to client).
- `ProfileSchema`: new field `petBookClaimed = {}`. `reconcile` cleans it with `PetMilestones.sanitize`. No `VERSION` step.
- `DataService.push` sends `petBookClaimed`. `AnalyticsEvents.petBook(id)` gives the reason. `allSkus` lists the four SKUs.
- `CornerMarks.pets(unseen, claimable)`: the Pets door "!" shows for a new pet or a ready goal. `Main.client` uses it. A push with no flags counts no ready goal.
- `StyleMenuLayout`: a `rack` block (`kind` "col", "two" or "row", and one rect for each stub). The grid gives up one column for the rack.
- `Menus.openCustomize`: the goal rack (4 stubs), the ticket cell in the count pill and the meter toward the next goal.
- `Menus.openCustomize` also has the claim moment, the refusal tag and the time-out.
- `DevCommands`: `petmilestone` with "own" n, "claim" id, "state" and "reset".
- `docs/design.md`: the ticket-source line and the Pet Book milestones bullet (Decision 2026-12-02: R-0084 wins over the spend rule).
- `tests/scenarios/lib/game.luau`: `PetMilestoneService` is in the L2 start order, so the fuzz scenario fires bad values at it.

## Changes from the pack, with the reason
- `RemoteGuard.PetMilestoneClaim` burst is 4, not 2. Four goals can be ready at one time. A burst of 2 drops the third and fourth fast tap.
- A rate-limited claim gets no answer (the same rule as `SetPityTarget`). The client stub goes back to ready after 3 s with "Try again".
- The refusal sound is `WallBounce` at `Config.PetBook.NoVolume`, not `Denied`. The Pet Book spec forbids `Denied` in the book (AC16 of `pet-book`).
- The medallion shows the goal number without a paw watermark. `DrawnIcons` has no `paw` kind. I did not add one.
- No `Point` sound and no stub flash when a goal becomes ready. The door "!" appears at the next profile push.
- The `PetBookMilestoneClaimed` custom event is not added. The economy event with the SKU `PetBook_<id>` gives the claim day of each goal.

## Checks run (all pass)
- `lune run tests/run petmilestones`: AC1, AC2, AC3, AC9, AC11, AC13, UI6, UI7, UI9 (words), E1, E3.
- `lune run tests/run --layer L2 petmilestones` (`tests/scenarios/petmilestones.scenario.luau`): AC4, AC5, AC6, AC7, AC8, the veteran with 52 pets, the push.
- `lune run tests/run profileschema`: AC10. `lune run tests/run cornermarks`: AC12. `lune run tests/run analytics`: the SKU.
- `lune run tests/run stylemenulayout`: UI1, UI2, UI4, UI5 (layout numbers).
- `lune run tests/run economy`: E2, E3, E4. Pay-back is at most 10% of the cheapest spend. The last goal is at least 10 under 148.
- The goals up to pet 50 are at most 6% of 100 days of casual income. The ladder pays 390 in all.
- `scripts/check.sh` (commit hook): pass.

## Layout numbers (computed from `StyleMenuLayout.resolve`; content coordinates)
| Screen | Panel | Content | Rail | Grid | Columns x card | Rack | Stubs (y) |
|---|---|---|---|---|---|---|---|
| 750x381 | 720x373.4 | 696x349.4 | 124, buttons 56, gap 17 | (132, 52) 448x297.4 | 4 x 104x112 | col (588, 52) 108 | 108x52 at 52, 112, 172, 232 |
| 750x323 (usable) | 720x316.5 | 696x292.5 | 124, buttons 56, gap 3 | (132, 52) 448x240.5 | 4 x 104x112 | col (588, 52) 108 | 108x52 at 52, 112, 172, 232 |
| 401x778 | 368.9x660 | 344.9x636 | 116, buttons 104, gap 16 | (124, 224) 220.9x412 | 2 x 102x136 | two (124, 104) | 106.5x52 at 104, 104, 164, 164 |
| 401x720 (usable) | 368.9x633.6 | 344.9x609.6 | 116, buttons 101, gap 13 | (124, 224) 220.9x385.6 | 2 x 102x136 | two (124, 104) | 106.5x52 at 104, 104, 164, 164 |
| 1375x1032 and 1375x974 | 820x660 | 796x636 | 127, buttons 104, gap 16 | (135, 52) 545x584 | 5 x 101x136 | row (688, 52) 108 | 108x136 at 52, 196, 340, 484 |
| 1280x720 | 820x633.6 | 796x609.6 | 127, buttons 101, gap 13 | (135, 52) 545x557.6 | 5 x 101x136 | row (688, 52) 108 | 108x133 at 52, 193, 334, 475 |

- Phone held sideways: 2 whole card rows (232 of 240) show, 8 cards. Width: 124 + 8 + 448 + 8 + 108 = 696.
- Phone held upright: 2 whole card rows (280 of 385.6) show. The third row is a peek.
- Tablet: 4 whole rows (568 of 584). Each stub top is a card row top.
- At 1280x720 the stubs are 133 high (not 136), so a stub top is 3 px above its card row top from row 2 on.
- The count pill width is not measured. Estimate: padding 24 + star 20 + 6 + "100 of 148" about 88 + 6 + ticket cell 28 = about 172 (limit 176). Measure it in Studio.

## HUD DisplayOrder (Conflict 5)
- `Hud` has DisplayOrder 0, `Menus` 5, `Toasts` 20.
- On a phone held sideways the Pet Book panel (96% x 98%) covers the HUD ticket readout. The balance is not visible while the book is open. The "+N" toast (Toasts layer) shows over the book.
- On a tablet (panel 820 wide in a 1375 screen) the readout at the top left is visible beside the book.
- The three claim tickets fly to `Config.PetBook.FlightTarget` (40, 22), the readout's icon.

## Not verified (needs Studio, a device or ears)
- AC14, AC15, UI3, UI8, UI10 to UI16: no Studio in this wave. `measure-ui.luau`, the contact sheet and the mockup compare are for the PO's rehearsal.
- The mockup PNGs are not rendered (pack Conflict 6).
- The claim moment timing, the reduced-motion path and the sound are not seen or heard.

## Outstanding items (for Backlog cards)
1. Studio pass: run `measure-ui.luau` on the Pet Book at 750x381, 401x778 and 1375x1032.
   Make a contact sheet of every rack state (UI15). Claim end to end with `dev:Invoke("petmilestone", "own", 10)` (AC15).
2. Render the mockup PNGs and run the `ui-reviewer` compare (UI16).
3. Add a `paw` kind to `DrawnIcons` for the medallion watermark (brief, optional).
4. Play `Point` and flash the stub when a goal becomes ready in the open book (feedback map row 5).
5. `economy-analyst` re-run after the build (pack Status row).
6. Opus code review and `roblox-dev:roblox-reviewer` (Risk high).
