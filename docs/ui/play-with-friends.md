## UI brief: Play with friends (results card: Play again together + Invite)
Card: R-0082 (game-designer spec) · Trends brief: current (Review again by 2026-12-31)

Mockup: `docs/ui/play-with-friends.html`. Rating key for sources: H Roblox filing or docs, M credible third party, L memory, blog or hypothesis.

**Verified in `src/` on 2026-12-01 (not built):** no `PromptGameInvite`, `CanSendGameInviteAsync`, `SocialService` or `Config.Invite` exists. The only replay path is `Net.event("PlayAgain")` (solo cabinets, `StationService` line 900, `SeatRules`). `msg.replay` shows Again + Leave; no human-to-human vote exists on the card. The aura clash has a precedent: `ClashMeter` Rematch swaps its label to a waiting word after the tap (`MogRematchVote`). Reuse that idea, not that code.

### Design review plan (frontend-design, before the mockup)
- **Colour (palette tokens only):** panel `Wall`/`Ink`, trim = game identity colour, `Primary` coral (the one primary), `Secondary` lit violet (Leave, Invite), `Accent` gold (stub only), `Good` green (the partner tick only), `Text` cream, `Muted` mist.
- **Type:** FredokaOne for buttons and numbers; GothamMedium for the server's detail and note lines (as today). Button text 16 to 26 px, outlined white.
- **Layout:** the existing card, unchanged above the button row. One button row. On phone landscape every added part sits in that row, because the card has no spare height (see the arithmetic).
- **Principles:** the partner is a face, not a sentence; waiting is calm (violet, no ticking); Invite is the smallest and last; nothing new moves when idle.
- **Critique of the first plan, and the change:** first plan was a separate "friends" strip under the buttons. It costs 56 px that 750x381 does not have, and it makes the card look like a form. Changed to: partner avatar lives inside the primary button, Invite joins the one row. Second change: a "Waiting..." sentence under the button was cut; the button label carries it.

**Player goal & moment** — A 9 to 15 year old has just finished a match next to a friend (or alone). In the next 10 seconds they want to do one thing: go again, or go. With a partner, "again with Sam" is one tap. Alone, "get a friend in here" is a quiet side option. The card must still read in 3 seconds: the gold stub is still the hero.

**Trend & benchmark** — Trend followed (`docs/trends/ui-designer.md`): "every cue reads through icon, colour, motion and sound; keep rewards proportionate; no countdown or loss framing". The partner state is an avatar plus a tick, not a sentence; there is no timer. Nothing in the trends brief changed the layout; it set the no-countdown and no-chat rules.
Patterns from other games (all L, from memory of public games, no fresh search run; treat as hypotheses):
1. Rematch button that turns into "waiting" and shows the opponent's face with a ready mark (chess and card apps, aura-clash rematch in this game). Done well: one tap, state is visible without reading. We do it better by keeping the face on the button, so the card does not grow.
2. Invite as a small corner action on the end card in social Roblox games. Done well: always findable. Ours: sized and placed as the last, smallest button, with a visible resting state instead of a silent no-op.
3. "Ready check" avatars in party games (face ringed when ready). Ours adds a tick sticker so colour is not the only signal.
Reference patterns (`docs/ui/references/README.md`, 8 patterns): 1 colour has a meaning (coral go, violet other), 2 chunky, 4 big art over text (face, not words), 5 tilted tag (the tick sticker sits 6 degrees off square), 7 stickers (Invite icon is a sticker, drawn). Matched screens: `src/client/Results.luau` and the aura Rematch in `ClashMeter.luau`.

**Sibling table** — the neighbours on this surface (the results card buttons row and the card itself). Source: `Results.luau`, `GameLayout.luau` (`C.Results`).
| Element | Size WxH (L / P / T) | Label and baseline | Icon | Corner, outline | File |
| --- | --- | --- | --- | --- | --- |
| Again (primary, solo today) | 170x48 all | FredokaOne, button row baseline | none | r16, 3 px outline, rim | GameLayout |
| Leave (secondary) | 170x48 all | same row baseline | none | same | GameLayout |
| Done (primary) | 170x48 all | same | none | same | GameLayout |
| Red X | 44x44 (at scale 1) top-right of the card | none | `close` | round | CloseLayout |
| Play again together (new, primary) | 240x48 all | same row baseline | partner avatar 32 px inside, right end | same | new in GameLayout |
| Leave (two-human, new width) | 120x48 | same | none | same | GameLayout |
| Invite (new, secondary) | 120x48 | same | drawn `invite` 24 px, left of the word | same | new in GameLayout |
Differences and reasons: (1) primary is 240 wide, 70 wider than Again, because "Play again together" is 19 characters and needs 16 px minimum text plus the avatar. (2) Leave is 120 not 170 on a two-human card, to keep the row inside 526 px. (3) Invite is the same height (48) as its siblings so the row has one baseline; it is the narrowest and last, which is how lowest priority shows. (4) Solo cards keep Again and Leave at 170 each; only the row shifts left 68 px to make room for Invite (row 492 wide, centred in 526). When Invite is hidden the row is exactly today's row.

