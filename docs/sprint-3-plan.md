# Sprint 3 plan ("first session + fair-first")

Status: **approved by Daniel, 2026-10-31** (card set, S2 "Back to wheels", B1 split, R1-R4 moved; stretch order and the sprint-4 imports are still open, section 6). Inputs: `docs/cards-2026-10-31.md`, `docs/review-2026-10-31-sprint2.md`, `docs/venue-plan.md` (section 8), `docs/design.md`. Sprint 2 (T1, W1, W2, L1, L2, G1, G2, E1) is built and In Review. S1-S3 on Trello can point here (`docs/sprint-3-plan.md#s1` etc.) instead of the review file.

**Theme.** Nothing in sprint 3 waits on art or the venue sign-off. It fixes the first session (S1, S3), the wheel loop (S2) and the economy (B1a with S5), which is everything a new player hits in their first 15 minutes. Capacity is 4 S + 2 M, plus 1 XS and 2 stretch cards, against sprint 2's 4 S + 4 M.

## 1. Recommended card set

| # | Card | Size | Why now | Depends on | Before art import and sign-off? |
|---|---|---|---|---|---|
| 1 | S6 Fix the repeating asset error | S | Gives a clean console at start, so every later test reads clearly | none | yes (a place edit in Studio, no `src`) |
| 2 | S3 Stop stations seating players who walk past | S | Bug: a stale Play Again can pull a player into a seat | none | yes |
| 3 | S2 Wheel reveal: a way out and back to the wheels | S | Dead end after every spin; the core reward loop stalls | W1 (built) | yes |
| 4 | S1 Show a new player what to do first | M | Spawn shows 0 tickets and no next step; replaces B2 (see section 4) | T1 (`resetProfile`), S3 | yes (no sprites; a Beam and a glyph) |
| 5 | S4-lite Sprint button on screen, no results overlap | S | Portrait Sprint is off-screen (x 403 of 401). **Captions are left to R5**, which replaces the button column | S1 (same file) | yes |
| 6 | B1a Fair-first rebalance (+ S5 analysis) | M | Brings the first spin into the first session (35 to about 14 min). S5's Racers and Run and Escape run is its "before" pass | economy-analyst report, Daniel approves numbers | yes |
| 7 | S8 Fix the compass labels in `design.md` | XS | Two wrong labels; a docs-only edit by `game-designer` | none | yes |
| stretch | X1 High-score boards | M | Competence curve without tickets; no art | T1, B1a (shared files) | yes; boards attach to a `BoardAnchor` attribute so E2 shells keep them |
| stretch | G3 Board games reskin | M | Image-free kit work; touches only the three board screens | G1 (built) | yes (the crown is a glyph until the icons are uploaded) |

**Split, deferred or moved**
- **B1 splits:** B1a (payouts, `StartingTickets`, `VersusDailyCap`, `ENFORCE_FAIR_FIRST = true`) now. B1b (the daily gift calendar and HUD icon) goes to sprint 4, so its icon lands with R5 rather than on a HUD that is about to be replaced.
- **S5 merges into B1a:** one `economy-analyst` before/after run covers Racers at about 70 s, Run and Escape tokens (60-90 plus bot drops) and the B1 numbers. It saves a second run.
- **Waiting for the sign-off and imports:** E2, E3, E4. R1-R4 move to sprint 4 or later, because their stage, booth, counter and secret spots are built in E4; building them now means moving them twice. This pushes R5 (needs R1-R4) to sprint 5.
- **S7** is Daniel's manual step (section 3), not a build card.

## 2. Build order and commit windows

One card per window, one commit per card. A window starts only after the previous card that shares a file has committed. `Config.luau`, `Main.client.luau`, `DataService.luau`, `StationService.luau` and `Menus.luau` are the hot files.

