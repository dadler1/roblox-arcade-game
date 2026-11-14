# Card pack: Aura battle moves loadout (R-0046 slice A)
Slug: aura-moves-loadout · Trends brief: current (review by 2026-12-31) · Date: 2026-11-13
Requirements: R-0046
Lane: UI + Standard (strictest: Risk high) · Product lane: game-design · Risk: high

Risk is high: the card adds `ProfileSchema` fields, two `Net` remotes (`MoveEquip`, `MoveClaim`), a server-rolled random draw and a hook in `MogService`. The build is NOT dispatched until R-0043 gate G (the aura wave edits `MogService`, `AuraLedger` and `AuraService` until then).

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0046 | "Players collect meme-inspired battle moves, build custom movesets, battle AI or real players, earn rewards, increase their competitive rank, and unlock increasingly rare moves." (Brandon, Trello 196; scope decided by Daniel in chat 2026-11-13: moves layer on the Timing Clash; reuse tickets and the aura titles; rename about 8 names; slice A only, after the aura wave) | Eight criteria, numbered here C1 to C8 in the ledger order (`docs/product/ledger.json`, id R-0046): |
| R-0046 C1 | Moves are data in one registry (id, name, rarity Common to Mythic, type, description, animation or emote link); adding a move needs no combat code change | a spec on every field of every move, the rarity table and the name rules |
| R-0046 C2 | A player owns many moves and equips 3; the loadout changes only between battles, never during one; a duplicate raises a display-only mastery counter; owned and equipped moves are saved in the profile and validated on the server | L2 scenario (equip, swap, swap mid-battle refused, duplicate); ProfileSchema spec; code-reviewer on Opus |
| R-0046 C3 | First-time starter rolls: 3 (Config, 2 to 4), Common and Uncommon only, claimable once per player | L2 scenario that claims twice and a forged client claim; spec on the pool |
| R-0046 C4 | The Timing Clash stays the battle core: a move changes what the real avatar performs at the clash's fixed beats; any score effect is small, capped and off until the policy re-review clears it; NPC skill levels are unchanged | clash scenarios identical with the flag off; a sim that moves do not change any round result; rehearsal mog_beats step |
| R-0046 C5 | The loadout screen, roll screen and the results line for the move used are light overlays in the window-family style, on phone landscape 750x381 first and equally good on 401x778, 1375x1032 and 1032x1375 | mockup judged with judge v2 on real captures; Studio audit on 4 devices; ui-reviewer |
| R-0046 C6 | About 8 sample move names (real person, brand mascot, game or film reference, Lobotomy and appearance-ridicule) are replaced by originals; the final list passes a policy pass | the move list in the pack; name check in the moves spec; policy review note |
| R-0046 C7 | Slice A adds no new currency and no ranked ladder; rolls that cost tickets are not in this slice | code-reviewer: no new currency, no addTickets call from the roll path; economy-analyst sign-off |
| R-0046 C8 | The build starts only after R-0043 gate G and runs serially; phases that change ProfileSchema or a remote get an Opus review and a re-review | docs/product/progress.md ordering; review reports |

## Preferences and lessons applied
Pasted from `docs/product/preferences/` (Brief slices). The long "Arcade game UI is retro" bullet of ui.md applies to arcade games only and is replaced for the battle by the next bullet; its full text is in `ui.md`.

**ui**
- The bar is the top Roblox games, not our own mockup. Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. An icon-only dark disc fails. Decide per control: labelled button, icon with a persistent word, or world object. Build against `docs/ui/references/README.md` and name the patterns used.
- Centred, spaced, fun. Measure the AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code (`DrawnIcons`), never emoji or text glyphs. Keep the dark neon panels, put saturated colour in the blocks inside.
- Phone landscape first. 750x381 (323 px usable) is the binding layout; also measure 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- The aura battle is a world scene, not an arcade screen (Daniel, 2026-11-12). It shows the real player models (their hats, back items, pets and emotes) in the venue with the camera panning around them as the Mog cutscene does today: the battle is where players show their cosmetics off. No drawn or cartoon stand-in figures, no cabinet bezel, no console that fills the bottom of the screen. The UI is a light overlay on the live 3D view (Leave, Report, round score, the stop control) in the window-family sticker style, translucent where it can be, and every state is judged on a capture of the real scene. The retro arcade rule applies to arcade games only.
- Built in code with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- Visual gate: `ui-reviewer` with the contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED, never skipped.
- Lessons that apply: 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-04 balance readout and stacked buttons, tooltips, tick as sticker, plate hierarchy, door labels, Style menu rail, games share one art system, battle screen one decision per state; 2026-11-02 overlap audit on every state, negative-space pass, plus button beside every ticket count, frame contrasts with its fill.

