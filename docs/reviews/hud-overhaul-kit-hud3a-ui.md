## UI review: arcade kit (KIT2, committed) and HUD3a (uncommitted): ticket stub, Goals, Mog, Spin!, Customize, Emotes, Help, daily gift

Reviewer: ui-reviewer, 2026-11-01. Yardstick set by Daniel: "the buttons are not only unimpressive and unimmersive, but also don't provide any information about what the button does before they press on it" and "should meet the standards of top Roblox games and not feel like something created as a prototype."

**Trend check:** `docs/trends.md` last run 2026-11-01, review-by 2026-12-31 (not stale). Its ui-reviewer block says phones first, every social cue must work without chat text, and nothing may read as a slot machine. The no-chat trend is the reason icons-only was chosen; I conclude it was applied to the wrong objects (doors/menus need a word; reward moments and rows do not). No conflict with `hangout-ui-style` except where I propose a saturated button palette (see fix F4, needs a decision).

**Verdict: FIX FIRST. Do not commit HUD3a as it is.** The logic is good and should be kept (stub, Spin! meter maths, layout, tests; see the code review). The visual form of the controls is a prototype: dark identical discs, no word on a phone, no hover, no sound, a press you cannot see, no shine, no badge language. The kit part that is good (stub, bulbs, wheel art, cabinet panel) is fine for panels; the round arcade button as the HUD control is the wrong object.

**Evidence limits (be aware):** Studio was not minimised. The desktop screenshot (1566x695) is full resolution and I describe it below. In the device simulator (748x360 landscape, 380x728 portrait) `screen_capture` returned a thumbnail of about 170 px wide, too small to judge materials, so phone verdicts rest on measured geometry, the live GUI tree and code, not on pixels. Tablet 1375x1032 was not run separately: desktop and tablet both take the captioned "wide" layout. The daily gift button and Goals were hidden in the test profile (Goals waits for the first game; gift not claimable), so I judged them from code (`Quests.luau:1208-1242`, `Gift.luau:539-563`). Web search was not available; every statement about other games is from my knowledge and is flagged as unverified here.

---

### Issues (severity, where, rule, fix)

