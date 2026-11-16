# Build report: fix-earned-card-over-battles
Owner `fix-earned-card` · 2026-11-16 · Requirements R-0043 (criteria 3, 4), R-0048 (UI) · Pack `docs/cards/fix-earned-card-over-battles.md`

## Cause
The Earned-today card and the Mastery window are built in the `Progress` ScreenGui. When a game starts, `Main` hides the HUD and
calls `Progress.close()`. An aura battle is not a game: it arrives as the server's single `MogState` message with `kind = "start"`
(`MogService.luau`, for casual, tournament and practice-bot battles alike) and `MogCutscene` hides only the guis in
`Config.MogCutscene.HideGuis` (`Hud`, `Tournament`, `FirstHint`, `Seat`, `Menus`). `Progress` is not in that list, so an open card
stayed on screen over the battle overlay (baseline image `docs/reviews/overnight-merge-verify/phone750-battle-start-card-open.jpg`).

## Change
- `src/client/Main.client.luau`: after `Mog.start(...)`, a `MogState` listener calls `Progress.close()` on `kind == "start"`.
  It also fires on a rematch (a second `start`), which is harmless. No change to `Progress.luau`, `Config` or `HudStepAside`.
- `tests/specs/progressui.spec.luau`: criterion 4 case (the MogState block in Main must test `"start"` and call
  `Progress.close()`; mutation-checked: with the call removed the spec fails), a check that the server sends exactly one
  `start` message, and criterion 2 wiring checks (below).

## Criteria
| # | Result |
|---|---|
| 1 | Met by code and spec: one `start` path for all three battle types closes both windows. |
| 2 | The earned-today bar is a child of the `Hud` gui (`Progress.luau`, `Parent = hudGui`). `Hud` is in `HideGuis`, so the bar is hidden for the whole battle; `MogCutscene.finish` restores the gui after the Final panel, and `HudStepAside`'s `pool` rule still applies (`applyHud` re-sets `Progress.setBarVisible`). Spec checks the three links in that chain. Not a new `HudStepAside` state: that file is outside the pack's files list and the chain already holds. |
| 3 | Not measured (Studio, verifier lane): 750x381 and 401x778 at battle start, round 1 and Final. |
| 4 | Met: spec case above. |

## Checks run
`lune run tests/run progressui`: 29 checks, 0 failed. The full `scripts/check.sh` runs in the commit hook.

## Notes
- A card opened during a battle is not possible: the doors and bar are hidden, so there is no way to open it. The close happens once at the start.
