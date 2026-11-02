# Game ideas inbox

How an idea becomes a vetted requirement (run by the scheduled task `game-ideas-intake`, every 3 hours).

1. **Submit.** Add a card to the **Game Ideas** list on the "Roblox Agile Sprint Board" in Trello. A short pitch is enough: the name, the player fantasy, what players do, anything you know about rewards. More detail is welcome. Edit the card or add a comment to update an idea; the next run picks the change up.
2. **Vet.** Each run reads new or changed cards and runs the design agents on each one: `game-designer` writes the spec, `ui-designer` the UI brief and mockup where there is a screen, and `economy-analyst` checks anything that touches tickets, prizes or prices. The `card-pipeline` agent checks they agree and writes one card pack to `docs/cards/<slug>.md`.
3. **Decide.** Daniel reads `docs/ideas/inbox.md` (one line per idea: status, lane, risk, the decisions it needs) and approves, changes or declines. Nothing is built from an idea until Daniel approves its card pack.

What the vetting always checks (so ideas get a straight answer early):
- **Original, not a recreation.** Games must be original: no recreations of specific existing games, characters, maps or brands. An idea inspired by one is rewritten into an original concept, or marked "needs a rewrite".
- **Policy and audience.** The audience includes children. Violence, gambling-like mechanics, paid random items and chat features are checked against Roblox's rules.
- **Economy.** Tickets are earned, not bought into advantage: no change may add an unbalanced ticket source or sink.
- **Fit.** The idea has to fit the arcade (a cabinet, a minigame, a prize, a venue feature) and the soft-launch plan in `docs/arcade-plan.md`.

Files here:
- `inbox.md` is the digest the scheduled task keeps up to date.
- `ledger.json` records which Trello cards were processed and when, so a card is not redone until it changes.
