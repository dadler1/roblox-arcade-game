# Card pack: Play with friends (invite and play again together)
Slug: play-with-friends · Trends brief: current (review by 2026-12-31) · Date: 2026-12-01
Requirements: R-0082
Lane: Risk high · Product lane: game-design · Risk: high

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0082 | "now that you have the new opengame skills, could you do a full audit of the game and identify feature/ui/economy improvements that we can implement?" (approved proposal "P8 Play with friends") | 1. After results, a player can invite a friend to the game. Check: Studio check of SocialService:PromptGameInvite. 2. After a two-player match, both players can choose Play again together. Check: stations spec; L5 two-player check. |

## Preferences and lessons applied
Brief slice (game-design lane, pasted):
- Originality and brands: games are original; no real brand names. The audience is young: run the ethics check for any reward, random or paid element.
- Naming: player-facing text says Aura; internal ids keep old names.
- Fun is checked by a child's eye. Every scoring event gets feedback. Objectives are clear in five seconds without reading.
- A battle screen shows one decision at a time. Social spaces come with people and seats.
- Daniel decides policy and design-direction questions in the chat (options, recommendation first); the answer is recorded in the pack. A ticked box or silence is not approval.
- Spec, then plan: Player goal and MDA, acceptance criteria, Test plan, the trend it follows, the `docs/design.md` lines that change.
UI slice (pasted, `docs/product/preferences/ui.md`): top-Roblox-games bar, controls labelled and say what they do; look at the build before presenting (2026-11-18); centred, spaced, fun, icons drawn in code; phone landscape 750x381 first; keyboard exit is X (gamepad B), never Space (2026-11-13); built in code with `UI.make`; visual gate by `ui-reviewer`.
Lessons (`docs/quality-lessons.md`):
- 2026-11-04: "the door label 'Arena' is ambiguous" (labels say what happens: "Play again together").
- 2026-11-13: never Space as exit.
- 2026-11-25: "The Plus next to the 520 tickets ... is off-center from the circle it's in" (centre the face chip and icons; gate shots show the right states: waiting and partner-ready).
- 2026-11-02: "Ask for approvals in the chat" (open questions below).
Policy: Roblox invite rules (`roblox-policy-compliance`, `roblox-social-systems`): prompt only after a tap, `CanSendGameInviteAsync` in a pcall, no reward for inviting, no pressure copy. No `docs/review-policy-*.md` covers invites; D3 below is the rule set.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] 2026-12-02: audit proposal approved; decisions in "Decisions 2026-12-02" |
| Built (commit hash) | [ ] |
| Code review (docs/reviews/play-with-friends-code.md; Opus + roblox-dev:roblox-reviewer) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked, if Economy lane | n/a |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
Shared files, claim explicitly: `src/shared/Config.luau` (`Config.PlayTogether`, `Config.Invite`), `src/shared/Net.luau` (remote `PlayTogether`), `src/shared/GameCopy.luau` (copy), `src/client/Icons.luau` or `DrawnIcons.luau` (invite icon). `src/client/Main.client.luau` is not expected (Results subscribes itself); claim it if the router must change.
Other: `src/client/Results.luau`, `src/client/Invite.luau` (new), `src/shared/InviteRules.luau` (new), `src/server/StationService.luau`, `src/server/SeatRules.luau`, `src/server/AnalyticsEvents.luau`, `tests/specs/seatrules.spec.luau`, `tests/specs/invite.spec.luau` (new), `tests/scenarios/stations.scenario.luau`, `docs/ui/play-with-friends.md`, `docs/ui/play-with-friends.html`.
Names checked by Glob (no shell for `git ls-files`): the new files do not exist. Builder re-checks with `git ls-files`.

