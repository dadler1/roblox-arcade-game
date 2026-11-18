## Code review: 49836e2 HUD centring phase 2 (R-0049, R-0050) (review)
Lane: UI/Build · Risk: normal · Trends brief: current (review by 2026-12-31); no trend changed what I checked.
Applied quality lessons: look-before-present (captures opened), signs/plates fit (hint and toast clear of doors).

**Verdict: READY** (0 Blocker, 0 Major, 4 Minor).
**Checks:** `scripts/check.sh --summary`: 218602 checks, 0 failed, 167 spec files, all passed. No DataService, ShopService, Net, payout or ProfileSchema file is in the diff (src: Doors, FirstHint, Main.client, Quests, AuraChip, Tournament, UIArcade, ArcadeKit, Config, DoorLayout, TournamentLayout only).

### Findings 1 to 11
| # | Verdict | Where |
|---|---|---|
| 1 pill group | fixed | `ArcadeKit.stubGroup`, `UI.ticketStub` `centerGroup`, `Main.client.luau:101`; capture 750-01/401-01/1375-01 show equal ends |
| 2 hint/toasts over Goals/Gift | fixed | `Doors.toastRect/placeToast/hintRect`, `FirstHint.placeLine` (hides when `fits` false), 750-03/750-04 clear by about 8 px |
| 3 banner shoved right | fixed | `TournamentLayout.compute`; 401-02/03 banner spans 8 px margins |
| 4 banner/hint axis | fixed | `Doors.setBanner/hintRect`; 750-02, 1375-02, 401-02 identical left/right edges |
| 5 bar narrower | fixed | `DoorLayout.readout`; bar meets pill and "+" in every capture |
| 7 empty shell | fixed | `Main.client.luau:314-317`, `Quests.luau:1245-1246` Sibling; 750-04 text visible |
| 8 stacked toasts | fixed | see below |
| 9 wrapped count | fixed | 750-04 "1:43 · 0/4" one line |
| 6, 11 | left as designed | spec asserts `Config.Doors.PlusGap`, lone Spin! stated |

### Other ScreenGuis on default Global order (latent R-0050 risk)
Hud, Progress, Seat, Game, Quests (panel), Mog, Tournament, FirstHint, Menus, ClashMeter, FriendPins, AuraTags, MogCutscene, UIArcade fly gui, UIKitGallery are all created without `ZIndexBehavior`. Door.luau and WheelMenu.luau already compensate by hand (comments say Global). Candidates where a parent ZIndex exceeds its children's default 1: `Mog.luau:293-345` (report panel 5; its labels and buttons are set to 5 by hand, so likely safe), `GameHud.luau:396-411` and `:207` (Game gui; plate frames at ZIndex 5 with callers parenting content, not verified), `Door.luau:146,362` (badge 5, handled). I found no confirmed second empty-shell case; GameHud plates are the one worth a Studio look. Minor 1.

### One toast at a time
`Quests.card` clears `Toast`, `QuestToast`, `AuraToast` (`Quests.luau:252-261`); Main notice and aura `dismissToast` call `Quests.dropToast()` (`:1282`). `dropToast` nils `currentToast` before Destroy, so the pump's later `removeToast` is a no-op (no leak, no early removal of a newer card, since only the pump builds cards). Double Destroy on a ribbon is harmless. No toast kind is left able to stack.
Minor 2: a notice or ribbon now silently kills a pending done/gift card before its hold time ends (`Main.client.luau:330`, `AuraChip dismissToast`); the Goals/Gift badge still carries it, so information is not lost, but a claimed-reward card can vanish early.

### Doors / FirstHint / Main
Hint takes the banner's axis and width, hides under `NoticeMinHeight`, and sits right of the readout cluster; `Doors.onChanged(placeLine)` re-places it; no leaked connection beyond the existing one. `UI.make` ScreenGui `Toasts` and the Quests fallback both Sibling. Config keys `Doors.NoticeGap/NoticeMinHeight` are in Config, not inline. Minor 3: 750x381 hint/banner shared axis is spec-only, no Studio row (the note admits it).

### Tests
`tests/specs/hudcentring.spec.luau` (tracked, 955 checks) asserts group centre against pill centre at two sizes, bar edges against pill and "+", margins at three sizes, banner/hint shared cx and width, toast and hint clearance from the bottom-left column and readout. The note records two mutation checks that fail. Minor 4: "toast can't show without content" is a source scan (Sibling string, kit clearing) plus the Studio row "toast shows text" in `measure-ui.luau`, not a behavioural Lune test; Lune can't draw, so acceptable, but it would not catch a new gui created Global.

### Captures (all opened; phones are squashed)
- 750-01: pill "27" grouped, bar to "+" edge, hint centred, clear of Help/Battle. OK.
- 750-02: "123K" centred; banner docked between "+" and Help; hint panel under it with same edges; nothing overlaps. OK.
- 750-03: Goals/Gift badges, no hint (too little room), no overlap. OK.
- 750-04: gift card fully readable, right of Goals, under Help; slim banner "1:43 · 0/4" one line. Card is off the banner axis by design.
- 750-05: old order, empty dark shell (evidence only).
- 750-06 final: not separately reviewed beyond note; same layout as 750-02.
- 401-01/02: pill and bar aligned, banner and hint edges match at 8 px margins; the earned-today bar tick sits on the bar's top-right corner. OK.
- 401-03: notice sits about 4 px under the banner, text over a very faint panel; tight but not overlapping.
- 1375-01/02: pill "123,481" nearly fills the capsule yet balanced; banner and hint share edges and centre (572 of 1146). OK.
- 1032-01: hint centred under the doors row; pill and bar left, doors right (by design). OK.
Nothing still off-centre or overlapping that is not designed.

### Outstanding items
| Item | Why not closed | Pack path | Check that closes it |
| GameHud plate children under Global order | not verified | docs/cards/hud-centring-audit.md | Studio capture of a game HUD plate |
| 750x381 hint/banner axis row, toast with Quest done card at 750x323 vs Spin! | not captured | same | `measure-ui` row at 750x381/323 |
