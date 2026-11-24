## Code review: 744c398, 8420bd1, 04b2b93 (review)
Lane: Fix · Risk: high for 744c398, normal for the others · Trends brief: current (review by 2026-12-31); no trend changed the checks.

**Verdict: ready.** 0 Blocker, 0 Major, 1 Minor, 1 note.

**Checks:** I did not run `scripts/check.sh` in this pass (the commit hook ran it for each commit). Not run: the skills `roblox-security-economy` and `roblox-datastore-persistence` (no Skill tool in this session). I checked value safety and remote abuse by reading the code.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | src/server/Games/SnackDrop.luau:16 | The MAX_BATCH comment says "about 3 every 0.25 s", which holds. The cap has no link to a client constant, so a later change to `SEND_EVERY` or a send path could break the 100 limit without a failing test. | Someone raises `SEND_EVERY` to 5 s on the client. A message then holds 50 entries, which still fits. At 15 s it would hold 150 and the tail is dropped, so an honest player would score lower. | Pin a spec that `SEND_EVERY / SAMPLE_EVERY` times a worst-case frame stall stays under MAX_BATCH. Optional. |
| Note | src/server/StationService.luau:359 | `botMatch` is read at the top of `endMatch`, behind the `ending` guard. All three end paths (match `finish` at 477, forfeit/leave at 558, timeout through `finish`) call `endMatch`, and `payout` has one caller (379). | None found. | None. |

**Focus answers**
1. Does an honest client send more than 100 entries in one message? No. `pending` gets at most one sample per frame, only when `sampleAcc >= 0.1` (client SnackDrop.luau:673-677). It is sent and cleared once `sendAcc >= 0.25` (680-683), so a message holds about 3 entries, at most 3 to 4 after a hitch. The round-end flush (793) and the forfeit flush (`takePending`, 832, used in Main.client.luau:463) send only what is still in `pending`, so also about 3. 100 entries would need about 10 s of no frames and no send, and one sample per frame means a stall cannot add more.
2. Can a forger score higher? No. The cap only stops reading earlier. Every entry is still clamped by time, speed and floor (server SnackDrop.luau:65-72). The total stays capped by MAX_SAMPLES 2000. A forger can still send many 100-entry messages, but that was true before and is bounded by the same clamps. The `accept` order is unchanged: the forfeit payload samples are read before the match ends.
3. Can an honest player score lower? Not at a normal frame rate (see 1). Junk entries count toward the 100, so a forger cannot hurt another player: the remote is per player and match.
4. replaycontract checksum: the change to SnackDrop.luau is the only server change to the game, and the spec pin was refreshed on purpose (replaycontract.spec.luau). Client and Sim files are unchanged, so there is no client/server drift.
5. pruneVoids (MogFlow.luau:289-307): it keeps any list with at least one void where `now - at < window`, with the same test as `reportVoidAllowed`. A leaver's recent voids stay, so the LB4 limit holds across a rejoin (MogService.luau:1932 uses the same `os.clock()` and `Config.Mog.ReportVoidWindowSeconds` as 1879). Setting `lists[userId] = nil` during `pairs` traversal is allowed in Luau. Cost: one scan of the table per leave, small.
6. Bot match: `botSeat` is cleared only at 360 (after the read) or 673 (failed start, no match to pay). Studio-only code path; a human cannot farm tickets from the bot.

**Acceptance criteria:** no pack (Fix lane). Commit messages state: per-message cap (met, SnackDrop.luau:56-62), leaver voids stay (met), bot match pays 0 (met, StationService.luau:276).

**Missing or untestable criteria:** none.

**Risk checks (744c398):** value safety (ticket input only shrinks, never grows: checked); remote abuse (type check at 54, per-entry check at 63, cap, clamps, MAX_SAMPLES: checked); persistence and receipts: not touched.

**Missing tests:** none required. Specs added for batch cap, junk flood and forfeit cap (snackdrop.spec), mogflow and mog scenario, botseat scenario.

**Test plan:** Fix lane, no pack. Listed specs exist (L1/L2).

**Outstanding items:** none.
