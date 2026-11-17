# Card pack: HUD corner marks clear when seen or claimed
Slug: hud-corner-marks · Trends brief: not checked (no new feature; a rule fix to existing badges) · Date: 2026-11-17
Requirements: R-0052
Lane: UI · Product lane: ui · Risk: normal

Written without `python scripts/ledger.py show` (no shell in this session): the words below are copied from `docs/product/ledger.json`, R-0052, unchanged. The PO should confirm the four criteria text against `ledger.py show R-0052` before approval.

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0052 | "any marks on the corner of the gift and goal buttons should disappear once the gift or goals have been seen or claimed depending on context [corrected: cosmetic prize, not gift]. Answers: all of the above except spin; spin should never have a tick at the corner, it should just flash like it is now once the player can afford it; goals should have an exclamation point if goals have not been viewed during this play session, and a tick if there is an unclaimed goals prize." | The four criteria are in the ledger entry (not reworded here); the checkable form is the Acceptance criteria below. |

## Preferences and lessons applied
Brief slice (pasted from `docs/product/preferences/ui.md`):
- The bar is the top Roblox games: badges are the existing Door badge (red "!" or green drawn tick), no new art.
- Look at it before presenting it (2026-11-18): the builder opens screenshots at three sizes and fixes what it sees; the reviewer (R12) and the PO open them too (`docs/workflow.md`, "Look before you present").
- Centred, spaced, fun: measure the badge centre against the corner of its door; draw icons in code.
- Phone landscape first: 750x381, also 401x778 and 1375x1032 (`scripts/studio/measure-ui.luau`).
- Built in code with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- Visual gate: `ui-reviewer` with the contact sheet on three devices (a missing Studio is NOT VERIFIED, never skipped); there is no mockup, since no new art, so the compare is against the current build.
Lessons: 2026-11-18 "there are a lot of issues with the UI having off-center elements. These things are easily detectible if you were to just review a screenshot..."; 2026-11-04 "tick as sticker" (the tick is a drawn badge, not a glyph); 2026-11-04 door labels (marks sit on the door, never replace its word).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-18 in chat: Goals tick = a goal finished since Goals was last opened, outranks the "!" (no claim step, no payout change); Style "!" is session-only and bought items count too (no saved data, Risk normal); Spin! never has a mark |
| Built (commit hash) | [x] 958d471 (code, spec); Studio captures pending (see docs/reviews/hud-corner-marks-build.md) |
| Code review (docs/reviews/hud-corner-marks-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked, if Economy lane | n/a |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Facts verified in the code (2026-11-17)
- Badge API: `Door.luau` line 276 `api.setBadge(kind, value)`; kinds nil, "count", "bang", "tick", "lock". Unchanged by this card.
- Gift: `Gift.luau` line 61 sets "bang" when ready and "tick" when `view.claimedToday`. The tick goes.
- Goals: `Quests.luau` line 1117 clears on open; 1174 sets "bang" on unlock; 1184 sets "bang" on a new goal while the panel is closed. Nothing clears it after the session or sets a tick. Goal rewards are paid automatically on completion (`showDone`, `payment.kind == "daily"`); there is no claim button, so "unclaimed goals prize" has no state today (see Conflicts, 1).
- Spin!: `Main.client.luau` line 246 sets "tick" when the ring is full. Remove it; `spinRing.chase()` and `refreshPulse` / `setPulse` (the flash) stay as they are.
- Style: `Main.client.luau` line 166 `Doors.add("style", { ... onClick = Menus.openCustomize })`; no badge. Ownership is `State.profile.inventory[id] == true` (a client-side map already replicated; `Menus.luau` lines 330 and 749 read it).
- Dependency check: no unbuilt dependency; `Doors`, badges and `State.profile.inventory` all exist.

## Design

**Pure module `src/shared/CornerMarks.luau`** (no Roblox services, Lune-testable; `--!nonstrict`). One function per door, each returning `"bang"`, `"tick"` or `nil`:
- `CornerMarks.spin() -> nil` (always; the rule is stated in one place so a later edit cannot add a tick back).
- `CornerMarks.gift(view) -> "bang" | nil`: `"bang"` only when `view.ready == true and view.canSave ~= false`; never after claiming.
- `CornerMarks.style(unseenCount) -> "bang" | nil`: `"bang"` when `unseenCount > 0`.
- `CornerMarks.goals(state) -> "tick" | "bang" | nil` with `state = { unlocked, viewedThisSession, prizeWaiting }`: not unlocked gives nil; `prizeWaiting` gives "tick"; else not `viewedThisSession` gives "bang"; else nil. The tick outranks the bang.
- `CornerMarks.unseen(inventory, seen) -> { string }`: ids owned and not in `seen`. `CornerMarks.markAllSeen(inventory, seen)`: adds every owned id to `seen`.

**Tracking an unseen cosmetic prize without touching saved data.** Recommended: a session-local `seen` set, built from `State.profile.inventory` the first time the profile arrives on join (everything owned at join counts as seen), cleared of the "!" by `markAllSeen` when `Menus.openCustomize` runs. Any id that enters `inventory` afterwards (wheel prize, shop, gift) is unseen until the Style menu is opened. No `ProfileSchema`, `DataService`, `Net` remote, payout or receipt path is touched, so Risk stays normal. Cost: a prize won in an earlier session and never opened does not show a "!" next session (it is counted as seen on join). If Daniel wants the "!" to persist across sessions it needs a saved `seenCosmetics` field in `ProfileSchema` and `DataService`, which makes it Risk high (data path, migration, `code-reviewer` on Opus and a re-review); not recommended.

**Wiring:** Gift `refreshEntry` and Quests call `CornerMarks.*` instead of inline kinds; `Main.client.luau` calls `CornerMarks.spin()` result (nil) in `refreshSpin`, and re-evaluates the Style badge whenever `State.profile.inventory` changes (the same hook that already refreshes the HUD from profile updates) and after `openCustomize`. Goals: `viewedThisSession` is a Quests module local, false at join, set true in `openPanel`; `prizeWaiting` as decided in Conflicts, 1.

## Files this ticket will touch
- New: `src/shared/CornerMarks.luau`, `tests/specs/cornermarks.spec.luau`.
- Edit: `src/client/Gift.luau` (line 61), `src/client/Quests.luau` (lines 1117, 1174, 1184), `src/client/Main.client.luau` (line 246 and the Style door), `src/client/Menus.luau` (`openCustomize` marks seen).
- `src/client/Door.luau`: no change expected (`setBadge` already does all of it); listed only in case a clear-on-nil fix is needed.
- Not touched: `Config.luau`, `Icons.luau`, `Catalog.luau`, `ProfileSchema`, `DataService`, `Net`.
- **Parallelism:** `Main.client.luau` and `Door.luau` are also touched by the pack `hud-centring-audit`. These two packs must not run in parallel; build one, commit, then the other.

## Acceptance criteria
- [spec] Spin! never shows a corner mark, with the ring full, empty or after a spend; the ring chase and the `setPulse` flash behave exactly as now (R-0052).
- [spec] Gift shows "!" only while the gift is ready to claim; after claiming (the same day) it shows no mark at all, no tick (R-0052).
- [spec] Style shows "!" while the player owns a cosmetic gained this session that they have not seen; opening the Customize menu clears it; items owned at join do not raise it (R-0052).
- [spec] Goals shows "!" until the Goals panel has been opened once this play session; opening clears it; a tick shows while a goals prize is waiting, and a tick outranks the "!" (R-0052; tick meaning per Conflicts, 1).
- [spec] `CornerMarks` is pure and has no saved-data change: `git diff` touches none of `ProfileSchema`, `DataService`, `Net`.
- [ui] The marks are the existing Door badge (red "!" or green drawn tick), same size and corner, centred on the door corner with the same measured offset as today, on 750x381, 401x778 and 1375x1032; no overlap with the door word, the Spin! ring or the Goals boxes.
- [ui] Marks appear with the existing 0.25 s pop and respect reduced motion; no new sound.
- [ui] Builder opens its own three-size screenshots before reporting (2026-11-18 lesson).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| Spin! never marked | L1 | `lune run tests/run cornermarks` (`spin_never_marked`) | `docs/reviews/hud-corner-marks-code.md` | todo |
| Gift "!" only while ready, none after claim | L1 | `lune run tests/run cornermarks` (`gift_*`, incl. claimedToday gives nil, canSave false gives nil) | same | todo |
| Style "!" for new items, clears on open, joined-with items are seen | L1 | `lune run tests/run cornermarks` (`unseen_*`, `markAllSeen_*`) | same | todo |
| Goals "!" until viewed, tick outranks "!" | L1 | `lune run tests/run cornermarks` (`goals_*`) | same | todo |
| No saved-data change | L0 | `scripts/check.sh` plus `git diff --stat` shows no `ProfileSchema` / `DataService` / `Net` | commit diff | todo |
| Badges render once on the right doors, clear on open (Gift, Goals, Style; none on Spin!) | L4 | `scripts/studio/measure-ui.luau` plus a scripted state run: set each state, read `badge.Visible` and `Kind` on each door | `docs/ui/evidence/hud-corner-marks/` | todo |
| Badge placement, no overlap, three sizes | L4 | device matrix 750x381, 401x778, 1375x1032 contact sheet, ui-reviewer R1-R12 | `docs/reviews/hud-corner-marks-ui.md` | todo |
| Builder looked at its screenshots | L4 | three-size screenshots opened and noted in the hand-off | pack Hand-off section | todo |

## Hand-off
- Done: (builder fills)
- Unverified: (builder fills)
- Files held: (builder fills)
- Next session needs: this pack, `src/client/Door.luau` line 276, `src/client/Main.client.luau` lines 166 and 246
- Outstanding items: none yet

## Verdict
Ready to approve once Daniel answers three small questions below (goals tick meaning first). Things to know: (1) goals prizes are paid automatically today, so "unclaimed goals prize" needs a definition; (2) the Style "!" is session-local and needs no saved data, so Risk stays normal; (3) this pack and `hud-centring-audit` both edit `Main.client.luau` and `Door.luau`, so they run one after the other.

## Daniel to approve
- [ ] Cut the Spin! tick and the Gift tick; add the Goals and Style rules above.
- [ ] Style "!" is session-local (no saved-data change), per Conflicts, 2.
- [ ] Answers to Conflicts 1 and 3.

## Conflicts for Daniel
1. **What is an "unclaimed goals prize"?** Goal rewards are paid the moment a goal completes; there is no claim button. Recommended: show the tick when a goal was completed since Goals was last opened (the prize is paid, the player has not yet seen it), cleared on open. The tick outranks the "!" (PO assumption). Alternative: add a claim step, which is a new feature and touches payout paths (Risk high); not recommended.
2. **Does the Style "!" survive to the next session?** Recommended: no; only items gained this session raise it, nothing is saved (Risk normal). Alternative: persist it, which needs `ProfileSchema` and `DataService` and makes the card Risk high.
3. **Do bought items count as an "unseen cosmetic prize"?** Recommended: yes, any new inventory item raises the "!" until the Style menu is opened (simplest, no source tracking). Alternative: only wheel and gift prizes, which needs the source of each grant.

## Proposed docs/design.md changes
None required; on approval add one line to the HUD doors section (`docs/ui/hud-doors.md`): the badge rules per door from `CornerMarks`.

## UI brief
No new screen and no new art: the badge is the existing Door badge (`Door.luau` `setBadge`). The only visible changes are which door shows which mark and when it clears. No `docs/ui/hud-corner-marks.md` or mockup is written; the visual gate is the build compared with the current HUD on three devices.

## Economy check
No economy change (no payout, cap, wheel cost or Robux product is touched).

## Trello description (paste-ready)
HUD corner marks (R-0052). Spin! never has a mark (keep the flash). Gift: "!" only while ready, nothing after claiming. Style: "!" for a cosmetic gained this session, clears on opening Customize (session-local, no saved data). Goals: "!" until viewed this session, tick for a goals prize waiting, tick outranks "!".
New pure `src/shared/CornerMarks.luau` with spec `tests/specs/cornermarks.spec.luau`.
Lane UI, Risk normal. Cannot run in parallel with hud-centring-audit (shared `Main.client.luau`, `Door.luau`).
Pack: `docs/cards/hud-corner-marks.md`.
