# Build report: fix-rehearsal-adapter-post-cutover (R-0043)

Owner `fix-rehearsal`, 2026-11-16. Offline only; Studio was not used.

## What changed
- `tests/adapters/rehearsal.luau`
  - New pure functions `Adapter.classifyBaseline(snap)`, `Adapter.leftovers(storage, workspace)`, `Adapter.differences(base, snap)` and `Adapter.baselineLayout`.
  - `prepare`: the baseline is the post-cutover place (live `Venue`, no `VenueV2`, `ServerStorage.Venue_Retired` present, Config `Layout = "redesign"`). `edit_baseline` passes on it. On any other place it fails with the old row's fields plus "expects the post-cutover place ... this place is before the cutover", and `prepare` stops before installing the kit. `edit_no_leftovers` no longer counts `Venue_Retired`. `config_patched` now only reports that Config is already `redesign` (nothing is patched).
  - `boot`: no cutover or hall redress is run (both would return "no Workspace.VenueV2"). `boot_precutover`, `hall_redressed` and `cutover` rows are replaced by `boot_postcutover` (configured layout redesign, venue LayoutVersion 2, Venue_Retired present, no VenueV2). A world not past the cutover fails that row and `boot` stops. The `[rbxtest] marker cutover` print is kept for the console audit.
  - `restore`: never patches Config; `config_restored` checks the layout still reads `redesign` and equals the baseline's; `edit_place_unchanged` compares against the snapshot.
- `tests/specs/rehearsal-baseline.spec.luau` (new, 19 checks): baseline accepted, pre-cutover and every single missing piece refused with the old message, Venue_Retired not a leftover, restore comparison, and the adapter's layout equals `Config.Venue.Layout`.
- `.claude/skills/studio-rehearsal/SKILL.md`: one Baseline line, plus the table rows and notes that described the old patch/cutover flow brought in line.
- `tools/rbxtest/studio/`: unchanged (the kit scripts do not assume the pre-cutover state).

## Criteria
| # | Criterion | Covered by |
|---|---|---|
| 1 | post-cutover place is a valid baseline | spec "a place past the cutover is a valid baseline"; `prepare` code |
| 2 | restore returns to the same state, never re-patches Config | restore no longer writes Config; spec for `differences`; code read |
| 3 | pre-cutover place still fails clearly | spec "a pre-cutover place fails with the old state in the message" |
| 4 | skill names the baseline in one line | SKILL.md diff |

`scripts/check.sh --summary`: 193113 checks, 0 failed, 159 spec files; type check, lint and format clean.

## Unverified
- The engine run (the scripted rehearsal on the playtest copy) is the verifier's job. Not checked here: that `DevCommands("audit")` reports `layout.venueVersion == 2` on the live place (read from `LayoutVersion` in `DevCommands.luau`), and that later phases (`world`, `living`, `mog_*`, `tournament_*`) pass on the current place; any failure there is a separate finding.
- Behaviour change to note: a pre-cutover place used to be the accepted baseline; it is now refused (the pack's criterion 3). `DevCommands("cutover")` and `("redress")` are untouched but the rehearsal no longer calls them.
- Old rehearsal reports in `docs/reviews/` mention rows `cutover` and `hall_redressed`; they are history, left as is.