| Window | Card | Files touched (expected) | Shares with | Verify |
|---|---|---|---|---|
| W1 | S6 | saved place only (Venue instance with id 203785492) | none | console check in a playtest |
| W2 | S3 | `StationService.luau`, new `src/server/SeatRules.luau`, `tests/specs/seatrules.spec.luau`, `Config.luau`, new `scripts/studio/audit-seats.luau` | S1 (Config), X1 (StationService) | code-reviewer |
| W3 | S2 | `Menus.luau` only | none in this sprint | code-reviewer, ui-reviewer (batched with S1 and S4) |
| W4 | S1 | new `src/shared/FirstSteps.luau`, new `src/client/FirstHint.luau`, `Main.client.luau` (remove welcome toast, start hint), `DataService.luau` (Profile payload adds `guide`), `Config.luau`, `tests/specs/firststeps.spec.luau` | S3, S4, B1a, X1 | code-reviewer, ui-reviewer, playtester |
| W5 | S4-lite | `Sprint.luau`, `Main.client.luau` (HUD layout) | S1, X1 | ui-reviewer (batched) |
| (gate) | S5 run | none (analyst report) | n/a | Daniel approves the B1a numbers |
| W6 | B1a | `Config.luau`, `PayoutRules.luau`, `TicketService.luau`, `DataService.luau` (welcome grant), `economy.spec.luau`, `payout.spec.luau` | S1, X1 | code-reviewer **Opus, high** (save data), economy-analyst "after" run |
| W7 | S8 | `docs/design.md` | none | none |
| W8 (stretch) | X1 | `ProfileSchema.luau`, `DataService.luau`, new `BestScores.luau` and spec, `StationService.luau`, `Main.client.luau` (results PB line), `Config.luau`, client board builder | S1, S3, B1a | code-reviewer **Opus, high** (data stores), ui-reviewer |
| any (stretch) | G3 | `client/Games/Checkers.luau`, `Mancala.luau`, `FourInRow.luau` | none, so it can fill any gap | ui-reviewer |

**End of sprint:** one `playtester` first-session pass on a `("resetProfile")` profile. It covers S1 (time to first seat), S3 (no unexpected seating), S2 (the spin loop) and B1a (time to the first spin).

## 3. Daniel-needed list

| # | What | Unblocks |
|---|---|---|
| 1 | Approve this plan and the S2 decision (Q1) | S2, the sprint |
| 2 | Approve the B1a numbers after the S5/B1 economy-analyst run | B1a |
| 3 | Save the place after S6's fix (the fix lives in the place file, not git) | S6 done |
| 4 | Sign off `docs/venue-plan.md` sections 1-7 (section 8 is done) | E2, E3, E4; then R1-R4 placement |
| 5 | Import the Kenney (platformer, sports, furniture, food) and Quaternius packs into `ReplicatedStorage.Assets.Venue` with the 3D Importer, licence files noted in `docs/` (S7) | E2, G2 sprite criterion, G4, R7 props |
| 6 | Upload about 14 white icon PNGs (Lucide, Tabler or Kenney UI) to the group and give the ids (S7) | real icons in G1 pills, S1 arrow, G3 crown (glyphs until then) |
| 7 | Create the badges on the Creator Dashboard when R1/R4 start (First Show; secrets 1/6/12; Sky Perch) | R1, R4 (sprint 4) |

## 4. Overlaps and recommendation

| Older card | Criterion | Covered by | Recommendation |
|---|---|---|---|
| B2 | Guide a new player to a nearby game with a lit path or arrow and a short objective | S1 (beam, arrow, one line) | **Replace.** Archive B2 with a pointer to S1 and B3. |
| B2 | Finish one match in about 2 minutes | S1 targets solo games only (they start at once and last 55-70 s). Two-seat tables would leave a lone newcomer waiting | covered by S1 |
| B2 | ...then point them at the wheel | not in S1. With 0 tickets (or 20 after B1a) a newcomer can't afford a spin after one match, so pointing at the wheel then would be a false promise | **Move to B3:** when `CanAffordSpin` first fires, S1's hint shows once more with "You can spin a prize wheel!" and a beam to the Lobby wheel. B3 already owns "38 / 50" and "which wheel you can afford" |
| B2 | Returning players aren't nagged | S1 (`guide` flag) | covered by S1 |
| W1 | Wheel states: default, spinning, error, locked | S2 adds the missing "revealed" state in the same `playSpin` | **Keep both.** W1 is built; S2 is its follow-up |
| W2 | Venue wheel turns on spins; Legendary flash | no overlap (`VenueWheel`, not `Menus`) | keep |
| B3 | Wheel menu shows which wheel the player can afford | S2 returns players to that list; it uses `State.spinnable()` as the list already does | keep both; B3 builds on S2 |
| B4 | Pity rule shown in the wheel menu | S2 leaves a footer row on the reveal where B4's "Rare or better in N spins" line can go | keep both |
| A3b | Odds shown before every spin | S2 conflicts if "Spin again" sits on the reveal (no odds there) | S2 routes the re-spin through the odds list (Q1) |

