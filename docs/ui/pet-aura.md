## UI brief: pet-aura (resting aura pill, pet badge states, Hide aura home)
Card: pet-aura (R-0067, R-0066 context) · Trends brief: not re-read (launch mode; short brief, no HTML mockup because the HUD gains one pill in an existing slot, not a new shape)
Rules named: P01 real state in the shot, P06 full frame, P10 each number has a meaning, P12 glyph centred, P15 true claim. Quality lessons applied: sibling parity, centred by construction, no overlap, one baseline.

**Player goal & moment** - A 9-15 year old with a pet wants to see "my pet is earning". Next 10 s: glance at the HUD, see one number go up, tap nothing.

**Trend & benchmark** - Pattern 1 (idle-game HUD): a resting total beside the income, a "+N" pop into it (H, common idle/tycoon genre). Pattern 2 (pet games): the pet row says what the pet gives, quiet for owned-not-worn, bright for equipped (M). We do better: the pop is rate-limited (60 s), silent, reduced-motion safe, and no pay surface ever shows aura. References: docs/ui/references pattern "stub readout" (ticket pill) for the pill.

**Sibling table** (phone 750x381 / tablet 1375x1032; source DoorLayout.readout, Config.UIKit.Stubs)
| element | size | label/baseline | icon | corner/outline | file |
|---|---|---|---|---|---|
| ticket readout | 136x44 / 170x55 | number only, centre | coin | pill 999, dark outline, gold | UI.pill |
| shop "+" | 44 / 55 | none | plus | round | DoorLayout |
| earned-today bar | cluster width x 44 / 55 | bar | - | pill | PoolBar |
| aura pill (NEW) | same stub as readout: 136x44 / 170x55 | number only, centre | flame, same box as coin | pill 999, dark outline, cyan outline (aura plate colour, not gold: gold is tickets only) | AuraChip |
| +N pulse (existing) | 28 tall | "+N" | flame 18 | pill | AuraChip slot |
Differences: outline cyan not gold (aura vs tickets, matches plate and badge). None in size. The pulse is smaller by design: it is a temporary pop, not a sibling.

**Numbers that must hold**
1. Pill size equals `DoorLayout.readout(size).stubSize` (136x44 phone, 170x55 tablet); height equals the readout height, tolerance 0.
2. Pill top-left = `chipPos` (poolBottom + Config.Doors.ChipGap); left edge equals readout left edge (12).
3. Gap to earned bar, readout and "+" at least 8 px (`ChipGap` must be at least 8; assert in spec); gap to first door below at least 8 px.
4. Flame and number are centred as a group inside the pill: centre offset at most 1 px; no content within 8 px of the pill edge; flame fills at least 60% of its square (iconweight spec).
5. Number uses `Config.Aura.Format` (999, 1.2K, 12K, 1.2M); at most 6 characters; text 20 px, not under 16.
6. Pill hidden exactly when the HUD hides (`AuraChip.setVisible(false)`) and visible when Hide aura is on.
7. Pulse and pill never overlap: the pulse drops into the pill (same top-left, pulse height 28 centred vertically on the pill, `IntendedOverlap = "aura pulse over resting pill"`).
8. Layout lives in a pure fn `AuraLayout.restPill(size)` returning pos and size, with a Lune spec for 3 devices.

**Layout** - Phone landscape: pill at (12, chipPos.Y) below the earned bar; this is the binding layout. WARNING: the doors keep clear of the cluster via `readoutBottom` (116 on phone). The resting pill adds 44 + ChipGap under it, so `readoutBottom` must become `max(old, pillBottom + 8)` on the left of x 206, which pushes the left door column down about 52 px of the 323 px height. The builder measures this at 750x381 first. If any door falls under 44 px or the bottom-left thumb column is touched, use the fallback: pill is 28 px tall (the existing `Pulse.SlotHeight`, difference declared and approved by PO), still flush with the readout left edge. Portrait 401x778: same position, no change. Tablet: 170x55, positions from `DoorLayout.readout`. Thumb zones stay free (top-left is read-only, not tappable; the pill is not a button, no tap target needed).

**Layout map** - AuraPill (CanvasGroup-free Frame) anchor top-left, parent HUD ScreenGui, UIListLayout horizontal centred (HorizontalAlignment Center, VerticalAlignment Center, Padding 6), children: flame holder (22 px phone, 28 tablet) then number label (AutomaticSize X). Built by `UI.pill(parent, "flame", value)` with cyan stroke. No free offsets except the pill itself. Intended overlap: +N pulse over pill (above). No-overlap check: phone y = 108 + ChipGap (>= 8) to 108 + ChipGap + 44; the earned bar ends at 108, gap = ChipGap >= 8: pass. Long number "12K" 3 chars: pass in 136 wide (flame 22 + 6 + about 50 text + 24 padding = 102).

**Spacing and centring** - Margins 12 left, gaps 8 vertical (ChipGap), inner gap 6 between flame and number (token Pulse.Gap), padding 12. Group centred in pill (x, y).

**States**
- Default: flame (cyan tier colour from `AuraTags.tierColor`) + number, cyan outline.
- Loading (no server value yet): pill hidden, not "0".
- Pulse: "+N" slot drops from the pill top for 1.1 s (existing Pulse numbers), then the number counts up over 0.4 s (UI.formatNumber count-up). Max once per 60 s (`Pulse.MinSeconds`).
- Rest (daily max reached, `view.rest`): number turns Muted, flame desaturated (UI.tintIcon Muted), outline Border grey; toast once per day "Daily aura max reached" (already exists in AuraChip.onTick; keep, show once per session day, not each tick).
- Hidden aura switch on: pill unchanged (the owner always sees their own number); the plate for others hides.
- Error: none (read-only).

