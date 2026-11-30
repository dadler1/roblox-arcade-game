# Card pack: hide aura battles for launch

Requirement: R-0066. Lane: game-design. Risk: medium (a server switch on remotes). Builder: Sonnet. Code review: yes, a short one, because the server refuses battle remotes (launch rule: remotes get a review). No verifier before launch.

## Summary

Daniel decided on 2026-11-30 to hide aura battles for launch. Battles need too much polish. The code stays in the tree. One Config switch turns every way into a battle off. The same switch turns them on again after launch.

## The switch

- Add one switch, for example `Config.AuraBattles.Live = false`, with a comment that cites R-0066. Read it in each place below. Do not delete battle code.
- The server is the authority. With the switch off, the server refuses every request that starts or accepts a battle (challenge, accept, rematch, tournament join, regular NPC battle). The client hides the controls, but the server check is the real gate.

## Acceptance criteria

1. With the switch off, a player sees no way into an aura battle:
   - no arena door or arena entrance (lock it or hide it. A player must not walk into a dead arena),
   - no Challenge button on a player, the HUD or a menu,
   - no battle NPCs (the regulars) in the venue, or they stand idle with no battle prompt,
   - no tournament sign-up,
   - no battle goal in Quests (daily or weekly). A player must not get a goal that nobody can finish,
   - no battle hint (`FirstHint`, `AuraHintBadge`) and no battle text in How to play,
   - no "Battle" entry in a menu or a door list.
2. With the switch off, the server refuses each battle remote with no error in the console.
3. The aura score and the aura chip stay. Pets keep their passive aura. Card `pet-aura` (R-0067) builds on this.
4. With the switch on, every battle path works as before (the specs that exist still pass).
5. No new console error in the C5 smoke rehearsal. With the switch off, the rehearsal adapter skips the battle and tournament stretches. It reports them as "skipped (R-0066)".

## Files (expected, the builder confirms)

`src/shared/Config.luau`, `src/server/MogService.luau`, `src/server/MogFlow.luau`, `src/server/TournamentService.luau`, `src/server/RegularService.luau`, `src/server/QuestService.luau`, `src/server/Venue.luau` or the arena dress (door), `src/client/Mog.luau`, `src/client/Menus.luau`, `src/client/Main.client.luau`, `src/client/FirstHint.luau`, `src/client/AuraHintBadge.luau`, `src/client/HowToPlay.luau`, `src/client/Quests.luau`, `tests/adapters/rehearsal.luau`, one new spec `tests/specs/battles-hidden.spec.luau`.

Do not touch `src/server/AuraService.luau`, `src/server/ProfileSchema.luau` or `src/server/DataService.luau`. Those belong to `pet-aura`.

## Test plan

- L1: `battles-hidden.spec.luau` checks the switch. The quest pool has no battle goal and How to play has no battle page. The server entry functions refuse when the switch is off.
- L2: a scenario sends a challenge and a tournament join with the switch off and gets a refusal.
- L3: the C5 smoke rehearsal runs on the final build (the PO runs it after `pet-aura`).
- One Studio capture of the lobby and the HUD at 750x381 shows no battle control.

## Notes

- Launch mode: smallest change. No new UI. No art.
- A venue edit in the saved place (the arena door) is a live venue edit. Prefer a code path that hides or locks the door at run time from the switch, so the place file does not change.
