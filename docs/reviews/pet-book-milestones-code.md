## Code review: pet-book-milestones, commit 73f80fa (review)
Lane: Risk high (Economy and UI also apply) · Risk: high · Trends brief: current (review by 2026-12-31)

**Verdict** — ready. No Blocker and no Major. Two Minor findings. The Studio rows (AC14, AC15, UI1 to UI16 Studio parts) stay open for the Studio agents.

**Checks** — `scripts/check.sh --summary` is red, but not because of this commit:
- Format: the StyLua diffs are in files that other agents changed in the working tree (`docs/reviews/arcade-polish-overlays/tools/arcade-audit-run.luau` and the modified `scripts/studio/*.luau` files). `stylua --check` on the 24 files of 73f80fa shows 0 diffs.
- Tests: 275126 checks, 1 failed. The failure is `zzscratchms.spec.luau`, a scratch spec of another agent. It was gone when I looked again.
- Touched specs, all pass: `petmilestones` (158 checks), `petmilestones.scenario` L2 (45), `profileschema` (317), `cornermarks` (45).

Skills: the brief asks for `roblox-security-economy` and `roblox-datastore-persistence`. This session has no Skill tool, so I applied the security and DataStore lens from `roblox-dev-skill` and the repo rules.

### Findings
| # | Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|---|
| 1 | Minor | `src/client/Menus.luau:1882` (with `window()` at `src/client/Menus.luau:79-81`) | The `Destroying` handler of a Pet Book panel sets the module-level `milestoneHandler = nil` without a check. `window()` destroys the old panel and the new book then sets its own handler. With deferred signals (the place default), the old panel's `Destroying` runs after that and clears the handler of the new book. | The player opens the Pet Book again while it is open (or a door press replaces it), then taps Claim. The server pays. No stub gets the answer: the stub stays pending for 3 s, then shows "Try again" over a goal that is paid, and `Collect` plays from the fallback path. No value is lost. | In `openCustomize` keep the handler in a local (`local myHandler = function ... end; milestoneHandler = myHandler`). In `Destroying` clear it only when `milestoneHandler == myHandler`. |
| 2 | Minor | `src/shared/PetMilestones.luau:171-187`, `tests/specs/petmilestones.spec.luau:24` | `sanitize` keeps unknown ids for ever and then keeps only the first 16 keys in sorted order. No spec ties the number of goal ids (current and removed) to `MaxSaved`. | A later card adds goals until more than 16 ids exist in a save. Sorted order is `"m10" < "m100" < "m25"`, so the cut drops a real claimed flag at the next load. That goal is then claimable again and pays a second time. | Add a spec: `#Config.PetBook.Milestones <= PetMilestones.MaxSaved`, with a comment that a removed id still counts. In `sanitize`, keep the ids of `Config.PetBook.Milestones` first, then fill with unknown ids. |

