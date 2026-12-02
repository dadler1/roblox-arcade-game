## Code review: play-with-friends, R-0082, commit 1c3694d (review)
Lane: Risk high (product lane game-design) · Risk: high · Trends brief: current (review again by 2026-12-31)

**Verdict**: ready. No Blocker and no Major. Five Minor findings. Criteria 1, 6 (L5), 7 (card states) and 12 need Studio.

**Checks**: `scripts/check.sh --summary`: "273867 checks, 0 failed, 230 spec files. All checks passed."

**Trend that changed what I checked**: the code-reviewer guidance "no PII in custom events" and "remote validation also covers share hooks". `PlayTogether` and `JoinedFromInvite` carry no user id. The invite hook sends nothing to the server. The server reads the join tag in a pcall (finding 5).

**Quality lessons applied**: the interaction-audit lesson (2026-11-13: prove the whole path, not the prompt). The L2 scenario fires the remote, then checks the seat occupants and the new match. The other lessons are for art, venue and crowds. They do not apply to this diff.

**Skills**: this session has no Skill tool. I did not load `roblox-security-economy` and `roblox-datastore-persistence`. I did the Risk-high checks by hand from the code (see Risk checks).

### Findings

| # | Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|---|
| 1 | Minor | src/server/StationService.luau:883-890 | A member of the pair who sits again in the old seat with the normal seat prompt ends the vote as "taken". | Ann taps "Play again together". Bea walks to her old seat and presses E. Ann's card goes to Done and Ann is not seated. Analytics logs "taken", so the accept-rate metric reads lower than the real intent. | Send to the PO as a product choice. One option: when a vote member sits in their own vote seat (`v.seat[player] == index`), count it as a yes. Another option: log a separate outcome word ("sat"). |
| 2 | Minor | src/server/StationService.luau:933-966 | The D6 rollback branch has no L2 case. In this branch both players pass `voteCheck`, but one `sit()` fails. The branch also calls `StationService.leave(p)`, and that function logs a `SeatWaited` "gaveUp" event for the first player. | Bea sits on a lounge bench (a real Seat) within 12 studs. `voteCheck` passes because it reads only `seatedAt`. `sit(bea)` then returns early on `humanoid.SeatPart`. Ann is seated and then stood up. The code is correct, but no test proves it. A later refactor can break it and the suite will not see the break. The analytics also shows a false "gaveUp". | Add a scenario case: give Bea a `SeatPart`, both say yes, then expect nobody seated, both cards "ended" and the log "taken". Optional: clear `satAt[p]` before the rollback `leave`. |
| 3 | Minor | tests/scenarios/stations.scenario.luau:389 | Criterion 5 excludes bot and practice rounds. Only the L1 spec checks these exclusions (`seatrules.spec.luau:46-47`). No L2 case proves that `endMatch` passes `botMatch` and `station.practice` into the rule. The scenario title names "a race", but the body has no race case. | A refactor that clears `station.practice` before the call at StationService.luau:532 can offer a vote after a practice round, and the suite stays green. | Add a co-op practice ("Play with bot") case and a race case to the scenario, or change the title. |
| 4 | Minor | src/client/Results.luau:423, 488, 583 | The code uses `panel.Parent` and `face.Parent` as liveness checks. The repo convention says to use `IsDescendantOf(game)`. | The auto-close loop at line 583 continues every 0.25 s if an ancestor of the panel is removed from the tree but not destroyed. Today `Destroy` cascades, so the risk is low. | Use `panel:IsDescendantOf(game)`. |
| 5 | Minor | src/server/StationService.luau:1055 | `JoinedFromInvite` trusts `LaunchData == "results"`. Any user can put this tag in a hand-made join link. | The metric "invite joins per 1,000 sessions" can be inflated. Value is not affected: nothing is paid or saved. | Write in the metric definition (pack, Metrics) that the tag is not authenticated. No code change is necessary. |

### Acceptance criteria