**game-design**
- Originality and brands. Games are original: no recreation of a specific existing game, no real brand names. The audience is young (13 to 15 and younger): run the ethics check for any reward, random or paid element; read `docs/review-policy-aura.md`, `docs/review-policy-odds.md` and `docs/review-policy-mog.md` before touching battles or wheels.
- Naming. Player-facing text says Aura, the game is "The Aura Arcade". Internal ids keep old names so saved data and remotes work (`mog`, Bagel Tennis is `SpellVolley`).
- Fun is checked by a child's eye. Streak, combo and near-miss displays only where they suit the game (Daniel, 2026-11-04); every scoring event still gets feedback. Objectives are clear in five seconds without reading; each game has a distinct hero visual.
- The arena is empty unless a tournament runs; casual battles happen in a private arena; people can watch tournaments, not private battles.
- A battle screen shows one decision at a time with an obvious clock and who is winning.
- Small removals use a config switch so the item can return in one line.
- Daniel decides policy and design-direction questions in the chat (options, recommendation first), and the answer is recorded in the pack. A ticked box or silence is not approval.
- Spec, then plan: the spec has Player goal and MDA, acceptance criteria, a Test plan and the trend it follows; it says which `docs/design.md` lines change.

**economy**
- Everything that changes tickets goes through `DataService.addTickets`; payout math lives in `PayoutRules` and `TicketService`; every tunable number lives in `Config`. The server is the authority; clients send inputs only.
- Risk high (Opus on the code review plus `roblox-dev:roblox-reviewer`, and a re-review): `DataService`, `ShopService`, `ProcessReceipt`, `ProfileSchema`, remotes, payout paths, Robux products.
- `economy-analyst` runs before and after any change to payouts, caps, boosts, wheels, refunds, prices and products; the report lands in `docs/reviews/<slug>-economy.md`.
- Wheels show what can be won: real prizes, rarities and odds visible; paid random items follow Roblox's rules (odds disclosure) and the ethics check for a young audience. Read `docs/review-policy-odds.md`.
- No pay-to-win pressure; rewards motivate through goals and variety, not guilt, streak loss or fake urgency.

Lessons (by date and quote): 2026-11-12 "it should still show the real player models and have the camera panning around them like before - its an opportunity for players to use their cosmetics and show them off" (moves are performed by the real avatar, no panel in the world scene); 2026-11-02 "Ask for approvals in the chat"; 2026-11-01 "this doesn't look like a professional Roblox game" (top-games bar); 2026-11-02 a wheel must show its prizes and odds (the roll shows every move and its odds before the claim); 2026-11-04 labels say what they do, Style menu vertical list, one decision per state.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-13 (mockup not yet rendered or audited: see Conflicts) |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-13 in chat: DM1 own registry with 3 beat slots (Entrance, Round, Finisher); DM2 no score effect, flag off; DM3 Rare to Mythic hidden until slice B; DM4 ten renames; DM5 one starter roll per beat; DM6 max 3 starter rolls (ledger criterion reworded); DM7 Mythic Magenta; DM8 keep the Free tag; DM9 keep the Moves | Sets switch; DM10 policy pass on the final names. Design approved; his look at the mockup and the design.md edits still open; the reply to Brandon is his |
| Built (commit hash) | [ ] (M1 to M5, one at a time, after R-0043 gate G) |
| Code review (docs/reviews/aura-moves-loadout-code.md; Opus for M2 and M3) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (docs/reviews/aura-moves-loadout-ui.md) | [ ] |
| Economy checked (docs/reviews/aura-moves-loadout-economy.md: design check done, PASS WITH NOTES; re-run after build) | [ ] |
| Policy pass: names, free roll, effects flag signed in docs/review-policy-aura.md before `Config.Moves.Enabled = true` | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
Order matters: the aura wave (R-0043 P4 to P8) edits `MogService`, `AuraLedger`, `AuraService`, `Mog.luau`, `MogCutscene.luau`, `ClashShowcase` and `Config.luau` until gate G. Phases run serially after it.