**Numbers that must hold** (a Lune spec on `GameLayout.results`, named `resultsinvite.spec`)
1. Every button in the row is 48 px tall at scale 1 and at least `Config.UIKit.MinTap` (44) on the glass at any stage scale; gaps between buttons are 16 (at least 8).
2. Row width on landscape and tablet at most the card content width: two-human 240+16+120+16+120 = 512 (content 526 on L, 536 on T); solo 170+16+170+16+120 = 492.
3. On landscape the card height with Invite is unchanged (no new row): card height at most 307 for a note-or-mastery line, same as the build today.
4. Portrait (401x778): Invite is a second row, 48 high, 8 below the first row, card at most 396 high and at least 8 from the top and bottom of the 720 safe height.
5. The partner avatar is 32x32 inside the primary, 8 px from the right edge and centred vertically (4 px above and below inside a 48 button after the 3 px stroke; centre y equals button centre y, tolerance 1 px); label text never goes under it (right padding 50).
6. Primary text at least 16 px. Longest label "Waiting for Sam" with a 20-character name is shortened to 8 characters plus an ellipsis.
7. Invite is never the first button in the row, never `role = primary`, never wider than 120.
8. No text on the card is a countdown; no number counts down; no element animates while a vote is open except the one-time pop on a state change.

**Layout** (kit parts: `UI.cabinetPanel`, `UI.chunkyButton`, `UI.bulbs`, `UI.ticketStub`, `UI.titleTab`, `UI.closeButton`, drawn icons)
- Phone landscape 750x381 (323 usable): card at x 192, y centred, 550 wide. Order top to bottom is unchanged: header (tab and X), title, detail, hero (stub and meter), best, note, spacer 16, button row. Vertical arithmetic (fit mode, one note line): 24 pad + 44 header + 4 + 32 title + 4 + 22 detail + 8 + 72 hero + 4 + 20 note + 16 spacer + 48 buttons = 298 of 307. Worst case (best line and two note lines) is already dropped by the existing fit order (`Results.luau` lines 73 to 84); this brief adds no height, so that order stays valid. Adding a row would cost 56 and is not possible here.
- One primary action: Play again together (two-human) or Again (solo) or Done (nothing offered). Left in the row, coral.
- Phone portrait 401x778: card 385 wide, 396 high (340 + 56 for the second row). Two-human: row 1 the primary alone, centred (240); row 2 Leave 120 + Invite 120, gap 16, centred (256). Solo: row 1 Again 170 + Leave 170 as today (356 of 361); row 2 Invite 120 centred.
- Tablet 1375x1032: card 560 wide, centred; the same single row as landscape (512 of 536).

**Layout map**
| Region | Anchor | Size (L) | Parent | Min gap | Built how |
| --- | --- | --- | --- | --- | --- |
| Card | screen right at L, centre otherwise | 550 x about 298 | Stage | 4 to screen | `GameLayout.results` (existing) |
| Header, title, detail, hero, best, note | as today | as today | Card | 4 and 8 (existing) | existing rects |
| Button row | bottom of card, 12 pad | 512 x 48 | Card | 16 above | new rects from `GameLayout.results`; free `Position` is for the parts of one art object only |
| Primary | row slot 1 | 240x48 | Row | 16 | rect "Play" (role primary) |
| Leave or Done | slot 2 | 120x48 (two-human), 170 (solo) | Row | 16 | existing "Leave" and "Done" rects |
| Invite | slot 3, last | 120x48 | Row | 16 | rect "Invite" (role secondary) |
| Partner chip | inside the primary, right end | 32x32 | Primary | 8 right, 8 top and bottom | child of the button, text padding right 50 |
| Tick sticker | corner of the partner chip | 16x16 | Chip | 0 | child of chip |
Intended overlaps: partner chip on the primary (`IntendedOverlap` = "partner chip sits in the Play again button"); tick sticker on the chip ("ready mark on the partner chip"). Nothing else.
No-overlap check (arithmetic): L two-human row 240+16+120+16+120 = 512 <= 526 pass; L solo 492 <= 526 pass; T 512 <= 536 pass; P row 1 240 <= 361 pass, row 2 256 <= 361 pass, solo row 1 356 <= 361 pass; vertical L 298 <= 307 pass; P 396 <= 704 pass; fallback Done row 170+16+120 = 306 pass. Chip text clearance: primary inner width 240 - 10 - 50 = 180; "Play again together" at 16 px about 160 pass; "Waiting for Sam" shorter pass.

