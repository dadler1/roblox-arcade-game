# Policy pass on the battle move names (DRAFT, UNSIGNED)

Card: R-0046 (Battle moves, slice A), decision DM10 of `docs/cards/aura-moves-loadout.md`. Done for card e5414d, 2026-11-23, with the `roblox-policy-compliance` skill.

**Status: DRAFT. Nothing here switches anything on.** `Config.Moves.Enabled` stays off. Daniel reads this and signs it with Gate G (`docs/reviews/policy-gate-g-draft.md`, section 7). Then a builder copies the signed text into `docs/review-policy-aura.md` as the "Battle moves" section that AC22 needs. This pass gates milestone M5 only.

## Limits of this review

This session did not open the live Roblox pages. The rules below come from the earlier reviews (`docs/review-policy-aura.md`, `docs/reviews/policy-gate-g-draft.md`), which read page summaries. Treat this as a non-final risk review. Before Daniel signs, someone must read the Community Standards and the Creator Hub pages again.

Policy areas checked: harassment and ridicule, real people and likeness, brands and mascots, and intellectual property. Also hate and stereotypes, medical harm, appearance ridicule, gambling imagery, paid random items, and chat filtering. The move list is the one in section 7 of `docs/cards/aura-moves-loadout-spec.md`. No source file holds the list yet (`BattleMoves` is not built), so this pass reads the card.

## Result

Risk level: low. One name needs Daniel's decision. Two names get a watch note. The other 16 pass.

| # | Name | Verdict | Note |
| --- | --- | --- | --- |
| 1 | Sigma Stare | **Daniel decides** | See the section below. |
| 2 | Starter Shuffle | Pass | Generic. It replaced "Default Dance", which names a specific game's stock emote. |
| 3 | Spotlight Glide | Pass | It replaced "Looksmaxxing" (appearance rating). The new name has no body or face reference. |
| 4 | Rubber Chicken Rodeo | Pass | It replaced "Chicken Jockey" (a game and film reference). A rubber chicken and a rodeo are generic words. |
| 5 | Ticket Storm | Watch | "Ticket" is the game's currency. The move is a pretend gesture. The icon and the description must not show Robux, real money, or a real prize. |
| 6 | Brain Freeze | Pass | It replaced "Lobotomy Technique" (medical harm). "Brain freeze" is a common word for a cold-drink headache. |
| 7 | Snack Tax | Watch | It keeps the shape of a meme, but it teases nobody and has no person's name. The word "tax" must not appear next to a real ticket amount (no hint that a move takes tickets). |
| 8 | Double Take | Pass | Generic. |
| 9 | Milkshake Wobble | Pass | It replaced "Grimace Shake" (a brand mascot and product). Keep the art free of a purple blob, a mascot shape, or a brand cup. The "wobble" is the pose only, so no art may mock a body shape. |
| 10 | Thunder Stomp | Pass | It replaced "Balkan Rage" (a regional stereotype). |
| 11 | Cosmic Calm | Pass | Generic. |
| 12 | Hype Overload | Pass | It replaced "Kai Cenat Rage" (a real streamer). |
| 13 | Name in Lights | Pass with a rule | It replaced "Quandale Dingle" (a real person's meme). The words are a common phrase. If the world plaque shows a player name, it must use the filtered display name that the game already uses for the aura plate. |
| 14 | Slow-Mo Turn | Pass | It replaced "Negative Canthal Tilt" (appearance ridicule). |
| 15 | Encore Bow | Pass | Generic. |
| 16 | Crown Catch | Pass | Generic. |
| L1 to L3 | Big Wave, Victory Spin, Arcade Champion | Pass | These are existing catalog emote names. They are linked, not new. |

## Sigma Stare

- "Sigma" here is slang from the "sigma male" meme. Many players aged 9 to 15 use it as a general word for "cool". The meme also comes from a culture of rank and status among men, and some of its creators sell a harsh picture of gender roles.
- I found no Roblox rule that bans the word in developer-made text. The Community Standards ban harassment, hate and ridicule. This name does none of those. The move description is about the mover only ("folds arms and gives the camera a slow, cool stare").
- Risk: a reviewer or a parent can read it as a meme tied to a harsh culture. The slang also changes fast, so the name can age badly or gain a new meaning.
- Option 1: rename to **Cool Stare**. This is the safe option. It costs one string and the `SigmaStare` id. The id is in the frozen list, so rename it before the first build and the first save.
- Option 2: keep the name. Then Daniel accepts a low risk of one moderation question.
- My recommendation: option 1. The move loses nothing, because the move is the pose and not the name.

## Rules for every move (to copy into the signed section)

1. A move name or description never names a real person, streamer, brand, mascot, game, film, or song.
2. A move never ridicules a body, a face, a medical condition, a region, or a group.
3. A description is about the mover only. It never mentions the opponent.
4. No move text or icon shows Robux, real money, or a real prize.
5. The ten replaced names must not appear in the game, its tests, or its store text. They are: Kai Cenat Rage, Quandale Dingle, Grimace Shake, Chicken Jockey, Balkan Rage, Lobotomy Technique, Looksmaxxing, Negative Canthal Tilt, Default Dance and Fanum Tax. A grep of `src` and `tests` on 2026-11-23 found none. The only hit for "sigma" is a statistics variable in `tests/specs/wheel.spec.luau`. Add the ten names to the AC21 blocked-term scan.
6. A new move name needs this pass again before release.

## Unresolved questions for Daniel

- Keep or rename "Sigma Stare"? (Recommended: rename to "Cool Stare".)
- Does the world plaque for "Name in Lights" show the player's name, or only the move name?
- Who re-reads the live Roblox pages before Gate G is signed?

## Sign-off block (copy to Gate G after Daniel decides)

```
Battle move names (R-0046, DM10)
  "Sigma Stare"  [ ] keep   [ ] rename to: ______________________
  Rules 1 to 6 above   [ ] accepted
  Signed: ______________   Date: ____________
```
