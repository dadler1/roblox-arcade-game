# Card pack: Live telemetry (anonymous device, performance and replay numbers from real players)
Slug: live-telemetry · Trends brief: current (review by 2026-12-31) · Date: 2026-11-14
Requirements: none yet (process request from Daniel 2026-11-14, ledger entry to be added by the PO)
Lane: Risk high (Standard + Tech) · Product lane: process · Risk: high (Phase 2 adds one new remote, `TelemetryReport`; Phase 1 alone would be normal)

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| none yet | "close the playtesting gap for real devices and real players: the Studio MCP drives one local client, so we cannot see real phone performance, touch problems or real player behaviour." (2026-11-14) | see Acceptance criteria; the PO adds the ledger id |

## Preferences and lessons applied
Brief slice (docs/product/preferences/process.md): Daniel is asked in chat with options and a recommendation first; token cost matters (Sonnet, Opus only for Risk high, agents return at most 15 lines); one writer per file, claim before editing, commit with `commit-lock.py run`, stage by path; one Studio user at a time; close-out items become Backlog cards, Daniel's own tasks `Daniel: <task>`; done means verified by the verifier lane; a live bug starts with a Studio-versus-git sync check (`studio-hashes.luau`, `compare-hashes.py`, expect `0 differ`, then Rojo accept and publish).
Lessons: 2026-11-02 "Ask for approvals in the chat" (every decision below is put to Daniel in chat, then recorded here). 2026-11-14 live-bug sync check (rollout step 2 runs it before any live reading). No visual change, so the design-review lens does not apply.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-14 in chat: split P1 server-only first, then P2 sampled client report; P2 only after a policy re-review (ClientReports flag off until it passes, then 1 percent for a week, then 10 percent); no player opt-out toggle if the policy passes. How the numbers are read is open: Daniel asked whether to use Creator Hub dashboards or build our own (see the PO dashboard proposal). |
| Built (commit hash) | [x] P1 built 2026-11-23 by c2-batch (cards d698f5 and ae35dd, one commit: the log subject starts "Telemetry P1"). P2 (card 14d2cf) built 2026-11-23: the log subject starts "Telemetry P2". `ClientReports` stays false. |
| Code review (docs/reviews/live-telemetry-code.md; Opus plus re-review, Risk high) | [x] P1: docs/reviews/live-telemetry-p1-code.md (1 Major fixed, Minors fixed or listed there). P2: docs/reviews/telemetry-p2-code.md (2 Majors fixed: device report waits for a real screen size; dev command `telemetry` shows the drop counters). |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | n/a (no player-facing UI) |
| Economy checked, if Economy lane | n/a (no economy change; existing payout scenarios re-run with telemetry on) |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- New: `src/shared/TelemetryRules.luau` (pure: device class, bands, clamp, validate, sampling, run index), `src/server/Telemetry.luau` (receiver, sampling, SessionEnd, PerfPing), client collector (new module under `src/client/`, name to be checked with `git ls-files` first), `tests/specs/telemetryrules.spec.luau`, `tests/scenarios/telemetry.scenario.luau`, `docs/review-policy-telemetry.md` (policy review, before P2 is switched on).
- Shared, named explicitly: `src/shared/Config.luau` (new `Config.Telemetry`), `src/shared/Net.luau` (P2: `TelemetryReport` in `Net.Events`), `src/server/AnalyticsEvents.luau` (CUSTOM_EVENTS, FIELDS), `src/server/StationService.luau` (line ~520: `MatchStarted` field 2 run index; a read-only context getter), `src/server/MogService.luau` (read-only "in a battle" getter), `src/server/Main.server.luau` (start Telemetry), `src/client/Main.client.luau` (start collector), `tests/specs/analytics.spec.luau` (extend).
- Not touched: `DataService`, `ShopService`, `ProcessReceipt`, `ProfileSchema` (telemetry never reads or writes saved data; sampling uses the UserId only in memory).
- Proposed, not edited: `docs/design.md` (see below).