**Dismissal** - The pill is a HUD readout, not a surface: no X (exception: HUD readouts, like the ticket pill). Toast clears itself in 3 s.

**Feedback map**
| trigger | visual | sound | motion | reduced motion |
|---|---|---|---|---|
| tick (silent) | pending add | none | none | none |
| pulse due | "+N" drops in, number counts up | none (passive ticks stay silent) | 0.15 in, 0.7 hold, 0.25 out | no tween, number set at once |
| max reached | pill goes Muted, toast | `PaddleHit` at 0.4 (existing) | toast pop 0.28 | no pop |
| Hide aura tap | switch flips, toast "Your aura is hidden" | `BrickPop` | press pop 0.94 / 0.08 | none |

**Reward moment** - The pulse is the whole payoff; no anticipation, no inflation. Next goal is not shown (title rung toasts already exist).

**Copy** (exact)
- Pill: number only. Pulse: "+N".
- Toast: "Daily aura max reached" (4 words).
- Pet badge, worn: "Adds aura" (existing). Pet badge, owned not worn: "Adds a little" (3 words, fits 20 px row).
- Switch: "Hide aura" with the eyeOff icon, plus a one-line helper "Others cannot see it" shown only as the switch caption (4 words).

**Customize Pet badge (AuraHintBadge)** - Second state only for kind Pet that is owned and not worn: same flame, same 22 px token or 20 px row, colour `UI.Colors.Muted` outline and text (worn stays Cyan). Worn: flame lit, text "Adds aura". Owned not worn: flame Muted, text "Adds a little". Hats and Back keep today's two states (worn "Adds aura", else Muted "Adds aura"). Colour is not the only signal: the copy differs. `AuraHint` gets `AuraHint.LabelOwned = "Adds a little"` and `AuraHint.labelFor(item, worn)`. Never on the wheel, odds list, prize preview, shop (spec `aurahint.spec` keeps the mount list: Menus.openCustomize only; also the item must be owned).

**Hide aura home** - Checked: no Settings menu exists (Menus has openWheels, openPrizes, openCustomize, openEmotes, openShop, openSnackBar, openHowToPlay). Proposal: the Customize panel, top row beside the title, a switch chip "Hide aura" with eyeOff icon (UI.chunkyButton secondary, 44 px tall, at least 8 px from the X which is at top-right; width at most `CloseLayout.headerWidth`). Path: HUD Customize door (tap 1) then the chip (tap 2). Reasons: Customize is where the pet and its aura live, so the label sits next to the thing it affects, and no new menu is built. Keep the Mog menu row too (same MogSetting remote, `hideAura`); both read `State.profile.auraHidden`. Server confirms then pushes the profile; the chip shows loading (UI.setButtonState "loading") until then. On: lit cyan with "Hidden" (1 word) replacing nothing else.

**Text budget** - HUD at rest: pill has a number, no words (budget: no sentences; a number is exempt). Toast 4 words (limit 6). Customize: +2 words ("Hide aura", helper 4 words only inside the chip caption) of a 20-word limit; badge 3 words. Replaced by picture: flame icon instead of "Aura".

**Immersion** - Hero: the flame in the pill, same drawn icon as the head plate, so the world and HUD match. Cover-the-words: flame plus rising number reads as "my score". Nothing moves when idle.

**Checks** - Accessibility: contrast cyan on Panel at least 4.5:1 (check against venue-palette); text 20 px; colour not sole signal (rest has Muted number AND no pulse; badge copy differs). No chat dependence: pass. Ethics: no loss framing, no countdown, no paid surface, rest state says "max reached" not a penalty: pass. U1-U12: pass for U1 (flame + number), U3 (switch labelled), U4 (switch 44 px, 8 px gaps), U6 (switch loading state), U7 (rest and hidden states), U9; U2/U8 n/a for a readout. S1-S8: tokens only (new tokens below); matches the ticket pill and earned bar side by side.

**Quality score** - 1:4 2:4 3:4 4:4 5:5 6:4 7:5 8:4 9:5 10:4 (all at least 4; 4 depends on the measured door shift, line 6 drops to 3 if the fallback is not taken when doors shrink)

**New tokens/components** - `Config.Aura.RestPill = { Gap = 6, Flame = 22, FlameTablet = 28, Text = 20 }`; `AuraLayout.restPill(size)`; `AuraHint.LabelOwned`, `AuraHint.labelFor`; Customize header chip `Config.UIKit` reuse (secondary chunkyButton), no new icons (flame, eyeOff exist).

**Acceptance criteria**
- [ ] Pill rect = readout stubSize on 3 devices; top-left = chipPos; left edge = readout left edge.
- [ ] Rect gap at least 8 px to the ticket readout, "+", earned bar, and the nearest door (measure-ui, 3 devices).
- [ ] Flame+number group centred within 1 px; no text under 16 px; 20 px number.
- [ ] Pulse at most once per 60 s; "Daily aura max reached" toast once per day; rest state shows Muted.
- [ ] Pill visible with Hide aura on; hidden when HUD hides.
- [ ] Customize: worn Pet "Adds aura" (Cyan), owned Pet "Adds a little" (Muted); no aura text in wheel, odds, shop, prize preview (spec).
- [ ] Hide aura reachable HUD -> Customize -> chip (2 taps), 44 px, 8 px from the X; flips `auraHidden` after the server answer.
- [ ] No unintended overlap (overlap-audit) and door layout still passes siblingparity spec on 750x381.

**Mockup** - none (launch mode; HUD shape unchanged beyond one pill in an existing slot).

Design-review lens: checked against the plan (cyan outline separates aura from gold tickets; one hero, the flame; no extra motion). Finding: the pill costs about 52 px of left-column height on phone landscape; the fallback is named above.
