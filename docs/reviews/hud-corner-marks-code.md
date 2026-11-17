## Code review: hud-corner-marks, commit 958d471, R-0052 (review)
Lane: UI · Risk: normal · Trends brief: current (review by 2026-12-31); no trend changed what I checked.
Quality lessons applied: look at the screenshots (2026-11-18), tick as sticker, door labels stay readable.

**Verdict: READY** (0 Blocker, 0 Major, 2 Minor).
**Checks:** `scripts/check.sh --summary`: 217043 checks, 0 failed, 163 spec files, all passed.

## Findings
| Sev | file:line | Problem | Scenario | Fix |
|---|---|---|---|---|
| Minor | src/client/Main.client.luau (noteInventory, styleSeen) | `styleSeen` is seeded from the first `State.changed`. Only `State.set` fires it, so the first fire is the real profile (State.luau:28); OK today. If another module ever fires `changed` earlier with the empty default inventory, every owned item reads as unseen and Style shows "!" on join. | Future change to State | Seed only when `State.profile.inventory` was set by `State.set`; optional. |
| Minor | tests/specs/cornermarks.spec.luau | Wiring is guarded by source-text `find` checks, not behaviour. The state machine is covered for goals, gift, style and unseen. Not covered by a test: a goal finishing while the panel is open (code only sets `prizeWaiting` when `not panelOpen`, Quests.luau onState, correct) and two goals finishing (a boolean, so a single tick; correct). | none | Fine as is; Studio check only. |

## Checked, no finding
- Spin: `CornerMarks.spin()` is the only Spin badge call (Main.client ~271); `refreshPulse` and `chase` untouched.
- Gift: "!" only when ready and `canSave ~= false`; the claimed tick is gone (Gift.luau refreshEntry). Claim flows through the existing `refreshEntry`.
- Goals: `openPanel` sets `viewedThisSession = true` and `prizeWaiting = false`, then calls `refreshButton`. Tick outranks "!". The two inline "bang" calls are removed and `Doors.attention` kept. Reconnect or rejoin gives a fresh client, so "!" shows again once per session, as designed. `prizeWaiting` is session-local.
- Style: joining with an existing inventory is seen. Wheel, shop and gift items are unseen until `Menus.styleOpened` (fired at the top of `openCustomize`). It is a BindableEvent created once, so no leak. `State.changed` is connected once. No new tasks or tweens.
- Scope: no DataService, ProfileSchema, Net, payout or receipt files touched (`git show --stat`). `CornerMarks.luau` is pure, `--!nonstrict`, tabs, and has no tunables to put in Config.

## Acceptance criteria
| Criterion | Status | Where |
|---|---|---|
| Spin never marked | met | CornerMarks.lua:10; spec spin_never_marked |
| Gift "!" only while ready, no tick | met | CornerMarks.luau:15; Gift.luau refreshEntry; capture style-cleared |
| Style "!" for new items, cleared by Customize, joined items seen | met (logic); capture shows clear | Main.client styleSeen; spec style_and_unseen |
| Goals "!" until viewed, tick outranks | met (logic); tick seen in capture | Quests.luau refreshButton; spec goals_* |
| Pure, no saved-data change | met | stat of 958d471 |
| UI: existing badge, same corner, 3 sizes | met per builder measure (-13,8 / -18,10) and captures | Door.luau unchanged |
| Pop 0.25 s, reduced motion, no sound | unchanged (Door.luau untouched) | n/a |
| Builder looked at screenshots | met | build note "What I saw" |
Needs Studio, not seen by the builder: Goals "!" clearing on opening the panel, Gift clearing after a real claim, Style "!" absent at join.

## Captures I opened
- gift-ready (627x288): Gift has a red "!" at its top-right corner, Goals has a green tick partly hidden behind the toast bar above it, Style "!" on the top right, Spin! ring 50/50 with no mark. Badges sit on the corners and touch no word. A wide, dark, empty rounded bar sits at top centre, over the Aura chip and the Goals door.
- goals-tick: the "Goal done!" toast shows, with a dark tile and a white right-pointing triangle. The Goals tick sits just below it, and Style "!" is present.

## Two out-of-scope oddities
1. **Empty dark toast bar (gift-ready capture): not caused by 958d471.** The commit changed only `refreshEntry`'s badge line in Gift.luau, not toast code. The bar is the same width as the quest toast cards. Likeliest source is a toast card built empty or caught mid-build: the "Gift ready!" card at src/client/Gift.luau:569 (`kit.card(60)`, labels added after) via the shared queue `card()` in src/client/Quests.luau (~line 250), or the tournament banner. This is R-0050; the repro (`gift reset` then `gift ready`) is a good lead.
2. **"Goal done!" icon: pre-existing, not caused by 958d471.** The slot used was "Play 2 different games", with `icon = "play"` (src/shared/Config.luau:2131). `iconTile` (src/client/Quests.luau:275, called from `showDone` at :346) draws it as a white play triangle on a dark `UI.Colors.Panel` tile. It is a generic, semantically poor icon (a "play" pointer instead of a games glyph), not a failed load. Fix would be a better icon name in Config.luau:2131 or a tinted tile in iconTile.

## Test plan
| Row | Layer | Exists | Passes |
|---|---|---|---|
| spin_never_marked | L1 | yes | yes |
| gift_bang_only_while_ready | L1 | yes | yes |
| style_and_unseen | L1 | yes | yes |
| goals_bang_until_viewed_tick_outranks | L1 | yes | yes |
| wiring_and_no_saved_data | L1 | yes | yes |

## Outstanding items
| Item | Why not closed | Pack | Check that closes it |
|---|---|---|---|
| Studio confirmation of the Goals-open clear, Gift-claim clear, Style absent at join | no dev path opens the Goals panel | docs/cards/hud-corner-marks.md | ui-reviewer contact sheet or a Studio run opening the panel |
| Empty toast bar | R-0050 | docs/cards/hud-corner-marks.md | R-0050 PopupWatch log |
| "play" icon on the Goal done toast | pre-existing | n/a | Config.luau:2131 icon choice |