| Criterion | Status | Where |
|---|---|---|
| 1 Invite tap opens the Roblox prompt | needs Studio | `Invite.onTap` (src/client/Invite.luau), button in `Results.buildInvite` |
| 2 Shown only when `CanSendGameInviteAsync` is true | met | `Invite.refresh` (pcall) + `InviteRules.visible`; invite.spec |
| 3 No prompt without a tap, no custom message, no reward | met | `InviteRules.promptOptions` (LaunchData only); invite.spec static checks (only in `onTap`, in a pcall, no FireServer and no reward words) |
| 4 Invite join logs one `JoinedFromInvite` with no inviter id | met | `StationService.noteJoin` + `joinData` pcall; stations scenario |
| 5 Offered only after a finished two-human match | met | `SeatRules.playTogetherOffered`, `endMatch` StationService.luau:532-541 (see finding 3 about L2 cover) |
| 6 Both yes: same seats, new `matchId` | met (L2), needs Studio (L5) | `startTogether`; scenario "both yes seats the pair" |
| 7 Waiting and partner-ready states, no countdown | met on the server, needs Studio for the card | `onPlayTogether` sends "waiting" and "partnerReady"; Results.luau shows no number |
| 8 Every end path goes to Done on both cards | met | `finishVote`, watcher in `openPlayTogether`, `sit()`, PlayerRemoving, CharacterRemoving; client `withdraw` on close and Leave |
| 9 A player who did not say yes is never seated | met | `startTogether` runs only on `cast == "start"` (both ids true, `auto = {}`) |
| 10 Bad calls ignored (non-boolean, no vote, past MaxVotes) | met | `onPlayTogether`; scenario "rejects non-boolean, stranger, flood" |
| 11 A rematch pays through `recordPair` | met | payout unchanged, `recordPair` calls at StationService.luau:247-393; scenario pays 13, 13, 13, 6 |
| 12 Fits 750x381, touch sizes, centred | needs Studio | `GameLayout.results` + resultsinvite.spec numbers; measure-ui is still to do |

### Missing or untestable criteria
- No criterion covers a vote member who sits in their own old seat by the prompt (finding 1).
- No criterion covers the 3 s client failsafe (`Config.PlayTogether.Seconds + 3`). If the "ended" message is lost, the failsafe shows Done. This is correct, but no test covers it.
- No criterion covers how the card waits while the invite prompt is open (Decisions 2026-12-02). Only Studio can show the `GameInvitePromptClosed` path.

### Risk checks (Risk high)
- **Value safety**: ran. The diff adds no path that adds or removes tickets. `payout` gets `together` only to add a name and an id to the message. `recordPair` applies to every rematch. The scenario proves "three full, then half" and that the balance is the exact sum. Instant rematches cannot farm tickets.
- **Remote abuse**: ran. `PlayTogether` checks the type (boolean). It accepts a call only from a player in an open vote (`votes[player]`). It caps calls at `MaxVotes`, and a repeat yes is a no-op. The client sends no station, seat or partner, so the server takes all of them from its own state. The server ignores a third player's call.
- **Vote checks**: ran. A player cannot vote for another player. `voteCheck` checks the distance, `seatedAt`, a free seat, the match state and the window.
- **No double start**: ran. `startTogether` checks both players again before it seats either. It closes the vote first, so `sit()` does not end it. The server runs one event at a time and the vote keeps its result, so a second "start" cannot occur. `checkStart` starts one match. The delayed lobby callback checks `station.match`.
- **State cleanup**: ran. `closeVote` clears `votes` and `stationVotes`. PlayerRemoving and CharacterRemoving end the vote before `leave`. The watcher task stops when the vote closes. The client disconnects `voteConn` in `endVoteHere`, and the Invite connection ends on `Destroying`.
- **Persistence**: ran. There is no `ProfileSchema` change and no new DataStore write.
- **Receipts and purchases**: not applicable. There is no product, receipt or paid-random item.
- **"Play with bot" path**: intact. `practiceNowAllowed` and `startPracticeNow` did not change. `sit()` only adds the vote close. `endMatch` reads `station.practice` before it clears the flag, so a practice round gets no offer.
- **SocialService**: `CanSendGameInviteAsync` and `PromptGameInvite` run in a pcall. `GetJoinData` runs in a pcall on the server. There is no reward, quest, badge or FireServer for inviting.

### Missing tests
- The D6 rollback branch (finding 2).
- An L2 case for the bot and practice exclusions, and a race case (finding 3).

