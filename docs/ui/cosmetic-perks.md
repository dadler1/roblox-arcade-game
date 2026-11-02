## UI brief: Cosmetic perks (perk token, rack, reveal line, odds mark, equip toast, +1 results tag, on/off states)
Card: cosmetic-perks (split D9: everything here is card A `cosmetic-perks-core` except the results tag, which is card B `cosmetic-perks-arcade-bonus`) · Trends brief: current (last run 2026-11-01, review by 2026-12-31)

Devices, in safe-area px (y = 0 under the Roblox top bar): **PL** phone landscape 750x381 (750x323 safe, binding), **PP** phone portrait 401x778 (401x720 safe), **T** tablet 1375x1032 (1375x974 safe). Desktop uses T. This brief builds on the approved HUD overhaul surfaces (HUD3b results card, HUD5 reveal and Prizes & odds, HUD6a Customize, HUD6b Snack Bar, HUD-doors toasts and hold labels). If a surface is still on the old code when this card is built, the same parts go in the same places on the old layout (noted per surface).

**Player goal & moment** — A 9-15 player, phone sideways, no chat. Three moments:
1. *Reveal or Customize:* "I got a pup. Does it do anything?" In 1 second they should see "yes, this one does something, and what": a picture first, then 2 to 5 words.
2. *Equipping:* "Did it work?" In the next 2 seconds they should see the perk land on their own avatar and in their outfit's perk rack. The first time in a session, one toast tells them where it works.
3. *After a solo run:* "Where's my bonus?" The +1 shows apart from the run's own tickets, with today's 3 pips, so they know it is small, fair and nearly used up. In games against people, perks just aren't there. Nothing on screen says "you lost a bonus".

**Trend & benchmark**
- *Trends that changed the design* (ui-designer block):
  - **"Pet tiles and the reveal show silhouette and rarity colour first."** The perk token is a 28 px corner token that never overlaps the item's silhouette. It is neutral cream on Ink, so it never competes with the rarity stroke and never reads as a rarity. Kinds are told apart by icon shape, not colour, because Rare blue and Legendary gold already sit on the tiles.
  - **"No 'new', 'limited' or 'last chance' tags."** No perk surface says "new", and no perk is time-limited. The HUD5 reveal still carries its own `New!` tag, which conflicts with this line (Q6).
  - **"Readable in 3 s on a phone-recorded screen."** The +1 tag uses 26 px numbers and a 24 px token on a cream-edged tag, so it survives video compression.
  - **"Cosmetics and pets":** no marker on other players, no perk that grows with time.
- *Benchmarks* (the mechanic, not the game):