## Acceptance criteria
P1 = server only, no remote. P2 = sampled client report, one new remote.
- [ ] [spec] P1: with `Config.Telemetry.Enabled = false` no telemetry event is logged and the `Telemetry` player attribute is never set.
- [ ] [spec] P1: `MatchStarted` field 2 counts per game within a session: `run1`, `run2`, `run3plus`; another game starts at `run1`; a new session resets.
- [ ] [spec] P1: `SessionEnd` is logged once on leave (value minutes; DEV `unknown` without a device report; games bucket `g0` `g1` `g2to4` `g5plus`).
- [ ] [spec] P1: `PerfPing` is logged only for sampled players, at most once per `SampleSeconds`, with the server's own context (`lobby`, `mog` or the game type).
- [ ] [spec] P1: sampling is deterministic (`UserId % 100 < SamplePercent`), 1 percent selects 0.5 to 1.5 percent of 100,000 ids, and the id is never logged.
- [ ] [spec] P1 and P2: every telemetry field is one of its whitelisted words (no names, UserIds, item ids, chat or free text); event names stay at or under 100 and field combinations at or under 8,000 (checked in `analytics.spec`).
- [ ] [spec] P2: device class: 750x381 touch = phone, 1024x768 touch = tablet, keyboard = desktop, ten-foot = console; the server reclassifies from raw booleans and sizes and never trusts a class string.
- [ ] [spec] P2: the server drops and does not log: a report from an unsampled player, a second device report, a perf report sooner than `MinGapSeconds`, more than `MaxReportsPerSession`, more than `MaxKeys` keys, a nested table, NaN, infinity or a string value, `low > fps`, unknown keys. Drops are counted server-side (DevCommands `events`).
- [ ] [spec] P2: out-of-range numbers are clamped (fps 1 to 240, MB 50 to 16000, w and h 200 to 8000) and still logged.
- [ ] [spec] P2: an unsampled client never fires `TelemetryReport`; a sampled client fires at most once per `SampleSeconds`; collector cost is one Heartbeat counter and one memory read per window.
- [ ] [spec] P1 and P2: no ticket, payout, quest or match result changes with telemetry on (existing payout and match scenarios pass with `Enabled = true`).
- [ ] [spec] P2: the policy review `docs/review-policy-telemetry.md` is signed off by Daniel before `ClientReports` is switched on.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| Flag off logs nothing | L2 | `tests/scenarios/telemetry.scenario.luau` `flag_off` | `lune run tests/run telemetry` output | todo |
| Run index per game per session | L1, L2 | `telemetryrules.spec` `runIndex`; scenario `run_index` | check output | todo |
| SessionEnd once, right buckets | L2 | scenario `session_end` | check output | todo |
| PerfPing sampled and gapped | L2 | scenario `ping_gap` (fake clock, fake `GetNetworkPing`) | check output | todo |
| Deterministic 1 percent sample | L1 | `telemetryrules.spec` `sampled` | check output | todo |
| Whitelist, 100 names, 8,000 combos | L0, L1 | `scripts/check.sh`; `analytics.spec` (extended) | check output | todo |
| Device classification table | L1 | `telemetryrules.spec` (the device class block) | check output | built, passes |
| Drops bad, rate and size reports, drop counters | L1, L2 | `telemetryrules.spec` (validate block); `telemetryreport.scenario` (`junk`, `flood_and_cap`, `device`, `unsampled_and_device_only`, `flag_off`); dev command `telemetry` shows the counters | check output | built, passes |
| Clamps out-of-range values | L1, L2 | `telemetryrules.spec` (validate block); scenario `junk` | check output | built, passes |
| Client fires only when sampled, max once per interval | L4 | Studio playtest, `SamplePercent` 100 then 0; count fires (one Studio user, lock) | `reports/2026-11-14-live-telemetry/fires.json` | todo |
| Economy and matches unchanged | L2 | existing payout and match scenarios with `Enabled = true` | check output | todo |
| Risk high: receiver and remote safety | review | `code-reviewer` on Opus, then re-review after fixes | `docs/reviews/telemetry-p2-code.md` | done: 2 Majors fixed |
| Policy review signed off | review | `roblox-policy-compliance` | `docs/review-policy-telemetry.md` | todo |
| Live: events arrive, studio matches git | L6 | `compare-hashes.py` shows `0 differ`; Creator Hub custom events page shows the new names after about 24 h | Daniel screenshot or CSV, path in ledger | todo |

## Hand-off
- Done (P1): `TelemetryRules`, `Telemetry`, `Config.Telemetry` (all flags off), run index in `MatchStarted` field 2, `SessionEnd`, `PerfPing`, specs `telemetryrules.spec`, `telemetry.scenario`, `analytics.spec` (extended). The `Telemetry` player attribute is a P2 item.
- Unverified: (builder fills; the live arrival of events is verified only after publish and about 24 h)
- Files held: (builder fills)
- Next session needs: this pack; `src/server/Analytics.luau`, `src/server/AnalyticsEvents.luau`
- Outstanding items: (builder fills; expected: `Daniel: test Open Cloud Analytics Query API for custom events`, `Daniel: weekly CSV export if the API cannot`, zone-level fps card)

## Verdict
Needs decisions (3 questions below), then ready to build. Three things Daniel most needs to know:
1. Roblox's own Creator Hub dashboards (Analytics, Monitoring, Performance, Engagement, Retention) already show client frame rate, memory, crash rate, session time and retention by device type with zero code. Lean on those first; custom events add only per-game fps, per-game drop-off by device and the run number.
2. There is no generic client-to-server remote (the 32 events are all specific), so the client report needs one new remote and the card is Risk high; the server-only half needs none. Players see nothing and gameplay and economy do not change.
3. A machine read of custom events is not confirmed: the Open Cloud Analytics Query API (beta, `universe.analytics:read`) documents standard and performance metrics; custom events are not documented there. Until a human tests it, Daniel reads the dashboard or exports a CSV.