## Acceptance criteria
- [ ] 1 [spec] After results, a player can tap Invite and the Roblox invite prompt opens (`SocialService:PromptGameInvite`). (R-0082 c1)
- [ ] 2 [spec] Invite shows only when `CanSendGameInviteAsync` returned true; error or false hides it with no message. (c1)
- [ ] 3 [spec] The prompt never opens without a tap; no custom message; no ticket, quest or badge for inviting. (c1)
- [ ] 4 [spec] A join from an invite carries `LaunchData = Config.Invite.LaunchData`; the server logs one `JoinedFromInvite` with no inviter id. (c1)
- [ ] 5 [spec] After a finished two-human turn or co-op match both cards offer "Play again together". Solo, bot, forfeit, partner-left, race and aura results do not. (c2)
- [ ] 6 [spec] Both yes inside the window: each player sits in the same seat index and a new match starts with a new `matchId`. (c2)
- [ ] 7 [spec] One yes: that card shows a waiting state, the other shows partner ready; no number countdown. (c2)
- [ ] 8 [spec] A no, Done, close, leave, walking past `MaxDistance`, sitting elsewhere, a third player taking a seat or the window ending ends the vote; both cards show Done. (c2)
- [ ] 9 [spec] A player who did not say yes is never seated. (c2)
- [ ] 10 [spec] The server ignores `PlayTogether` calls with a non-boolean argument, from a player with no open vote, or past `MaxVotes`. (c2, Risk high)
- [ ] 11 [spec] A rematch pays through the existing `recordPair` diminishing returns; no extra payout. (c2)
- [ ] 12 [ui] Fits 750x381; buttons at least the kit's minimum touch size; primary centred in its slot. Mockup: one row, coral "Play again together" 240x48 with partner face chip, calm violet "Waiting for Sam", Invite smallest last (120x48); row 512 of 526 px landscape; portrait adds an Invite row. (c1, c2)

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1 Invite tap opens prompt | L4 | Studio: stub `SocialService.PromptGameInvite`, tap the button; real prompt checked by hand in a published test | `reports/<date>-play-with-friends/invite-prompt.json` | todo |
| 2 hidden on false or error | L1 | `lune run tests/run invite` (`InviteRules.visible`) | `scripts/check.sh` output | L1 pass (invite.spec) |
| 3 no auto prompt, no message, no reward | L1 + L0 | `lune run tests/run invite`; static spec: `PromptGameInvite` only inside `Invite.onTap` | `scripts/check.sh` output | L1 + L0 pass (invite.spec) |
| 4 invite join logged | L2 | `lune run tests/run stations` "a join with the invite tag logs JoinedFromInvite" | `scripts/check.sh` output | L2 pass (stations, via StationService.noteJoin) |
| 5 offered only after two-human finished match | L2 | `stations.scenario` pair results case | `scripts/check.sh` output | L2 pass; seatrules.spec offer table |
| 6 both yes: same seats, new match | L2 + L5 | `stations.scenario`; L5 by hand, Studio Test tab, Local Server 2 players, Checkers and TowerStack | `reports/<date>-play-with-friends/l5-two-player.md` | L2 pass; L5 todo |
| 7 waiting and partner-ready states | L2 + L4 | `stations.scenario`; gate shots on 3 devices | `reports/<date>-play-with-friends/states/` | L2 pass; L4 gate shots todo |
| 8 every end path falls back to Done | L2 | `stations.scenario` one case per path | `scripts/check.sh` output | L2 pass (no, walk away, sit elsewhere, third player, window, leave) |
| 9 no one seated without yes | L2 | `stations.scenario`; `seatrules.spec` `playTogetherAllowed` table | `scripts/check.sh` output | L2 pass; seatrules.spec pass |
| 10 bad remote calls ignored (Risk high) | L2 | `stations.scenario` "PlayTogether rejects non-boolean, stranger, flood" | `scripts/check.sh` output | L2 pass |
| 11 rematch pays at `recordPair` rate (Risk high) | L2 | `stations.scenario` via `DataService` | `scripts/check.sh` output | L2 pass (13, 13, 13, 6) |
| 12 phone landscape, centred | L4 | `scripts/studio/measure-ui.luau` on the card, 3 devices; `resultsinvite.spec` numbers | `reports/<date>-play-with-friends/measure-ui.json` | resultsinvite.spec pass; measure-ui todo |
Risk high adds Opus code review plus `roblox-dev:roblox-reviewer`, a re-review and a re-run of L1/L2 after fixes. L5 runs by hand (automated L5 not built). Compare Studio hashes with git before L3 to L5.

## Hand-off
- Done: server vote (`PlayTogether`), `SeatRules.playTogetherOffered` and `playTogetherAllowed`, `InviteRules`, `Invite.luau`, the Results row (Play again together, Waiting, partner ready, Done fall back, Invite), `GameLayout.results` rows. Notes: `docs/reviews/play-with-friends-build.md`.
- Unverified: the real invite prompt (criterion 1), gate shots and `measure-ui` on 3 devices (criteria 7 and 12), L5 two-player run, the face headshot and the sounds.
- Files held: none after the commit.
- Next session needs: this pack, `docs/ui/play-with-friends.md`, `.html`
- Outstanding items: L4 invite prompt check in a published test; L4 gate shots and measure-ui; L5 two-player run (Checkers, TowerStack); design.md lines (pack section "Proposed docs/design.md changes"); invite section in a review-policy file.

## Verdict
Needs decisions (3 small ones), otherwise ready.
1. Risk is high: a new two-way remote `PlayTogether` touches seating and match start. It pays nothing new.
2. Play again together is a consent vote: either player can say no, nothing counts down, nobody is seated without a yes.
3. Invite gives no reward and uses Roblox's own prompt; the card can split into P8a Invite (client only, low risk) and P8b Play again together (high risk).

