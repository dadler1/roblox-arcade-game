# Build report: new-games-mastery-quests (R-0077)

Done: Config only. `Mastery.Tracks` gains FizzFloat, MoleMallet, BottleSplash, SnackTray, TowerStack (15 tracks, limit 24).
`Quests.Arcade` gains the four missing games. `BestScores.Games` and `Units` gain the four missing games
(units: points, waves, trays, floors). The stale Fizz Float comments are removed.

Specs: mastery (five ids give 10 XP for 60 s; every GameRegistry game has a track; exemption list is empty),
quests (five games count as arcade plays), bestscores (five games listed, have units, first score is a best).
One old mastery check counted all tracks as 10: it now uses the first 10 tracks.

Not changed: payouts, caps, quest reward amounts. Pair id: no board change made; co-op scores use the existing
per-player record path (BoardService.record). Unverified: the board display for co-op games in Studio (no Studio use).