## 5. Build-ready specs

### S1: Show a new player what to do first <a id="s1"></a>
Label: Onboarding · Size: M · Sprint: 3 · Depends on: T1 (`resetProfile`), S3 (so the beam never leads to a stale seat)

**Summary.** A new player spawns to a single line, "Try Snake! Follow the arrow.", plus a gold beam from their feet to the nearest free solo cabinet and a bobbing arrow above its seat. Once their first match finishes it's gone for good, and returning players never see it. It replaces the 4-second welcome toast. Fellowship comes later; first we take away the "what do I do?" moment (competence).

**Decisions**
- **Who sees it:** the server adds `guide = true` to the `Profile` payload when `onboarding.seen.FirstMatchFinished == nil` and the inventory is empty. Pure rule `FirstSteps.shouldGuide(profileView)`. The client also hides it on its first `MatchResult`, so it never waits on a save.
- **Target:** `FirstSteps.pickTarget(candidates, fromPos)` returns the nearest station whose `GameType` is in `Config.FirstSteps.Games` (Snake, SnackDrop, BasketToss, RunEscape: solo, no lobby wait) and whose `SitPrompt.Enabled` is true. Ties go to the lower name. The client builds the candidates from `CollectionService:GetTagged("GameStation")` and retargets every `RetargetSeconds`. With no free target, the line reads "Find a glowing stool and tap Sit" and there is no beam.
- **Pointer:** a client-only `Beam` (no texture, gold, `FaceCamera`) from an attachment at the HumanoidRootPart to the target seat, plus an `AlwaysOnTop` BillboardGui "▼" above the seat. The beam is straight (it shows the direction, not a path); E4's planters make the straight line nearly walkable.
- **Lifecycle:** shown at spawn; hidden while `InGame` or a menu is open; back on standing up if no match finished; gone after the first finished match. A quiet × dismisses it for this session.
- **Copy:** "Try <GameName>! Follow the arrow." (touch and desktop alike; the seat prompt says Sit or E itself). No ticket talk and no wheel talk.
- **No reward is attached**, so nothing new pays tickets.

**Acceptance criteria**
- [ ] After `("resetProfile")` and a restart, the hint line, beam and arrow appear within 1 s of spawn and point at the nearest free solo cabinet.
- [ ] Disabling that cabinet's `SitPrompt` retargets the beam within `RetargetSeconds` + 0.5 s.
- [ ] The hint hides while seated and is gone for good after the first `MatchResult`; on rejoin it doesn't appear.
- [ ] A profile with any `FirstMatchFinished` or an inventory item never sees it, and the old welcome toast is gone.
- [ ] The playtester measures spawn to `FirstSit` under 15 s on a new profile (`("events")` OnboardingTime).
- [ ] Reduced motion: no bob and no pulse; the arrow and beam stay static.
- [ ] On phone landscape (750×381) and portrait (401×778) the line doesn't overlap the ticket pill, HUD buttons, Sprint or jump buttons (`measure-ui.luau`).

**UI brief.** Components: a `UI.pill`-style line (16 px+ text, the hangout-ui-style panel colour, a gold `UIStroke`), a 44 px quiet × and the in-world beam and arrow. Position: top-centre in the toast slot (y 70), max width 360. While a toast shows, the hint hides and comes back after it. States: default (target found), empty (no free game: line only), hidden (seated or menu open), dismissed (session), done (never again). No loading state: the hint waits for the first `Profile` and shows nothing before it. Phone: one line, truncated game name never below 16 px. Desktop: same, capped width.

