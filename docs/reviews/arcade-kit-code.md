## Code review: arcade-kit K1, commit bff6bf2 (review)
Lane: UI · Risk: normal, with `replaycontract.spec` reviewed at high · Trends brief: current (review again by 2026-12-31)
Requirements: R-0029, R-0024 (criterion 5, part)

**Verdict:** fix first. There are 2 Majors, both in the guard specs: the replay contract misses the line order that matters, and the template's sprite idiom gets around `sprites-exist`. No runtime behaviour changed. The only new `src/` file is the unregistered `_Template.luau`.

**Checks:** `scripts/check.sh --summary`: 107,637 checks, 0 failed, 124 spec files, "All checks passed". `lune run tests/run gamekit` passed 213 checks. `lune run tests/run replaycontract` passed 65 checks.

Trend: none of the code-reviewer guidance (duels, pets, perks, emitters, analytics) applies to this diff, so no trend changed what I checked.
Quality lessons applied: none of the code-reviewer rows apply directly, because they cover art, venue and NPC work. I applied the repo rule "`.Parent` is not a destroy check; delayed callbacks check their screen is alive" (finding m4).
Design-review lens: not run. The template is never mounted and there is no Studio, so its look belongs to `ui-reviewer` R11 once a real game uses it.
R-0033 (retro direction, 2026-11-04), flagged and not counted as a failure: the template's art guidance will probably need re-cutting after the retro art tickets land. That covers the "far and near layer" stage, the "composed sprites" hero, the "GameArt backdrop once K2 lands" note (`_Template.luau:52-53`), the `HERO_ROLES` sheet naming (`gamekit.spec.luau:34`) and checklist section C.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | `tests/specs/replaycontract.spec.luau:148-158` (patterns); `src/client/Games/RunEscape.luau:538-546`, `src/client/Games/Snake.luau:209,235,238` | The markers pin the text of each send and `pending` line, but not the calls that advance the client sim (`Sim.step`, `Sim.new`, `Gen.generate`, `Sim.schedule`, `Sim.newGame`, `Sim.shoot`, `Sim.clampToFloor`, the `TickRate` target line). That means they also don't pin the order of a send relative to a step. | A G4 or G5 "juice" refactor in RunEscape moves `table.insert(pending, { s.tick + 1, bits })` below the `for _, e in Sim.step(s, bits)` loop, for example to fire effects first. Every marker line stays the same text in the same order, so the spec passes. But `s.tick` has already advanced, so each input is reported one tick late. The server replays a different run and pays a different score from the one the player saw. MountainRacers `:445-450` has the same risk, and so does Snake's `report` after `Sim.step` in `doStep` and `rewindWith`. | Add marker patterns for the state-advancing calls only, leaving out render reads such as `Sim.hoopX`, `Sim.moverAt` and `Sim.botAt`: `Sim%.step%(`, `Sim%.new%(`, `Gen%.generate%(`, `Sim%.schedule%(`, `Sim%.newGame%(`, `Sim%.shoot%(`, `Sim%.clampToFloor%(`, `TickRate`. Markers are kept in file order, so this also pins the send/step order. Add a tool test that moves the insert below the step and expects a failure. Re-record the markers. |
| Major | `tests/specs/gamekit.spec.luau:203`; `src/client/Games/_Template.luau:28,83` | `sprites-exist` matches only string-literal calls: `GameArt.x(field, "sheet", "rect")`. The template teaches `GameArt.sprite(field, SHEET, "hero", ...)` with a constant. | (a) A game copied from the template, with only the constants renamed, has no literal call, so `own` stays false and it fails `sprites-exist` with no hint why. (b) The builder then adds one literal call to pass. After that, every `SHEET` call goes unchecked, so a mistyped rect (`"heroo"`) ships the fallback colour block. That is the prototype look R-0029 exists to stop. | Either have the audit resolve `local SHEET = "<name>"` and treat `SHEET` as that sheet in the pattern, or make the template use literals (`"templateGame"`). Then add `sprites-exist` and `sfx-names` to the template self-check at `gamekit.spec.luau:447`, with a fixture sheet for `templateGame`. Add a drop case that uses the constant form. |
| Minor | `tests/specs/gamekit.spec.luau:22-30` | "The list only shrinks" is enforced only for items that now pass. Adding an item to an existing row, for example `Snake = { ..., "how-to-play" }` after a regression, passes the spec. | A later slice breaks a registration item on Snake and silences it by adding the id to `ALLOW.Snake`. The spec stays green and only a human reviewer would see it. | Freeze today's rows in a `BASELINE` table and check that `ALLOW[g]` is a subset of `BASELINE[g]`, plus a total-count ceiling (33 today). Growth then takes edits in two visible places, and the spec message says "the ratchet may not grow". |
| Minor | `tests/specs/gamekit.spec.luau:115-124`; `docs/ui/new-arcade-game-checklist.md` A1, A2 | Checklist rows A1 and A2 say the spec checks `new/start/input/leave/destroy` and `mount` returning `onState`/`destroy`. The spec only checks that the file exists. | A server module with `return {}`, like the fixture at `:501`, passes `server-module` and only fails at match start in Studio. | Add textual checks (`function %w+%.new`, `:start`, `:input`, `:leave`, `:destroy`; client `mount =`, `onState`, `destroy`) or reword A1 and A2 as "file exists (shape checked by hand)". |
| Minor | `src/client/Games/_Template.luau:38-40` | `ROUND_SECONDS`, `COMBO_FROM` and `SEND_GAP` are inline tunables. The first two are marked REPLACE. `SEND_GAP` (30 Hz) is not, and no `Config` value exists for it. | Every new game copies a hard-coded 1/30 rate. Changing the arcade input rate then means editing each game file. | Add `Config.GameShell.ArcadeSendHz = 30` (or similar) and read it in the template. Note that the server does not enforce the rate (see Outstanding items). |
| Minor | `src/client/Games/_Template.luau:118-121` | The delayed shrink checks `hero.Parent`. The repo rule says `.Parent` is not a destroy check and that delayed callbacks must check their screen is alive. `destroy` (`:176-178`) sets no flag. | A copied game tweens a detached hero after Leave. That is harmless now, but every new game inherits the wrong pattern. | Add `local alive = true`, set it to false in `destroy`, and guard with `alive and hero:IsDescendantOf(game)`. |
| Minor | `src/client/Games/_Template.luau:162` | `shell:intro({ device = "touch" }, ...)` is hard-coded and not marked REPLACE. No current game calls `shell:intro`, so the template is the first caller. | A new game copied verbatim shows touch pictograms to PC and gamepad players. | Pick the device from `UserInputService` (`TouchEnabled`, `GamepadEnabled`), or mark the line REPLACE. |
| Minor | `tests/specs/replaycontract.spec.luau:136,248` | (a) Only the five named games are guarded. A sixth client-run game gets a contract entry only through a hand row in checklist C. (b) The "never sends a score" check matches only the literal `ctx.send({ score`. | (a) A new seed-replay game ships with no contract and the spec stays green. (b) `report({ score = n })` or `ctx.send({ points = n })` pass. | (a) In `gamekit`, require a `CONTRACT` entry for any client file that requires `Shared.Sim.` and whose server module replays it, or add a spec id `replay-contract`. (b) Check every marker payload for `score`/`points` keys, not just one literal. |
| Minor | `docs/cards/arcade-kit.md` Test plan | R-0024 criterion 5 has a second half ("Results score equals the game's own score for one round of each"). It has no Test plan row, not even one marked "not run, L4". | It can be dropped silently at close-out. | Add an L4 row (Studio, one round of each of the five games) with status "not run" and log it as a Backlog card. |