**Spacing and centring** — Margin 12 round the card, 16 between the last line and the buttons (existing `fitSpacer`), 16 between buttons. The row is centred as a group on the card: start x = (526 - 512) / 2 = 7 inside the content box; the group's centre equals the card's centre (tolerance 1 px). The avatar chip centre y equals the button centre y. Where there is no Invite the row is today's centred pair. What I cut: a status sentence under the buttons; a partner name plate; a vote counter.

**States** (primary and row)
| State | Primary | Row | Words |
| --- | --- | --- | --- |
| Solo, Invite allowed | Again (coral) | Again, Leave, Invite | Again, Leave, Invite |
| Solo, Invite not allowed | Again | today's pair, centred | Again, Leave |
| Nothing offered (not a replay) | Done | Done, Invite if allowed | Done, Invite |
| Two-human offered | Play again together, chip shows partner as a hollow ring with a faint face | Play, Leave, Invite | 3 labels, 5 words |
| Partner is ready | same label; chip face lit with the green tick sticker; chip pops once | same | same |
| I said yes, waiting | violet face (secondary role, not coral), spinner icon in place of nothing, label "Waiting for Sam", chip shows partner ring; Leave still live | same | "Waiting for Sam" |
| Both yes | tap answered at once; card closes and the match starts (same as Again today); one marquee lap | n/a | none |
| Vote ended (partner left, said no, or server timeout) | label crossfades to Done, coral again, chip gone | re-lays to Done 170 + Invite 120 centred, 0.15 s | Done |
| Loading (between my tap and the server answer) | `UI.setButtonState(button, "loading")`, spinner | other buttons live | none |
| Invite resting | Invite 55 percent opacity, `UI.setButtonState disabled`, label stays "Invite", no sound on tap | others unchanged | Invite |
| Invite unavailable (pcall false or error) | not built into the row at all | today's row | none |
| Error (server rejects, partner gone) | same as vote ended | | |
| Long text, big numbers | unchanged above the row (existing fit order) | | |
Waiting is calm: no pulse, no ticking, no urgency colour (coral is the "go" colour, so waiting leaves it).

**Dismissal** — the red X (`UI.closeButton`, 44 px, top-right, existing). X, Leave and the keyboard shortcut X (gamepad B) do the same thing: settle the payout, withdraw my vote if I made one, close the card. Never Space or Esc. The vote does not stop the X from working. Exception: none new.

**Feedback map**
| Trigger | Visual | Sound | Motion and timing | Reduced motion |
| --- | --- | --- | --- | --- |
| Press any button | pop to 0.94 | none (existing kit) | 0.08 s down, 0.12 s up | no scale |
| Tap Play again together | button goes violet with spinner, label "Waiting for Sam" within 0.1 s (optimistic) | `BrickPop` | 0.1 s crossfade | instant swap |
| Partner becomes ready | chip face lights, tick pops | `Point` at volume 0.6 | chip UIScale 0.7 to 1, Back Out 0.25 s, once | no pop |
| Both yes | marquee lap, card closes | `Collect` | one lap 0.6 s | no lap |
| Vote ended | label crossfade, chip fades | none | 0.15 s Quad Out | instant |
| Tap Invite | press pop, system prompt opens, Invite goes to resting | `BrickPop` | 0.1 s dim | instant dim |
| Tap resting Invite | nothing | none | none | none |
| Invite never fails visibly | on pcall error the prompt is skipped and the button goes resting | none | | |

