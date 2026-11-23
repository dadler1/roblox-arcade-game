# Telemetry: what Roblox's built-in event types replace

Card fb512c. Date: 2026-11-23. Owner: c2-batch. Research and docs only.

## Result first

Roblox's built-in funnel and economy types already carry what the game logs for onboarding and for tickets. They replace none of the telemetry events in `docs/cards/live-telemetry.md`. Those events need custom events, because they break numbers down by game and by device. Build P1 as planned.

## What was read

| Source | Read? | Notes |
| --- | --- | --- |
| https://create.roblox.com/docs/production/analytics/event-types | yes (WebFetch, 2026-11-23) | Four types: Economy, Funnel, Journey, Custom |
| https://create.roblox.com/docs/production/analytics/custom-events | yes (WebFetch, 2026-11-23) | Custom events are logged from the server in published games only |
| The Studio skill `rbx-instrument-analytics` | no | The `skill` tool is part of the Studio MCP. The brief forbids Studio. A Studio session must read it. See "Open items". |

## The four event types (from the event-types page)

| Type | Dashboard | Limits on the page | Game uses it today? |
| --- | --- | --- | --- |
| Economy | Economy: top sinks, top sources, average wallet | 10 resource types; after 20 transaction types and 100 item SKUs, values group as "Other" | yes: `Analytics.onTickets` (Tickets, 4 transaction types, about 70 SKUs) |
| Funnel | Funnels: onboarding, progression, shop drop-off | 10 funnels, 100 steps each | yes: 8 onboarding steps |
| Journey | Journey: branching stages and paths | none listed | no |
| Custom | Custom: adoption, behaviour, core loop | 100 event names, 3 fields per event, after 8,000 field values the rest group as "Other" | yes: 18 event names after P1 |

Shared limit for Economy, Funnel and Custom together: 120 + 20 x CCU requests a minute. Limits reset daily. Charts lag up to 24 hours.

The client and Studio cannot send custom events. This agrees with the card: the client report in P2 must go through a remote and the server logs it.

## Which custom events a built-in type replaces

| Planned or current custom event | Replaced by a built-in type? | Reason |
| --- | --- | --- |
| `OnboardingTime` | Partly, but keep it | The funnel type shows the step order and drop-off. It does not hold the seconds to reach each step. The game already sends both. |
| `WheelPrize`, `PayoutLimited` | no | They count prizes and limits by field. The economy type counts tickets only. |
| `MatchStarted` run index (P1) | no | Needs the per-game run number. No built-in type has it. |
| `SessionEnd` (P1) | Partly | Creator Hub Engagement shows session time and retention by platform. It does not show games played in a session. Keep the event, but its minutes value will repeat the dashboard. |
| `PerfPing` (P1) | Not confirmed | Not found on the pages read. Roblox Performance dashboards show client frame rate, memory and crash rate by device (from the card, not re-checked here). Keep the event: it adds the server context (lobby, mog, game). |
| `DeviceInfo`, `PerfFps`, `PerfMemory` (P2) | Overall numbers yes, per-game numbers no | The Performance dashboard gives frame rate and memory by device type for the whole experience. Per-game and per-arena numbers need the custom events. |
| `MatchDevice` (P2) | no | Quit share by device and game exists nowhere else. |
| Tournament, mog, move and rematch events (card 76c422) | no | These are game-specific counters. |

## Journey events

The game does not use Journey events. They fit paths such as lobby to table to wheel. The page lists no limits and no method name. Do not add them now. Read the skill in a Studio session first, then decide.

## What this changes in the plan

1. No change to the P1 or P2 event lists. Six new P2 names stay.
2. Say in the card pack that the dashboard gives the overall device numbers first. The custom events add the per-game split.
3. The custom-event count in `docs/design.md` was 9. The real count is 16 now, and 24 after the P1 work and card 76c422.
4. The 120 + 20 x CCU limit applies to all three types. A 12-player server allows 360 a minute. This is enough for the planned load (at most 3 perf events a minute per sampled player).

## Open items

- Read `rbx-instrument-analytics` in a Studio session (`skill("rbx-instrument-analytics")`). Check it for a Journey recommendation and for any rule about the order of calls. This is a small task for the Studio user and does not block P1.
- Confirm that the Performance dashboard shows server ping. If yes, the card can drop `PerfPing`. Daniel can check in Creator Hub after the first published week.