### Acceptance criteria

| Criterion | Status | Where |
| --- | --- | --- |
| AR-a: `gamekit` passes the seven via the allow-list and fails a game missing any item (fixture proof) | met | `gamekit.spec.luau:391-415` (audit and ratchet), `:506-595` (complete fixture, bare fixture, drop-one-item cases for all 18 ids); 213 checks pass |
| AR-g part: `replaycontract` records markers and checksums for the five games and passes today | met (but see Major 1 on what the markers miss) | `replaycontract.spec.luau:27-134`, `:219-241`; 65 checks pass |
| Checklist and R11 exist and are linked from `docs/workflow.md` | met | `docs/ui/new-arcade-game-checklist.md`; `.claude/agents/ui-reviewer.md:45` (R11) and `:74` (R1-R11); `docs/workflow.md:42` (Build step) and `:56` (R1 to R11) |
| R-0024 (5) second half: Results score equals the game's score, one round each | needs Studio | not in this commit |

**Missing or untestable criteria:** the score-equality half of AR-g has no plan row (Minor above). No criterion says a client-run game *added later* must get a replay contract (Minor above). The template's runtime behaviour (pills, intro, burst) is not covered by any criterion, and no criterion could check it until a real game mounts it.

### Risk checks (`replaycontract`, Risk high)