## Daniel to approve
Asked in chat with the recommendation first; answers recorded here.
- [ ] 1. Recommend: split into two cards. P1 server-only (run index, `SessionEnd`, `PerfPing`; no remote, Risk normal) ships first behind the flag; P2 client report (one new remote `TelemetryReport`, Risk high, Opus review) follows after P1 data proves the pipeline. Alternative: one Risk high card with both.
- [ ] 2. Recommend: no player-facing opt-out toggle (anonymous, aggregate, fixed-word, first-party Roblox pipeline, no HttpService, no free text; a toggle adds text to an already text-heavy game), conditional on the policy review passing. Alternative: a Settings toggle.
- [ ] 3. Recommend: rollout `Enabled = false`, then 1 percent for a week, P2 `ClientReports` only after the policy review, then 10 percent (perf stays at or under 25 percent, `DevicePercent` up to 100). Alternative: skip straight to 10 percent.
- [ ] 4. Recommend: add Backlog cards `Daniel: test the Open Cloud Analytics Query API with an API key for custom events` and, as the fallback, `Daniel: export the custom-events CSV weekly`.

## Conflicts for Daniel
Recommendation first: ship P1 now and P2 later (Decision 1). Daniel's brief asked for one telemetry design; the game-designer and this pack recommend two cards because P1 alone needs no remote and answers second-run rate, completion, session length and ping on every player. No disagreement between agents; ui-designer and economy-analyst were not run (no UI, no economy). One open fact is not a disagreement but an unknown: whether Open Cloud can read custom events (see Verdict 3).

## Card spec (game-designer, condensed from its report; its Decisions 1 to 10 are in Daniel to approve and above)
**Summary.** A few fixed-word `AnalyticsService` events through the existing `Analytics.custom` and its whitelist. P1: ping, session end, run number per game (server only). P2: one rate-limited client report from a server-chosen sample: frame rate, memory, device class, screen size.

**Where the numbers surface.**
- Creator Hub, Analytics, Monitoring, Performance: client frame rate, memory (absolute and percent of device) and crash rate by device type or OS. Engagement and Retention: session time and retention by platform. Charts lag up to 24 h.
- Creator Hub custom events: the new event names below, broken down by CustomField01 to 03.
- Developer Console (F9) and MicroProfiler: one session on one device, for Daniel's own checks, not an aggregate source.
- Open Cloud: the Analytics Query API (beta) documents standard and performance metrics (28 days, by Platform: Computer, Phone, Tablet). Custom events are not documented as queryable; a DevForum community client claims it (unverified). Honest answer: unknown until tested.

**Sampling.** The server decides: `UserId % 100 < Config.Telemetry.SamplePercent`, the id never logged. It sets the player attribute `Telemetry` (1 = device report only, 2 = device and perf); attributes replicate server to client, so no remote is needed for that. Unsampled clients send nothing; the server drops anything from them.

**Events** (all via `Analytics.custom`; fields added to `AnalyticsEvents.FIELDS`). CTX = `lobby`, `mog`, plus the existing game types. DEV = `phone`, `tablet`, `desktop`, `console`, `unknown`.
| Event | Phase | Value | F1 | F2 | F3 |
|---|---|---|---|---|---|
| `MatchStarted` (F2 unused today) | P1 | roster size | game | `run1` `run2` `run3plus` | playtime bucket |
| `SessionEnd` | P1 | minutes | DEV | `g0` `g1` `g2to4` `g5plus` | playtime bucket |
| `PerfPing` | P1 | ms (GetNetworkPing x 1000, 0 to 2000) | CTX | DEV | `under80` `under150` `under300` `300plus` |
| `DeviceInfo` | P2 | screen short side px | DEV | `touch` `keyboard` `gamepad` | `under400` `under600` `under800` `under1100` `1100plus` |
| `PerfFps` | P2 | average fps (1 to 240) | CTX | DEV | 5th percentile low: `under20` `under30` `under45` `45plus` |
| `PerfMemory` | P2 | MB (50 to 16000) | CTX | DEV | `under700` `under1200` `under2000` `2000plus` |
| `MatchDevice` | P2 | seconds | game | DEV | `finished` (win, loss, draw, done, forfeitWin) or `quit` (left, forfeit, dnf) |

Budget: 6 new names (20 total, limit 100); about 1,900 more field combinations (limit 8,000, the spec checks); at most 3 perf events a minute per sampled player; Roblox allows 120 + 20 x CCU requests a minute per server (100 percent sampling with 20 players is about 60 of 520).

