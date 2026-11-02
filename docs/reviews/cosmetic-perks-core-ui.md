## UI review: cosmetic-perks-core (Perks.luau, FriendPins.luau, perk hooks in Menus.luau, Sprint.luau, Icons.luau)

Part 1 only (code and brief, offline). No Studio was opened. Trends: `docs/trends.md` `Review again by` is 2026-12-31, not passed. The "no 'new' tags" and "silhouette and rarity colour first" lines shaped the checks (no perk copy has a banned word; the token sits at a tile corner). `hangout-ui-style` and the brief agree on everything I checked except where listed under Deviations.

**Verdict** - fix first. 0 Blockers, 3 Major, 8 Minor. Part 2 (Studio) is not done, and the Major items below should be fixed before it is run.

| Severity | Issue | Where | Rule broken | Suggested fix |
|---|---|---|---|---|
| Major | Hold-to-read breaks activation by gamepad and keyboard. `downAt` starts at 0 and is set only by `MouseButton1Down`. `Activated` from a gamepad A press or Enter never sets it, so `os.clock() - downAt >= 0.5` is true. Every perk tile then shows a toast and never equips. After any mouse or touch press `downAt` is stale, so the same happens. | `Menus.luau` Customize tile, `downAt` at ~620 and `Activated` at ~631 | `roblox-ui`: reachable by gamepad. Brief: "releasing does not equip" must not block equipping. | Set `downAt = nil` on `MouseButton1Up` and in `Activated` after reading it, and treat nil as a short tap. Better, run a 0.5 s timer from press-down (`task.delay`, cancelled on up or leave). That shows the label while the finger is down, as the brief says, and sets a `held` flag that `Activated` consumes. |
| Major | On phone landscape a perk item's reveal drops the item art. `short` branch: `artSize = clamp(body.Y - rowHeight - 8 - cardExtra, 0, 48)` with `cardExtra` now 102 + 30. By the brief's 202 px body that is 202 - 52 - 132 = 18, under the `< 32` threshold, so `artSize = 0`. A non-perk prize on the same screen gets a 48 px icon. Only the prizes that matter most lose their hero visual. | `Menus.luau` ~163-174 (`playSpin`) | Immersion: each surface needs a hero visual that is art; the brief's PL layout keeps the art and the card. Cover-the-words test fails on a perk prize. | Reclaim 30+ px on PL: put the perk pill on the same row as the rarity (rarity left, pill right), or drop the `New!`/duplicate note row to 20 px and put the pill there. Re-measure that `artSize >= 32`. Needs Studio to confirm the 202 px figure. |
| Major | `FriendPins` pins ignore the safe area and touch zones. The `ScreenGui` has `IgnoreGuiInset = true` and clamps to `EdgeMargin = 28` from the raw viewport edge. A pin pointing up lands under Roblox's top bar (36-58 px, drawn above any PlayerGui); pins pointing down-left or down-right sit on the thumbstick and jump zones; on a notched phone the side pins can be cut off. A friend straight ahead or up is invisible, which is the perk's purpose lost. | `FriendPins.luau` 62-86, `Config.Perks.FriendPins` | `hangout-ui-style`: keep the bottom corners free on touch. `roblox-ui`: keep UI inside the safe insets. | Clamp inside `GuiService:GetGuiInset()` plus the 8 px grid (top at least the inset + 8), keep bottom pins above the controls (about 190 px up on touch, or hide pins that would sit in the bottom 190 px and clamp them to the side), and use the safe-area `ScreenGui` (drop `IgnoreGuiInset`). Needs Studio on PL and PP. |
| Minor | Tile token is the wrong size on the tablet. `Perks.markTile(tile, item)` is called with no size on both Customize and Prizes, so it is 28 px everywhere; the brief and pack ask for 32 on T (+/-1). | `Menus.luau` ~467 and ~610 | Brief and pack criterion "28 phone, 32 tablet". | Pass `Config.UIKit` `PerkTokenSize.tile / tileTablet` (add the keys) chosen by viewport width. You measured 28 px on T, so this fails that row. |
| Minor | Token sits top-left, not bottom-left, and clips the art's central box. Position is x `-36+px/2-2` from the centre, y `4+px/2-2`. That covers about x 0-26, y 2-30 of the 72 px art. The central 50% box is x 18-54, y 18-54, so the token overlaps it by about 8x12 px. The brief puts it at the bottom-left corner, centre on the corner. | `Perks.luau` 115-127 | Pack: "token clear of the art's central 50% box". | Move it a few px toward the corner (centre on the art corner, as the brief says) or shrink the overlap; check with `measure-ui`. The name label sits below, so the bottom-left corner needs a check that it does not cover the name. |
| Minor | Hold-for-the-line is only on Customize tiles. Prizes & odds capsules and rack tokens have no hold. The label appears on release (after `Activated`) in the shared toast, not while held, and it replaces a first-equip toast or any other toast. | `Menus.luau` ~631-637; no handler in Prizes | Pack: "Holding a tile, capsule or rack token 0.5 s shows its short line". | Add the hold to capsules (they have no button, so it is a plain `InputBegan` timer), make the label appear at 0.45 s while pressed, and use a separate hold label rather than the toast channel. Also a slow, deliberate tap over 0.5 s on a perk tile now silently does not equip (it only toasts), which is a risk for a 9-year-old. |
| Minor | Tile tokens dim when a perk is paused (`markTile` passes `Perks.paused(kind)`). The brief says tile tokens describe the item and stay unchanged; only the rack dims. Prizes tiles are not re-rendered on a context change, so they would also show a stale dim. | `Perks.luau` 121 | Brief: Locked/off row. | Pass `false` for tiles. |
| Minor | The legend is built from `Perks.token("walk", 20)` only (one token, always footprints), at 20 px with a glyph of 12 px, which is illegible. Brief: the three kinds' tokens overlapping, 20 px, `Perks` at 16. It sits above all ribbons rather than at the right end of the first rarity ribbon, and has the same `LayoutOrder = 0` as the other rows (ties sort by creation order, fragile). | `Menus.luau` 402-429 | Brief; legibility (12 px emoji). | Use the kinds that exist in the pool, overlap them, set a unique `LayoutOrder` (use -1 or shift the others), and size the glyph at least 16 px. It also reads the global pool, not this wheel's pool. |
| Minor | Placeholder tokens: the icons are coloured emoji glyphs on a cream disc, so the Ink / cream ring look from the brief and the guide is not built (disclosed). The glyph is `floor(size*0.64)`: 17 px on a tile, 20 in the rack, 15 in the reveal pill (24 px token) and 12 in the legend. `UI.Colors.Outline` is a dark ring on a cream disc. Quality for Visual appeal stays at 3 until the PNGs are uploaded. | `Perks.luau` 88-111, `Icons.luau` 35-44 | Style guide: "never an emoji as final art"; ok as the stated placeholder. | Upload the white PNGs (`footprints`, `pin`, `bolt`...), then switch the disc to Ink with a cream ring, and make the reveal pill token 28 as the brief says. |
| Minor | Copy: the `friendFinder` reveal line is `Friends show at your screen edge` (6 words, about 265 px at 16 px Gotham). Brief limit is 5 words per perk string. On PP the pill text width is about 266 px, so it may truncate (`TextTruncate = AtEnd`). The toast form is 5 words. | `Config.lua` 737 (`line`) | Brief: at most 5 words; text must fit. | Shorten to `Friends show at the edge` (same as the toast), or `Friends show at screen edge`. Verify `TextFits` on PP. |
| Minor | Rack shows its lines (about 2-7 words) on phone landscape, where the brief wants tokens only; it also lives inside the scroll area, so it scrolls away instead of staying in the title plate. Words at once on Customize PL with 3 kinds: title 1 + 6 to 8 = within the 20 budget. | `Menus.luau` 580, `Perks.lua` rack | Brief: PL rack in the title plate, wordless. | Keep it, since the old panel has no title plate; but cap the PL rack to tokens and put the line into the hold label to keep the 0-word PL rule. |
| Minor | `FriendPins`: pins are a letter in a 28 px disc. Two friends with the same first letter cannot be told apart; `MaxTextSize = 18` is off the 16/20 scale; `Perks.on` rebuilds a table from a string every `RenderStepped` frame (allocation per frame); pins are drawn under the Menus panel (`DisplayOrder` 4 vs 5), which is correct, but they are not hidden when a game screen is up (the server turns the perk off in games, so this is only a lag). | `FriendPins.luau` 50, 56 | Style scale; performance. | Cache the PerkOn set on `GetAttributeChangedSignal`; use 16 or 20; use the avatar thumbnail or a colour per friend if collisions matter. |

