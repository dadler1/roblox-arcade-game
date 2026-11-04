## UI review: HUD rebalance (session hud-balance, 2026-11-03) — code and supplied numbers only

**Verdict: NOT VERIFIED for ship (no Studio gate run by me, by instruction); no Blocker found in code. Fix first: 2 Major.**
Not checked by me: Studio, contact sheet (my own captures), mockup-against-build compare, a live overlap audit, a live measure of `ticketStub` with large numbers. The numbers below are the main session's own Studio measurements, taken as given. `git` was not available to me, so I read the current files rather than the diff.

| Severity | Type | Issue | Where | Rule | Suggested fix |
| --- | --- | --- | --- | --- | --- |
| Major | style | The HUD at rest now uses 5 text sizes: door words 16 / 18 / 20 (phone; 20 / 22 / 24 tablet), ticket number 26, shop "+" 38. 18, 22, 24 and 38 are off the 16 / 20 / 26 / 34 / 48 scale, and the guide allows 3 sizes per surface. The words in one row are also not one size (Gift 18 beside Spin 20), which works against "consistent door words". | `Config.luau:365-420` (`font` / `bFont` / `pFont`), `Config.luau:439` (`PlusText = 38`) | S1, R10, scales | One word size per device (16 phone, 20 tablet) or two on-scale sizes; take the "+" to 34 or 26. |
| Major | usability / style | The Goals door still draws its three "done" ticks as the text glyph "✓" in a TextLabel, thin and font-dependent. This is the thin tick Daniel flagged, on a door that just got bigger. It shows once the sticker is an uploaded ImageLabel (otherwise the count badge shows). | `Door.luau:292-304` | R3 (no text-glyph icon) | Use `DrawnIcons.draw(sticker, "tick", ...)` at the three box positions. |
| Minor | style | Words on screen at once: 7 (Style, Emotes, Arena, Help, Gift, Goals, Spin!) against the "at most 6 on any device" cap. 17% over, below the 25% Major line. Daniel asked for a word on every door, so he should decide: drop "Help" (the "?" is universal) or accept 7. | `Config.luau:348` | R10 / text budget | Record the decision in the brief. |
| Minor | sibling | Top doors start at y 8 but the ticket readout and "+" start at y 12: the two share a line, 4 px apart in their tops. | `Config.luau:389` (`top = 8`) vs `:435` (`TicketPosition.Y = 12`) | R4 | `top = 12` phone (tablet is already 12), or centre both on one line. |
| Minor | usability | Three big doors cover the bottom 27% of a landscape phone view (y 225-311 of 323) between the thumb zones. Daniel asked for this. The centre 106 px (352-458) stays clear. | `DoorLayout.luau:73-107` | R5 | Accepted by request; watch for it in playtest. |
| Minor | overlap risk | The +N / title slot is `AutomaticSize.X` with no cap. Its spec only checks that a 120 px slot clears `LeftBound`. A long title name at x 12 could grow toward the portrait top doors (x 269+, y 8-72; the slot is y 64-92). I did not find the longest title name. | `AuraChip.luau:390-408`, `auralayout.spec.luau:162` | No overlap rule | Cap the slot width (`UISizeConstraint`, 240 or less) and test the longest title. |
| Minor | tests / docs | `Config.Doors.PlusPosition` (`12 + 136 - 10`) and `Config.Aura.Chip.Pos` are hand-copied from other values. The `Chip.Pos` is tied by a spec; I did not see a tie for `PlusPosition`. The brief's rebalance table row 1 still describes an aura chip 136x44 and "pips moved to the right of the chip", but the chip is gone. `Config.Doors` header still says "in a row in the top-right corner". | `Config.luau:438`, `docs/ui/hud-doors.md:299`, `Config.luau:336` | docs / drift | Derive `PlusPosition` in code or add a spec line; fix the brief row. |
| Minor | tests | The bold tick has no numeric check of its stroke / fill. By the geometry it is 4.4 of 20 units thick (0.22, above the 0.18 minimum) and about 90% wide, so it passes by arithmetic. The code comment says "round ends" but no `round` argument is passed to `bar`, so the ends are square. | `DrawnIcons.luau:80-83` | R3 | Pass `round` or fix the comment; add to `iconweight.spec`. |
| Minor | usability | Ticket number box is 71 px (136 - 47 - 18) at 26 px; the longest value `formatShort(n, 10000)` allows is "9,999" (about 65-70 px). Tight, not measured with a big number. | `UIArcade.luau:460`, `ArcadeKit.luau:50-55` | U7, R4 | Measure "9,999" and "123K" on the live build. |