| Phase | Files | Wave files touched? | Review |
|---|---|---|---|
| Hook now (not a phase) | Ask the P4 builder to key `ClashShowcase.effectFor(kind, rarity, beat, id?)` with an empty `ById` table | P4 (not yet started) | none |
| M1 Registry and rules | new `src/shared/BattleMoves.luau`; `Config.luau` (`Config.Moves`); new `tests/specs/battlemoves.spec.luau` | `Config.luau` shared only | Sonnet; can start right after gate G |
| M2 Profile, remotes, service | `ProfileSchema.luau`; `DataService.luau` (push 3 fields); `Net.luau` (`MoveEquip`, `MoveClaim`); new `src/server/MoveService.luau` (reads `MogService.matchOf` only); `Main.server.luau`; `DevCommands.luau`; `profileschema.spec`; new `tests/scenarios/moves.scenario.luau` | no (MogService read-only) | Opus build and review, re-review |
| M3 Battle hook | `MogService.luau` (loadout snapshot at match start, `animationOf`, start message, `MogShow`); `Regulars.luau`; `ClashShowcase.luau` (Move rows); specs `regulars`, `clashshowcase`, `clashrules`; `clash.scenario`, `mog.scenario` | `MogService` only, never `AuraService` or `AuraLedger`; after P8 | Opus review, re-review |
| M4 Client | `src/client/Mog.luau` (Battle gear Moves section; changes P6's 4 flourish slots to 3); new `src/client/MoveReveal.luau`; new `MovesLayout` module and `moveslayout.spec` (from the UI brief); `MogCutscene.luau` (plaques); result strip; `Icons.luau`; `VenuePalette` use | `Mog.luau`, `MogCutscene.luau` | Sonnet; ui-reviewer, L4 |
| M5 Art and switch-on | 9 starter animations (Claude-made, group-owned); animation ids in `BattleMoves`; `tests/adapters/rehearsal.luau` (`mog_beats` move ids); signed section in `docs/review-policy-aura.md`; `docs/review-policy-odds.md` (free starter roll row); `Config.Moves.Enabled = true` | `rehearsal.luau` | playtester, rehearsal |

Shared files named: `Config.luau`, `Net.luau`, `Icons.luau`, spec files. `docs/design.md` edits after approval (below). No Studio is needed to design; Studio stretches only in M4 and M5.

## Acceptance criteria
Tags: source of the criterion; the C number is the R-0046 row above. Full wording is in `docs/cards/aura-moves-loadout-spec.md` (AC1 to AC25), the UI list in `docs/ui/aura-moves-loadout.md` and the economy edits in `docs/reviews/aura-moves-loadout-economy.md`.
- [ ] AC1 [spec, C1] `BattleMoves` holds 16 registry moves and 3 catalog links; every field present; descriptions at most 60 characters.
- [ ] AC2 [spec, C1] Ids unique, PascalCase, frozen list fails on rename or removal; none is `Aura`, `Disrespect`, `Goofy`, `Signature`; exactly one Mythic.
- [ ] AC3 [spec, C1] Adding a move is data only: a source scan fails if `MogService`, `ClashRules`, `AuraRules`, `AuraService`, `AuraLedger` or `RegularRules` names a move id or rarity.
- [ ] AC4 [spec, C2] `MoveEquip` accepts only a known beat and an owned move of that beat; nil empties; bad input changes nothing.
- [ ] AC5 [spec, C2] Equip refused while in a match; the match plays the loadout snapshot taken at the start.
- [ ] AC6 [spec, C2] A duplicate raises mastery (copies minus 1, cap 99); nothing reads it.
- [ ] AC7 [spec, C2] `moveOwned`, `moveLoadout`, `moveStarter` additive; `ProfileSchema.VERSION` stays 2; `mogSlots` unchanged.
- [ ] AC8 [spec, C2] One-time seed from `mogSlots` (Round from the first filled flourish slot, Finisher from `Signature`), only while `migrated` is false.
- [ ] AC9 [spec, C3] A claim rolls `StarterRolls` distinct Common/Uncommon moves from a per-account seed; same user id, same roll.
- [ ] AC10 [spec, C3] Second claim, forged arguments, claim before load and claim while `Enabled` is false grant nothing.
- [ ] AC11 [spec, C3] Rolled moves fill only empty slots of their beat.
- [ ] AC12 [spec+ui, C3, C5] `starterOdds(beat)` lists every possible move with its percent from the same Config the roll uses (each beat sums to 100); the reveal shows them before Claim can be pressed.
- [ ] AC13 [spec, C4] Over 1,000 seeded clashes, moves on or off change no `off`, round, result or aura amount; NPC `stopPlan` identical.
- [ ] AC14 [spec, C4] `EffectsLive = false`, `EffectCap = 0` (never above 0.05); a spec fails if `EffectsLive` is true without a signed "Battle moves" section.
- [ ] AC15 [spec, C4] Each move plays only in its own beat and within the fixed length; empty slot plays the free default; nothing during the sweep; rehearsal sees the move ids at the three beats.
- [ ] AC16 [spec, C4] Every regular has a loadout of moves a player can own; skill levels unchanged.
- [ ] AC17 [ui, C5] Moves loadout: three beat lanes, vertical collection, one tap to equip, no sideways scroll, on 750x381, 401x778, 1375x1032, 1032x1375; targets at least 44 px, text at least 16 px.
- [ ] AC17a [ui, C5] Tile 64 px; three lanes fit 208 px on 750x381 with no scroll; panel at most 690x284 and centred within 1 px (`moveslayout.spec`).
- [ ] AC17b [ui, C5] Rarity readable from shape and word, not colour alone (six distinct gems); Uncommon Lime and Mythic Magenta from `VenuePalette`; mastery star-and-number badge; empty slot shows the Free move lit; locked state dims tiles and plays `Denied`.
- [ ] AC18 [ui, C5] Starter reveal is one 1.8 s moment filling three slots; face-down cards show no rarity (no near-miss); no re-roll; reduced motion shows the final still frame.
- [ ] AC19 [ui, C5] World plaque (52 px, name and rarity) at the entrance, round-win and finisher beats with no panel; the match result shows both players' moves; no rarity comparison.
- [ ] AC19a [ui, C5] Battle door shows a static "!" while unclaimed (no sound, pulse or toast); every surface answers within 0.1 s; X on Battle gear 44 px.
- [ ] AC20 [ui, C5] Mockup passes `run.mjs` with no FAIL and judge v2; the build matches the mockup render per device (ui-reviewer).
- [ ] AC21 [spec, C6] A name scan fails on blocked terms (real people and streamers, brands and mascots, game and film titles, medical terms, appearance terms).
- [ ] AC22 [spec, C4, C6] Signed "Battle moves" section in `docs/review-policy-aura.md` before `Config.Moves.Enabled = true`; a doc-scan case enforces it.
- [ ] AC23 [spec+economy, C7] No `addTickets` call, aura grant, product id or currency field in the claim or equip path. Strengthened by economy E1: an L2 profile-diff test with spies on `addTickets` and the aura grant, plus a negative field-name scan of about 10 server files (not three).
- [ ] AC24 [economy, C7] `economy-analyst` signs that slice A adds no source and no sink. Pass with notes; the sign-off is given once E1 to E4 are in the spec (see Conflicts C-E).
- [ ] AC25 [spec, C8] M1 to M5 run one at a time after gate G, M3 after P8; M2 and M3 get an Opus review and a re-review.
- [ ] E3 [economy, C2, C3] Set `claimed` before any yield in `MoveClaim`; test two claims in one tick.
- [ ] E5 [economy, C4] Crowd variety reads `moveLoadout` only; the "highest worn rarity" crowd colour uses `Config.Rarities` gear only, never the six-step move ladder; `MogSlot` handler becomes a no-op after M3.
- [ ] E7 [economy, C2] No-op equip skips the push; push only the move fields; throttle keyed per player.
- [ ] E8 [economy, C4] AC13 is proven end to end (scenario with moves on versus off and a profile diff), not by `ClashRules` alone, which takes no move input.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1, AC2 registry fields, ids, one Mythic | L1 | `lune run tests/run battlemoves` | check output | todo |
| AC3 data only (source scan) | L1 | `battlemoves.spec` scan case | check output | todo |
| AC4 equip validation | L1 + L2 | `battlemoves.spec` (`validateEquip`); `tests/scenarios/moves.scenario.luau` | check output | todo |
| AC5 locked in battle, snapshot | L2 | `moves.scenario` (mid-match equip refused; profile edited mid-match, snapshot plays) | check output | todo |
| AC6 mastery display only | L1 + L2 | `battlemoves.spec` (`grant`); `moves.scenario` via dev grant | check output | todo |
| AC7 additive fields | L1 | `lune run tests/run profileschema` | check output | todo |
| AC8 one-time seed | L1 | `battlemoves.spec` (`seedFromMogSlots`), `profileschema` | check output | todo |
| AC9 roll rules, stable seed | L1 | `battlemoves.spec` (user ids 1..10,000: distinct, in pool, right beats, same twice) | check output | todo |
| AC10, E3 claim once; forged, early, disabled; two claims in one tick | L2 | `moves.scenario` | check output | todo |
| AC11 auto-equip empty slots only | L2 | `moves.scenario` | check output | todo |
| AC12 odds shown, from Config | L1 + L4 | `battlemoves.spec` (`starterOdds` sums; frequencies over 100,000 seeds within 1 point); `measure-ui.luau` on the reveal | check output; `reports/2026-11-xx-aura-moves-loadout/` | todo |
| AC13, E8 moves never change results | L1 + L2 | `clashrules` outfit-and-move fuzz (1,000 seeds); `clash.scenario` moves on vs off with a profile diff | check output | todo |
| AC14 effects flag gated | L1 | `battlemoves.spec` doc-scan case | check output | todo |
| AC15 beats and lengths | L1 + L3 | `clashshowcase.spec` (Move rows fit beats); `studio-rehearsal` `mog_beats` with move ids; a card that changes a battle scene adds L3 | rehearsal report | todo |
| AC16 regulars' loadouts | L1 | `regulars.spec` | check output | todo |
| AC17, AC17a, AC17b loadout on 4 devices | L4 | `moveslayout.spec`; `scripts/studio/measure-ui.luau` and `overlap-audit.luau` per state on 750x381, 401x778, 1375x1032, 1032x1375 | `reports/2026-11-xx-aura-moves-loadout/` | todo |
| AC18 reveal, no near-miss, reduced motion | L4 | reveal frames on 4 devices; reviewer rubric | `docs/reviews/aura-moves-loadout-ui.md` | todo |
| AC19, AC19a plaque, result, door badge | L3 + L4 | rehearsal capture of each beat; result frame; door state frames | rehearsal report; ui review | todo |
| AC20 mockup and build vs mockup | L4 | `node scripts/mockjudge/run.mjs docs/ui/aura-moves-loadout.html`, judge v2; ui-reviewer compare | `docs/reviews/aura-moves-loadout-ui.md` | todo |
| AC21 name scan | L1 | `battlemoves.spec` blocklist case | check output | todo |
| AC22 policy section before Enabled | L1 | `battlemoves.spec` doc-scan case | check output; `docs/review-policy-aura.md` | todo |
| AC23 no currency, no ticket path | L1 + L2 | `battlemoves.spec` negative field-name scan (about 10 server files); `moves.scenario` profile diff with spies on `addTickets` and the aura grant | check output | todo |
| AC24 economy sign-off, re-run after build | economy | economy simulator (`tests/lib/economy.luau`, `economy.spec`) re-run after M3; economy-analyst note | `docs/reviews/aura-moves-loadout-economy.md` | todo |
| E5, E7 crowd and equip details | L1 + L2 | `clashshowcase.spec`, `moves.scenario` | check output | todo |
| AC25 order and Opus reviews | process | `docs/product/progress.md`; review files | `docs/reviews/aura-moves-loadout-code.md` | todo |
| Re-run after fixes (Risk high) | all | full `scripts/check.sh` and L2 | `docs/reviews/aura-moves-loadout-code.md` (re-review) | todo |

## Hand-off
Filled by the builder before it ends (see `docs/product/ticket-template.md`).
- Done:
- Unverified:
- Files held:
- Next session needs:
- Outstanding items:

## Verdict
Needs decisions: the spec, UI brief and economy check agree on names and numbers, and economy found no source, sink or pay-to-win path (pass with notes); six decisions are Daniel's before the build is briefed.
1. **A move is its own registry, not a catalog emote** (DM1): 16 original moves plus 3 linked catalog emotes, loadout of three beat slots (Entrance, Round win, Finisher). This changes R-0043 P6's Battle gear panel from four flourish slots to three; P6 is not built yet.
2. **Moves change nothing about who wins**: no score effect, `EffectsLive = false`, `EffectCap = 0`. Rarity is only a look. Starter rolls are free, three, Common and Uncommon, odds shown, and the economy check confirms no ticket or aura source and no new currency.
3. **Ten names were replaced, not eight**, and the UI mockup has never been rendered (no browser was available), so it is a design, not a judged frame.

## Daniel to approve
- [ ] DM1 Model (recommend A): own registry plus catalog emote links, three beat slots; B moves are catalog emotes (breaks the 4-step wheel odds); C two loadouts.
- [ ] DM2 Score effect (recommend A): none in slice A, flag at 0; B celebration-only; C any effect on a stop or round is rejected (pay-to-win).
- [ ] DM3 Rare to Mythic moves (recommend A): hidden until slice B gives them a source; B shows silhouettes.
- [ ] DM4 Names (recommend yes): also rename Default Dance and Fanum Tax (10 renames); Sigma Stare stays, flagged for the policy pass.
- [ ] DM5 Starter roll shape (recommend A): one roll per beat, a full loadout on day one; B three fully random draws with duplicates.
- [ ] DM6 Starter rolls maximum (recommend 3): the ledger says "Config 2 to 4"; economy says drop the optional 4th "Any" roll because its odds cannot be shown by AC12. Set `StarterRollsMax = 3` and remove "Any" from `StarterBeatOrder`.
- [ ] DM7 Mythic colour (recommend Magenta from `VenuePalette`; fallback pink): Magenta also marks "them" on the result card.
- [ ] DM8 The tilted "Free" tag on Claim (recommend keep: it is not a price): or delete it.
- [ ] DM9 Moves | Sets switch in Battle gear (recommend keep): the Style-menu vertical rail does not fit a 208 px high panel.
- [ ] DM10 Policy pass: names and the free-roll row go into `docs/review-policy-aura.md` and `docs/review-policy-odds.md` before `Enabled`; confirm.
- [ ] Approve the `docs/design.md` edits below (made at build start).
- [ ] Reply to Brandon is Daniel's call (not sent).

## Conflicts for Daniel
Everything unresolved, recommendation first. None blocks the design.
- **C-A (spec vs ledger)**: ledger C3 says starter rolls "3 (Config, 2 to 4)"; economy (E4) wants a max of 3. Recommend 3 (DM6). Changing the ledger wording is the PO's job after your answer.
- **C-B (spec vs R-0043)**: DM1 changes P6's Battle gear panel (4 slots to 3: Round 1, 2, 3 collapse to one Round move that plays on every round won). Recommend A. The wave's P4 builder also needs the `ClashShowcase.effectFor(kind, rarity, beat, id?)` hook, which the PO asked for already.
- **C-C (UI vs lesson)**: UI used a Moves | Sets switch, not the 2026-11-04 vertical rail (panel only 208 px high). Recommend keep (DM9).
- **C-D (UI mockup unaudited)**: `docs/ui/aura-moves-loadout.html` was written without a browser: 28 `data-frame` frames over real captures, JS reviewed by reading only. Next step, before you approve visuals: `node scripts/mockjudge/run.mjs docs/ui/aura-moves-loadout.html`, fix every FAIL, run the judge, as for the overlay. The design review lens and `frontend-design` were not applied to a render. No Studio capture was used.
- **C-E (economy edits pending in the spec)**: economy asks for nine edits (E1 to E9, wording in `docs/reviews/aura-moves-loadout-economy.md`). This pack carries E1 (AC23), E3, E5, E7, E8 and E4 (as DM6) in its criteria; the spec file `aura-moves-loadout-spec.md` still reads the older way (AC23 scans three files; Any roll; no E3, E5, E7, E8). The builder follows this pack. E2, E6 (add a "free starter roll" row to the odds policy) and E9 are cleanups in the economy file; the seed salt in shared Config is public-knowledge and must not be reused for slice B rolls.
- **C-F (design.md vs workflow)**: UI note that the "locked in battle" state is reachable only between accept and battle start (client closes the menu on start). Designed anyway as the spec asks.
- **Quality lessons applied**: top-Roblox-games bar (2026-11-01), approvals in chat (2026-11-02), wheel shows prizes and odds (the roll), real-avatar world scene (2026-11-12), labels and one decision per state (2026-11-04).

## Card spec
Verbatim and complete in `docs/cards/aura-moves-loadout-spec.md` (game-designer, 2026-11-13). Key content: section 1 beat map (Entrance 1.4 s, Round 1.5 s, Finisher the clash beat; free defaults when empty); section 2 `BattleMoves` registry (`Move = { id, name, rarity, beat, type, description, animationId, source, catalogId? }`, six-step ladder `Config.Moves.Rarities` separate from `Config.Rarities`, rarity is presentation only, `ClashShowcase` seam); section 3 score effect off; section 4 starter rolls; section 5 fields `moveOwned`, `moveLoadout`, `moveStarter` and remotes `MoveEquip` (0.25 s throttle, refused during a match, snapshot at match start) and `MoveClaim` (2 s throttle); section 6 screens; section 7 move list; section 8 parked slices; section 9 decisions and design.md edits.

**Starter moves (16 plus 3 catalog links; rarity, beat):** Sigma Stare (C, Entrance, slang flagged for the policy pass), Starter Shuffle (C, Entrance), Spotlight Glide (U, Entrance), Rubber Chicken Rodeo (R, Entrance), Ticket Storm (E, Entrance), Brain Freeze (C, Round), Snack Tax (C, Round), Double Take (U, Round), Milkshake Wobble (R, Round), Thunder Stomp (E, Round), Cosmic Calm (Mythic, Round), Hype Overload (C, Finisher), Name in Lights (U, Finisher), Slow-Mo Turn (U, Finisher), Encore Bow (R, Finisher), Crown Catch (Legendary, Finisher); linked: Big Wave, Victory Spin, Arcade Champion.

**Brandon's samples replaced (10):** Kai Cenat Rage to Hype Overload; Quandale Dingle to Name in Lights; Grimace Shake to Milkshake Wobble; Chicken Jockey to Rubber Chicken Rodeo; Balkan Rage to Thunder Stomp; Lobotomy Technique to Brain Freeze; Looksmaxxing to Spotlight Glide; Negative Canthal Tilt to Slow-Mo Turn; Default Dance to Starter Shuffle (DM4); Fanum Tax to Snack Tax (DM4). Kept: Sigma Stare.

**Starter odds (3 rolls):** Entrance 35/35/30, Round 35/35/30, Finisher 70/15/15; P(three Common) 34.3 percent.

**Parked, not designed (each its own requirement later):** slice B progression (XP, how Rare to Mythic are earned, ranks reconciled with the 10-rung titles, uses for mastery; economy look-ahead has 10 constraints), slice C Crowd Favor, combos and counters, slice D matchmaking, leaderboards, events. AI "from your moves" stays as skill level from P3.

## UI brief
Written by ui-designer: `docs/ui/aura-moves-loadout.md` and `docs/ui/aura-moves-loadout.html` (28 data-frame frames over the real captures in `docs/ui/references/aura-battle/`; not rendered or audited, see C-D). Design: three beat lanes (Entrance, Round win, Finisher) in Battle gear, each a slot head plus tiles, one lit tile and a Free move tile; gems whose points rise with rarity so colour is never the only signal; starter offer with three odds columns before a Claim button, then a 1.8 s flip reveal with no rarity shown face down; world plaque 52 px at the beats; result with two cards of the moves used; Battle door "!" badge. Quality score by line 1 to 10: 4, 4, 4, 4, 5, 4, 4, 4, 4, 4 (line 4 scored on construction only). Text load 14 words on the loadout, 17 locked, budget 20. New module proposed: `MovesLayout` with `moveslayout.spec`.

## Economy check
`docs/reviews/aura-moves-loadout-economy.md`: PASS WITH NOTES. Simulator ran (287 checks, 0 failed) and slice A touches none of its inputs, so tickets per day and spin times are unchanged. No ticket or aura source or sink; no new currency; the claim path touches only `moveOwned`, `moveLoadout`, `moveStarter`; mastery cannot move in live play (starter rolls never duplicate; the only duplicate source is the Studio-only dev grant). Catalog emote links are outcome-neutral and the crowd-variety effect moves in the fair direction. Starter odds verified (35/35/30, 35/35/30, 70/15/15). Recommended Config values: as spec table, with `StarterRollsMax = 3`. Blocking: none; AC23 is Major as written and is strengthened above.

## Proposed docs/design.md changes
Not made; applied at build start after approval.
- Line 110 (Loop): after "...crowd reaction;" add "Each player equips three battle moves (entrance, round win, finisher), performed by their avatar at those fixed beats; moves have six rarities as a look only and never change a stop, a round or aura."
- Line 113 (Mog flow): replace "Equipped emotes are saved in `profile.mogSlots` (emotes only; move slots take their own family)" with "The battle loadout is saved in `profile.moveLoadout` (three beat slots; registry moves from `BattleMoves` and linked catalog emotes); `profile.mogSlots` is kept but no longer read for the clash."
- New bullet after line 113: "Battle moves (R-0046 slice A): a collection separate from the wheel catalog: never a wheel prize, never sold, never traded; new players claim three free starter moves once (Common and Uncommon, one per beat, odds shown); a duplicate adds a display-only mastery number."
- `docs/review-policy-aura.md`: new "Battle moves" section (names, free roll, effects flag); `docs/review-policy-odds.md`: a "free starter roll" row (economy E6).

## Trello description (paste-ready, under 15 lines)
Aura moves loadout (R-0046, slice A of card 196). Moves layer on the Timing Clash: 16 original moves plus 3 catalog emote links, six rarities as a look only, 3 equipped beat slots (Entrance, Round win, Finisher), 3 free starter rolls (Common and Uncommon, odds shown, once per player), display-only mastery on duplicates. No score effect, no new currency, no ticket or aura source.
Acceptance: moves never change a round or aura (1,000-seed test); equip locked during a battle; starter claim once and forged claims refused; names pass a policy scan; loadout, reveal and result on 4 devices.
Risk high (ProfileSchema, 2 remotes, MogService hook); Opus review and re-review; build only after R-0043 gate G, phases M1 to M5 in order.
Pack: docs/cards/aura-moves-loadout.md · spec: docs/cards/aura-moves-loadout-spec.md · UI: docs/ui/aura-moves-loadout.md and .html · economy: docs/reviews/aura-moves-loadout-economy.md