### Deviations you listed, judged

| Deviation | Verdict |
|---|---|
| Rack in the scroll area, not the title plate | Acceptable on the old panel. See the PL words note above. |
| No Sprint badge, no `PerkBurst` | Acceptable as a deferral, but the pack's criteria stay open for these two (touch badge, two-client test). |
| Pause badge and "Off in mogs" dimming beyond the rack | Rack dims with " · reason" text (OK). The pause badge is not built, so dimming is the only signal besides the text; on the rack the reason text covers it. Tile dimming should go (see above). |
| Toast x 12-278 | The toast is Main's generic one: centred, 80% width, max 520 wide, no 36 px token, no pips. It is not at x 12-278 and can cover the Customize panel on PL; the pack criterion "inside x 12-278" is not met by this build. Needs a left-docked variant or a pack change. |
| Ink token | Disclosed; fine until the PNGs exist. |

### Style-guide checks

| Check | Result |
|---|---|
| Text >= 16 | Pass: rack 16, reveal line `MinText` 16, legend 16. Token glyphs are pictures, not text. FriendPins letter is 18 (off scale, not below 16). |
| Tap >= 44 | Pass: perk parts add no buttons; the tile's `Equip` button keeps its size; the token sits under the later-created button, so taps still reach the button. |
| Colours from `UI.Colors` | Pass: `Text`, `Outline`, `Muted`, `Panel`, `Ink`. No inline `Color3` in Perks, FriendPins or the Menus hooks. |
| Banned words | Pass for every `Kinds` string and `OffReasons` (no new, limited, last chance, power, boost, lose, expires, timer; no digit+s/m/h). Spec lists `Kinds` strings through `BannedWords`. |
| Scales | Radius 999 pills and tokens, 12/16 elsewhere: pass. Spacing 4/6/12: 6 is off the 4/8/12 scale (rack pair padding, legend padding). Pill height 28 and pip heights are fixed small elements. |
| Reduced motion | Pass: Perks.luau and FriendPins create no tweens. `revealFactor` only shortens the existing spin tween (3.2 s x 0.6), and the reduced-motion path still sets the final value. |
| Connections | `Perks.start` and `FriendPins.start` connect once for the session (fine). The Customize `perkConn` is disconnected on `panel.Destroying`. A `PerkPaused` change calls full `render()`, rebuilding every tile and resetting scroll position while the player browses. Minor: update only the rack. |
| States | Default and empty (no frame at all when nothing is worn) pass. Off: rack dims with reason. Loading, error, locked: not built (old Customize has none). |