**Contact sheet** — NOT VERIFIED (I took no captures; the main session reports it looked right on all three devices).

**Mockup against build** — NOT DONE (needs the saved images and Studio). Differences from the brief: the rebalance section supersedes the earlier layout; no mockup render for it was supplied.

**Rubric** (numbers from the main session unless marked "code")
| Line | Pass/fail | Measured | Evidence |
| --- | --- | --- | --- |
| R1 sibling parity | pass | top doors 56x64 all equal; Gift, Goals 72x86 equal; Spin 92x104 | Spin is declared `primary` in `Config.Doors.Kind` (28% wider, intended); "+" 44 = readout 44 high. |
| R2 label parity, baseline | pass | all 7 doors have a word; bottom row words on one baseline (bottom edge y 311); top words at the bottom of equal boxes | Spin's count sits inside the art (`Door.luau:337-357`), so it no longer pushes the word. Word sizes differ (see S1 finding). |
| R3 icon weight | fail | Gift tick 0.22 stroke, 90% wide: pass. Goals ticks are a glyph "✓" (`Door.luau:299`) | See Major above. |
| R4 centring / space | pass with one Minor | ticket 12-148, "+" 138-182 (10 px dock), gaps 8 to the top doors (LeftBound 190); tops 8 vs 12 | Minor above. |
| R5 safe placement | pass | landscape: Gift 200-272, Goals 280-352, Spin 458-550, none in x < 190 or x > 560; portrait: bottom edge 530, clear of the bottom 190 | Rule met; the 27% band is a Minor. |
| R6 dismiss | pass | the +N slot clears itself in about 1.1 s with no action; the hold-label pill is transient | In the exceptions class (self-clearing, no action). No new dismissible surface. |
| R7 same game | pass (code) | stickers, outlines, drawn icons from existing kit | Not seen side by side by me. |
| R8 mockup match | NOT VERIFIED | | |
| R9 numbers that must hold | pass (as measured) | 0 overlaps, 0 clipped, 0 off-screen, 0 style findings; thumb zones clear; tap sizes 56x64 and up, "+" 44 | `doorlayout.spec` has tap, overlap and thumb-zone checks at three sizes (`:96-152`); the Studio audit is the main session's. |
| R10 words / immersion | fail (Minor) | 7 words, 5 text sizes | See table. |

**U/S lines and references** — S1 fail (Major, off-scale sizes, above). U1-U12 pass on code: doors are labelled (U3), 44 px or more (U4), the primary Spin is the largest and in thumb reach (U2). S2-S8 not judged without screenshots; no references opened by me.

**Overlap audit** — not run by me. Main session: 0 overlaps, 0 clipped, 0 off-screen on the Hud gui on the three devices; intended overlaps declared with `IntendedOverlap` (`Main.client.luau:105`, `Door.luau:149,161,353`).

**Text census** — HUD at rest, phone: 7 door words (budget 6) → Minor; no sentences.

**Brief and criteria** — Ticket readout shorter (136x44, was 168x48): met. "+" reworked and docked: met (the 10 px overlap is declared). Door words consistent, Spin count off the baseline: met on position, sizes still differ. Spin / Gift / Goals bigger, bottom, clear of thumb zones: met on the numbers. Gift tick bolder: met for the Gift door, the stamped tile and the status line (`Door.luau:123-128`, `Gift.luau:162,318`); not met for the Goals ticks (Major above). Aura chip removal: code clean (`AuraChip.luau:2-3`, slot only; `Config.Aura.Chip` now holds only `Pos`).

**Screens not opened** — all (no Studio). **Checked on** — Part 1 only (code: `Config.luau`, `DoorLayout`, `Door`, `Main.client` 68-155 and 250-263, `AuraChip`, `DrawnIcons` tick, `Gift` tick lines, `ticketStub`, `hud-check.luau`, both specs' relevant lines, brief section) plus the main session's numbers. **Lessons applied** — none named: `docs/quality-lessons/ui-reviewer.md`, `docs/trends/ui-reviewer.md` and the design-review lens were not read in this short pass.
