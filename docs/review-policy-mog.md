# Policy review: the mog flow (card P0-5)

Reviewed 2026-11-01 with the `roblox-policy-compliance` skill, against `docs/arcade-plan.md` sections 3c and 3d. Official pages were read on 2026-11-01. The ad standards page could not be fetched (404), so the advertising part is a non-final review. Roblox policy changes, so re-check before publishing.

**Feature reviewed:** a consensual best-of-3 rock-paper-scissors "mog" (moves Aura Farm, Disrespect, Goofy, played as equipped emotes), casual one-tap challenges and optional arena tournaments (NPC regulars fill brackets and the crowd), a cartoon cannon launch of the loser's stunt-double clone, NPCs that can be mogged, clip features, and the "mog your friends at the arena" wording.

**Verdict: conditional go.** Build MG1 and MG2 with the required changes below. Nothing found blocks the design, but three areas (harassment, the maturity label, the social-hangout classification) depend on how it is built and on Roblox's own judgement, so they stay open until the questionnaire and a private-publish check.

## Policy areas and risk

| Area | Risk | Summary |
|---|---|---|
| Violence and maturity label | Medium-low | Stays Mild if consequences are unrealistic; one realistic moment lifts it |
| Bullying and harassment | Medium | Humiliation mechanic plus a taunt category plus a public arena |
| Social hangout classification | Medium | Mogs are player-to-player interaction; wording and primary activity matter |
| Age access and communication | Medium | Mild games are open to ages 5-15; no confirmed age API |
| Paid random items and gambling | Low-medium | No stakes; watch random tournament drops and tie-break emotes |
| Advertising and creator promotion | Unverified | Ad standards page unreachable; "mog" copy and launch imagery to check |
| IP and originality | Low | Original animations and names only |
| Exploits and server authority | Low | Stunt double and server-held picks are the right design |

## Findings and required changes

**1. Violence and maturity label (Medium-low).**
- Roblox rates Mild for "implied or unrealistic depictions of violence"; Minimal allows only occasional mild violence, Mild allows repeated. If "any moment" has a realistic consequence, the label rises even if it happens once. Minimal and Mild are eligible for Roblox Kids (5-8) and Select (9-15); Moderate reaches Select and 16+.
- A cartoon cannon launch of a blocky avatar with no health, damage, blood or injury is unrealistic, so it should rate Mild with repeated frequency. NPCs count as targets too.
- **Required:** no impact, hit or injury effects; no "dead" or limp poses beyond a short comic spin; no blood or gore; cartoon sounds (boing, whoosh), not impact thuds; the stunt double never shows realistic harm; the real avatar is never moved. Answer the questionnaire with the most intense content a player can see (unrealistic, repeated).
- **Fallback if the label comes out Moderate:** replace the launch with the confetti pop.

**2. Bullying and harassment (Medium).**
- Community Standards ban bullying, trolling and harassment, and "singling out users or groups for ridicule, abuse, humiliation, or degradation", including targeted mistreatment campaigns. A mog is consensual and symmetric, but it is a public humiliation moment with a taunt category.
- **Required:**
  - Every mog is opt-in each time (one-tap accept); a "Duels off" setting; respect the Roblox block list (no challenge to or from a blocked user).
  - A declined challenge cools down for that pair (for example 10 minutes); a per-player challenge rate limit and a global cooldown; no repeat-challenge spam.
  - No free text anywhere in the mog. Callouts are preset and neutral ("A wins"); the loser's name is not in negative text.
  - "Disrespect" animations are playful presets only: nothing that mocks protected characteristics, no gestures with offensive real-world meanings, no imitation of disability, no sexual or violent gestures. Vet every emote in the family.
  - No public win/loss tallies or "most mogged" lists; the loser gets a consolation emote and a rematch button.
  - A report path on the mog UI and a way to leave at once.
- **Fallback:** if "Disrespect" is flagged or judged risky, rename the category (for example "Sass") and soften the animations.