- **Value safety:** the commit changes no runtime path that adds or removes tickets. The only `src/` file, `_Template.luau`, is not in `GameUIs` or `GameModules` (checked by `gamekit.spec.luau:424-428`) and asserts on `Config.Payouts` at mount. The contract hashes cover the full dependency closure of each replay: the server module, every Sim it requires (I checked the `require` lists: Racer→RacerTrack, RunEscape/Gen→RunEscapeLevel, Gen→SeedMix), every `Config.<Game>` table any of them reads (the only Config keys used are the game's own) and the `Config.Payouts` row. The Config tables hold no functions or `math.huge`, so `canonical` is deterministic. No spec mutates these tables, so the hash does not depend on test order. Not pinned: `PayoutRules`/`TicketService`, `Config.Payouts.VersusDailyCap` (Mountain Racers races), `Config.SnakeCapWindowSeconds` and `DiminishingReturns`. Those are payout rules rather than the replay, and a presentation slice would not touch them. Listed as an outstanding item.
- **False alarms:** low. Hashed files are server and Sim code only. Config tables hold sim tunables (only `IntroSeconds` is arguably presentation). Client markers ignore Sfx, render and layout lines, as the tool test at `:258-269` shows.
- **Remote abuse:** no new or changed remote. Pre-existing: `MatchInput` and `ArcadeInput` (`src/server/StationService.luau:740-762`) check seat, match and table type but have no rate limit. The template's 30 Hz cap is client-side only. Outstanding item, not this diff's finding.
- **Persistence, receipts:** n/a (no `ProfileSchema`, `DataService` or `ProcessReceipt` change). For that reason I did not load the security and DataStore skills.

### Missing tests
- A tool test in `replaycontract` showing that a reordered send/step fails (with Major 1).
- A `gamekit` drop case for a sprite named through a sheet constant (with Major 2).

### Test plan

| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| AR-a `lune run tests/run gamekit` | L0/L1 | yes | yes (213) |
| AR-g part `lune run tests/run replaycontract` | L1 | yes | yes (65) |
| checklist and R11 (grep) | L0 | yes | yes |
| R-0024 (5) score equality, one round each | L4 | no row | not run (Studio) |

### Outstanding items

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Score-equality round for the five client-run games | Needs Studio | `docs/cards/arcade-kit.md` | L4 row: Results score equals the in-game score for each game |
| Server-side rate limit on `MatchInput`/`ArcadeInput` | Pre-existing, outside the diff | `docs/cards/arcade-kit.md` (new Fix card) | An L2 scenario: a flood of inputs is dropped above N per second |
| Payout-rule pinning (`PayoutRules`, `VersusDailyCap`, Snake cap window) for the five games | Outside the replay contract's scope | `docs/cards/arcade-games-refresh.md` | Hashes added to `replaycontract` or an economy spec |
| Template art guidance under the retro direction (R-0033) | The direction changed after this build | `docs/cards/arcade-kit.md` | Template comments, `HERO_ROLES` and checklist C re-read against the retro art tickets |
| "R1 to R10" in other docs, server and Sim stubs, the `arcade-game-style.md` section 7 link, kit rows in the game-designer template | Listed by the builder as out of scope | `docs/reviews/arcade-kit-build.md` | grep shows no "R1 to R10" left; the stubs exist |

## Re-review: arcade-kit K1, fix commit 46fc0dc on bff6bf2 (re-review pass 1 of 2)
Lane: UI · Risk: normal, with `replaycontract.spec` at high · Trends brief: current (review again by 2026-12-31). No trend applies to this diff.

**Verdict:** ready (pass). Both Majors are fixed, and so are the five minors the PO asked for. The three findings the PO told the builder to skip are deferred and logged in the pack's Outstanding items. One new Minor, which does not block.

**Checks:** `scripts/check.sh --summary`: 107,695 checks, 0 failed, 124 spec files, "All checks passed". `gamekit`: 257 checks. `replaycontract`: 77 checks.

**Mutation proofs** (run on a scratch copy of `src/` and `tests/`, not on the tree):
- **Replay order.** I moved RunEscape's `if bits ~= lastBits ... table.insert(pending, { s.tick + 1, bits }) end` block below the `for _, e in Sim.step(s, bits)` loop (`src/client/Games/RunEscape.luau:539-545`). `replaycontract` then fails 1 of 77 checks: `[RunEscape keeps its replay contract] ... at [9]: got "for _, e in Sim.step(s, bits) do", expected "table.insert(pending, { s.tick + 1, bits })"`. The contract compares the markers in order with `deepEqual` (`replaycontract.spec.luau:248`), so this reorder is caught by the contract itself, not only by the tool test at `:296`.
- **Sheet constant.** In the real `_Template.luau` I changed `GameArt.sprite(field, SHEET, "hero"` to `"heroo"`. `gamekit` then fails 1 of 257 checks: `the template meets 'sprites-exist'`. `spriteCalls` (`gamekit.spec.luau:103-113`) resolves `local SHEET = "templateGame"`. An unresolvable name comes back as `sheet = nil` and counts as a miss (`:237-242`), and the fixture test at `:655-671` covers that case. For a real game the message is `<Game> misses kit item 'sprites-exist' (every GameArt call must name a sheet and rect that exist, as literals or through a local SHEET = "<sheet>" constant, ...)` (`:462`, HINTS at `:47-50`). That is clear about the rule, but see the new Minor n1.

| Previous finding | Status | file:line |
| --- | --- | --- |
| Major 1: markers missed the sim-advancing calls, so send/step order was not pinned | fixed | `tests/specs/replaycontract.spec.luau:173-182` (patterns), re-recorded markers at `:38-44`, `:62-67`, `:83-86`, `:104-111`, `:132-137`; tool tests at `:296-321` and `:323-346`; mutation proof above |
| Major 2: `sprites-exist` skipped the `SHEET` constant form | fixed | `tests/specs/gamekit.spec.luau:103-113`, `:237-245`; template self-check now runs `sprites-exist`, `sfx-names` and `asset-sheet` against a `templateGame` fixture sheet (`:500-503`); constant cases at `:655-671`; mutation proof above |
| Minor: ALLOW could grow | fixed | `gamekit.spec.luau:32-43` (`BASELINE`, `BASELINE_ITEMS = 34`) and `:425-442`. The total is 34, not the 33 my first report said (4+2+6+4+8+6+4); the spec checks the sum. A new row fails too (`BASELINE[g] or {}`) |
| Minor: checklist A1/A2 overstated what the spec checks | fixed (reworded) | `docs/ui/new-arcade-game-checklist.md` A1, A2 |
| Minor: `SEND_GAP` 30 Hz inline | fixed | `src/shared/Config.luau:1033`; `src/client/Games/_Template.luau:40` |
| Minor: `.Parent` used as a destroy check, and no alive flag | fixed | `_Template.luau:93`, `:120`, `:180` |
| Minor: intro device hard-coded to `"touch"` | fixed | `_Template.luau:164`. Touch-only devices get `"touch"` and everything else `"keys"`, the only two values `GameCopy.pictos` knows (`src/shared/GameCopy.luau:202-204`) |
| Minor: sixth client-run game has no contract; the score check matches only the `ctx.send({ score` literal | not fixed (skipped by the PO) | logged in the `docs/cards/arcade-kit.md` Hand-off Outstanding items. Part (b), the score-literal check (`replaycontract.spec.luau`, "never sends a score"), is not named there and should go on the same Backlog card |
| Minor: missing Test plan row for R-0024 (5) score equality | fixed | `docs/cards/arcade-kit.md:62` (L4, not run, needs Studio) |
| Retro wording (R-0033) and the StationService rate limit (outstanding items) | not fixed (skipped by the PO) | pack Outstanding items. `Config.GameShell.ArcadeSendHz` notes that the server does not enforce it |

### New findings (changed lines only)

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor (n1) | `tests/specs/gamekit.spec.luau:237-242`, `:462`, template self-check `:511` | When `sprites-exist` fails, the message names the item and the rule but not the call or rect that failed. The template self-check message has no hint at all. | A copied game has a dozen `GameArt` calls and one mistyped rect. The builder sees "misses kit item 'sprites-exist'" and has to diff every call against the manifest by hand. | Have `spriteCalls` and the check return the first bad `sheet/rect` and put it in the message, for example `sprites-exist: templateGame/heroo not in manifest`. |

Observations, not findings: a typed constant (`local SHEET: string = "x"`) or a sheet name with `_` does not resolve and counts as a miss. That is safe, and the hint says which forms work. Editing `BASELINE` and `BASELINE_ITEMS` together can still grow the list, but it takes two visible edits, which is what the finding asked for.

**Risk checks (`replaycontract`):** value safety: still no runtime ticket path changed, and the only `src/` runtime edit is the unregistered template plus one Config value that no server or Sim code reads. False alarms: the new patterns match only state-advancing calls. `Sim%.new%(` does not match `Sim.newGame(`, and render reads such as `Sim.hoopX` stay out. Remote abuse: unchanged (rate limit still outstanding). Persistence and receipts: n/a.

**Acceptance criteria:** AR-a met (`gamekit`, 257 checks). AR-g part met (`replaycontract`, 77 checks, with order now pinned). Checklist and R11 met. R-0024 (5) second half needs Studio, and now has its plan row.

**Test plan:** every row exists. The L0 and L1 rows pass. The L4 row has not been run, and the verifier lane runs it.

**Outstanding items** (beyond the pack's list): n1 above. Also add the score-literal part (b) to the sixth-game contract Backlog card.