### What I checked and found safe
- **Pays once under spam and same-frame claims.** `PetMilestones.claim` (`src/shared/PetMilestones.luau:139-169`) does the checks, sets `claimed[id] = true`, then calls `pay`. Nothing yields between the check and the set (`DataService.addTickets` at `src/server/DataService.luau:360-379` does not yield: `push` fires a remote and the observer runs in `task.spawn`). A second remote call in the same frame sees the flag. The L2 scenario fires two claims in one frame and 30 in a flood: one `addTickets` call.
- **Mark and pay together.** The flag is set before the payment. A payment that returns false or throws before the credit clears the flag (`PetMilestones.luau:165`). A throw after the credit keeps the flag (`credited()` compares `p.tickets` with the balance before, `PetMilestoneService.luau:44-49`). The flag and the balance are fields of the same profile table, so every save (leave, autosave, shutdown) keeps both or neither. No path pays without the mark or marks without the payment.
- **Rejoin and session lock.** `canSave` refuses a temporary, lost or released session (`DataService.luau:197-200`). The L2 scenario claims, leaves, reads the saved flag and balance in the fake store, rejoins and is refused with "claimed".
- **Leave window (note, not a finding).** `canSave` is still true while the final save is in flight. A claim in that window is not in the saved copy, but the flag and the tickets are both missing, so no value is duplicated. The player can claim again next visit and get the tickets one time.
- **The count comes from server data only.** `PetMilestones.owned` reads the server inventory through `PetBook.counts`: listed pets only (`kind == "Pet"`, not retired), set membership, so a pet bought again counts once. No server path removes an inventory item except `DevCommands`, and dev commands are refused outside Studio (`DevCommands.luau:1140-1143`). There is no trading. The client sends only the id string, and the amount comes from `Config.PetBook.Milestones`.
- **SKU and analytics.** One `addTickets` call with `{ type = "Gameplay", sku = "PetBook_<id>" }` (`AnalyticsEvents.luau:185-187`). `allSkus` lists the four SKUs. No PII is logged. The type is not `IAP`, so `paidTickets` does not grow.
- **Remote abuse.** The handler takes `player` from `OnServerEvent`, so a client cannot claim for another player. The type check and length check (`#id > 16`) run before the lookup. The answer echoes the id only when it is a known goal. The rate limit (`Config.RemoteGuard.PetMilestoneClaim`, 1 per second, burst 4) runs first, and the bucket is cleared on `PlayerRemoving`. `PetMilestoneService` is in the L2 fuzz start order.
- **Persistence.** New field with a default and no `VERSION` step: `new()`, the `Profile` type and `reconcile` (`ProfileSchema.luau:170, 69, 326`). `sanitize` cleans junk values (not a table, values that are not `true`, keys that are not strings or are too long). An older server keeps the field through `extras` and writes it back. No new DataStore calls, so no budget change.
- **Purchases.** No receipt or Robux path changes. `PolicyService` gating is not touched.
- **The "!" on the Pets door.** `Main.client.luau:181-183` counts `PetMilestones.claimable` from the pushed profile on each `State.changed`. The push from `addTickets` already carries the new flag, so the mark clears with the claim. A push without the field counts no goal.
- **Earlier cards kept.** `CornerMarks.style` stays (the Pets door now uses `pets`, which keeps the unseen rule). `DataService.push` only gains one field. The `fair-claws` field `pity` comes before `petBookClaimed` in `new()`, the type and `reconcile`, as the pack says. The `stylemenulayout` spec drops the old "5 columns at 750x381" and "3 whole rows at 401x778" lines. The PO decision of 2026-12-02 and UI1, UI4 and UI5 replace them.

### Acceptance criteria
| Criterion | Result | Where |
|---|---|---|
| AC1 ladder valid, below the total | met | `Config.luau` PetBook.Milestones; `petmilestones.spec.luau:24` |
| AC2 next and progress | met | `PetMilestones.next`, `progress`; spec |
| AC3 claimable, retired excluded | met | `PetMilestones.claimable`, `PetBook.isListed`; spec |
| AC4 one addTickets call, amount, SKU | met | `PetMilestoneService.luau:46`; scenario case 1 |
| AC5 second claim refused | met | `PetMilestones.luau:155`; scenario case 1 |
| AC6 short, bad id, cannot save, rate limit | met | `PetMilestones.luau:148-158`, `PetMilestoneService.luau:54`; scenario cases 2 and 4 |
| AC7 two claims in one frame pay once | met | no yield before the flag; scenario case 3 |
| AC8 rejoin then claim refused | met | scenario case 5 |
| AC9 pay failure rolls back | met | `PetMilestones.luau:160-167`; spec |
| AC10 schema default, reconcile, sanitize, no VERSION step | met | `ProfileSchema.luau:170, 326`; `profileschema.spec.luau:623-640` |
| AC11 retired pet keeps the claim | met | flags never removed; spec |
| AC12 Pets door mark | met | `CornerMarks.pets`; `cornermarks.spec.luau` |
| AC13 no pressure words, text in Config | met | `Config.PetBook.MilestoneWords`; spec |
| AC14 header and rows fit on three devices | needs Studio | `measure-ui.luau` |
| AC15 claim end to end in Studio | needs Studio | dev command `petmilestone` |
| UI1, UI2, UI4, UI5 layout numbers | met (L1) / needs Studio (L4) | `stylemenulayout.spec.luau` |
| UI3, UI8, UI10 to UI16 | needs Studio | contact sheet, measure, mockup compare |
| UI6, UI7 meter and stub states | met (L1) / needs Studio | `PetMilestones.meter`, `state`; spec |
| UI9 words | met | spec |
| E1, E3 | met | `economy.spec.luau`, `petmilestones.spec.luau` |
| E2, E4 | met (spec lines) | `economy.spec.luau`; the `economy-analyst` re-run is open |

