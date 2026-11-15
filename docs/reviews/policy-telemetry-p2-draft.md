# Policy re-review: Live telemetry P2, the sampled client report (DRAFT, UNSIGNED)

**Status: DRAFT. Not signed.** Written 2026-11-15 overnight by a docs-only Claude session with the `roblox-policy-compliance` skill (and, for the remote, the `roblox-security-economy` skill). This is the review that `docs/cards/live-telemetry.md` requires before `Config.Telemetry.ClientReports` is switched on: "the policy review `docs/review-policy-telemetry.md` is signed off by Daniel before `ClientReports` is switched on". When signed, the owner copies it to that path. **Nothing here switches anything on.** Phase 1 (server-only: run index, `SessionEnd`, `PerfPing`) is outside this review; it uses existing server data and no remote.

Inputs: `docs/cards/live-telemetry.md` (spec, events table, report and validation, Config, rollout, "Policy and ethics"), `src/server/Analytics.luau`, `src/server/AnalyticsEvents.luau`, `src/shared/Net.luau`, and `docs/reviews/security-audit-2026-11-15.md` (this session's audit, for the remote and the shared event budget). `Config.Telemetry`, `TelemetryRules`, the `TelemetryReport` remote and the client collector do not exist yet: this reviews the design.

## 1. Sources and how far to trust them

Roblox's own pages could not be opened from this session (`create.roblox.com`, `about.roblox.com` and `en.help.roblox.com` are not on its network allowlist). Everything below comes from **web-search summaries**, some of them from third-party policy trackers. Treat each as unconfirmed until the live page is read.

| # | Source | Used for | Trust |
|---|---|---|---|
| S1 | [Custom events](https://create.roblox.com/docs/production/analytics/custom-events) and [Event types](https://create.roblox.com/docs/production/analytics/event-types) (Creator Hub) | up to 100 event names; use custom fields over names; three custom fields; after 8,000 combined field values new values group as "Other" | Official, search summary |
| S2 | Deprecated mirror of the `AnalyticsService` custom-event API page ([devel.pages.dev](https://devel.pages.dev/developer.roblox.com/en-us/api-reference/function/AnalyticsService/FireCustomEvent)) | a per-minute budget of 120 + 20 x players shared by all events, excess dropped | Deprecated page, **unverified for today** |
| S3 | [Roblox Privacy and Cookie Policy](https://en.help.roblox.com/hc/articles/115004630823) and [How we protect our Roblox community](https://en.help.roblox.com/hc/articles/4407444339348) (summaries) | under-13 accounts get stronger privacy settings; Roblox asks under-13s only for information needed to set up or protect the account; stricter filters for under-13s; no sharing of personal data with third parties beyond what COPPA permits | Official, search summary |
| S4 | [Conduct Atlas: "Creator events restricted to users 13 and older"](https://conductatlas.com/platform/roblox/roblox-privacy-policy/creator-events-restricted-to-users-13-and-older/) | a third-party tracker claims creator events are available only for users 13 and older | **Third-party, not confirmed on any Roblox page. Material; see risk R1** |
| S5 | [Roblox Community Standards](https://about.roblox.com/community-standards) | personal information must not be solicited or shared; summaries only; the page itself was not retrieved | Official, not read |
| S6 | `docs/cards/live-telemetry.md` "Policy and ethics" | "Roblox's custom-event docs do not discuss under-13 players; Roblox's own privacy terms limit data use for under-13s; no official rule found for anonymous `AnalyticsService` events" | Card's own earlier finding, same limits |

Not found anywhere I could reach: a Roblox rule for developers about collecting anonymous performance data from under-13 players; any developer-visible age signal. `docs/review-policy-aura.md` said the same about age on 2026-11-03 (open item 6).

## 2. What is being reviewed

From the card (decisions recorded in chat 2026-11-14: split P1 then P2; P2 only after this review; `ClientReports` off until it passes, then 1 percent for a week, then 10 percent; **no player opt-out toggle if the policy passes**):

- The **server** picks a sample: `UserId % 100 < SamplePercent` (1 percent first). The id is used in memory only and never logged. The server sets a player attribute `Telemetry` (1 = device report only, 2 = device and perf).
- A sampled **client** sends **one** new remote, `TelemetryReport`: a flat table of at most 6 numbers or booleans. Device report once per session `{ touch, kb, pad, tv, w, h }`; perf report at most once per `SampleSeconds` (60) `{ fps, low, mem }`.
- The **server** reclassifies the device from the raw booleans and sizes (it never trusts a class string), clamps values, decides the context (`lobby`, `mog`, a game type) itself, then logs fixed-word `AnalyticsService` custom events: `DeviceInfo`, `PerfFps`, `PerfMemory`, `MatchDevice`. Fields are bucket words only (`phone`, `under30`, `under700`, ...). No names, UserIds, item ids, chat or free text.
- Nothing is shown to players. No gameplay, reward, purchase or economy effect. First-party pipeline only: no `HttpService`, no third party.

## 3. Pass / fail table against our design

PASS = meets the rule or principle as read; PASS* = passes on the design, not built; OPEN = needs a fact from Roblox or Daniel; FAIL = change needed.

| # | Rule or principle (source) | Our design | Result |
|---|---|---|---|
| 1 | Data minimisation: collect only what answers a stated question (S3 principle; COPPA-style norm) | Four named questions in the card (phone fps, touch drop-off, second-run rate, reuse). Fields: fps, 5th percentile low, memory, device class, screen short side, input type, match seconds, finished-or-quit | PASS |
| 2 | No personal information or identifiers in what we send or store (S5, S3) | Fixed whitelist of words; the server drops unknown keys, strings, nested tables; no UserId, name, item id, chat or free text in any event; `AnalyticsEvents` checks every field against a whitelist (checked in `analytics.spec`) | PASS* (spec exists in design; verify at build) |
| 3 | Raw screen sizes and memory could fingerprint a device | The client sends raw `w, h` and `mem` to the server in memory; only **bucketed** words are logged (`under400` ... `1100plus`, `under700` ...) and the MB and fps numbers are a metric value, not a user field. No device model, no GPU, no OS string, no locale | PASS |
| 4 | Sampling does not create a stable identifier | `UserId % 100` is deterministic, so the same users are always sampled and the same user's perf events can be linked **inside Roblox's pipeline** (it is attached to the player by `LogCustomEvent`) but we never read, join or store it. The set of sampled users is not logged | PASS, with R2 |
| 5 | Under-13 players (S3, S4, S6) | No age signal exists (`Player.AccountAge` is days, `PolicyService` has no age flag), so the game cannot exclude under-13s from the sample. It cannot know who they are | **OPEN (R1): the one question that decides whether P2 can ship** |
| 6 | Third-party sharing (S3) | Events go to Roblox's own `AnalyticsService`; no `HttpService`, no external endpoint, no export beyond the Creator Hub dashboard or a CSV Daniel downloads | PASS |
| 7 | No use of the data to target spending or exploit children (our `player-motivation` ethics; Community Standards norms) | "Used for performance and fun only, never to target spending." Nothing in the player-facing game reads the data | PASS |
| 8 | Transparency to players and parents | Anonymous, aggregate, fixed-word, first-party. No toggle (Daniel's decision, conditional on this review) | OPEN: the policy page for the experience should mention it (change 5) |
| 9 | Remote is server-authoritative and bounded (`roblox-security-economy`) | One new remote, fire-and-forget, no return value. Server drops: unsampled players, a second device report, perf sooner than `MinGapSeconds` (50), more than `MaxReportsPerSession` (180), more than `MaxKeys` (6), nested tables, NaN, infinity, strings, `low > fps`, unknown keys; clamps fps 1 to 240, MB 50 to 16000, w and h 200 to 8000 | PASS* (but see R3 on the existing code's weaknesses) |
| 10 | Telemetry never touches the economy, a result or saved data (card) | `Telemetry` never reads or writes `DataService`, `ProfileSchema`, `ShopService` or receipts; sampling uses the id in memory only; payout and match scenarios re-run with telemetry on | PASS* |
| 11 | Event budget (S1, S2): 100 names, 8,000 field combinations, a per-minute request budget | 6 new names (20 total), about 1,900 more combinations (spec checks the 8,000 limit), at most 3 perf events a minute per sampled player; the per-minute budget is S2 and unverified | PASS* with R4 |
| 12 | Misleading or intrusive behaviour | Players see nothing. No prompt, no permission, no overlay | PASS |
| 13 | Content label and reach (Minimal or Mild) | No visual or content change | PASS |

**Result: NOT READY TO SIGN until row 5 is answered.** Everything else passes on the design. If row 5 comes back "creator events are only recorded for users 13 and older" (S4), P2's data would describe only the older players: it is not a violation, but the numbers would not describe the phones that 5 to 12 year olds use, and the card's reason for P2 weakens. If it comes back "creator events are recorded for all ages and developers may use them", P2 passes. If Roblox says developers must not send events for under-13s, P2 cannot ship in its current form.

## 4. Open risks

| Id | Risk | Level | Why | Control | Residual |
|---|---|---|---|---|---|
| R1 | Custom events and under-13 players | **High until answered** | S4 (a third-party tracker) says creator events are limited to users 13 and older; the card found no Roblox text either way; Roblox's privacy pages limit data use for under-13s | Ask Roblox (Creator Support or the DevForum) before the flag; read the live Terms and Privacy Policy; keep `ClientReports = false` | We cannot detect age, so we cannot comply by gating. The answer has to come from Roblox |
| R2 | A stable sampled cohort is a persistent group of children | Low | The same 1 to 10 percent of users are always reporting | Nothing is stored by us; consider salting the sample with a day or week number so the cohort rotates (change 4) | Roblox can link events to a user in its own system; that is already true of every standard event |
| R3 | The remote is abused, and shared event budget is burned | Medium | `TelemetryReport` is one more client-fired remote. The audit found that existing remotes (`Equip`, `MatchInput`, `ArcadeInput`) have no per-player rate limit, and `Equip` logs an analytics event on every toggle, so one exploiter can spend the server's custom-event budget that telemetry shares (S2, unverified) | Server-side `MinGapSeconds`, `MaxReportsPerSession`, `MaxKeys`, type and range checks; **fix the Equip and input throttles first or in the same card** (see audit rows M1 and M2) | A client can still lie within the ranges, one report a minute |
| R4 | Event budget or "Other" bucket pollution | Low-medium | 8,000 combinations is a hard Roblox limit; the per-minute budget is unverified | The 8,000 and 100-name checks live in `analytics.spec`; 1 percent first; watch the dashboard for "Other" | Roblox may change limits |
| R5 | "Anonymous" is a claim we cannot fully verify | Low | Events are attached to the player in Roblox's pipeline | Say "we do not collect names or ids" not "no data is linked to you" | Wording only |
| R6 | Data poisoning by a hacked client | Low | Fake fps or memory | Clamp, rate limit, sampled only; dashboards are aggregate | Occasional junk; fine |
| R7 | Debug buffer holds `UserId` beside events | Low | `Analytics.recent()` keeps the last 50 events with `player = UserId` in memory (`Analytics.luau` `record`) | Reachable only through the Studio-only `DevCommands`; no persistence | Remove the id from the buffer for telemetry events (change 6) |
| R8 | Player attribute `Telemetry` replicates to every client | Low | `player:SetAttribute("Telemetry", n)` is visible to all clients | Value is only 1 or 2, leaks nothing sensitive | An exploiter can see who is sampled; harmless |

## 5. What the player sees

Nothing in game. The only candidate surface is the experience's privacy or description text. Proposed (optional, for Daniel; keep it factual, no promises we cannot keep):

> To keep the game running well, a small random group of players share anonymous performance numbers, like frame rate and screen size. No names or chat are included.

Place it in the Creator Hub experience description or a Settings "About" line, not as a popup. It is not required if Roblox says the events are covered by the platform's own terms; Daniel decides (change 5).

## 6. Exact changes needed

**Before `ClientReports` can be switched on (in this order):**
1. **Answer R1.** Read the live Roblox Terms of Use, Privacy and Cookie Policy and the custom events page; if still unclear, ask Roblox (Creator Support, or a DevForum question that names no game and no player data). Record the answer, the date and the link in the signed copy. If events from under-13s are not recorded, state that in the card and decide whether P2 is still worth building.
2. **Re-read** S1, S3 and S5 on the live pages the day of signing.
3. **Close the remote-hardening gaps the audit found** (`docs/reviews/security-audit-2026-11-15.md` M1 and M2, Equip throttle and input rate limits) or put equivalent per-player throttles inside `TelemetryReport`'s handler from day one. The card's validation rules cover this remote only; the shared budget is exposed through the other remotes.
4. **Rotate the sample** (optional): add a weekly salt to `UserId % 100` so the cohort changes (`(UserId + week) % 100 < SamplePercent`); one line in `TelemetryRules`, covered by the `sampled` spec.
5. **Decide** whether to add the one-sentence note in section 5 and where.
6. **Drop `UserId` from telemetry entries in the debug buffer** (or the buffer entirely for the new events).

**When signed:** copy this file to `docs/review-policy-telemetry.md` (the path the card names), replace "DRAFT" with the signed status, and set `Config.Telemetry.ClientReports = true` only in its own commit, with `SamplePercent = 1` for a week, then 10 percent (perf at or under 25 percent). Kill switch: `ClientReports = false`, or `Enabled = false`, no data change.

**Closing checks for the launch checklist:** no `HttpService` call in `src/` other than `GenerateGUID` and `JSONEncode`; no UserId, name or free text reaches `AnalyticsEvents.FIELDS`; the report with `SamplePercent = 0` fires nothing; the server drops an unsampled client's report.

## 7. Signature

```
Live telemetry, P2 sampled client report
Reviewed by: ______________________   Date: ____-__-__
Live Roblox pages re-read on: ____-__-__   (S1, S3, S5)
R1 answer (events and under-13 players): ______________________________________
          source / link: ______________________________________
Decisions: sample rotation (change 4)   [ ] yes   [ ] no
           privacy note (change 5)      [ ] add   [ ] not needed   where: ______________
Signed (ClientReports may be set true):  [ ] yes   [ ] no
```

**DRAFT: unsigned. `ClientReports` stays `false`. Do not sign until R1 is answered.**