## Daniel to approve
- [ ] Risk high, Opus review and re-review (recommended).
- [ ] Split into P8a Invite and P8b Play again together if the build is long (recommended).
- [ ] Vote window 12 s (spec Q1; recommended over the aura rematch 8 s).
- [ ] Invite on results only, not in the HUD (spec Q2; recommended).
- [ ] Three-word label "Play again together" (breaks the one-word button rule; fallback "Play again" plus the face chip).
- [ ] Mountain Racers practice "Again" is out of scope: a separate small card (audit UI finding 11).

## Conflicts for Daniel
- Whether the 8 s auto-close timer pauses while the Roblox invite prompt is open: ui-designer asks; verify `SocialService.GameInvitePromptClosed` first. Not settled.
- Without the `Config.PlayTogether` cap an absent partner holds the card for ever: the spec adds `Seconds = 12`, so this is resolved by the spec.
- Invite shifts the solo Again/Leave row 68 px left when shown: accepted by the ui-designer; reviewer checks it.

## Card spec (game-designer; condensed by the pipeline, decisions and criteria kept)
Summary: results get an Invite button (Roblox prompt) and, after a two-human match, "Play again together". Mechanic: tap invite; consent vote. Aesthetic: fellowship. Relatedness strong, autonomy OK.
Trend: "Co-play invitations" (`docs/trends.md` line 65), "design for no chat".
Decisions: D1 scope: Checkers, Mancala, FourInRow, SpellVolley, BrickBuddies, BottleSplash, TowerStack, SnackTray with two humans; not after forfeit, partner-left, bots, Mountain Racers, aura battle (own `MogRematchVote`). D2 Invite on every results card, lowest priority. D3 Invite policy: tap only, `CanSendGameInviteAsync` in pcall cached `CheckCacheSeconds`, `LaunchData` fixed tag, no custom message, no reward, cooldown. D4 vote rules and end paths. D5 same seat index, no seat hold. D6 server checks both before seating either; on failure stand the other up and both fall back to Done. D7 reuse `MogTimeline.newRematchVote`; new pure `SeatRules.playTogetherAllowed`. D8 card holds while a vote is open, then 8 s auto-close. D9 remote `PlayTogether`: client to server `(yes: boolean)`, server to client `{ state = "partnerReady"|"waiting"|"start"|"ended" }`; ignores non-boolean, no open vote, over `MaxVotes`. D10 economy unchanged (`TicketService.recordPair`). D11 design.md proposals below.
Verified code facts: `msg.replay` true only for six solo pooled games; `lastSolo` only when `seatCount(station) == 1`; `Config.Hud.ResultsSeconds = 8`; no `SocialService` code in `src/`.
Config: `Config.PlayTogether = { Enabled = true, Seconds = 12, MaxDistance = 12, MaxVotes = 4 }`; `Config.Invite = { Enabled = true, CooldownSeconds = 10, CheckCacheSeconds = 300, LaunchData = "results" }`. Analytics: `PlayTogether` (accepted/declined/timeout/taken/left), `JoinedFromInvite`.
Metrics: accept rate (under 15 percent: unclear or too short; timeout over 60 percent: same), matches per pair sitting, invite joins per 1,000 sessions, decline share after a loss (do not add pressure).
Ethics check: all seven items pass (no countdown, no "friend waiting", diminishing returns kept, no shop link, no reward for invites, Roblox prompt applies age rules).

## UI brief
One row on the results card, no added height on landscape. Coral "Play again together" (240x48) with partner face chip, swaps to violet "Waiting for Sam"; Invite last, smallest (120x48), drawn icon plus short label; portrait adds an Invite row (card 396 high). No countdown, no urgency colour. Quality score 4 or 5 on all lines. Paths: `docs/ui/play-with-friends.md`, `docs/ui/play-with-friends.html` (11 frames; not yet rendered or looked at; render before approval).

## Economy check
No economy change. A rematch pays through the existing diminishing returns; L2 row 11 proves it.

## Proposed docs/design.md changes
Pillar 1: add "Results offer Play again together (both players vote yes) and Invite (the Roblox prompt, no reward for inviting)." UI/UX: add "The results card holds while a pair vote is open." Policy: add an invite section to `docs/review-policy-*.md`.

## Trello description (paste-ready)
Play with friends (R-0082). Results card gets Invite (Roblox prompt, no reward, no pressure) and, after a two-human match, Play again together (consent vote, same seats, 12 s window). Risk high: new remote PlayTogether, StationService, SeatRules.
Criteria: invite opens prompt; both can choose Play again together; no one seated without a yes; fits 750x381.
Pack: `docs/cards/play-with-friends.md`. UI: `docs/ui/play-with-friends.md`, `.html`. Shared: Config.luau, Net.luau.

## Decisions 2026-12-02

PO: the results panel waits while the invite prompt is open; label "Play again together" kept (clear purpose over one word); no reward for an invite.