| # | Sev | Issue | Where | Rule broken | Fix |
|---|---|---|---|---|---|
| 1 | **Blocker** | On phones (landscape and portrait) every HUD door is an icon-only 46-56 px disc with zero words. Measured: Spin 12,72 46x46; Customize 66,72; Emotes 12,126; Help 66,126; Mog 300,12 48x48. Live text on the HUD: only the emoji glyphs and "50". A 9-year-old cannot tell Customize (a bust 👤) from a profile, Emotes (💃) from a game, Mog (✨ sparkle) from anything, Help (red ❓) from an error. Daniel's main complaint, confirmed. | `Main.client.luau:104-159,190-210` (`layout.captions` false on phones), `Quests.luau:1208` | Cover-the-words test fails for doors; Daniel's "information before pressing" | F1 |
| 2 | **Blocker** | No hover, no tooltip, no sound on any arcade button. `UIArcade.luau:313-322` handles only InputBegan/InputEnded for the pop; there is no MouseEnter/MouseLeave and no `Sfx.play`. Desktop players (and 13-15s on laptops) get zero feedback before a click. | `UIArcade.luau:313-327` | Style guide: "buttons answer with motion and sound"; every button needs pressed (+hover on desktop) state | F5, F6 |
| 3 | **Major** | All four dock buttons are the same dark `PanelLight` disc with a 2 px white 70%-transparent rim. In the desktop screenshot: four near-identical dark navy plates with dark discs, only the emoji differs. No colour coding, no hierarchy, nothing says "this is the main one". | `UIArcade.luau:220-261`, `Main.client.luau:156` | Buttons of different importance should not look identical; one primary per screen | F2, F3 |
| 4 | **Major** | The "glossy top-light gradient" does nothing. `BackgroundColor3` is `PanelLight` (#2C283A) and the UIGradient is White to a 35% Muted lerp, which multiplies the base colour, so the disc is dark at the top and slightly darker at the bottom. A multiply gradient cannot add light to a dark base. Result: flat. | `UIArcade.luau:245` | Immersion: material, depth, lighting | F2 |
| 5 | **Major** | The press is invisible. `PopScale = 0.94` on a 46 px disc is a 2.8 px change over 0.08 s; there is no shadow to sink into, so nothing reads as "pushed". | `Config.UIKit.PopScale`, `UIArcade.luau:277-312` | Pressed state must be felt on small buttons | F5 |
| 6 | **Major** | Icons are small and low contrast. Cap icon size is 20 px (compact) on a 46 px disc (43%). Customize 👤 and Help ❓ sit on a dark disc; Muted-role icons would be #AAA5B9 on #1C1A26. Emoji is the placeholder, but the size and the dark ground would hurt white ICON1 icons too: a thin white glyph at 20 px on a dark disc is a weak silhouette. | `Main.client.luau:111-115`, `UIArcade.luau:256` | Icon must read at a glance; 16 px text floor spirit | F2 (icon 28-32 px on a lit saturated tile) |
| 7 | **Major** | The Spin! meter is unreadable and unexplained on phones. Ten 5 px bulbs (`DOCK_ART.compact.bulb = 5`) on a ring of radius 17 around a 20 px icon: it reads as a dotted outline. Nothing says "fills toward a free spin", the number `n/50` is hidden on phones, and when full the ring turns Good and runs one lap once, then sits still. The one moment that should be loudest on the HUD (a spin is ready) is quiet after 1.2 s. | `Main.client.luau:162-187,241-253` | Attention states; "buttons answer with motion" | F7 |
| 8 | **Major** | Mog, Goals and the gift have no caption on any device, including tablet/desktop where the dock gets words. Desktop screenshot: Mog is a lone dark disc with a sparkle and a thin cyan line at 300,12, beside the stub. "Mog" is also this game's own word; a new player does not know it. | `Main.client.luau:219-227`, `Quests.luau:1208` | Inconsistent: 4 doors have words on tablet, 3 do not | F1 |
| 9 | **Major** | Ticket stub affordance mismatch. It is a button (`button = true`) that opens the Spin menu before the first spin and the Shop after. Before the first spin nothing on it says "tap me" (the "+" only appears when `shopOffered()`), and the result (Wheels) is not what a "ticket count" suggests. After the first spin the "+" is fine. | `Main.client.luau:74-88`, `UIArcade.luau:455-466` | Looks like a readout but acts as a door | F8 |
| 10 | **Major** | No attention language. Top games use a red badge, a pulse and a shine sweep to say "something new here". We have a 12 px gold dot on Goals only (`newDot`), no badge on Spin!/gift/Emotes, and "nothing animates at rest" (kit header, HUD comment) forbids a pulse. | `Quests.luau:1234-1242`, `UIArcade.luau:8-9` | Rewards pop and buttons answer; ready states must be findable | F7 |
| 11 | **Major** | Hierarchy: nothing on the HUD is primary. The only saturated object is the gold stub (a readout). The action the economy wants (Spin when ready) is a dark disc like Help. | whole HUD | one primary per screen | F3, F7 |
| 12 | **Minor** | Round discs cannot hold a caption, so the design forces icon-only. The tablet fix was a second plate behind the disc (`Plate` + `Cap`, 148x52, 18 px caption): two stacked objects, dark on dark, a "menu list" more than a game HUD. | `Main.client.luau:119-159` | Immersion | F1 |
| 13 | **Minor** | Phone landscape cell is 46 px: 2 px above the 44 tap floor, 8 px gaps. Legal, but with the thumbstick zone below at y > 200 there is room for 64 px tiles on the top row. | measured | 44 px floor (met) | F1 |
| 14 | **Minor** | The help glyph ❓ renders red on dark: reads as an error/warning, not "how to play". | Icons placeholder | colour semantics | ICON1 white icon + Sky tile |
| 15 | **Minor** | `Sprint` (Roblox ContextActionButton) is the only labelled button on the phone HUD, and it is the best-looking one by default Roblox art. Shows the contrast Daniel feels. | live GUI tree | n/a | F1 |
| 16 | **Needs follow-up** | Hit target: a pop shrinks the Active area while pressed (`Size` tween on the button itself), so a finger sliding at the edge can cancel. Prefer scaling the inner cap, not the hit frame. | `UIArcade.luau:296-311` | touch reliability | F5 |

---

### Q1. Affordance, control by control (words hidden, 9-year-old, first session)

| Control | What the child understands from shape and art alone | Tappable? | Hover/press/touch substitute today | Fails? |
|---|---|---|---|---|
| Ticket stub (gold) | "My tickets, a number." Nothing says it opens anything until the "+" appears | A gold ticket is clearly a thing, but reads as a display | No hover, pop on change only | **Fails as a door**; fine as a readout |
| Goals (star + 3 bulbs) | Star = favourite or rating. The 3 bulbs hint "3 of something", not "daily goals" | Looks like a lit button, so yes | Gold dot when new | **Fails** (star is the wrong metaphor; also hidden until first game) |
| Mog (sparkle, cyan ring) | "Magic or effects." Mog (the duel mechanic) is unguessable | Dark disc, thin ring | none | **Fails** |
| Spin! (wheel emoji + 10-bulb ring) | A wheel, so "prize wheel" is the best guess; the bulb ring is read as decoration | Yes | ring lights as you earn (a good idea, undersized) | **Passes weakly** (the picture is the only one that works) |
| Customize (bust) | "Profile". Customize is a wardrobe, not a profile | Dark disc | none | **Fails** |
| Emotes (dancer) | Dancing; probably "emotes", but could be "a dance game" | Dark disc | none | Borderline |
| Help (red ?) | "Help or error" | Dark disc | none | Passes weakly; red is wrong |
| Daily gift | Not seen (hidden); code gives a gift icon and, when ready, the toast "Gift ready! Tap to open" (a good, worded moment) | Not verified | toast only | Needs Studio with a claimable gift |

Is a tap target obviously tappable? Only by being a rounded dark disc with a rim; there is no label, no depth cue (shadow/foot), no hover, no cursor change (Roblox gives no per-button cursor, so a hover scale and a sound have to do that job on desktop), no highlight on the primary. On touch there is no hover, so the substitutes are: a persistent word on the button, a lit/pulsing/badged state when there is something to do, and a first-session label or arrow. Today none of the three exists on a phone.

---

### Q2. Taxonomy and decision rule

**The rule (one question):** *After one second, with the words hidden, would a 9-year-old who has never played say what happens when they tap this?* If **no**, the control wears a word. If yes only because the icon is universal (×, back arrow, play, pause, speaker), it may be icon-only.

| Class | Use it for | Persistent word? | Look | Examples here | Change needed |
|---|---|---|---|---|---|
| **A. Labelled tile** (rounded square, icon on top, one word under, saturated) | Any door into a menu or system a new player cannot name: the whole HUD dock | **Yes, always, on every device, 1 word, 16 px sticker text** | glossy saturated gradient, thick dark outline, 3 px foot shadow, white icon with outline, caption with 2 px outline | Spin!, Style/Customize, Emotes, Goals, Mog, Help, Gift | **Spin!, Customize, Emotes, Goals, Mog, Help, Gift all become class A** |
| **B. Icon-only round** | Universal symbols inside panels and shells: close ×, back, pause, sound, next/prev, a "+" on the stub | No (long-press/hover title optional) | round kit button, quiet role | panel Close, Back | Keep; stays in `cabinetPanel`; **never on the HUD for a feature** |
| **C. Readout object** | Show a number or state, not a door: ticket count, pills, spin meter | No word, but **not tappable** unless it carries a visible "+" | ticket stub, pips, bar | Ticket stub | Stub is a readout; the "+" becomes a small separate green round button (class B) that opens the shop. Before the shop unlocks the stub is inert |
| **D. Attention state** (a layer on A, never a class by itself) | "There is something to do now" | No | red/gold badge with count or "!", slow pulse, shine sweep, short bob | Spin ready, Gift ready, Goals new, Emotes new | add to A (F7); amend the "no idle motion" rule for these only |
| **E. World object** | The activity itself: playing a game, spinning the real wheel, entering the arena, reading the quest board | A world sign, not a HUD word | the thing, with a beam or arrow | prize wheel, cabinets, `Board_Quests` | A HUD tile is a shortcut to an E object; where the player stands at the object the tile is unnecessary (e.g. hide Spin! tile's pulse while at the wheel) |
| **F. Teach layer** | First sessions only | n/a | a bobbing arrow and the word on the tile enlarged once; fades after the first use (stored in the profile) | Spin! after the first 10 tickets | extend FirstHint to point at tiles, not only at cabinets |

Mobile and Roblox reality (from my knowledge, not fetched this session; confirm if it matters): **Adopt Me!, Pet Simulator 99, Blox Fruits, Dress to Impress** put a column or row of rounded-square buttons with a bright gradient, thick outline, and an icon over a one-word label, with a red badge for new items. **Brookhaven** and most obby/horror games use small icon-only top-right buttons, but their audience already knows the icons and the buttons are few. For under-13s the labelled tile is the norm because discoverability beats minimalism. General UX backing: Nielsen Norman Group, "Icon Usability" (nngroup.com/articles/icon-usability/): icons without labels are ambiguous except a very small universal set; Apple Human Interface Guidelines for tab bars (labels under icons, 44 pt minimum); Material Design guidance on icon buttons (tooltips for icon-only). All three are real references I am citing from memory.

**Applied:** Spin!, Customize, Emotes, Goals, Mog, Help, gift: A (+D). Ticket stub: C (+ a class B "+" when the shop is on). Panel Close/Back/pill icons: B. Spin!/Goals/Mog also have an E twin (wheel, quest board, arena): keep the arrow and beam pointing there on day one.

---

### Q3. Immersion and craft (honest comparison)

- **Mockup vs build.** The mockup (`docs/ui/hud-overhaul.html`) shows lit round caps and plates; the build lost most of that. Gone in the build: any visible gloss (see issue 4), the bright rim, a distinct material per button.
- **Kit gallery** parts do carry craft: the ticket stub with perforation and notches, the marquee-bulb title plate, the wheel art and the neon trim are good. The HUD does not use them: it uses the one plain part (the disc).
- **Desktop screenshot (what I saw):** top left: a gold stub "50" with a pink ticket emoji (placeholder), clearly the strongest object. Next to it, a thin cyan-ringed dark disc with a sparkle (Mog). Bottom left: four dark plates, each with a dark disc and a white caption, Spin! showing "50/50". It reads as a settings list in dark mode, not an arcade. No colour, no shadow, no shine, no badge. The toast across the top is a flat dark pill with a gold outline.
- **Specific visual problems:** (1) dark discs on dark plates on a dark game scene: low figure/ground separation; (2) all four identical; (3) tiny glyphs; (4) the multiply-gradient no-op; (5) a 2 px 70%-transparent rim is almost invisible; (6) 5 px bulbs; (7) the stub is the only colour, so the eye goes to a readout, not to the actions; (8) press 0.94; (9) no sound; (10) no hover; (11) placeholders: icons and Mog sparkle will fix themselves only partly.
- **Where we fall short of top Roblox games (plain statement):** top games' buttons are saturated, individually coloured, outlined 3-4 px, lit from the top with a visible highlight band, carry a 3-4 px drop shadow or foot, bob or scale on hover, make a tick on hover and a pop on press, use a red badge and shine sweep for "new", and carry a label. Ours has the outline and a rim, and nothing else on that list. It reads as a developer-built menu.
- **Hero visual / moves / cover-the-words per surface:** HUD at rest: hero = gold stub; moves = nothing (by rule); cover-the-words = **fails for four of seven controls**. Spin! ring = good concept, fails on size and finish.

---

### Q4. Fixes ranked by impact and cost

**Words policy (recommend changing the rule).** Replace "HUD at rest: 0 words on a phone" with **"0 sentences; every door wears one persistent word of 16 px or more; at most 6 on a phone, 6 on a tablet"**. Cost on the census: phone HUD goes 0 to 6 words (Spin!, Style, Emotes, Goals, Mog, Help; the gift shows "Gift"), over the old budget by 6 but each is one word, and that is exactly how top games do it. Why change it: the no-chat trend is about instructions and rewards, which stay icon-only; but a door with no word fails the cover-the-words test and the brief's own purpose (first-minute bounce, trends row 2). Keep "no sentence", keep all panels at the old budgets. Get Daniel's approval and update `hangout-ui-style`.

Ranked (impact first, cost in brackets; all code unless noted):

| Rank | Fix | Concrete spec | Cost |
|---|---|---|---|
| **F1** | **Make the dock labelled tiles on every device** (kills issues 1, 8, 12, 13) | New `UI.arcadeTile(parent, opts)`: **64 w x 68 h** rounded square (radius 14; `Config.UIKit` token, within the radius scale if 12/16 is preferred: use 16), icon **28-32 px** centred in the upper 44 px, caption in the lower 20 px: FredokaOne **16 px**, `TextColor3` White, `UIStroke` 2 px `C.Outline` (sticker text). Phone landscape: one **top-right row** of up to 6 tiles at 72 px pitch (8 gap), right edge 12 px, y=12; stub stays top-left. If six do not fit under the thumbstick-free band, drop to two rows of 3. Phone portrait: same row or a left column from y=80. Tablet/desktop: same tile at 72 x 76. Remove the `Plate` + `Cap` double object. Short words only: **Spin!, Style (was Customize), Emotes, Goals, Mog, Help**. "Customize" at 16 px is about 75 px and does not fit a 64 px tile. | M (about 1 day) |
| **F2** | **Real material** (issues 3, 4, 6, 14) | `BackgroundColor3 = White`; the gradient carries the colours: `ColorSequence{0: hue:Lerp(White,0.35), 0.5: hue, 1: hue:Lerp(Black,0.3)}`, Rotation 90. Outline 3 px `C.Outline` (kept). Add a **foot shadow**: a sibling Frame offset 3 px down, `C.Outline`, same corner, 0.35 transparency. Inner highlight: a 2 px white 60%-transparent stroke ring inset 3 px (strengthen the existing rim from 0.7 to 0.4 transparency). Icon: ICON1 white, with a dark duplicate offset (0,2) behind it (UIStroke does not outline ImageLabels). | S-M |
| **F3** | **Colour-code and rank the tiles** (issues 3, 11) | Per-tile hue. Places already have sanctioned neon: **Spin! = Pink (wheel)**, **Mog = Cyan (arena)**. The others need new non-neon saturated tokens added to `UI.luau`: suggest Violet `#7A5CFF` (Style), Teal `#2BB8A0` (Emotes), Coral `#FF6B57` or Sky `#3FA7FF` (Help, deliberately calm), Goals = Accent-adjacent amber is **taken by the ticket**, so Goals = Green (Good) with the 3 pips. **This conflicts with the "neon never for general chrome" line; `ui-designer` and Daniel to decide.** Primary tile: **72 px** (Spin!), others 64; gold stays only on the stub, badges and the Spin! ready state. | S + a design decision |
| **F4** | **Spin! meter that reads** (issue 7) | Replace the 5 px bulb ring on phones with a **bottom pip bar**: 10 pips of 4 x 8 px in the tile's caption band? (the caption takes it), so instead a **fill ring/bar behind the icon** (a 6 px arc built from the existing 10 bulbs enlarged to 7 px at radius 26 on the 64 px tile). Show `n/50` as a small number on tile on all devices (a number, not a word). When ready: tile pulses 1.0 to 1.06 every 1.2 s, a **"!" badge**, shine sweep every 4 s, caption turns "Spin!" with the Good tint. Only while ready. | M |
| **F5** | **Press you can feel** (issues 2, 5, 16) | Move the cap **down by the foot (3 px)** and shrink the shadow to 0 on press; no change to the hit frame (animate an inner `Cap` frame; keep the button hit area fixed). 0.06 s down, 0.12 s Back-ease up. Reduced motion: swap colour only. | S |
| **F6** | **Hover and sound** (issue 2) | Desktop `MouseEnter`: tile scales 1.06 (0.1 s, Quad), gradient brightens, plays `Sfx.play("tick")`; `MouseLeave` reverses. Press: `Sfx.play("click")`. Touch: no hover, so the persistent word and attention states do the job. Add the sound ids to `Sfx.luau` (Pro Sound Effects only). | S |
| **F7** | **Attention language** (issues 7, 10) | `UI.arcadeTile` takes `badge = n or "!"`: 18 px red (`Bad`) circle, white 16 px number, top-right, `Back`-ease pop when it appears. `attention = true`: 1.0 to 1.05 slow pulse (1.4 s, 3 pulses then rest for 6 s, so it is not constant), and a **shine sweep**: a white 0.75-transparency overlay Frame with a UIGradient whose Offset tweens -1 to 1 (do not rotate a CanvasGroup; use `UIGradient.Rotation = 20` and a clipped plain frame). Hooks: Spin ready, Gift claimable, Goals new/done, Emotes new unlock. Amend the "no idle motion" rule to allow this exact case, off in reduced motion. | M |
| **F8** | **Ticket stub is a readout** (issue 9) | Inert (`Active = false`) until the shop is offered; then a separate 40 px green round **"+"** (class B) opens the shop, with the stub non-tappable. The stub does not open Wheels. | S |
| **F9** | **Teach layer for day one** (class F) | FirstHint points a bobbing arrow at the Spin! tile when `spinnable >= cost` the first time, and the tile enlarges to 1.15 for 3 s; shown once, stored. The existing FirstHint beam stays. | S-M |
| **F10** | **Long-press / hover title on icon-only B buttons** | A 16 px tooltip pill after 0.5 s hover or a 0.4 s hold. Cheap insurance for Close/Back etc. | S |
| **F11** | **Needs new art / designer** | ICON1 (white icons; Goals = a checklist/flag, not a star; Mog = a duel/fist; Style = a hanger or hat; Emotes = a smile with a wave); a ui-designer pass on the tile palette (F3), the stub "+" and the row placement on phone landscape (the top-right row sits under the Roblox top bar and toast at y=70: the toast needs to move to y=84). | design |

**Can be done in `UIArcade.luau` and `Main.client.luau` only:** F1, F2, F4-F8, F10. **Needs `ui-designer` or art:** F3's palette decision, F11, the rule change.

### Text census

| Surface and device | Words seen now | Budget | Verdict |
|---|---|---|---|
| HUD at rest, phone landscape 748x360 | 0 on the HUD (plus `Sprint` from Roblox's own CAS button, 1; transient first-hint "Try Snake! Follow the arrow.", 5) | 0 (old rule) | Passes the old rule, **fails the purpose** |
| HUD at rest, phone portrait 380x728 | 0 | 0 | same |
| HUD at rest, desktop / tablet | 4 captions (Spin!, Customize, Emotes, Help), a number (`50/50`) | 4 | meets the budget; Goals, Mog, gift unlabelled |
| HUD after F1 (proposed) | 6 words, each 1 word | proposed 6 | needs the rule change |

### Immersion

| Surface | Hero visual | What moves | Cover-the-words | Screenshot (one sentence each) |
|---|---|---|---|---|
| HUD, desktop | the gold ticket stub | stub swell on earn; nothing else | stub passes; 3 doors fail | Full-res: gold stub top-left, a thin cyan-ringed dark disc beside it, four flat dark plates bottom-left; looks like a settings list. |
| HUD, phone landscape | same | same | 4 of 7 fail | Simulator capture too small to judge; geometry shows a 2x2 grid of 46 px discs, no words. |
| HUD, phone portrait | same | same | 4 of 7 fail | Thumbnail only; 56 px discs in a left column from y=232, clear of the thumbstick. |
| Spin! meter | 10-bulb ring | one lap when full, then still | ring unreadable | Not visible at the resolution captured; 5 px bulbs by the numbers. |

### Brief and criteria

| Item | Result |
|---|---|
| Brief: Goals "star + 3 pips, 0 words" | met in code; **the metaphor fails comprehension** |
| Brief: Mog 300,12 48 round, 0 words | met as written; fails affordance |
| Brief: Spin! ring 10 bulbs | built; unreadable on phone (5 px) |
| Brief: tablet captions `Spin!` `Customize` `Emotes` `Help` | met (desktop/tablet); Goals/Mog/gift unlabelled |
| Brief: "Text budget HUD 0 words on phone" | met; **recommend changing the rule** |
| Brief: ticket stub with "+" tear-off | met; stub also opens Wheels, mismatch |
| Brief: press pop, reduced motion | met in code; imperceptible |
| Brief: 44 px targets / 8 px gaps (phone landscape) | met (46 px, 8 px gaps; measured) |
| Brief: "Immersion and Text load must reach 4" | **not met**; Immersion on the HUD is 2 |
| Tablet 1375x1032 measurement | needs Studio (not run) |
| Daily gift button look | needs Studio with a claimable gift |

### Checked on
Part 1 (code: `UIArcade.luau`, `Main.client.luau`, `Quests.luau` spots, `Config.UIKit`, brief) and Part 2 (Studio, playtest with the test profile): desktop viewport 1566x695 (screenshot plus geometry), phone landscape 748x360 and phone portrait 380x728 via a custom 750x381 device (geometry and live text list; screenshots unusable at that size). Not tested: tablet 1375x1032, gift, Goals unlocked, real touch hold. Simulator reset with `StopSimulationAsync()` and the temporary custom device removed; the playtest is stopped. The Studio lock was not touched.
