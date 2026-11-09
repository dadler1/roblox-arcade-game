## Code review: ui-design-wave-followups, commits 4981c1e, 3dc7927, c8ed264, 09cddb8, 99813ea (review)
Lane: UI fix wave (V1-V5) · Risk: normal · Trends brief: current (review by 2026-12-31); no trend changed what I checked (no economy, remote or pet change in the diff).
Lessons applied: 2026-11-09 "a layout spec that checks rectangles cannot see layers" (V1 row); 2026-11-01 "bar of top Roblox games" (drawn icons, no emoji); UI-27 style rule (tunables in Config).

**Verdict** — ready (no Blocker, no Major). Four Minors and two Nits below; none blocks.

**Checks** — `scripts/check.sh --summary`: 117991 checks, 0 failed, 138 spec files. All checks passed. Studio not used.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | src/client/TableShell.luau:~239-246 | Felt stripes use `i*48 - r.x % 48` with i odd, so a piece's stripe phase depends on `floor(r.x/48)`. Before V1 there was one felt at x = T.Rim (phase fixed); now the right-of-board piece starts at the shadow's right edge | When `floor(x/48)` of that piece is odd its stripes sit on the opposite cells to the top/bottom/left pieces; a visible seam in the pattern on some devices. Also the first partial cell before the first stripe is skipped and `ceil(r.w/48)` can drop the last one | Compute stripe cells from absolute x (`m = floor((r.x+rel)/48)`, stripe when m odd) and add a spec that two pieces agree at a shared x |
| Minor | src/client/Menus.luau:1042; src/shared/Config.luau (ShopStackBelow=480) | Threshold is on the gui width, but the panel is gui-16 and the row inner width is about gui-56. By my arithmetic the inline badge (68 + 8 per char x 14 + 8 + 96 = 284) only clears Buy (starts at 0.66 x inner - 8) from about 498 px wide | A 480 to ~497 px screen is not stacked and the badge can run up to ~4 px under Buy again. Spec only covers 401, 750 and 1375 | Raise ShopStackBelow to 500 and add a 480 and 497 row to the spec |
| Minor | tests/specs/gamelayout.spec.luau (V4 block) | Runs every scale (down to 0.5) against the phone and tablet design sizes, but never asserts the card stays inside `safe` (`card.y >= 0`, `card.y + card.h <= safe.h`); the overlap audit may not catch a card taller than the stage | At scale 0.5 on a short stage the card grows by about 44 + 44 px; if it overflows the stage the top (the red X) is clipped and no test fails | Add `r.card.y >= 0 and r.card.y + r.card.h <= safe.h` for the scales the stage can really take |
| Minor | tests/specs/wheellayout.spec.luau (V2 block) | `faceOffset(...live)` is zero by construction for any padding and the `faceOffsetAfter` rows test only the pure arithmetic, so they cannot fail if `UI.fitFace` is wrong or removed; only the source-text pins can | Reverting the `UI.fitFace(button)` call in WheelMenu does fail the pins (good); a wrong formula inside `fitFace` or a rename of the "Rim"/"Shine" children (UI.luau:172,178) would pass | Acceptable for Lune; confirm in Studio that the Odds face is centred (L3/L4 row) |
| Nit | src/client/TableShell.luau:~246 | Stripes are children of Felt (z 4) at z 1; under a Global gui a child below its parent draws behind the parent's background. Pre-existing, not changed by V1 | Stripes may be invisible; needs Studio to see | Raise the stripe layer above the felt, or confirm it draws |
| Nit | src/client/UI.luau:~165 | `fitFace` returns silently when there is no UIPadding and uses fixed child names | None today (only WheelMenu calls it) | none |

**Answers to the five checks**
1. Board layering. Scenery is z 1-7 and none of its rects touches the board (spec checks every rect with `TableLayout.intersects` on all games and devices, including notched tablets, because `scenery` uses `surface`, which has the notch slices). Hole = shadow strips + lip strips + board exactly (area equation per game and device), so no gap. The bevel at z 11 is unchanged. I could not check from code whether any Game child (selection ring, piece shadow, coordinate label) extends outside `L.board`; that needs Studio. Felt stripes: see the Minor above (not aligned per piece in all cases).
2. Results. Header, X, Done/Again/Leave grow to `tap = ceil(44/scale)`; card grows by the same amount; `rightReserve = tap - MinTap` keeps the tab clear of the larger X; spec covers scales 1.25 to 0.5 on all devices (hit size on both axes, spacer fits, overlap audit with the HUD counter). The replay contract, MatchResult and Results data paths are untouched (only layout params and the X size changed). Card-in-stage is not asserted (Minor above).
3. Reverting. V1: the call-site pins and the not-over-the-board checks fail if the old boxes return. V3: fails if the entries go. V4: fails if `scale` is ignored (Done 59 at 0.75). V5: the "old inline row hits Buy" check proves the model can fail, plus call-site pins; the model is a model, not the real UI (see the threshold Minor). V2: see the Minor.
4. Conventions. New tunables are in Config (`ShopStackBelow`, `ShopTagRow`); headers `--!nonstrict` unchanged; the `up` icon moved from an emoji to a drawn kind and `down` is added; the new drawn-icons spec checks every `icon = "..."` name in src/client exists in Icons, which is a good guard. Still-glyph entries (arrow, sound, help, flag) are older and not in this diff.
5. Side effects. `UI.closeButton`: `size` defaults to 0 so `math.max(CloseLayout.size(), 0)` equals the old value for every other caller; arm length follows `side`. `UI.fitFace` is called only from WheelMenu.withIcon; it moves only children named Rim and Shine on that button.

**Acceptance criteria** — the pack's criteria were not read line by line (task brief gave V1-V5 behaviour). Code-level: V1 met by code and spec (visual capture of the board **needs Studio**, as the lessons row demands); V2 met in code, centring **needs Studio**; V3 met (Icons.luau:23-24, Menus.luau:1541); V4 met in layout, glass size at 0.75 **needs Studio**; V5 met at 401 px in the model, **needs Studio** for real text widths.

**Missing or untestable criteria** — real text widths in the Shop, a capture showing the board on Checkers, FourInRow and Mancala, and the Odds face on a device.

**Missing tests** — stripe-phase alignment across scenery pieces; card inside the stage at small scales; Shop at 480-500 px.

**Test plan** — I did not audit the pack's Test plan rows beyond running the suite (green). L3/L4 rows are for the Studio agents.

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Capture of the three board games and the Results card at 0.75 and 0.5 | Studio unavailable to this review | docs/cards/ui-design-wave-followups.md | Studio capture (verifier lane) |
| Felt stripe phase and layer | Minor, not blocking | same | New tablelayout.spec rows |
| ShopStackBelow 480 vs about 498 | Minor | same | menulayout.spec at 480 and 497 px |