### Test plan

| Row | Layer | Exists | Passes |
|---|---|---|---|
| 1 Invite tap | L4 | Studio row | left to Studio agents |
| 2 hidden on false or error | L1 | invite.spec | yes |
| 3 no auto prompt, no reward | L1 + L0 | invite.spec | yes |
| 4 invite join logged | L2 | stations scenario | yes |
| 5 offered only after a two-human match | L2 + L1 | stations scenario, seatrules.spec | yes (finding 3) |
| 6 both yes, same seats | L2 + L5 | stations scenario; L5 by hand | L2 yes; L5 to do |
| 7 waiting, partner ready | L2 + L4 | stations scenario | L2 yes; L4 to do |
| 8 every end path | L2 | stations scenario (six cases + leave) | yes |
| 9 nobody seated without a yes | L2 + L1 | stations scenario, seatrules.spec | yes |
| 10 bad remote calls | L2 | stations scenario | yes |
| 11 recordPair rate | L2 | stations scenario | yes |
| 12 phone landscape | L4 | resultsinvite.spec; measure-ui | spec yes; measure-ui to do |

All criteria have a row. All L0, L1 and L2 rows exist and pass.

**Design review lens**: I did not render the card (Studio work). From the code, there is no countdown and no urgency colour. The labels state their purpose ("Play again together", "Waiting for <name>"). Invite is the last and smallest button. The ui-reviewer must check the gate shots on three devices.

### Outstanding items

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Finding 1: own-seat prompt ends the vote as "taken" | product choice for the PO | docs/cards/play-with-friends.md | PO decision; scenario case for the chosen behaviour |
| Finding 2: D6 rollback has no L2 case | reviewer does not edit tests | docs/cards/play-with-friends.md | new stations scenario case passes |
| Finding 3: bot, practice and race L2 cases | reviewer does not edit tests | docs/cards/play-with-friends.md | new stations scenario cases pass |
| Finding 4: `IsDescendantOf` in Results | Minor convention | docs/cards/play-with-friends.md | code change, check.sh green |
| Criteria 1, 6 (L5), 7 (card), 12 | need Studio | docs/cards/play-with-friends.md | L4 gate shots, measure-ui, L5 two-player run |

## Re-review: fix commit d5143ff (re-review pass 1 of 2)
**Verdict**: ready. No Blocker and no Major is open.

**Checks**: `scripts/check.sh --summary`: "273892 checks, 0 failed, 230 spec files. All checks passed."

| Previous finding | Status | file:line |
|---|---|---|
| Code 2: no L2 case for the D6 rollback, false "gaveUp" log | fixed | StationService.luau:957 clears `satAt[p]`; scenario "if one of the pair cannot sit" checks the seats, both "ended", the "taken" log and no `SeatWaited` |
| Code 3: no L2 case for bot and practice, race named in the title | fixed | scenario "a bot match and a practice round pass their flags and get no offer"; the old title no longer names a race |
| Code 4: `.Parent` used as a liveness check | fixed | Results.luau:138, 392, 423, 488, 585 use `IsDescendantOf(game)` |
| Roblox 1 (Medium): a no after 4 yes taps was ignored | fixed | StationService.luau:1024-1035 handles a no before the count and does not count a repeat yes; Results.luau:512-517 `voted` flag; scenario "a no after many yes taps still ends the vote" |
| Roblox 2: no `noteJoin` for players present at start | fixed | StationService.luau:1299 |
| Roblox 5: an error from `CanSendGameInviteAsync` stays cached | fixed | Invite.luau:36-37 sets `checkedAt` to nil on an error |

**New findings on the changed lines**

| # | Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|---|
| 6 | Minor | src/server/StationService.luau:1031-1035 | The server now counts only a new yes. A player can send a new yes only once, because a no closes the vote. The `MaxVotes` cap is now almost never reached. | No player can cause harm: the server ignores a repeat yes and a closed vote. But `Config.PlayTogether.MaxVotes` and criterion 10 promise a cap that has no effect. | Change the Config comment and criterion 10 to say "the server counts each player's yes once". The alternative is to remove `MaxVotes`. |

Code findings 1 and 5 stay open as Minor items for the PO (see Outstanding items above).