**Missing or untestable criteria**
- No criterion covers a claim in the leave or shutdown save window (see the note above). Today it is safe. A criterion keeps it safe if a later change splits the flag and the balance into two stores.
- No criterion caps the number of goal ids against `MaxSaved` (finding 2).
- Pack Conflict 2 (the next goal on the stub, not in the header row) has no recorded PO decision in "Decisions 2026-12-02". C2 and AC14 depend on that reading.
- UI11 timing and UI12 reduced motion need eyes and ears in Studio. No automatic check can see them.

**Risk checks** — I ran all four:
- Value safety: no duplicate or loss on the claim, the failure path or the retry path. Finding 2 is a future duplicate risk.
- Remote abuse: types, length, state and rate limit are checked, and the handler uses the sender only.
- Persistence: an old save gets `{}`, junk values are cleaned, an older server keeps the field, and there are no new DataStore writes.
- Receipts and purchases: not touched. The tickets are earned, not `IAP`. The policy gate is not affected.

**Missing tests** — a spec for `#Config.PetBook.Milestones <= PetMilestones.MaxSaved` (finding 2). The rest of the new logic has a Lune spec or an L2 scenario.

**Test plan**
| Row | Layer | Exists | Passes |
|---|---|---|---|
| AC1, AC2, AC3, AC9, AC11, AC13 | L1 `petmilestones` | yes | yes (158 checks) |
| AC4 to AC8 | L2 `petmilestones.scenario` | yes | yes (45 checks) |
| AC10 | L1 `profileschema` | yes | yes |
| AC12, UI13 (L1) | L1 `cornermarks` | yes | yes |
| UI1, UI2, UI4, UI5 (L1) | L1 `stylemenulayout` | yes | yes (full suite) |
| UI6, UI7, UI9 | L1 `petmilestones` | yes | yes |
| E1 to E4 (spec lines) | L1 `economy` | yes | yes (full suite) |
| AC14, AC15, UI3, UI8, UI10 to UI16 | L4 | for the Studio agents | not run |

**Design review lens** — the commit adds UI (goal rack, ticket cell, meter, claim moment). I could not run Studio and the `frontend-design` skill is not in this session. The visual gate (`ui-reviewer`, contact sheet on three devices, mockup compare) is still open. The mockup PNGs are not rendered (pack Conflict 6).

