# Preferences: game-design lane

What Daniel wants from games, modes, naming and the social loop. Read at PO session start; paste the **Brief slice** into game-design briefs. Sources: `docs/design.md`, `docs/trends.md` (header and the agent's guidance block), `CLAUDE.md` conventions, `docs/quality-lessons.md` (2026-11-03 and 2026-11-04 rows), memory note `ask-for-approvals-in-chat`.

## Brief slice

- **Originality and brands.** Games are original: no recreation of a specific existing game, no real brand names. The audience is young (13 to 15 and younger): run the ethics check for any reward, random or paid element; read `docs/review-policy-aura.md`, `docs/review-policy-odds.md` and `docs/review-policy-mog.md` before touching battles or wheels.
- **Naming.** Player-facing text says Aura, the game is "The Aura Arcade". Internal ids keep old names so saved data and remotes work (`mog`, Bagel Tennis is `SpellVolley`).
- **Fun is checked by a child's eye.** Streak, combo and near-miss displays only where they suit the game (Daniel, 2026-11-04); every scoring event still gets feedback. Objectives are clear in five seconds without reading; each game has a distinct hero visual; all arcade games share one shell and art system.
- **The arena** is empty unless a tournament runs; casual battles happen in a private arena and look like idling to others; people can watch tournaments, not private battles.
- **A battle screen shows one decision at a time** with an obvious clock and who is winning.
- **Social spaces come with people and seats** (a dance floor has a DJ and dancers; a lounge has sitters). NPCs can be challenged; a venue rebuild never silently drops an interaction.
- **Small removals use a config switch** (`Config.ArcadeSigns.Disabled`) so the item can return in one line.
- **Daniel decides policy and design-direction questions in the chat** (options, recommendation first), and the answer is recorded in the pack. A ticked box or silence is not approval.
- **Spec, then plan:** `game-designer` writes the card spec with Player goal and MDA, acceptance criteria, a Test plan and the trend it follows; it says which `docs/design.md` lines change.

## Rules Daniel has stated (with dates)

| Date | Rule |
| --- | --- |
| 2026-11-02 | Approvals and decisions are asked in the chat, with options and a recommendation, then recorded in the pack. |
| 2026-11-02 | A wheel shows what can be won (real prizes, rarities, odds), looks like a traditional wheel and feels exciting. |
| 2026-11-03 | The central arena is for tournaments only; private battles elsewhere. |
| 2026-11-03 | Rename mog to aura everywhere the player reads it. |
| 2026-11-04 | More arcade games, built on the shared kit; the Show Lounge, Jam Rooms and Sky Climb go (design pending). |
| 2026-11-04 | The arcade games' objectives must be exciting and clear, not bland. |

## Decisions Daniel made

- 2026-11-04: remove Show Lounge, Jam Rooms and Sky Climb, add a small arcade annex like the other annexes; queued behind the roof. Open: which annex, fate of the DJ, dancers, music and the Sky Climb achievement.
- The aura battle UI is the next card after the arcade cabinets.

## Corrections log

| Date | Correction | Change here | Req |
| --- | --- | --- | --- |
| 2026-11-04 | (seeded from memory notes, design docs and lessons rows) | whole page | none |
| 2026-11-04 | Not every arcade game needs a streak or combo display; add one (and a near-miss word) only where it suits that game. Every scoring event still gets feedback. | Brief slice, bullet "Fun is checked by a child's eye" | R-0024 |
