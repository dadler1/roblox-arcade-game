## Code review: readable-text, commit 73553dc (review)
Lane: UI · Risk: normal · Trends brief: current (review by 2026-12-31). No trend changed what I checked (no pets, duels or perks in this diff).
Lessons applied: 2026-11-02 (clipped text is a Blocker, measure every state), 2026-11-04 (text never shrinks below the readable size), 2026-11-14 (a toast is a motion beat).

**Verdict** — pass with fixes. No Blocker. One Major (AC3b not run).

**Checks** — `scripts/check.sh --summary`: 3 checks fail, all in `mastery.spec.luau` (Fizz Float track, first trail level). `tests/specs/mastery.spec.luau` is modified and uncommitted by another session (card new-games-mastery-quests). Not caused by 73553dc. The new specs (`toastqueue`, `uilabel`, `petbook`) pass.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | `src/client/UI.luau:122` | The default `MinTextSize` is now 16 for every `UI.label`, but the overlap audit was not run (build report "Unverified"). AC3b is unmet. | A TextScaled label in a box under about 16 px tall, or a label with a long string in a narrow box, now stops shrinking at 16 and clips or overflows. Nobody has measured it. My grep found no `MaxTextSize` under 16, so a hard conflict is unlikely, but a clip is not ruled out. | Run `overlap-audit.luau` on HUD, Pet Book, wheel, Goals and Results. Fix per the pack order (room, shorter copy, split). More than 5 hits go to a Backlog card. |
| Minor | `src/shared/Config.luau:~1893` | The new `Config.Toast` block sits between the PetBook header comment and `Config.PetBook`, so the PetBook comment now describes Toast. | A reader sees the wrong comment on `Config.PetBook`. | Move `Config.Toast` above that comment. |
| Minor | `src/shared/Config.luau` (`Toast.WidthFraction`), `src/shared/ToastQueue.luau:47` | `Config.Toast.WidthFraction` and `ToastQueue.width` are not used by the client. `Doors.toastRect` (`src/client/Doors.luau:136`) uses an inline `0.8`. | Two sources of truth for the width rule. Changing the Config value does nothing. | Use `ToastQueue.width` in `Doors.toastRect`, or remove both. |
| Minor | `src/client/Main.client.luau` (toast, `8 + 28 + 8`, `8`, `10000`) | Inline padding and icon numbers. They were inline before the commit, but the commit rewrote the lines. | Convention miss (tunables in `Config`). | Add `Config.Toast.PadX` and `IconSize`. |
| Minor | `tests/specs/uilabel.spec.luau` | The scan only checks `MinTextSize = N`. A `MaxTextSize` under 16 would give Max below Min and nothing would flag it. | A later label with `MaxTextSize = 14` breaks silently. | Also scan `MaxTextSize = N` under the floor. |

**Focus checks**
- Toast queue, no lost toasts: `ToastQueue.push` queues a non-urgent toast while one shows. `finish()` hands over to the next. The only silent drops are by design: a duplicate text, the oldest beyond 2 waiting, an urgent toast replacing the shown one, and `AuraChip` clearing the queue when a ribbon takes the spot.
- No unbounded growth: `waiting` is capped at `Config.Toast.MaxWaiting` (`ToastQueue.luau:78`). `toastFrame` is destroyed on replace and on end.
- Urgent replace: `toast()` with `fade == nil` sets `showing` and bumps `toastToken`. The old timer sees the token mismatch and stops, and the waiting toasts stay. Correct.
- Hand-off race: the token is bumped at fade-out, so an urgent toast or the ribbon during the 0.12 s fade cancels the pending swap. The old frame is destroyed by `toast()` or by the `Toast` lookup in `AuraChip`. No leak found. Reduced Motion swaps at once (`fade = 0`, which is truthy in Luau, so no urgent push).
- Layout: height uses `lines * size`, but the real line is taller. 4 lines at 16 px is about 76 px in an 80 px box, so it is tight but the build measure reports TextFits true. Not a finding. Worth a look in the overlap pass.
- Config tunables: `Toast` heights, fade, radius and stroke come from `Config`. See the Minor rows for the rest.

**Acceptance criteria**
| Criterion | Result | Where |
|---|---|---|
| AC1a, AC1b, AC1c | met by measure (build report); AC1c spec passes | `Menus.luau` NamePad, `petbook.spec` |
| AC2a | met (size 16 or 20, heights from Config); a Studio look is in the build report | `Main.client.luau` toast, `ToastQueue.layout` |
| AC2b | needs Studio: only a trace was seen, the reduced-motion swap and the urgent replace were not observed | `Main.client.luau` hand-off |
| AC2c | met | `toastqueue.spec` |
| AC3a | met | `uilabel.spec`, `UI.luau:122` |
| AC3b | not met (audit not run) | build report "Unverified" |
| AC4 | needs Studio: build report gives gaps 151, 60 and 325 px, rects in `reports/2026-12-01-readable-text/measure.txt` | `measure-ui.luau` |

**Missing or untestable criteria** — no criterion covers a text under 16 px set through `MaxTextSize`. No criterion covers the Doors-based toast width (the toast is 334 px on 750x381, not 520).

**Missing tests** — none for pure logic. `ToastQueue.width` has no caller.

**Test plan** — rows AC1c, AC2c and AC3a: exist and pass. Rows AC1a, AC1b, AC2a and AC4 are L4 (Studio agents). AC3b has no run.

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Overlap audit with the 16 px floor | Not run | `docs/cards/readable-text.md` | `overlap-audit.luau` on five screens |
| Urgent replace and Reduced Motion swap | Not seen in Studio | same | filmstrip or dev-command trace |
| `ui-reviewer` contact sheet and mockup compare | Not done | same | `ui-reviewer` |
| Mastery spec fails in the shared tree | Other session's work | `docs/cards/new-games-mastery-quests.md` | `lune run tests/run mastery` |