**Trends and lessons applied**
- Trends, code-reviewer guidance on pets: I checked that no pet property comes from the client, that no catalog id is renamed or reused, and that analytics log the goal id only. This changed what I checked on the remote and on `AnalyticsEvents`.
- Quality lesson 2026-11-13 (prove the interaction, not the prompt): the L2 scenario fires the real remote through the real handler. The Studio row AC15 must do the same.
- Quality lesson 2026-11-25 (eyes-on gate shots): left to `ui-reviewer`, listed below.

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Finding 1: guard `milestoneHandler` on close | Reviewer does not edit `src/` | `docs/cards/pet-book-milestones.md` | Re-review of the fix diff |
| Finding 2: cap goal ids against `MaxSaved`, keep known ids first | Reviewer does not edit `src/` or `tests/` | same | New spec line passes |
| Studio pass AC14, AC15, UI3, UI8, UI10 to UI16 | Needs Studio | same | `measure-ui.luau`, contact sheet, claim capture |
| Render mockup PNGs and run the `ui-reviewer` compare (UI16) | No browser in the design wave | same | `docs/reviews/pet-book-milestones-ui.md` |
| `economy-analyst` re-run after the build | Not run yet | same | `docs/reviews/pet-book-milestones-economy.md` |
| PO decision on Conflict 2 (header reading of C2) | Not recorded in the decisions | same | A line in "Decisions" |
| `roblox-dev:roblox-reviewer` second opinion | Not run by this agent | same | Its report |

## Re-review (e7b0133)
Code review: pet-book-milestones, fix commit e7b0133 (re-review pass 1 of 2). Lane: Risk high · Risk: high · Trends brief: current (review by 2026-12-31).

**Verdict** — pass. The fix closes all findings and adds no new finding.

**Checks** — `scripts/check.sh --summary`: all checks passed (275132 checks, 0 failed, 234 spec files). `lune run tests/run pet`: 2366 checks, 0 failed (`petmilestones` 164, `petmilestones.scenario` 45). Selene and StyLua are clean on the four touched code files.

| Previous finding | Status | file:line |
|---|---|---|
| Code 1 (Minor): `Destroying` clears the handler of a new book | fixed | `src/client/Menus.luau:1697-1718` (a local `myHandler`), `src/client/Menus.luau:1887-1889` (clears only when `milestoneHandler == myHandler`) |
| Code 2 (Minor): `sanitize` cut can drop a real claimed flag | fixed | `src/shared/PetMilestones.luau:167-198` (configured goal ids sort first, then unknown ids in sorted order); spec `tests/specs/petmilestones.spec.luau:163-180` (goals fit in `MaxSaved`, 40 unknown ids that sort before `m10` do not push out a goal id) |
| Roblox Low 1: `pickPlayer(a, ...)` in `petmilestone` | fixed | `src/server/DevCommands.luau:1045` |
| Roblox Low 2: `celebrate` delays add frames after close | fixed | `src/client/Menus.luau:1617` and `1631-1633` (`alive` is the book's local from `Menus.luau:528`) |
| Roblox Low 3: service sanitizes only a non-table field | correctly deferred (no fix needed) | `reconcile` cleans the field at load, `ProfileSchema.luau:326` |
| Open item: PO decision on Conflict 2 | closed | `docs/cards/pet-book-milestones.md` AC14 and "Decisions 2026-12-02" |

**New findings** — none. What I checked on the changed lines:
- Ticket safety and double claim: `claim` and the payment path do not change. The new sort comparator is a strict order (known ids by Config index, unknown ids by name), so `table.sort` cannot fail at load.
- Data migration: both callers (`ProfileSchema.luau:326`, `PetMilestoneService.luau:41`) call `sanitize(value)` without `cfg`, so `goals(nil)` uses `Config.PetBook`. An old save keeps every configured flag. Only unknown ids past 16 can drop, and those ids pay nothing.
- Server authority: the remote and the handler do not change. The `DevCommands` change is Studio only.
- Client: the handler guard works with deferred `Destroying`. A closed book can no longer clear the handler of a new book.

**Risk checks** — value safety, remote abuse and persistence: run on the changed lines, no issue. Receipts and purchases: not touched.

**Outstanding items** (the same as in the first review):
- The Studio pass: AC14, AC15, UI3, UI8, UI10 to UI16.
- The mockup render and the `ui-reviewer` compare (UI16).
- The `economy-analyst` re-run, if `docs/reviews/pet-book-milestones-economy.md` does not close it.