**3. Social hangout classification (Medium).** A game whose "primary theme or activity is to talk to or interact with other players" is a social hangout (16+); mentioning hangouts in the title or description triggers it. Mog duels are player interaction, so the primary activity must be the arcade games and cosmetics, with the arena as one feature. **Required:** no "hangout" in the name, description or tags; answer the questionnaire honestly; recheck after the private-publish test. Roblox decides the classification.

**4. Age access and communication (Medium).**
- Roblox now has Kids (5-8) and Select (9-15) accounts; chat needs an age check and is off by default under 9. A Mild game can therefore reach young children.
- I found no confirmed developer API for an age band (`PolicyService` and `TextChatService:CanUserChatAsync` exist but need checking).
- **Required:** the mog uses emotes and presets, no free text; default casual challenges to friends and NPCs only until an age signal is confirmed; tournaments are opt-in (signing up consents to being paired, with a leave button); NPC names are fictional. Check whether `CanUserChatAsync` or `PolicyService` can gate the feature by age.

**5. Paid random items and gambling (Low-medium).**
- Nothing is staked on a mog and tournament entry is free. Gambling (including simulated) is banned, as is exchanging Robux or items of value for a game of chance.
- **Required:** never add wagering or trading around mogs; prefer fixed tournament rewards (a champion banner, a named emote) to a random cosmetic drop, or disclose the odds if a drop is random.
- Emotes come from paid-random wheels, so the **signature emote must not decide ties by which emote it is**: every player has a free default signature emote, and the tie-break is the same for all, so no paid or random item gives an advantage. Emotes change only appearance and reveal VFX.

**6. Advertising and promotion (unverified).** The ad standards page could not be read. Known: ads are not served to under-13s and not personalised under 18; ad creative should match what the game contains. **Required before MK1:** read the live ad standards; check the "mog" wording and any launch imagery (do not show a character being flung in a way that looks like an attack); disclose paid creator promotion as Roblox requires.

**7. IP and originality (Low).** Original move animations and names only; no licensed dances or logos. "Mog" and "Aura Farm" are common slang; "Mew" was removed from the moves because it comes from looks-ranking culture.

**8. Exploits and server authority (Low).** Picks are held on the server and revealed together; the stunt-double clone is server-created; the real avatar is never flung. **Required:** rate-limit and validate the challenge, accept and pick remotes; reject picks outside the window; cap simultaneous clones.

## Unresolved questions (need Roblox or a private-publish check)
1. The label the dashboard suggests for the cannon launch (Mild or Moderate).
2. Whether Roblox treats the arena as a social hangout.
3. Which age signal a game can read, and whether it can gate the feature.
4. The current ad standards text and what the creative must show.
5. Whether moderation accepts a category named "Disrespect" (cannot be pre-tested; fallback "Sass").

## Pre-publish checklist additions
- Questionnaire answered for the cannon launch, "repeated unrealistic violence", and re-answered if the effect changes.
- Title, description and tags contain no "hangout".
- Block list, Duels off, cooldowns and rate limits present and tested with two clients.
- All emotes vetted; no free text in mog UI; preset callouts only.
- Wagering and trading absent; tournament rewards fixed or odds shown.
- Ad creative and "mog" copy checked against the live ad standards.

## Sources
- Roblox Community Standards: https://about.roblox.com/community-standards
- Content maturity: https://create.roblox.com/docs/production/promotion/content-maturity
- Experience guidelines: https://create.roblox.com/docs/production/promotion/experience-guidelines
- Updates to content maturity and compliance moderation policies: https://devforum.roblox.com/t/updates-to-content-maturity-and-compliance-moderation-policies/3709028
- Age checks for chat: https://devforum.roblox.com/t/age-checks-to-access-chat-studio-team-create-and-links-on-roblox/4079702
- Roblox age-gated account tiers (Kids and Select): https://thenextweb.com/news/roblox-age-gated-account-tiers-kids-select-child-safety
- Roblox advertising standards (page unreachable on 2026-11-01): https://create.roblox.com/docs/production/promotion/advertising-standards