**Report and validation (P2).** Flat table, at most `MaxKeys` = 6 keys, numbers and booleans only. Perf `{ fps, low, mem }`; device `{ touch, kb, pad, tv, w, h }`. One device report per session; perf reports at least `MinGapSeconds` apart, at most `MaxReportsPerSession`; excess dropped silently and counted. Device class comes from `IsTenFootInterface` (console), touch without keyboard (phone under `HudStepAside.PhoneShortSide` 600, else tablet), else desktop; reclassified on the server. Context is decided by the server (station game type, `mog`, `lobby`), never sent by the client. Residual risk: a client can lie with plausible values, limited to one report a minute from one sampled player.

**Config** (new, off by default):
```
Config.Telemetry = {
	Enabled = false, SamplePercent = 1, DevicePercent = 1, ClientReports = false,
	SampleSeconds = 60, MinGapSeconds = 50, MaxReportsPerSession = 180, MaxKeys = 6,
	FpsBands = { 20, 30, 45 }, MemoryBandsMb = { 700, 1200, 2000 },
	PingBandsMs = { 80, 150, 300 }, ScreenBands = { 400, 600, 800, 1100 },
	GamesBands = { 1, 2, 5 },
}
```

**Questions the data answers, and the result that changes the design.**
- Is a phone below 30 fps in a game or the arena? `PerfFps` with DEV `phone`, by CTX: over 20 percent of samples under 30 in one context gets a performance card before new content goes there. Zone-level fps (for example the arena during a tournament) needs a position-to-zone lookup that does not exist: follow-up card.
- Where do touch players drop off? `MatchDevice` `quit` share, phone against desktop, per game: a gap over 15 points means a touch-controls fix; `SessionEnd` minutes by DEV.
- Second-run rate per game: `MatchStarted` `run2` divided by `run1`; under 25 percent marks a game for an onboarding or feel review. Completion per game is the existing `MatchFinished` outcomes.
- Reuse: Fizz Float and Bumper Cars (`docs/cards/bumper-cars.md` Metrics: rides per session, idle or strike ends) take the replay rate from `MatchStarted` run index and would add one `RideEnded` event (value seconds, F1 `idle` `strikes` `left`, F2 DEV, F3 bucket). The slingshot card's replay question is answered the same way.

**Rollout.** (1) P1 merges with `Enabled = false`. (2) Daniel accepts the Rojo sync and publishes; the sync check shows `0 differ`. (3) `Enabled = true`, 1 percent for a week: run index and `SessionEnd` cover every player, only `PerfPing` is sampled. (4) P2 merges with `ClientReports = false`; after the policy review turn it on at 1 percent and 1 percent for a week. (5) If no events land as "Other" and the budget is healthy, 10 percent, then `DevicePercent` 100; perf stays at or under 25 percent.

**Policy and ethics.** Non-final risk review: Roblox's custom-event docs do not discuss under-13 players; Roblox's own privacy terms limit data use for under-13s; no official rule found for anonymous `AnalyticsService` events. Run `roblox-policy-compliance` before P2's flag. Ethics: no names, ids, chat or free text; no new reward, purchase or pressure; nothing shown to players; first-party pipeline, no HttpService; used for performance and fun only, never to target spending.

**What telemetry cannot tell us.** Feel, fun, the readability of a screen, audio quality, whether controls feel fair, why a player quit, social mood, and anything about a player who never reached a game. Those still need playtests with real kids, the L4 device runs and Daniel's own eyes.

## UI brief
No UI change (nothing player-facing; ui-designer not run).

## Economy check
No economy change (economy-analyst not run). The existing payout and match scenarios re-run with telemetry on.

## Proposed docs/design.md changes
Not edited. After approval: in the Measurement section add "Telemetry (live-telemetry): server-chosen sample, fixed-word fields, no identifiers or free text, Roblox's own dashboards first." Also correct the custom-event count (design.md says 9, `CUSTOM_EVENTS` lists 14).

## Trello description (paste-ready, under 15 lines)
Live telemetry: anonymous real-device numbers through the existing Analytics module. Backlog only on Daniel's ask.
P1 (server only, no remote): MatchStarted run index (second-run rate), SessionEnd, PerfPing. P2 (Risk high, new remote TelemetryReport): sampled fps, memory, device class, screen size, quit share by device.
Off by default (Config.Telemetry.Enabled), 1 percent first. No names, ids, chat or free text. No UI, no economy change.
Accept: flag off logs nothing; whitelist and 8,000 combos hold; server drops bad, rapid and oversize reports; unsampled clients send nothing; payouts unchanged.
Lean on Creator Hub Performance and Engagement dashboards first. Open Cloud for custom events unconfirmed.
Pack: docs/cards/live-telemetry.md. No UI files.
