# Card pack: Readable text
Slug: readable-text · Trends brief: current (review by 2026-12-31) · Date: 2026-12-01
Requirements: R-0079
Lane: UI · Product lane: ui · Risk: normal

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0079 | "now that you have the new opengame skills, could you do a full audit of the game and identify feature/ui/economy improvements that we can implement?" (approved proposal "P4 Readable text") | 1. Pet Book card text and long pet names are not cut at 750x381. Check: measure-ui.luau at 750x381, 401x778, 1375x1032 |
| R-0079 | (same) | 2. Toast text is 16 px or more, and a new toast waits in a queue. Check: toast spec; measure-ui.luau |
| R-0079 | (same) | 3. UI.label has a minimum text size that a player can read. Check: ui spec |
| R-0079 | (same) | 4. The claw Skip button is in reach on phones and measured. Check: measure-ui.luau at 750x381 |

Source: `docs/reviews/audit-2026-12-02-ui.md` findings 1, 2, 3 and 6.

## Preferences and lessons applied
Brief slice of `docs/product/preferences/ui.md` (pasted):
- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. An icon-only dark disc fails. Decide per control: labelled button, icon with a persistent word, or world object. Build against `docs/ui/references/README.md` and name the patterns used.
- **Look at it before presenting it (2026-11-18).** Daniel finds off-centre and empty elements by eye in seconds. Every ui build opens its own screenshots (three sizes) and fixes what it sees before reporting; the reviewer and the PO open them too (`docs/workflow.md`, "Look before you present"). Lessons row 2026-11-18.
- **Centred, spaced, fun.** Measure the AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code (`DrawnIcons`), never emoji or text glyphs. Keep the dark neon panels, put saturated colour in the blocks inside.
- **Phone landscape first.** 750x381 (323 px usable) is the binding layout; also measure 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- **Arcade game UI is retro (2026-11-04, 2026-11-13).** Applies to arcade game screens only (one pixel grid, calm sides, one text size per element type). This card changes no arcade game screen; the claw reveal is a prize-hall menu, not an arcade game.
- **The aura battle is a world scene (2026-11-12).** Not touched by this card.
- **Keyboard keys (2026-11-13):** never use Space as an exit, leave or confirm key. Not touched.
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer` with the contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED, never skipped.
- **Lessons that apply (read the rows):** 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-04 balance readout and stacked buttons, tooltips, plate hierarchy, door labels; 2026-11-02 overlap audit on every state and negative-space pass.

Lessons rows (`docs/quality-lessons.md`), by date and quote:
- 2026-11-02: "in a couple of the UI screens that the player has to click through ... a lot of the UI elements were overlapping each other in weird and unpredictable ways." Rule: "Any unintended overlap, clipped text or off-screen element is a Blocker"; every state (including long text) is checked at 750x381, 401x778 and 1375x1032 by measurement, not by eye.
- 2026-11-04: "the ticket count overlaps the plus button" and a big balance cannot fit. Rule: "the number never shrinks below the readable size and long values shorten ... instead of overflowing"; test long values, not the easy case. Applies to long pet names and long toast text.
- 2026-11-04: "the hover tooltips just repeat the label and run off the screen." Rule: nothing off-screen on all three devices (the Pet Book tap tag shows the full name).
- 2026-11-14: a toast is a motion beat; one screenshot does not prove it. The queue hand-off needs the filmstrip (`scripts/studio/filmstrip.luau`) or the dev-command trace.
- 2026-11-18: "These things are easily detectible if you were to just review a screenshot of the game." The builder opens three-size captures before reporting.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] 2026-12-02: audit proposal approved; decisions in "Decisions 2026-12-02" |
| Built (commit hash) | [x] 73553dc, fix 8fa2847 |
| Code review (docs/reviews/readable-text-code.md) | [x] fixes in, PO checked |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked, if Economy lane (not applicable) | [x] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `src/client/UI.luau` (label default, line 122)
- `src/client/Main.client.luau` (toast, lines 316-368)
- `src/shared/ToastQueue.luau` (new pure module; name checked, no file exists)
- `src/client/Menus.luau` (Pet Book name box, 790-805)
- `src/shared/Catalog.luau` (only if a name still needs 3 lines: optional `shortName`)
- `src/shared/Config.luau` (shared file): new `Config.Toast`, `Config.PetBook.NamePad = 2`, `Config.UIKit.TouchJumpZone`
- `scripts/studio/measure-ui.luau` (Skip, jump zone, Pet Book name rows)
- `tests/specs/toastqueue.spec.luau` (new), `tests/specs/uilabel.spec.luau` (new), `tests/specs/petbook.spec.luau` (shared spec file)
- Only if the Skip measure fails: `src/shared/WheelLayout.luau`, `src/client/WheelMenu.luau`
- Not touched: `src/shared/AuraHint.luau`
- Up to 5 labels that clip after the new floor (named in the build hand-off)
- New: `docs/ui/readable-text.md`, `docs/ui/readable-text.html` (written)

## Acceptance criteria
Criteria numbers match the Requirements table.
- [ ] AC1a [spec] (crit 1) Each owned Pet Book card shows its full name (or its `shortName`) in at most 2 lines at 16 px, no "..." ending, measured at 750x381, 401x778 and 1375x1032.
- [ ] AC1b [spec] (crit 1) The rate text and flame mark fit inside the card at those sizes (rect inside the card, TextFits true).
- [ ] AC1c [spec] (crit 1) Lune: every pet name (or `shortName`) fits 2 lines of 88 px at 16 px (em 0.55, same wrap as `WheelLayout.Goal`). The Studio measure runs all 147 names with `TextService:GetTextSize`.
- [ ] AC2a [spec] [ui] (crit 2) Toast text is 16 px or more; TextFits true for a 120-character toast at 750x381. Heights 40, 56 or 72 (cap 80); width min(520, 0.8 of the screen width); radius 12 and a 2 px stroke like QuestToast.
- [ ] AC2b [spec] [ui] (crit 2) Two toasts sent 0.2 s apart both show in turn. Hand-off is fade out 0.12 s then fade in 0.12 s, instant under Reduced Motion.
- [ ] AC2c [spec] (crit 2) Lune: queue order (FIFO, 2 waiting), overflow drops the oldest, a duplicate is not queued, an urgent panel toast replaces the shown one, time = max(3, 3 + 0.05 x (characters above 40)) s.
- [ ] AC3a [spec] (crit 3) Lune: `UI.label` sets `MinTextSize = Config.UIKit.MinText` when the caller passes none; no `UI.label` call in `src/client` passes a lower value.
- [ ] AC3b [ui] (crit 3) `overlap-audit.luau` on the HUD, Pet Book, wheel, Goals and Results finds no text under 16 px and no clipped label. Clipping labels get more room, then shorter copy or an icon, then a split; the floor is never lowered. More than 5 clipping labels go to a Backlog card.
- [ ] AC4 [ui] (crit 4) At 750x381 touch, the claw Skip is at least 44x44, inside the safe area, and at least 8 px clear of the jump zone (120x120 at the bottom-right, `Config.UIKit.TouchJumpZone`). Rects are saved. Skip moves only if a measure fails (fallback rect in the UI brief).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1a, AC1b | L4 | `scripts/studio/measure-ui.luau` (Pet Book Name and Rate rows, TextFits) at 750x381, 401x778, 1375x1032 | `reports/<date>-readable-text/petbook-measure.txt` and one capture per size | todo |
| AC1c | L1 | `lune run tests/run petbook` (new name-fit case) | `scripts/check.sh` output | todo |
| AC2a | L4 | `measure-ui.luau` toast row (TextSize, TextFits) at 750x381 | `reports/<date>-readable-text/toast-measure.txt` | todo |
| AC2b | L4 | dev command sends two toasts 0.2 s apart; filmstrip trace (`scripts/studio/filmstrip.luau`) | `reports/<date>-readable-text/toast-queue.txt` | todo |
| AC2c | L1 | `lune run tests/run toastqueue` | `scripts/check.sh` output | todo |
| AC3a | L1 | `lune run tests/run uilabel` | `scripts/check.sh` output | todo |
| AC3b | L4 | `scripts/studio/overlap-audit.luau` per screen, three devices | `reports/<date>-readable-text/overlap.txt` | todo |
| AC4 | L4 | `measure-ui.luau` new rows: claw Skip and jump zone rects at 750x381 touch | `reports/<date>-readable-text/claw-skip.txt` and one capture | todo |
| Look-before-present (lesson 2026-11-18) | L4 | `ui-reviewer` contact sheet, three devices, compare with `docs/ui/readable-text.html` | `docs/reviews/readable-text-ui.md` | todo |

## Hand-off
Filled by the builder.
- Done:
- Unverified:
- Files held:
- Next session needs:
- Outstanding items:

## Verdict
Ready to approve. Three things Daniel most needs to know:
1. Audit finding 1 is partly out of date: "Adds a..." no longer shows, since the rate "1.2/min" replaced it (R-0070). The live risk is long pet names ("Gilded Claw Moose", "Pinball Hedgehog", "Joystick Octopus"). The UI designer estimates a 2 px name padding is enough.
2. The claw Skip already sits on the left on short screens, by design, to stay clear of jump. The pack keeps it there and proves it by measure. It moves only if the measure fails.
3. Server toasts can still run to about 14 words. This card keeps them readable (16 px, queued) but does not cut the copy.

## Daniel to approve
- [ ] Build the four fixes as written (name padding, toast floor and queue, `UI.label` floor 16, Skip measure). Recommended: yes.
- [ ] Toast style matches QuestToast (radius 12, 2 px stroke). Recommended: yes.
- [ ] Keep the long server toast copy for now and open a Backlog card to shorten it. Recommended: yes.

## Conflicts for Daniel
- Claw Skip position. The game-designer wrote "Skip centre in the right half". The ui-designer found that Skip sits LEFT on short screens on purpose (`WheelLayout.luau:144`), because the right half is next to Jump. Criterion 4 in the ledger says only "in reach on phones and measured". Recommendation: accept "clear of Jump, 44x44 or larger, inside the safe area" and drop "right half". Left is the side away from the jump thumb, but a right-handed child may reach it less easily. Only Daniel can say if the left placement is acceptable. If the measure fails, the fallback rect in `docs/ui/readable-text.md` applies.
- Note for the build: AC4 in this pack uses the ui-designer's reading (clear of jump), not the right-half reading.

## Card spec
Written by `game-designer` (condensed here only by removing its report framing; criteria, test rows and files are merged above).

**Make text readable on phones: Pet Book names, toasts, label floor, claw Skip (R-0079, slug readable-text). Label: UI**

**Summary.** Fixes to existing screens only. No new screen. Every Pet Book name shows in full. Toasts never shrink below 16 px, and a second toast waits for the first one. Every `UI.label` has a 16 px floor. The claw Skip button is measured to be in thumb reach on a phone held sideways (750x381).

**Player goal and MDA.** Mechanic: a 16 px text floor and a toast queue. Dynamic: the player reads each message and pet name the first time. Aesthetic: competence and calm, because no message is lost.

**Decisions**
- D1 Stale part of finding 1: "Adds a..." is no longer in the Pet Book. Since R-0070 (commit 8721161) an owned card shows the rate (`PetBook.rateText`), already measured with `TextService` (Menus.luau:808). `AuraHintBadge.markTile` has no caller in `src/`. The live part is long names in the 2-line name box ((cellW - 8) px wide, 16 px text; cellW is 104 at 750x381 per stylemenulayout.spec).
- D2 `AuraHint.LabelOwned` stays "Adds a little" (R-0067, `docs/ui/pet-aura.md:58`, aurahint.spec:61-63). Guard: if the badge is mounted again, its row is 74 px and the copy must change to "+ a little" and pass AC1c.
- D3 Long names never go below 16 px and are never cut. Step 1: name box padding 4 to 2 px per side. Step 2, only if needed: optional Catalog `shortName` (for example "Gold Claw Moose"); the item id and full name stay; the tap tag shows the full name.
- D4 Toast queue: a new non-urgent toast waits (FIFO, `MaxWaiting` = 2); on overflow the oldest waiting toast drops; the same text as the shown or a waiting toast is not queued again. An urgent toast (a panel's own feedback, for example "Not enough tickets") replaces the shown toast at once. `toastWhenFree` and the aura and quest toast clearing stay.
- D5 Toast time = max(caller seconds or 3, 3 + 0.05 x (characters above 40)). Height grows to 3 lines at 16 px. Pure logic in new `src/shared/ToastQueue.luau`.
- D6 `UI.label` default `MinTextSize = Config.UIKit.MinText`. No explicit value below 16 exists in `src/client` today. Labels that now clip on the audited screens get fixed here (cap 5).
- D7 Claw Skip: no move unless the measure shows a fault.
- Proposal for `docs/design.md` (not edited): see below.

**Config.** New `Config.Toast = { BaseSeconds = 3, PerCharSeconds = 0.05, FreeChars = 40, MaxWaiting = 2, MaxLines = 3, LinePx = 20, PadY = 8, MaxTextSize = 20, Em = 0.55 }`; `Config.PetBook.NamePad = 2`; `Config.UIKit.MinText` (16) reused. The ui-designer adds `Config.UIKit.TouchJumpZone` (120x120 at the bottom-right).

**Metrics.** (1) Toasts dropped by overflow per session: above 1 means too chatty. (2) Labels clipped in overlap-audit after the floor: above 5 means a follow-up card. (3) Claw Skip taps per reveal on touch against desktop.

**Ethics check.** Affects how reward messages show, not the rewards. No loss framing, no grind change, no buy prompt in toasts, no pay-to-win, claw odds untouched, no social pressure, works for a 9-year-old with no Robux (larger text helps young readers most). Pass.

**How to test.** Offline: `lune run tests/run toastqueue`, `uilabel`, `petbook`. Studio (lock, 5 minutes or less): measure-ui.luau at three sizes with the Pet Book open; two toasts and a 120-character toast by dev command; a claw reveal at 750x381 touch with rects saved; overlap-audit.luau. Run `docs/design-review-lens.md` on the captures.

## UI brief
Paths: `docs/ui/readable-text.md` and `docs/ui/readable-text.html`. Not rendered or measured yet.
- Pet Book: by estimate all three at-risk names wrap to 2 lines at 100 px (longest word about 72 px), so `NamePad = 2` is enough and `shortName` is probably not needed. The check is all 147 names with `TextService:GetTextSize`.
- Toast: heights 40, 56 or 72 (cap 80), width min(520, 0.8 of the screen width), radius 12 and a 2 px stroke to match QuestToast (today r10, no stroke; AuraToast is r16). Queue hand-off fade 0.12 s out and 0.12 s in; instant under Reduced Motion.
- `UI.label` clip order: more room, shorter copy or an icon, then split. Never lower the floor.
- Claw Skip: stays left on short screens; the brief makes it measurable (44x44, 8 px clear of a 120x120 jump zone, inside the safe area) and gives a fallback rect.
- Quality score: Clarity 5, Feedback 4, Reward n/a, Visual 4, Motivation 5, Mobile 5, Cost 5, Immersion 4, Text load 4, Fun 4. Nothing under 4. Text load stays 4 because server toasts run to about 14 words.
- Patterns used: queued toast stack, minimum text floor, thumb-zone clearance (benchmark rated L).

## Economy check
No economy change.

## Proposed docs/design.md changes
Under UI rules, add: "Text is never below 16 px (`Config.UIKit.MinText`) and never cut. A toast never replaces another non-urgent toast." Apply after Daniel approves.

## Trello description (paste-ready, under 15 lines)
Readable text (R-0079, UI lane, risk normal). Fixes to existing screens, no new screen.
- Pet Book: long pet names show in full at 750x381, 401x778, 1375x1032 (name padding 2 px).
- Toast: text 16 px or more; a new toast waits in a queue (2 waiting); time grows with length.
- `UI.label`: default minimum text size 16 (`Config.UIKit.MinText`); fix up to 5 clipping labels.
- Claw Skip: measured on phone, at least 44x44, 8 px clear of jump.
- Tests: `toastqueue`, `uilabel`, `petbook` specs; measure-ui.luau and overlap-audit at three sizes.
- Pack: `docs/cards/readable-text.md`. UI: `docs/ui/readable-text.md` and `.html`.

## Decisions 2026-12-02

PO: the claw Skip stays left (44x44 or larger, 8 px clear of the 120x120 jump zone). PO: toast 334 px wide at 750x381 and a 4-line toast (80 px) are accepted. Long server toast copy gets a Backlog card.
