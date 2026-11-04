# Every optional surface has an X, and the tournament banner moves to the top

Owner: `dismiss-x` session, 2026-11-03. Daniel: "the pop-up should move to the top so it does not impede the main UI and be easy to
dismiss", "every optional widget needs an exit button, because I do not always want to reach for a button in the top corner."
Rule text: `.claude/skills/hangout-ui-style/SKILL.md` ("Every optional surface has an X"); lesson row in `docs/quality-lessons.md`.

## The kit part

`UI.closeButton(parent, { onClick, name?, inset?, position? })` in `src/client/UI.luau`; geometry in `src/shared/CloseLayout.luau`
(spec `tests/specs/closelayout.spec.luau`).

| Property | Value |
| --- | --- |
| Look | red round cap (`danger` arcade role: `UI.Colors.Badge`), a white X drawn from two crossed rounded bars (centred on the cap by construction, measured 0.0 px off), dark outline and rim: the cap every cabinet panel already used |
| Size | 44 px (`Config.UIKit.MinTap`) |
| Place | the parent's top-right corner, 4 px in (`inset = 0` inside a parent that is already padded) |
| Feedback | the kit press pop (0.94, 0.08 s; none under reduced motion) and the `BrickPop` tap sound every candy button makes |
| Marked | attribute `CloseButton = true`, so the audit can find every X |
| Header beside it | at most `parentWidth - CloseLayout.reserve(inset)` wide (52 px at inset 0, 56 at the default); anything beside it on the left is 8 px away |

## Audit: how every surface closes

Y = has the shared X now. Before this change: some had a cabinet-plate X (`UIArcade`), some a text glyph `✕` or `×`
(which the game's fonts do not draw reliably), the Aura menu a secondary icon button, the cards none.

| Surface | File | Closes today | X before | X now |
| --- | --- | --- | --- | --- |
| Prize wheels list and Prizes and odds | `Menus` (`window`) | Close, tap-out none | Y (arcade cap) | Y (`UI.closeButton`, inset 0) |
| Customize / Style | `Menus` | Close | Y | Y |
| Emotes | `Menus` | Close | Y | Y |
| Shop (tickets and Robux) | `Menus` | Close | Y | Y |
| Snack Bar | `Menus` | Close | Y | Y |
| How to Play and a game's guide | `Menus` | Close | Y | Y |
| Prize Wheel window (list, spin, reveal) | `WheelMenu` (`cabinetPanel`) | Close; disabled while the wheel turns | Y | Y (via `cabinetPanel`) |
| Daily goals panel | `Quests` | `✕` text button | glyph | Y |
| Daily gift panel | `Gift` | `✕` text button | glyph | Y |
| Aura Battles menu (aura settings) | `Mog` | icon button | Y (secondary) | Y (shared cap) |
| Challenge card ("X wants an aura battle") | `Mog` | No thanks | N | Y (= No thanks) |
| Waiting-for-answer card | `Mog` | Cancel | N | Y (= Cancel) |
| Battle result card (Rematch / Done / Report) | `Mog` | Done, 25 s timeout | N | Y (= Done); Report moved into the button row |
| Report sheet | `Mog` | Cancel | N | Y (= Cancel) |
| Tournament sign-up banner (card and pill) | `Tournament` | Not now / shrank after 12 s | N | Y (puts it away until the next tournament) + swipe up |
| First-steps hint line | `FirstHint` | `×` text button | glyph | Y |
| Gift-ready toast (taps open the panel) | `Gift` via `Quests.card` | tap opens the panel; gone after 3 s | N | Y (puts the toast away without opening the panel) |

### Exceptions (no X, with the reason)

| Surface | Why |
| --- | --- |
| Game screens and the game shell (`GameShell`, `Games/*`) | mid-match: leaving is a labelled Forfeit / Leave with its own confirmation (`LeaveConfirm`), never a stray corner tap |
| Aura battle HUD (`MogCutscene`, `Mog` match panel) | mid-match: Leave, Report and Skip are labelled buttons in the HUD |
| Results card (`Results`) | settles the payout: Done / Leave are the labelled buttons inside the card (the player never reaches for a corner), and the card closes itself after `Config.Hud.ResultsSeconds`; an X would be a second, unlabelled way to settle a reward |
| Seat waiting panel (`WaitingPanel`) | Leave is the labelled button inside the panel |
| Wheel window while the wheel is turning | the cabinet X is disabled until the spin lands (the window refuses to close mid-spin) |
| Plain toasts: quest progress and done, weekly, aura toasts, gift claimed, Notice | clear themselves in 4 s or less, offer no action, and close on a tap anywhere on them |
| Score boards over cabinets, aura plates, friend pins | part of the world, not a panel |

### Notes

- Wherever a card has a quiet "no" button, the X does the same thing; it never commits anything.
- The gift-ready toast opens the Daily gift panel when tapped and is gone after 3 s, so it is the one action toast; its X sits in the
  toast's own corner (the reward text moved 8 px left of it).
- Body content under an X starts 52 px down (44 + 8) in the Daily gift, Daily goals and Aura Battles panels (it was 46).
- The challenge, waiting and result cards got the X; the result card's Report button moved into its button row (its old spot was
  the corner). The report sheet's reasons moved down 16 px, clear of the X.