| Pattern | Source and rating | What it does well | What ours does better or differently |
|---|---|---|---|
| Several items with the same bonus feed one summed "bonus tile"; the pet picture is decoration | Gems of War community thread on pet bonuses ([community.gemsofwar.com](https://community.gemsofwar.com/t/not-a-bug-moist-owlette-pet-bonus-missing/77646)) **L** | One place shows what you actually get | Our **perk rack** has one socket per kind. When a second item of the same kind is worn, its token flies into the **same** socket and bumps it, showing "counts once" without a sentence. The rack never sums numbers: each kind is flat |
| Only the best pet of a type is active | La Tale wiki, Pets ([latale.wiki.gg](https://latale.wiki.gg/wiki/Pets)) **L** | Stops stacking | We do the same, but we show it (the merge into one socket) instead of leaving players to discover it |
| A conditional buff is drawn greyed when its condition isn't met | Obsidian forum thread ([forums.obsidian.net](https://forums.obsidian.net/topic/108623-frozenpersistent-buff-bug)), Project Gorgon forum ([forum.projectgorgon.com](https://forum.projectgorgon.com/archive/index.php/t-1764.html)) **L** | The player sees the buff exists but isn't working | Colour isn't the only signal: dimmed **plus** a `pause` badge, and the hold label names why (`Off in tournaments`). We show it only where the player looks at their perks (the rack, the Snack Bar card). Games against people show no perk UI at all, so nothing nags during a contest |
| A text label beside a non-universal icon | Nielsen Norman Group, "Icon Usability" ([nngroup.com](https://www.nngroup.com/articles/icon-usability/)) **M** | Removes guessing | Footprints, a bitten cookie and a ticket-plus aren't universal, so every token gets its short line where there's room (reveal, toast, rack on PP and T) and a hold label everywhere else |

No source rated better than L describes perk UI for young mobile players, so treat the rack-merge and the pause badge as hypotheses for `playtester` (Q-check: can a 9-year-old say what the footprints do after one equip?).

**Layout**

*The perk token* (new `UI.perkToken`, one look everywhere): an Arcade-token disc. Ink fill, 2 px cream (`Text`) ring, 1 px `Outline` outer edge, a cream icon at 64% of the disc, and a soft top-light gradient (white 12% to 0). Sizes: **tile 28** (phone) / **32** (T), **rack 32 / 36**, **reveal 28 / 32**, **toast 36**, **results 24**, **snack card 20**, **Sprint badge 18**. States: `on` (as above), `off` (45% transparency, Muted ring, plus a 14 px `pause` badge at the top-right: Ink disc, cream bars), `done` (ticket kind only: Good ring plus a 12 px `check` badge). Icons: `perk_walk` (footprints), `perk_snack` (cookie with a bite), `perk_ticket` (ticket with a plus).

*1. Customize tile and rack* (HUD6a; old code: `UI.itemTile` in `Menus.openCustomize`)
- **Tile:** a perk item's capsule gets the token at the art's bottom-left: the token's centre sits on the art box corner (art 72 at y 4, so the token is at x 2, y 50 on a phone, outside the silhouette's middle). The rarity bulbs, name and the worn check badge (top-right) stay. Items without a perk show nothing. Phone tiles are about 88 px wide, so the short line doesn't fit at 16 px without clipping the name. It shows in the rack and in a **hold label** (press-and-hold 0.45 s, the `UI.holdLabel` from hud-doors). Q1.
- **Perk rack:** one socket per kind the outfit gives. Only **active or worn kinds show**: no empty sockets, so nothing invites "collect all three" (ethics). Order: walk, snack, ticket. The ticket token carries 3 day pips under it (5 px bulbs; lit = bonus tickets earned today; all 3 = Good plus the token's `done` check).

| Device | Panel (HUD6a) | Rack placement | Rack content |
|---|---|---|---|
| PL | x 338-738, 400x284 | In the 48 px title plate, between the title and the `13/40` chip: x 164-268 of the panel (3 x 32 + 2 x 4) | Tokens only (0 words); hold a token for its line |
| PP | bottom sheet 401x420, y 300-720 | A 40 px strip under the plate, above the tabs, left-aligned at 12 | Token 32, then its short line at 16 px; up to 3 pairs in a row (each pair at most 128 wide) |
| T | 560x640, anchored right, 24 from the edge | The same 44 px strip under the plate | Token 36, line at 20 px |

- With no perk items worn, the rack takes no room (PP and T reclaim the strip).
- The hero stays **you**: the mirror camera on your avatar (HUD6a). On equip the perk shows on the avatar (feedback map).

*2. Wheel reveal perk line* (HUD5; old code: the `note` row in `playSpin`)
- Under the prize name, a 28 px **perk line**: token 28 (T 32) plus the kind's toast string at 16 px (T 20), cream, on a PanelLight pill (radius 999, 2 px Outline). The line goes in after the card's own pop, so the rarity and silhouette read first.
- PL: card x 212-536 of the body; right column: rarity ribbon 20, name 32, **perk line 28**, `New!` or `Duplicate` plus `13/40` 24 = 104 + 12 gaps; buttons 44 at the bottom (`Wear` primary, `Wheels` secondary, Close). That fits the 202 px body with 38 px to spare.
- PP: wheel 280, the card overlaps it by 56, the perk line under the name. T: wheel 360, card under it.
- Items without a perk: no line, and the card closes up.

*3. Prizes & odds mark* (HUD5 prize shelf; old code: `UI.itemTile` in `Menus.openPrizes`)
- Every perk item's capsule carries the tile token (same place, same size). Hold a capsule for its line.
- **Legend**, once per screen at the right end of the first rarity ribbon: the 3 tokens (20 px, overlapping by 6) plus `Perks` (16 px). It shows only if the wheel's pool has a perk item.
- No perk text goes into the odds strings or the fine print. Perks don't change odds, so nothing is added to the policy lines.

*4. One-time equip toast* (Main `toast`, hud-doors toast rect: PL x 12-278 y 72-120; PP x 12-389 at y 166, or 226 with the tournament chip; T x 12-532 y 72-120)
- A 48 px toast: the token 36 at the left (pops), the kind's toast string at 20 px (16 on PL). For the ticket kind, 3 empty day pips sit after the text, meaning "up to 3".
- When: the first time in a **session** that an item of a kind is equipped (Q2). Later equips are wordless (the rack and the avatar burst).
- On PL the Customize panel docks right (x 338+), so the toast sits at the left, beside your avatar in the mirror shot. It never covers the panel.
- 4 s (`Config.UIKit.PerkToastSeconds`), one at a time; it replaces any toast showing.

*5. Solo results +1 tag* (card B; HUD3b results card; old code: the `gain` row in `MatchResult`)
- The hero row is the big ticket stub 200x72 `+6`. The **perk tag** feeds out from under its right end like a second ticket from the machine: 72x48 (T 80x52), overlapping the stub by 16 and rotated -4° (plain frames, no `CanvasGroup`). It has a PanelLight fill, 2 px Outline, a cream 1 px inner rim and a perforated left edge. Inside: token 24 plus `+1` (FredokaOne 26, Good) in the top row, 3 day pips (6 px) along the bottom.
- Row: stub 200, tag 72 minus 16 overlap, 8 gap, mini spin meter 56 = 320. That fits PP's 337 content width and PL and T's 368. The spin meter counts the +1 (it's earned).
- The tag shows **only** when `msg.perk.bonus == 1`. A 0 run, a run at the cap, a used-up day, and versus, co-op, race, mog and tournament results all show no tag and no words.
- Text sizes on the card stay 16 / 26 / 48.

*6. Where a perk lives in the world* (diegetic, local only)
- **Avatar burst** on equip: a local-only `BillboardGui` (never replicated, so no one else sees it) over the slot (pet, head or back). The token 36 rises 24 px and fades over 1.2 s. With reduced motion it shows still for 1.2 s.
- **Sprint badge** (touch only): the walk token at 18 px on the top-right of Roblox's Sprint button while walk is active; hidden when it isn't. 0 words.
- **Snack Bar card** (HUD6b): the base bite pips (cream), then **2 bonus pips in Orange** (the Snack Bar's place colour), set apart by a 6 px gap, then the snack token 20. The price is unchanged. Off (e.g. signed up for a tournament): the bonus pips are hidden and the token shows `off`.
- **Speed puff** (optional, Q5): 3 dust rings at your feet when you start sprinting with walk active, local only, at most once every 3 s.

*Kit parts used:* `UI.cabinetPanel`, `UI.itemTile` (capsule), `UI.ticketStub` (`big`), `UI.bulbs` (pips), `UI.flyTickets` (amount 1), `UI.chunkyButton`, `UI.holdLabel` (hud-doors), `UI.icon`, plus the new `UI.perkToken`, `UI.perkRack`, `UI.perkTag` and `UI.perkBurst`.

*Primary action per surface (unchanged):* Customize, a tile tap (equip). Reveal, `Wear`. Prizes & odds, `Spin`. Results, `Play again`. The perk parts add no buttons.

**States**

| State | Customize (tile + rack) | Reveal | Prizes & odds | Toast | Results (B) | Snack Bar / Sprint |
|---|---|---|---|---|---|---|
| **Default** | perk tiles carry the token; rack shows worn kinds `on` | perk line under the name | tokens on capsules; legend `Perks` | — | stub `+N`, no tag | bonus pips plus token; Sprint badge |
| **Empty** (no perk item owned or worn) | no tokens on tiles without a perk; rack takes no room (HUD6a empty state otherwise unchanged) | no line (non-perk prize) | no legend if the pool has no perk item | never shows | no tag | base pips only; no badge |
| **Loading** (equip sent, waiting) | HUD6a spinner badge on the tile; the token doesn't fly yet | — | — | — | — | — |
| **Error** (equip timeout 3 s) | HUD6a tile shake plus `Denied`; the rack doesn't change | — | — | — | — | — |
| **Locked / off** (`PerkContext` is `tournament`, `mog`, `versus`, `coop`, `race` or `off`) | rack tokens go `off` (45%, `pause` badge); PP/T: the lines collapse to one line `Off in tournaments` / `Off in mogs` / `Off right now`; tile tokens unchanged (they describe the item) | unchanged (describes the item) | unchanged | not shown while off; it waits for the next equip in the hub | no tag, nothing said | bonus pips hidden, token `off`; Sprint badge hidden |
| **Success** | check badge pops; the token flies to its rack socket; the avatar burst; the first-time toast | token stamps in | — | slides in, token pops | tag feeds out, `+1`, pip lights; on 3/3: pips Good plus check | snack token bumps on buy |
| **Done for today** (ticket, 3/3) | ticket token `done`: 3 Good pips plus check | — | — | — | the 3rd tag shows Good pips plus check; later runs show no tag | — |

*Hidden by design:* every in-game screen against people. A perk is never mentioned during a versus, co-op, race, mog or tournament, and none of those results shows a "no bonus" line. This is the "tell plainly without nagging" rule: the plain telling lives in the toast (`in the lobby`, `solo`) and in the rack's off state.

**Feedback map**

| Trigger | Visual | Sound (Sfx) | Motion and timing | Reduced-motion fallback |
|---|---|---|---|---|
| Tap a tile (equip) | press dim plus pop (HUD6a) | `BrickPop` 0.3 at press-down | 0.08 s down, 0.12 s back; answers in ≤ 0.1 s | dim only; sound stays |
| Equip confirmed, perk item | check badge pops (HUD6a); a copy of the tile token flies to its rack socket and the socket pops; avatar burst | `Point` 0.4 (HUD6a), then `BrickPop` pitch 1.3 vol 0.3 on landing | fly 0.35 s Quad InOut on a short arc; socket 1.25 to 1 in 0.2 s Back Out; burst 1.2 s | socket appears at once; burst still for 1.2 s; both sounds |
| Equip a 2nd item of a worn kind | its token flies into the **same** socket; the socket bumps (counts once) | `BrickPop` pitch 1.1 vol 0.3 | fly 0.35 s; bump 1.12 to 1 in 0.15 s | no fly, no bump; sound stays |
| Unequip a perk item (kind no longer worn) | socket shrinks out; the rack closes up | `BrickPop` pitch 0.8 vol 0.25 | 0.15 s Quad In | removed at once |
| First equip of a kind this session | toast slides down 8 px and fades in; its token pops | — (the equip already spoke) | 0.15 s Quad Out; token 1.3 to 1 in 0.25 s Back Out; 4 s; fades 0.15 s | appears, stays 4 s, removed |
| Press-and-hold a tile, capsule or rack token (≥ 0.45 s) | hold label with the short line or off reason | `BrickPop` pitch 1.6 vol 0.1 | fade 0.1 s; hides 1.5 s after release; release doesn't equip | appears at once |
| Context goes off while the rack is visible | rack tokens fade to 45%, `pause` badges pop; PP/T line swaps | none (not a nag) | 0.2 s | set at once |
| Context back on | tokens brighten, badges go | none | 0.2 s | set at once |
| Reveal of a perk item | after the card's pop, the token stamps in and the line fades in | `BrickPop` pitch 1.3 vol 0.35 | starts 0.1 s after the card pop ends; token 1.4 to 1 in 0.2 s Back Out; text 0.15 s fade | line shown with the card; sound stays |
| Results +1 (card B) | tag feeds out from under the stub; token pops; `+1`; pip n lights; one stub flies from the tag to the HUD counter | `Point` pitch 1.4 vol 0.5 at the tag; landing as built | at 1.0 s after the card opens (after the main gain lands); tag y -12 to 0 and rotation 0 to -4° in 0.25 s Back Out; pip at 1.25 s (0.06 s); fly 0.5 s (`FlySeconds`) | tag shown in its final state with the card; one `Point` |
| Results 3rd bonus of the day | the 3 pips turn Good, the check badge pops | `Collect` vol 0.4 | 0.25 s Back Out at 1.35 s | Good pips and check at once |
| Snack Bar opens with snack active | bonus pips light after the base pips; token pops | — (menu open spoke) | 0.06 s per pip; token 0.2 s | set at once |
| Buy a snack with snack active | snack art drops (HUD6b); token bumps | `Collect` 0.4 (HUD6b) | bump 1.15 to 1, 0.15 s | no bump |
| Walk becomes active / inactive | Sprint badge fades in / out | none | 0.15 s | set at once |
| Start sprinting with walk active (optional, Q5) | 3 dust rings at the feet, local only | none | 0.4 s; at most once every 3 s | none |

Nothing perk-related animates at rest. Every tween is cancelled and every burst `BillboardGui` destroyed when its screen closes or after 1.2 s.

**Reward moment**

*A. The +1 after a solo run* (card B; must stay smaller than the run's own reward, D4):
1. *Anticipation (0 to 0.9 s):* the results card pops and the big stub counts up `+6`. The main stubs fly to the counter (HUD3b). The perk tag is tucked under the stub, hidden.
2. *Payoff (1.0 to 1.5 s):* the tag feeds out at a slight tilt, the token pops, `+1` in Good, a higher `Point`. Today's pip lights. One small stub flies to the counter. Its size and its single stub make it clearly a bonus, not the prize.
3. *Next goal:* the pips show how many are left today (1/3, 2/3). The 3rd turns Good with a check: **done for today**, a clear stop (ethics). The spin meter beside it already includes the +1. No words, no "come back tomorrow" timer.

*B. Getting a perk item from the wheel:* rarity rays and the card (HUD5) are the payoff, then the perk stamp 0.1 s later is a small second beat. The next goal is the `Wear` button. Wearing it lands the token on the avatar and in the rack (equip feedback above).

**Copy**

Per kind (the main session puts these in `UI.PerkCopy`; no other perk strings exist):

| Kind | Short line (rack PP/T, hold labels) | Toast and reveal line | Icon |
|---|---|---|---|
| `walk` | `Walk faster` | `Walk faster in the lobby` | `perk_walk` (footprints) |
| `snackBites` | `+2 bites` | `+2 bites on every snack` | `perk_snack` (bitten cookie) |
| `arcadeBonus` | `+1 solo ticket` | `+1 ticket per solo run` (plus 3 empty pips in the toast) | `perk_ticket` (ticket-plus) |

Off reasons (rack line on PP/T, hold label on PL; chosen by `PerkContext`): `Off in tournaments` (tournament) · `Off in mogs` (mog) · `Off right now` (any other off context).

Prizes & odds legend: `Perks`.

Results tag: `+1` (no words). Day pips and the done check are pictures.

Numbers in copy follow `Config.Perks` (`+%d bites` from `Kinds.snackBites.value`, `+%d` from `Kinds.arcadeBonus.value`, pip count from `ArcadeBonusDailyCeiling`); "faster" is not given a percentage on purpose (a "6%" means nothing to a 9-year-old).

Banned in every perk string: `new`, `limited`, `last chance`, `power`, `boost`, `don't miss`, `lose`, `expires`, any timer.

**Accessibility & no-chat check**

| Check | Result |
|---|---|
| Tap targets ≥ 44 px: perk parts add no buttons; tiles and capsules keep their size; the hold target for a rack token is its 44 px socket hit box (the token is 32 to 36 inside it) | Pass |
| Text ≥ 16 px: rack lines 16 (PP) / 20 (T); toast 16 (PL) / 20; reveal line 16 / 20; legend 16; tag `+1` 26 | Pass |
| Contrast ≥ 4.5:1: cream on Ink about 17:1; cream on PanelLight about 11:1; Good `+1` on PanelLight about 6.5:1; Muted off-line on Panel about 7:1 | Pass |
| Colour never the only signal: kinds by icon shape; off = dim **plus** `pause` badge **plus** line; done = Good **plus** check; snack bonus pips = Orange **plus** a gap **plus** the token | Pass |
| Reduced motion for every animation (feedback map) | Pass |
| No chat needed: no perk cue uses chat; nothing on other players | Pass |
| Little reading: at most 5 words per perk string; tiles and tags wordless | Pass |
| Text fits: `+1 solo ticket` at 16 px FredokaOne is about 104 px plus a 32 px token, so 136 px, over PP's 128 budget per pair. On PP, line widths are measured and the strip wraps to 2 rows (40 then 80 tall) if over; ui-reviewer checks `TextFits` | Needs Studio |
| Thumb zones: nothing new in the bottom 190 px except the Sprint badge, which is decoration on an existing button (not a target) | Pass |
| Gamepad: hold label shows when a tile or capsule is selected (hud-doors rule); rack tokens are not selectable (the label shows on the tile) | Pass |

**Ethics check** (`player-motivation`)

| Line | Result |
|---|---|
| No loss-framed pressure: no surface ever says a perk is missing, off "costing" you, or expiring; 0-runs, capped runs and versus results show nothing; day pips refill silently, with no countdown | Pass |
| No grinding to exhaustion: 3 pips with a Good "done" check is a clear stop; no tag after it; nothing invites a 4th run for the perk | Pass |
| Purchases separate from play: no perk surface links to the shop; the Shop shows no perk items (none are sold, D6); Tix never appears near perks | Pass |
| No pay-to-win: perks invisible and absent in every contest against people; the token never says "power" or "boost"; same token for every rarity | Pass |
| Paid random items: the Prizes & odds tokens are a disclosure, not an odds modifier; odds strings and fine print unchanged; the reveal's perk line shows after the rarity, never as a near-miss or teaser during the spin | Pass |
| Social pressure positive: **no perk marker on other players** (burst, badge and rack are local-only; nameplates untouched); no announcement mentions perks | Pass |
| Works for a 9-year-old with no Robux: Common perk items carry the same token and line as Legendary ones; the rack shows only what you have, so a player with none sees no empty sockets | Pass |
| Collection pressure: no "3 of 3 perks" counter and no empty rack sockets, so perks don't become a set to complete (protects metric 1 in the spec) | Pass |

**Text budget**

| Surface (device, state) | Words visible | Limit | What replaced the rest with a picture |
|---|---|---|---|
| Customize PL, default (walk + ticket worn) | 1 (`Customize`) | 20 | rack tokens, pips, worn check, tabs are icons |
| Customize PL, holding a token | 1 + 2 = 3 | 20 | — |
| Customize PP / T, default (3 kinds worn) | 1 + 2 + 1 + 2 = 6 | 20 | tokens and pips |
| Customize PP / T, off (tournament) | 1 + 3 = 4 | 20 | `pause` badges |
| Customize, no perk items | 1 (unchanged) | 20 | — |
| Equip toast (walk / snack / ticket) | 5 / 4 / 4 (`+1`, `+2` are numbers) | 6 | token; ticket's "up to 3 a day" is 3 pips |
| Reveal PL, perk item (walk) | title 2 + rarity 1 + `New!` 1 + line 5 + `Wear` 1 + `Wheels` 1 = **11** | 20 | art, rays, `13/40` |
| Prizes & odds PL, first screen | 2 ribbons x 1 + `Each prize` x 2 = 4, legend 1, `Spin` 1 = **8** (policy fine print exempt and below the fold on phones, as HUD5) | 20 | tokens on capsules |
| Results card with +1 tag | ≤ 9 (HUD3b) + 0 | 20 | tag: token, number, pips |
| Snack Bar card with bonus | + 0 | 20 | pips and token |
| HUD at rest with walk active | + 0 | 6 (HUD) | Sprint badge is an icon |
| Hold label | 1 to 3 | 3 | — |

At most 3 text sizes per surface: Customize 16 / 20 / 24-26 (plate); toast 16 or 20 only; reveal 16 / 20-26 / 26-34 as HUD5; results 16 / 26 / 48.

**Immersion**

| Item | Answer |
|---|---|
| Hero visual per surface | Customize: **you**, in the mirror shot, with the perk token rising off your pet, hat or back. Reveal: the item on its rarity glow (the token is a stamp beside it). Prizes & odds: the prize shelf of capsules. Toast: the token itself. Results: the big ticket stub, with the +1 tag feeding out of it like a second ticket. Snack Bar: the menu-board card's bite pips |
| Diegetic (lives in the world) | The avatar burst over your own item; the speed puff at your feet (Q5); the Sprint badge on the control you run with; the snack's extra pips on the Snack Bar board; the bonus ticket flying into your stub. All local-only |
| What moves, and when | Only on events: equip, unequip, reveal, run end, menu open, context change. Nothing at rest |
| Cover-the-words test | Footprints on a tile = walking; a bitten cookie = food; a ticket with a plus = more tickets; a dim token with a pause badge = "resting"; a little ticket feeding out of the big one with pips = a small extra, some left today. **Passes** for all three kinds. "Faster" and "lobby only" need the toast's words once; after that the picture is enough |
| Arcade materials | Arcade tokens (the perk token: a coin with a ring and top light), marquee bulbs (day pips, snack pips), ticket stubs (the +1 tag with a perforated edge), the Snack Bar's Orange neon on its own pips |

**Quality score**

| Line | Score | Note |
|---|---|---|
| 1. Clarity | 4 | One token look, one rack, one short line per kind; the perk never outranks the item's silhouette. Not 5: on PL the rack is wordless and the line needs a hold, so the toast carries the first explanation |
| 2. Feedback | 5 | Every equip, unequip, merge, hold, reveal, bonus and context change answers within 0.1 s with sight and (except silent context changes, on purpose) sound; loading and error reuse HUD6a; every row has a reduced-motion version |
| 3. Reward moments | 4 | The +1 is anticipated, shown apart, proportionate (one small stub), with a visible next goal (pips) and a clear "done". Not 5: the bonus has no in-world twin on the cabinet yet |
| 4. Visual appeal | 4 | A real arcade-token material, cream on Ink so gold still means tickets and rarity colours stay rarity. **3 until the three icons are uploaded** (glyph fallbacks are placeholders) |
| 5. Motivation without manipulation | 5 | No empty sockets, no "missing bonus" lines, no countdown, a clear done state, nothing on others |
| 6. Mobile and access | 4 | No new targets; ≥ 16 px; contrast passes; shape + colour + badge. Not 5: PP rack width needs measuring (may wrap) |
| 7. Polish and cost | 4 | Token ≤ 6 instances; rack ≤ 20; tag ≤ 14; burst 4 and destroyed at 1.2 s; nothing tweens at rest. Not 5: the burst `BillboardGui` per equip is a new world object to clean up |
| 8. Immersion | 4 | The perk shows on the avatar, on the sprint control, on the snack board and as a ticket from the machine. Not 5: no cabinet screen shows the bonus in the world |
| 9. Text load | 4 | Tiles, tags, pips and badges are wordless; strings ≤ 5 words. Not 5: the reveal reaches 11 words (mostly HUD5's own) and PP/T racks add up to 5 |

**New tokens/components** (the main session adds them; nothing inline)
- **`Icons.luau`:** `perk_walk` (Lucide `footprints`, MIT; glyph fallback `👣`), `perk_snack` (Lucide `cookie`, MIT, or Phosphor `cookie`, MIT; fallback `🍪`), `perk_ticket` (Lucide `ticket-plus`, MIT; fallback `🎟`, which is a placeholder only and must be replaced, since it clashes with `ticket`). White PNGs, 128 x 128, 2 px-equivalent stroke at 24. `pause` and `check` exist.
- **`UI.perkToken(parent, kind, size)`** in `UIArcade.luau`: Frame (Ink) + UICorner 999 + UIStroke (cream 2 px) + UIGradient (top light) + icon + UIScale = 6 instances; badge lazily (+3). Returns `{ frame, setState("on" | "off" | "done"), pop(), bump() }`.
- **`UI.perkRack(parent, opts)`**: `opts.words` (bool: PP/T lines), `opts.size`. `set(kinds, context, pipsToday)`, `fly(fromToken, kind)`. ≤ 20 instances with 3 kinds.
- **`UI.perkTag(parent, n, ceiling)`**: results tag (card B). ≤ 14 instances. `play(delay)`.
- **`UI.perkBurst(character, slot, kind)`**: local `BillboardGui`, 4 instances, destroyed after `PerkBurstSeconds`.
- **`UI.PerkCopy`**: the strings in Copy, keyed by kind, plus `off = { tournament, mog, other }` and `legend = "Perks"`.
- **`Config.UIKit` keys:** `PerkTokenSize = { tile = 28, tileTablet = 32, rack = 32, rackTablet = 36, toast = 36, tag = 24, snack = 20, sprint = 18 }`, `PerkFlySeconds = 0.35`, `PerkBurstSeconds = 1.2`, `PerkBurstRise = 24`, `PerkToastSeconds = 4`, `PerkTagDelay = 1.0`, `PerkTagTilt = -4`, `PerkOffTransparency = 0.45`, `PerkPuffCooldown = 3`.
- **Server data the UI needs** (game-designer and code-reviewer to confirm): a server-written player attribute **`PerkContext`** (`hub`, `solo`, `versus`, `coop`, `race`, `mog`, `tournament`, `off`). The client runs `PerkRules.effective` (shared, pure) on it with the equipped items, so there is no second source of truth. A `perkToday` count in the `Profile` payload for the pips. Card B: `MatchResult` gains `perk = { bonus = 0 | 1, today = n, ceiling = 3 }`.
- **No new colours.** The token is cream on Ink; the snack bonus pips use the existing `UI.PlaceColors.Snack` (Orange).
- **Sfx:** nothing new (`BrickPop`, `Point`, `Collect`, `Denied`).

**Acceptance criteria** (measure with `scripts/studio/measure-ui.luau` on PL 750x381, PP 401x778, T 1375x1032)

*Card A (core):*
- [ ] Customize: every owned item with `perk` shows exactly one token on its tile (28 px on phones, 32 on T, ±1); items without `perk` show none; the token's bounds don't overlap the art's central 50% box.
- [ ] Rack: with EspressoBeanie + DicePup worn, the rack shows exactly 2 tokens (walk, ticket) in that order; with no perk item worn it has 0 children and takes 0 height on PP/T; there are never empty sockets.
- [ ] Equipping JoystickJetpack while EspressoBeanie is worn leaves the rack at 1 walk token (merge) and the socket's `UIScale` passes 1.1 within 0.2 s.
- [ ] PL rack sits inside the title plate and the plate's title, chip, rack and Close don't overlap (gaps ≥ 4 px); PP/T rack lines have `TextFits = true` at ≥ 16 px (wrap to 2 rows on PP if needed).
- [ ] Press on a perk tile: `BrickPop` and the press state within 0.1 s; equip confirmed: the token reaches its socket in ≤ 0.45 s and a local `BillboardGui` named `PerkBurst` exists on the own character for ≤ 1.3 s, then is destroyed.
- [ ] Another client sees **no** `PerkBurst`, no Sprint badge and no perk UI for that player (two-client test).
- [ ] First equip of each kind in a session shows the toast with the exact string from Copy, 36 px token, for 4 ± 0.2 s; a second equip of the same kind in the session shows no toast; toast words ≤ 6.
- [ ] On PL the toast's bounds stay inside x 12-278 and don't overlap the Customize panel.
- [ ] Reveal of a perk item shows the perk line (exact string, token 28 / 32) under the name; a non-perk prize shows none; on PL the card and buttons fit the body with ≥ 8 px to spare.
- [ ] Prizes & odds: every perk item's capsule has the token; the legend `Perks` with 3 tokens shows once; no odds, percent or fine-print string differs from before the card (string diff).
- [ ] Hold 0.5 s on a perk tile, capsule or rack token shows its short line (or off reason); releasing does not equip.
- [ ] `("tournament")` sign-up (or a mog) with the rack visible: within 1 s every rack token has transparency ≥ 0.4 and a `pause` badge; PP/T line reads `Off in tournaments` / `Off in mogs`; leaving restores `on` within 1 s.
- [ ] Snack Bar with PopcornPack worn in the hub: each card shows base pips + 2 Orange pips + a snack token; signed up for a tournament: base pips only and the token `off`; prices identical in both.
- [ ] Touch, walk active in the hub: Sprint button has an 18 px walk token child; seated, `InGame`, in a mog or signed up: it's hidden within 1 s.
- [ ] No perk string anywhere contains `new`, `limited`, `last`, `power`, `boost`, `lose` or a digit followed by `s`/`m`/`h` (time) (Lune string check on `UI.PerkCopy`).
- [ ] With `ReducedMotionEnabled`, no perk tween is created (count `Tween` instances started by perk code = 0) and every final state is set.
- [ ] At rest (no event for 2 s) no perk tween is playing; Customize closed: all rack and token tweens cancelled.

*Card B (arcade bonus):*
- [ ] A Snake run paying ≥ 1 with the bonus: the tag appears 1.0 ± 0.1 s after the card opens, shows `+1` at 26 px in Good, lights pip n of 3, and one stub flies to the counter; the big stub shows only the base amount.
- [ ] 3rd bonus of the day: 3 Good pips and a check badge; the next paying run shows no tag and no text about it.
- [ ] A 0 run, a capped run, Checkers, Bagel Tennis, Brick Buddies, Mountain Racers, a mog and a tournament match: no `PerkTag` instance on the card and the card's text census is unchanged from without a perk.
- [ ] On PP the hero row (stub, tag, meter) fits the card's content width with ≥ 8 px to the meter; on all three devices the card keeps 3 text sizes.
- [ ] The tag is readable at 3 s in a phone screen recording (playtester: names the +1 and the pips).

**Questions for Daniel** (each with a recommendation)
1. **Short line on the tile:** phone tiles are about 88 px, so the line goes in the rack (PP/T) and the hold label (all devices); the tile carries the token only. *Recommend yes.* (Alternative: line on T tiles only.)
2. **Equip toast "once":** once per kind per **session** (no save data in card A, like the mog hints), or once per kind per **profile** (needs a new profile flag, which moves card A to Risk high). *Recommend per session.*
3. **One neutral token look** (cream on Ink, kinds by icon) instead of a colour per kind, because Rare blue and Legendary gold already sit on the same tiles. *Recommend yes.*
4. **`PerkContext` attribute** written by the server so the rack, Snack Bar and Sprint badge can show on/off. *Recommend yes* (game-designer and code-reviewer confirm).
5. **Local-only world feedback:** the avatar burst and the Sprint badge (*recommend yes*); the speed puff when you start sprinting (*recommend later*: nice, but it's a particle per sprint start).
6. **The HUD5 reveal's `New!` tag** conflicts with the trends line "no 'new' tags". Perks add none, but the reveal still has one. *Recommend* replacing it with the collection count `13/40` plus a check, in a separate copy card.

**Mockup** — docs/ui/cosmetic-perks.html