**Reward moment** — none new. The existing stub flies and the Spin! meter lights; Play again together must not compete: the avatar tick uses `Good` green, never gold, and no "+" or number is shown for inviting or replaying. No reward, no bonus tickets for Invite or a rematch.

**Copy** (STE, child words; add to `GameCopy.results`)
| Key | String |
| --- | --- |
| again | Again (existing, solo) |
| playTogether | Play again together |
| waitingFor | Waiting for %s (name shortened to 8 characters plus an ellipsis) |
| leave | Leave (existing) |
| done | Done (existing) |
| invite | Invite |
Not used: any "friend is waiting", "hurry", "last chance", "bonus for inviting", any count or time. Add all new keys to the `GameCopy` word-budget list (the file's `["results.again"] = true` table).

**Text budget** (non-name, non-number words; panel limit 20, button 1 word)
| Surface | Words visible | Limit | Notes |
| --- | --- | --- | --- |
| Card, two-human offered, landscape | title 2 + detail up to 6 + tag 2 + note 3 + buttons 5 (Play again together, Leave, Invite) = 18 | 20 | within |
| Card, solo | same with Again, Leave, Invite = 15 | 20 | within |
| Card, waiting | buttons "Waiting for [name]" 2 + Leave + Invite = 4 | 20 | within |
Button label "Play again together" is 3 words, over the 1-word button rule. Reason: the spec label, and the difference from solo "Again" is exactly "together". The picture (partner face) already carries the meaning. If the PO prefers the rule: "Play again" plus the face chip (2 words). Open question 1. Nothing else on the card gains a sentence.

**Immersion** — Hero stays the gold ticket stub and the Spin! ring, under marquee bulbs in the game's trim colour. The new things are objects: the partner's face in a ring on a candy button (a ready-check badge off a cabinet's player-two slot), a drawn Invite sticker (a head and shoulders with a bold plus). Cover-the-words test: face on a coral button reads "play again with them"; a violet button with a spinner and a ringed face reads "waiting"; a small head-and-plus sticker reads "add someone". Moves only on a change: one chip pop, one marquee lap. Idle: nothing moves except the existing marquee.

**Checks**
- Accessibility: all text at least 16 px; contrast 4.5:1 (white outlined on `Secondary` 5.6:1; `OnPrimary` ink on coral as today; tick is dark outlined on green); the tick and the ring are shapes, so colour is not the only signal; targets 48 on 44 minimum at stage scale; reduced-motion column above.
- No chat: every cue is a face, a tick, a button state. Pass.
- Ethics (`player-motivation`): no loss framing, no countdown, no urgency colour, no reward for invites, no pressure copy, a no-thanks path always present (X, Leave, auto-close). The invite is the player's own tap and opens the Roblox system prompt; there is no custom message. Pass. Policy note for `roblox-policy-compliance`: invites only through `PromptGameInvite` after `CanSendGameInviteAsync`; under-age handling is the engine's.
- U1 pass (stub plus one coral button); U2 pass (primary coral, others violet); U3 pass (Invite icon plus word, no bare OK); U4 pass (48 high, 16 gaps; primary at the left of the row in the lower half of the card); U5 pass (no overlap beyond the listed two); U6 pass (optimistic swap in 0.1 s, loading state); U7 pass (state table); U8 pass (X, Leave, X key, gamepad B); U9 pass (copy list, one button over budget, flagged); U10 pass (stub unchanged); U11 pass (label says what happens; no cost); U12 n/a (nothing costly; leaving withdraws the vote). S1 to S8: tokens and kit parts only, matches `Results.luau` and `ClashMeter` Rematch, no emoji, neon marquee kept.
- Principle rules to test on the built shots (`docs/ui/principles.md`): P01 the real state in each shot (waiting, partner ready), P06 full card on screen, P11 no empty band (row fills 512 of 526), P12 glyph and avatar centred in their shapes, P15 no false claim (the Invite resting state never says "Sent").

**Quality score** (1 to 5)
1 Clarity 4. 2 Feedback 4. 3 Reward moments 4 (none added on purpose). 4 Visual appeal 4. 5 Motivation without manipulation 5. 6 Mobile and access 4 (landscape row has 7 px spare each side). 7 Polish and cost 5 (about 6 added instances). 8 Immersion 4 (the face and the sticker are art; the rest is existing). 9 Text load 4 (one 3-word button, flagged). 10 Fun 4 (a face lighting up on a candy button; a 10-year-old taps it to see if their friend says yes).
Under 5 with a note: lines 1 and 6 are held at 4 by the tight 750x381 row (7 px spare); lines 8 to 10 stay at 4 because the card, by design, may not grow.

**New tokens/components** (main session adds; never inline)
- `Config.Invite = { CooldownSeconds = <game-designer sets> }` (owner of the number: game-designer).
- `Config.PlayTogether = { VoteSeconds = <server cap; never shown> }` (open question 3).
- `Config.UIKit.PartnerChip = 32`, `ChipRight = 8`, `ChipTick = 16`, `ButtonRowGap = 16`.
- `GameLayout.C.Results`: `playW = 240`, `leaveTwoW = 120`, `inviteW = 120`, `inviteH = 48`, `narrowRowGap = 8`; `GameLayout.results` options `together` (primary is Play), `invite` (row with Invite); returns rects `Play`, `Invite`.
- `DrawnIcons`: `invite` (head and shoulders with a bold plus, stroke at least 0.2 of the square for the plus, 24 px in the button); the existing `tick` with `outline` for the ready mark; the existing `spinner` for waiting.
- `UI.chunkyButton` option `trailingPad` (reserve right padding for an in-button chip; today fixed at 10), and `UI.partnerChip(parent, { userId, ready })` (a ring, a headshot, a tick sticker), headshot through `Players:GetUserThumbnailAsync` in a pcall with a flat silhouette fallback.
- `GameCopy.results`: `playTogether`, `waitingFor`, `invite`.
- `Sfx`: no new ids (`BrickPop`, `Point`, `Collect`).
- Server and client contract (not this brief's build): a `PlayAgainVote` event carrying the partner's userId and state (offered, partnerReady, waiting, ended), `Results.show` options `vote` and `inviteAllowed`; `Results.show` holds the 8 s auto-close while a vote is open and restarts it when the vote ends.

**Acceptance criteria**
- [ ] Every button in the row is at least 44 px (48 design px) on all three devices, gaps 16 (at least 8). 
- [ ] Landscape card height does not grow when Invite is added; no overlap beyond the two listed layers.
- [ ] The label or state swap is on screen within 0.1 s of the tap.
- [ ] Text at least 16 px; contrast 4.5:1; reduced motion shows every state with no tween.
- [ ] Invite is hidden when `CanSendGameInviteAsync` returns false or errors; after a tap it rests for `Config.Invite.CooldownSeconds` and shows no number; `PromptGameInvite` is called only on a tap.
- [ ] Vote states: offered, partner ready, waiting, ended all reachable; ended returns to Done; the card holds while a vote is open, then closes 8 s after it ends.
- [ ] The solo Again + Leave pair works as today (same sizes, same `PlayAgain` event).
- [ ] The X, Leave and the X key (gamepad B) all close and withdraw a vote; Space does nothing.
- [ ] Numbers that must hold 1 to 8 are asserted in `resultsinvite.spec`.

**measure-ui.luau plan** (run per state on 750x381, 401x778, 1375x1032): states solo+invite, solo no invite, two-human offered, partner ready, waiting, ended (Done), invite resting, long name ("MaximilianTheGreat20"), 1,234,567 tickets. For each report: button sizes and gaps (at least 44 and 8), the row's centre x against the card's centre x (1 px), the chip centre y against the button centre y (1 px), text sizes (at least 16), clipped text (none), overlap-audit result (only the two `IntendedOverlap` strings), and card height (L at most 307).

**Open questions**
1. Keep the 3-word label "Play again together", or "Play again" plus the face (button budget)? Default here: the spec label.
2. The solo row shifts left 68 px when Invite shows (the pair is no longer at the card's exact centre). Default: accept; the alternative is dropping Invite on landscape, which breaks the card spec.
3. Who caps the vote (a server number, never shown)? Needs a value from game-designer; without a cap an absent partner holds the card for ever.
4. Does the card keep its 8 s timer while the Roblox invite prompt is open? Suggest pausing until `SocialService.GameInvitePromptClosed` (verify the event name with `roblox-dev-skill` before the build).
5. Benchmark sources are L (memory, no fresh search).
6. Tooling note: this session had no shell, so the files were not claimed with `agent-claims.py` and not committed; the main session must commit `docs/ui/play-with-friends.md` and `.html`.