**Config.** `Config.FirstSteps = { Games = { "Snake", "SnackDrop", "BasketToss", "RunEscape" }, RetargetSeconds = 1, BeamWidth = 0.8, ArrowBob = 0.6 }`.

**Metrics.** Median Joined to FirstSit (target under 15 s; above 20 s means the beam isn't read, so try a ground path); share of joins reaching FirstMatchFinished; first-match game mix (if almost all go to one cabinet, crowding at copy 1).

**How to test.** Lune `firststeps.spec.luau`: `shouldGuide` (new, finished, has inventory); `pickTarget` (nearest, skips occupied, nil when none, name tie-break); every `Games` entry has `SeatsRequired == 1` and no `LobbySeconds`. Studio: `("resetProfile")`, restart the playtest, read `PlayerGui.FirstHint` and the beam's `Attachment1.Parent` with `execute_luau`, play one Snake round, confirm the hint is gone, restart and confirm it stays gone; device simulator on phone landscape and portrait.

*Original request:* "after spawning, a new player sees the HUD buttons and a ticket counter at 0. Nothing says what to do." (review-2026-10-31-sprint2 S1; supersedes B2 "First-session onboarding")

### S2: Give the wheel reveal a way out and a way back to the wheels <a id="s2"></a>
Label: UI · Size: S · Sprint: 3 · Depends on: W1 (built)

**Summary.** After a spin stops, the reveal card gets two buttons under it: a primary "Back to wheels", which returns to the Prize Wheels list with every wheel's odds, cost and Spin button, and a quiet "Done", which closes the window. The player is never stuck on a card with only an X, and the next spin always passes through the odds.

**Decisions**
- **No one-tap "Spin again" on the reveal** (changed from the review card; Q1). A repeat-spin button on the prize card is the slot-machine loop. It would also spin with no odds on screen, against design.md's "odds shown before every spin" rule (tickets can be bought, so this is a paid random item). "Back to wheels" costs one tap and keeps the A3b rule intact.
- The buttons appear only after the stop (and after the pop); while spinning, nothing is tappable and X stays blocked (`busySpinning`, as today).
- **No shop link and no Robux** anywhere on the reveal, even when the player can't afford another spin. The wheels list already shows "Need N more 🎟" and never links to the shop.
- The reveal content is unchanged (icon on rarity glow, rarity, name, "New! Find it in Customize." or the refund line). No near-miss copy or effects.
- On short screens (height under 500) the stopped wheel hides when the reveal shows, so the card and buttons fit; elsewhere the card covers the wheel's lower part as now.
- A footer row under the buttons is left free for B4's pity line later.

**Acceptance criteria**
- [ ] After every spin (Basic, Epic, Super Epic, new and duplicate) the reveal shows "Back to wheels" (primary) and "Done" (quiet), both at least 44 px tall.
- [ ] "Back to wheels" opens the wheels list with the odds line and the current cost or "Need N more" on each row; "Done" closes the window.
- [ ] No button appears and the window can't close until the wheel stops; with reduced motion, the buttons appear with the result at once.
- [ ] The reveal and the list contain no shop or Robux button (text check of the window's descendants).
- [ ] Phone landscape, portrait and tablet: the card and both buttons are fully on screen, and nothing overlaps (`measure-ui.luau`).

**UI brief.** Components: the existing reveal card; `UI.chunkyButton` primary "Back to wheels" and quiet "Done", side by side (primary right on desktop; stacked full width on phone portrait, primary on top). States: spinning (no buttons), revealed-new, revealed-duplicate, error (spin refused: toast, the list stays as today), restricted (spins only from earned tickets; the list shows "Need N more" and never a shop link).

**Ethics check.** No loss framing: pass. No grinding: pass. Purchases separate from play (no shop link): pass. No pay-to-win: pass. Paid random items (odds before every spin, restriction path unchanged): pass. Social pressure (nothing announced beyond Legendary): pass. Fine for a 9-year-old with no Robux: pass.

**Metrics.** Share of reveals that end in "Back to wheels" compared with "Done"; spins per session before and after (a big rise would suggest the flow pushes spinning, so review it); FirstEquip rate after FirstSpin.

**How to test.** Lune: none (UI only; `wheel.spec` and `wheelart.spec` must still pass). Studio: `("tickets", 500)`, spin each wheel, tap both buttons, then spin until "Need N more"; device simulator on phone landscape, portrait and tablet.

*Original request:* "after a spin the Prize Wheels window shows the reveal card with only an X; the Spin buttons are gone and the card stays open." (review-2026-10-31-sprint2 S2)

### S3: Stop stations seating players who only walk past <a id="s3"></a>
Label: Tech/Data · Size: S · Sprint: 3 · Depends on: none

**Summary.** A player only ever ends up in a game seat because they pressed its Sit prompt or a Play again they just saw. The likely cause, found in the code: `PlayAgain` is accepted at any time, from anywhere, for the last solo cabinet (`lastSolo` never expires and isn't cleared on sitting elsewhere), and `Seat:Sit` teleports the character there. Touch seating is already off (`seat.CanTouch = false` in `register`); this card adds a guard in case it isn't.

**Decisions**
- **Play again expires:** `lastSolo` stores `{ station, at }`. A pure `SeatRules.playAgainAllowed(entry, now, distance)` allows it only within `Config.PlayAgain.Seconds` (20) of that result and with the character within `MaxDistance` (12 studs) of the seat. `lastSolo` is cleared on any other sit and on leaving.
- **Untracked occupants are ejected:** if a station seat's `Occupant` becomes a humanoid that isn't `station.occupants[i]`, the server unseats it (the existing `unseat` path). This covers touch seating, other scripts and an unregistered race.
- **Keep `Disabled = false`.** A disabled Seat may also refuse `Seat:Sit()`, which the prompt relies on; the builder checks this once in Studio and records it in the commit message.
- Studio only: `sit()` takes a `source` ("prompt", "playAgain", "dev") and prints it, so the next unexpected seat can be traced.
- New `scripts/studio/audit-seats.luau` lists every `GameStation` seat with `Disabled`, `CanTouch`, registered (yes/no) and whether it has a prompt. (Removed later: the Studio rehearsal's `stations` audit does this and reads `Config.SeatsRequired`; the script hard-coded Mountain Racers as 2 seats.)

**Acceptance criteria**
- [ ] The audit lists every station seat with `CanTouch = false` and a `SitPrompt`; any seat on an unregistered station is flagged.
- [ ] `PlayAgain` fired 25 s after a result, or from 30 studs away, doesn't seat the player; fired within 20 s next to the seat, it does.
- [ ] After a solo round at `RunEscape_3` and a seat at `MountainRacers_1`, `PlayAgain` doesn't seat the player at `RunEscape_3`.
- [ ] A character placed onto a seat top without the prompt ends with `SeatPart == nil` and no `InGame` within 0.5 s.
- [ ] Walking through every zone (`character_navigation`) sets `InGame` zero times.

**Config.** `Config.PlayAgain = { Seconds = 20, MaxDistance = 12 }`.

**How to test.** Lune `seatrules.spec.luau`: allowed (fresh and near), expired, too far, cleared after another sit. Studio: run the rehearsal's `stations` audit (the old `audit-seats.luau` is gone); play a RunEscape_3 round, then sit at MountainRacers_1 and fire `PlayAgain` from the client with `execute_luau`; drop a character onto a seat with `PivotTo`; walk test.

*Original request:* "the playtester ended up seated at `RunEscape_3` after seating at `MountainRacers_1` without being told to." (review-2026-10-31-sprint2 S3)

## 6. Decisions and open questions

Decided by Daniel, 2026-10-31:
1. **S2:** the reveal gets "Back to wheels" (the list with odds and costs) and a quiet "Done"; no one-tap respin.
2. **B1 splits:** B1a (rebalance) in sprint 3, B1b (daily gift) in sprint 4 with the phone.
3. **R1-R4 move to sprint 4 or later**, after E4 builds their spots; R5 moves to sprint 5.

Still open:
4. **Stretch order:** X1 (high-score boards) or G3 (board game reskin) first if there's room?
5. **Sign-off and imports:** the venue plan is approved; the CC0 import and icon upload are still Daniel's steps before sprint 4 starts (E2-E4 are the bulk of sprint 4).