### Text census (from the code)

| Surface and device | Words seen (perk parts only) | Budget | Verdict |
|---|---|---|---|
| Customize, 3 kinds worn (walk, friendFinder, fastReveal), all devices | 2 + 2 + 2 = 6 (off: + 3 per kind) | 20 for the whole panel | within, but PL should be 0 per the brief |
| Reveal, perk prize | line 4-6 | 20 | within (6 words once over the brief's 5) |
| Prizes & odds | 1 (`Perks`) | 20 | pass |
| Toast | 4-5 | 6 | pass |
| HUD at rest | 0 (friend pins show one letter each) | 6 | pass |

### Immersion

- Customize: hero is the player's avatar in the existing mirror view; a token on perk tiles and a rack above them. No burst, no sound, nothing moves (by design: no tweens). Cover-the-words: footprints and a lightning bolt read by picture; `pin` for friends reads. Motion and sound from the feedback map (BrickPop, Point, token fly, socket pop, burst) are absent; this is Flat on the feedback axis (an acknowledged deferral, but a Major for Immersion if it ships as the final state).
- Reveal: the perk pill is added with the card, with no stamp, no delayed pop and no BrickPop. On PL the art itself is lost (the Major item above).
- Not looked at in Studio, so no screenshot description is given.

### Brief and criteria

| Item | Status |
|---|---|
| Tile token on perk items only, 28 / 32 | Partly: 28 on all devices; position top-left |
| Rack: only worn kinds, no empty sockets, 0 height when empty | Met by code (nil when empty); needs Studio on PP/T |
| Rack merge pop (UIScale 1.1 within 0.2 s) | Not built (the build has no tweens) |
| PL rack in title plate; PP/T lines TextFits >= 16 | Not met on PL (scroll area); lines 16 px on all devices (brief: 20 on T) |
| Press BrickPop, token fly <= 0.45 s, local `PerkBurst` | Not built |
| Two-client: no perk UI on others | Met by design (all local; pins and rack are client-only) |
| First-equip toast: exact copy, 36 px token, 4 s | Copy and 4 s met; token and left-docked position not met |
| Reveal line exact string, 28 / 32 token | String met; token 24 px; art lost on PL |
| Prizes & odds token + legend, no odds string change | Token met; legend partial (see above); string diff needs the check |
| Hold 0.5 s shows the line, release does not equip | Customize only, on release; gamepad bug (Major) |
| Off state: dim >= 0.4 + pause badge + reason | Dim 0.5 plus reason text met; pause badge not built; needs Studio for the <= 1 s update |
| Snack Bar pips | Cut with the snack perk (amendment 1) |
| Sprint badge | Not built |
| Banned-word Lune check on perk copy | Met by `BannedWords` (confirm the spec reads `Kinds[*].short/line/toast`) |
| Reduced motion: 0 perk tweens | Met (no perk tweens exist) |
| Everything measured on PL/PP/T (rack 36 px, token 32, text 16, reveal 8 px) | Reported by you; I did not re-measure |

### Checked on

Part 1 (code, brief, pack, Config, `Menus.luau` hooks read directly because no shell was available for a `git diff`; `Sprint.luau`, `Main.client.luau`, `Icons.luau` hits). Not tested: any device, any screenshot, anything dynamic. Needs Studio: the 202 px body height claim, pin placement on notched or top-bar devices, whether `Friends show at your screen edge` truncates on PP, and the gamepad bug (reproducible by `GuiService.SelectedObject` plus A).
