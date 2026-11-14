# Card pack: Store page (Creator Hub "Improve game details")
Slug: store-page · Trends brief: current (review by 2026-12-31) · Date: 2026-11-14
Requirements: none yet (Daniel approved this work in chat 2026-11-14; the PO adds the ledger id)
Lane: Standard (marketing assets and listing copy; no game code) · Product lane: process · Risk: normal

## Requirements covered
None yet. The PO adds the ledger id. Goal: complete the Creator Hub step "Improve game details" on Manage audience. It is one of two open steps before the game can open to players under 16 (the other, 250 highly engaged players, stands at 0 on 2026-11-14).

## Preferences and lessons applied
Lessons: 2026-11-01 "The arcade machines and assets still look like basic polygons..." (thumbnails must be real captures at the top-Roblox-games bar); 2026-11-02 "Ask for approvals in the chat" (decisions below go to Daniel in chat). Also applied: real prizes visible on wheels, packed mixed crowd facing stage centre, zone looks from the aesthetic map, arcade screens stay pixel art. Naming rule (game-design preferences): player-facing text says Aura, the game is "The Aura Arcade".

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (in chat; record the date and the decisions) | [ ] |
| Built (commit hash): copy and briefs committed; art captured | [ ] |
| Code review | n/a (no code) |
| Fixes re-reviewed | n/a |
| UI checked | n/a (design review lens on the real captures, see Test plan) |
| Economy checked | n/a |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `docs/cards/store-page.md` (this pack); `art/store/` (new: icon and thumbnail PNGs, once captured); `docs/product/creator-hub.json` (after the verification read).
- Proposed, not applied (needs Daniel's approval; the game-designer edited nothing): `docs/launch-checklist.md` section 3 (3a decided name "The Aura Arcade" 2026-11-03, 3b replace with the description below, 3d rename T3 to Aura Arena, 3e real genre list); `docs/design.md` untouched.
- No `src/`, no Studio edits. Studio is used only for read-only screen captures, with the Studio lock.

## Acceptance criteria
1. [spec] Name is final: no "[RELEASE]", no brand name, no "Hangout", at most 50 characters.
2. [spec] Genre and Subgenre are valid: Genre stays Simulation (locked until 2026-12-03); Subgenre stays Sandbox. Party & Casual is a follow-up on or after 2026-12-03.
3. [spec] Description is under 1000 characters, says what the game is in the first sentence, and names arcade games, aura battles, prize wheels and cosmetics. Every sentence is true of the built game. No banned words (hangout, vibe, chill, roleplay, social, lucky, jackpot, casino, bet, free Robux), no Robux prices, no unbuilt feature (Fizz Float, ball pit, bumper cars).
4. [spec] Icon exists at 512x512 and reads at 64 px. One focal point, no real brands, no casino cue.
5. [spec] 3 to 4 thumbnails exist at 1920x1080 (16:9), real captures of the built venue with no HUD, chat or player names.
6. [spec] Policy checklist (below) fully ticked.
7. [spec] After Daniel saves in Creator Hub, the Manage audience page shows "Improve game details" as Complete (read-only check).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1 Name | manual | Daniel types it in Creator Hub; counter shows 15/50 | `docs/product/creator-hub.json` after read | todo |
| 1 Name uniqueness | manual | Search "Aura Arcade" on Roblox, app stores, a trademark search; Daniel judges | note in this pack | todo |
| 2 Genre | manual | Creator Hub Genre and Subgenre fields after Save | creator-hub read | todo |
| 3 Description | L0 | character count under 1000; grep the banned words and `not built` features against the final text | `art/store/description.txt` | todo |
| 3 Truth check | manual | each named game, wheel odds line and daily goals exist in `src/` | note in this pack | todo |
| 4 Icon | L4-like manual | view the PNG at 512 and shrunk to 64 px; run `docs/design-review-lens.md` | `art/store/icon.png`, shrunk copy | todo |
| 5 Thumbnails | manual | check size 1920x1080; design review lens; sync check before capture (`docs/studio-gotchas.md`) | `art/store/thumb-1..4.png` | todo |
| 6 Policy | manual | tick the checklist below | this pack | todo |
| 7 Complete | manual | read Manage audience (read-only): step status Complete | `docs/product/creator-hub.json`, screenshot | todo |

## Name (decision 1)
1. **The Aura Arcade** (15 characters). Recommended: matches the product name and the ledger line "the game is The Aura Arcade"; no decoration.
2. Aura Arcade: Games & Battles (28). Says more; the colon is decoration, which Roblox guidance asks us to use sparingly.
3. Aura Arcade - Minigames & Prizes (32). Good search words; "Prizes" beside wheels can read as gambling.

Unchecked: "aura" on Roblox search, app stores, trademarks and ad moderation (the "mog" ad-moderation worry now applies to "aura").

## Genre and subgenre (decision 2)
- Now: keep Genre Simulation (locked) and Subgenre Sandbox (least wrong: open venue, no fixed path). Idle, Incremental Simulator, Tycoon, Physics Sim and Vehicle Sim would mislead.
- From 2026-12-03: switch Genre to **Party & Casual** (fits a minigame arcade). Avoid Social and Roleplay & Avatar Sim (hangout-label risk). Pick its subgenre on the day; its list is unknown.
- Unknown: how much genre affects ranking (no figure found) and whether the step needs a genre change at all; it may only check that icon, thumbnail and description are filled in.

## Description (decision 3; about 740 characters, limit 1000)
Paste after Daniel has deleted the old text; the old 504-character text is unknown, so nothing from it is kept.

> The Aura Arcade is a neon arcade full of quick games you can play alone or with friends. Play Snake, Snack Drop, Basket Toss, Run and Escape, Mountain Racers, Bagel Tennis and Brick Buddies, or sit down for Checkers, Mancala and Four in a Row.
>
> Games earn tickets. Spend them on the prize wheels and collect pets, hats, back items, animations and emotes, then wear them around the arcade. Each wheel lists every prize and its odds before you spin. Everything can be earned by playing, and Robux is an optional shortcut that never helps you win.
>
> Ready to show off your style? Challenge a friend or an arcade regular to a quick best-of-3 aura battle, or watch a tournament in the arena. No chat needed.
>
> New goals every day, plus a daily gift.

Truth notes (the game-designer checked `src/`): live battles still use the rock-paper-scissors loop (`Config.AuraClash.Enabled = false`), so the copy does not describe a timing meter. Some cosmetics carry perks, so "cosmetic only" is NOT used; "never helps you win" is true because perks are off in games, battles and races. Re-check "Everything can be earned by playing" if any item becomes Robux-only.

## Icon brief (512x512)
- Subject: one avatar in the Entrance Plaza (Arcade Neon look: ink dark, magenta and purple glow) in front of one glowing cabinet, wearing a Rare or Epic hat with a pet beside it, a soft magenta aura ring at its feet.
- Must read at 64 px: one focal point, high contrast, subject inside the centre 80%. Text none, or the single word "AURA".
- Avoid: gold as decoration (gold is for tickets), Robux symbols, casino cues, a Legendary item, other players or names, anything rating looks.

## Thumbnail briefs (1920x1080; real captures, HUD and CoreGui hidden, no chat or names)
| # | Where | Shows | Avoid |
|---|---|---|---|
| T1 (first) | Entrance Plaza into the Arcade | Packed banks of cabinets, 2 to 3 avatars mid-game, regulars walking by | Empty room, cream plates |
| T2 | Prize Hall (coral, peach, honey neon) | Floor wheel with four visible prize pedestals and its odds sign, an avatar receiving a Rare or Epic pet | "Lucky", Robux icons, timers, a Legendary shown as typical |
| T3 | Aura Arena during a tournament | Two real avatars on stage marks showing emotes and cosmetics, mixed crowd facing stage centre | The cannon launch, any looks score, drawn stand-ins |
| T4 | Board Cafe (warm amber) | Two avatars at Four in a Row | Chat bubbles, names, cyan or magenta floods |

## Production route
1. Claude: Studio `screen_capture` of the built venue (hand framing, or the filmstrip tool for motion beats), after `scripts/check.sh` and the sync check, one Studio user at a time. Use Daniel's own avatar or a regular's look, never another player's.
2. Claude: save to `art/store/`, resize to exact sizes, run the design review lens, shrink the icon to 64 px to test.
3. Daniel's art eye: picks and approves the final icon and thumbnail order; he decides whether anything needs a retouch.
4. No generate_texture or generate_scene (not needed: captures match the first minute, which is the discovery rule). No browser mockup: no `docs/ui/store-page.html`, so no ui-designer run and no data-frame marks. Original art only.
5. Sizes 512x512 (icon) and 1920x1080 (thumbnail) are from `docs/launch-checklist.md` and general knowledge. I could not verify them against the live Roblox docs from here. Daniel confirms in the Creator Hub upload dialog.

## Policy checklist
- [ ] Children: no real person, no player names, no chat text, kid-safe wording, no "Hangout/social/roleplay" framing.
- [ ] No gambling-looking imagery on wheel shots: no slots, chips, roulette, "jackpot", "lucky"; odds sign visible; no Robux icons or countdown on any paid item.
- [ ] Not misleading: every image is a real capture of the built game; no Select, Kids or "featured" badge; no claim Robux or cosmetics help win.
- [ ] No brand names or close variants (docs/design.md Legal and IP); no off-platform links.
- [ ] Rating: the content rating step is already Complete; the images and text must still suit that Minimal or Mild label.
- [ ] No gendered wording or colour coding in the copy or images.

## What Daniel does in Creator Hub (Claude cannot change settings)
1. Check which of Icon and Thumbnail are missing or placeholder (unknown today).
2. Rename: delete "[RELEASE] " so the name reads the chosen title.
3. Upload the icon (512x512) and thumbnails (1920x1080) from `art/store/`; set T1 first.
4. Replace the Description with the text above. Leave Genre (locked); keep Subgenre Sandbox.
5. Click Save. Then tell Claude.
6. Verification: Claude reads Manage audience (read-only). "Improve game details" must show Complete; record in `docs/product/creator-hub.json`. If it stays Incomplete, read what the step asks (see Conflicts 5).
7. On or after 2026-12-03: change Genre to Party & Casual and its subgenre (a follow-up Backlog card, "Daniel: switch genre").

## Hand-off
- Done: pack only.
- Unverified: icon and thumbnail sizes; whether Sandbox alone completes the step; "aura" search and trademark checks; which assets are missing.
- Files held: none.
- Next session needs: this pack; `docs/launch-checklist.md` section 3; `docs/studio-gotchas.md` before the captures.
- Outstanding items: Backlog cards to create at close-out: capture and upload art; "Daniel: switch genre 2026-12-03"; launch-checklist 3a to 3e edits.

## Verdict
Ready to approve (five small decisions). Three things Daniel most needs to know: (1) the name should simply be "The Aura Arcade", but check "aura" is free to use; (2) Genre is locked to Simulation until 2026-12-03, so Sandbox now and Party & Casual after; (3) all art must be real in-game captures of the built venue, and only Daniel can upload them and press Save.

## Conflicts for Daniel (recommendation first)
1. Name. Recommend "The Aura Arcade" (alternatives above). Needs the search and trademark check.
2. Subgenre. Recommend Sandbox now, then Party & Casual on 2026-12-03. Unknown: ranking effect.
3. Copy. Recommend keeping "Everything can be earned by playing" while nothing is Robux-only; the line must go if that changes.
4. Capture avatar. Recommend Daniel's own avatar or a regular's look, never another player's. T4 subject: Board Cafe now, a pixel game-screen collage later once `art/games` v2 sheets are approved.
5. Whether the step needs more than filled fields. Recommend Daniel saves everything, then Claude reads Manage audience; if still Incomplete we read the step's own hint before changing anything.
6. Launch-checklist wording (3a to 3e is stale: "Mog"). Recommend applying the edits after approval, in a separate small commit. The game-designer applied none.