- A challenge card is a decision with a clock: the tournament banner hides itself while one is up (`Tournament.stepAside`), on a
  phone held sideways the two would otherwise sit on top of each other.

## The tournament banner

Before: a 160 to 186 px tall card (heading, timer line, pitch, a "No aura is taken" line, Join and Not now) 58 px below the toast
slot, so on a phone held sideways it sat across the middle of the screen. Now:

- a compact strip (62 px, 82 with the no-take line; the slim form is 52 px) right under the doors row (`Doors.belowDoors()`),
  at most 420 px wide, centred (right of the menu column on a phone held upright);
- left to right: heading and timer line, **Join (92 x 44, primary)** and the **X (44)**; the pitch sentence is gone (text budget);
  the policy line (now "No aura is taken.") stays when the take is on, which is the one place the card is over the 6-word banner budget;
- the X (or a swipe up of 24 px) slides it away (0.15 s; at once under reduced motion) until the next tournament or the results;
- it hides itself when sign-up closes (a client-side timer covers a late server push);
- toasts and the first-steps hint drop under it while it shows (`Doors.setTopExtra`), so nothing stacks on it;
- layout spec: `tests/specs/tournamentlayout.spec.luau` (4 screens, both forms, with and without Join and the note).

Intended overlaps: none. The X sits in the strip's own corner with the text and Join kept 8 px clear.

## Measurements (Studio playtest, real HUD, 2026-11-03)

`overlap-audit.luau` logic (the kit's `Overlap.audit` and `UICheck`) on every state, three devices. X numbers are the measured size and
distance from the panel's top-right corner.

| Device | Banner (card) | Join / X | Toast under it | Menus (Wheels, Customize, Emotes, Shop, Snack Bar, How to Play) | Aura cards and report sheet |
| --- | --- | --- | --- | --- | --- |
| Phone landscape 750x381 | 420 x 82 at y 80, centred | 92 x 44 / 44 x 44, 8 px apart | y 170 (8 px under, with the doors row in between) | 0 overlaps, 0 off-screen; X 44 x 44, 12 px in | card X 44 x 44, 8 px in; no overlap |
| Phone portrait 401x778 | 299 x 82 at x 94, y 152 (right of the menu column) | same | y 242 = banner bottom 234 + 8 | 0 overlaps, 0 off-screen; X 44 x 44 | card and sheet 0 overlaps |
| Tablet 1375x1032 | 420 x 82 at y 116, centred | same | y 206 | 0 overlaps, 0 off-screen; X 44 x 44 | card at the bottom, no overlap |

Also measured with a script: pill (joined, with Leave) and results forms, dismiss (banner gone, stays gone through plain
updates, back on a fresh sign-up, back for the results), self-hide 1.5 s after sign-up closes, banner hidden while a challenge
card is up, reduced-motion path by reading (no tween). Not driven by hand: the swipe (Studio cannot send touch input to a
playtest from here) and the X tap (mouse input timed out; `Tournament.dismiss`, which the X calls, was called instead).

Remaining audit findings on those screens are not from this change: `Hud/ShopPlus` has no label, the engine's touch controls
overlap each other, the Snack Bar list has small text and low contrast (22 findings, same before), and the Doors gift badge sits
on its sticker (HUD rebalance work in progress).

## ui-reviewer findings and what was done (report: `docs/reviews/dismiss-x-ui.md`)

| Finding | Done |
| --- | --- |
| Blocker: portrait text column 131 px | copy shortened ("1:40 · 1/4 in", "In! 1:37 · 2/4", "No aura is taken."); measured in a portrait playtest: heading 101, line 81, note 117 px of 131; pill line 87 px; spec floor raised to 128 px |
| Blocker: X drawn as the letter "X" | `UI.closeButton` replaces the glyph with two crossed bars; spec asserts it |
| Major: card over the word budget, flat strip | the pitch is gone and the note is shorter; the policy line stays (PA-2.1). No hero art added: a drawn trophy belongs to the next UI pass |
| Major: a toast already up covers the banner | the banner's Doors listener moves `Toast` and `QuestToast` to the slot below it |
| Major: challenge heading under 16 px | `MinTextSize` 16 and truncation |
| Major: swipe | rewritten on `UserInputService` (follows the finger off the strip, mouse needs the button held, connections dropped on destroy); still not driven on a touch device |
| Minor: dismissed reset on every push | only on a phase change |
| Minor: hidden banner keeps its space | `stepAside` releases and restores `Doors.setTopExtra` |
| Minor: leaving banner moved by the listener | renamed `TournamentBannerLeaving` |
| Minor: report sheet X ZIndex | set to 5 |
| Minor: Menus window X silent while spinning, inset differences, string-only specs | left: the Menus window never hosts a spin (the wheel has its own cabinet X, disabled while it turns); three insets are the three container paddings |
