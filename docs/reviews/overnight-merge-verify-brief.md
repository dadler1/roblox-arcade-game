# Verifier brief: overnight-merge wave (not started)

Filled from `docs/product/verifier-brief.md`. Start it only after Daniel allows the Studio HTTP address (Trello 246) and the venue backup below has run.

**Task.** Verify requirements R-0027, R-0043, R-0044, R-0045, R-0047 and R-0048 (wave `overnight-merge`): run each acceptance check in the ledger, attach evidence, and set `verified` only where every criterion passes. Do not fix anything.

**Code under test.** `main` at b490657 or later: aura P8 (fffd4c5), progression (fbdfb9e), Fizz Float (9830b1c), bumper cars (7594a3a), ball pit (1f01c06). Reports: `docs/reviews/cloud-aura-p8-report.md`, `cloud-progression-report.md`, `cloud-fizzfloat-report.md`.

**Decisions already made (do not re-open).** Fizz Float pays tickets through the shared arcade pool (Daniel, 2026-11-15, ledger R-0027). `Config.AuraClash.Enabled` is gone; `PerksLive` and `Perk.ScoresOutcome` stay false until Gate G.

**Order of work.**
1. **Offline first.** `scripts/check.sh --summary` once; spec names: `economy`, `fizzfloat`, `replaycontract`, `aura`, `bumper`, `ballpit`.
2. **Venue backup before anything changes the place.** Ball pit changes `Venue.ensure`. Start `scripts/studio/backup-receiver.py`, run `venue-backup.luau` with `execute_luau`, check the fingerprint (steps in `scripts/studio/README.md`). Blocked until card 246 is done; if it is still blocked, mark every venue criterion NOT VERIFIED and stop the Studio stretch.
3. **Studio stretches** (one lock each, at most 5 minutes): `studio-rehearsal` rows for the stations, the new cabinets (Fizz Float, bumper cars, ball pit) and the arcade pool; a Clash round on the playtest copy (P7 effects, P8 with RPS gone); a daily-pool walk (full rate for the first 20 per game, half after, never 0; UTC day roll).
4. **Phone check (Trello 257 part 2).** Fizz Float has about 350 field instances against a budget of 160: measure on a phone in the device simulator and report the frame cost. Waive or ask for coarser art; do not change the art yourself.
5. **UI requirements:** the progress UI and the clash overlay on phone, tablet and desktop with measured numbers (`measure-ui.luau`); phone landscape 750x381 first.

**Known risks to look for.**
- Fizz Float merge was hand-resolved: check the payout path pays through `payPooled` and that the second run pays 10, the third 6 (scenario `fizzfloat`).
- The profile still holds an unused `fizzFloat` legacy record in `src/server/ProfileSchema.luau`; note it, do not remove it.
- Progression P4's last fit fix was never re-reviewed: look at that screen first.
- Ball pit and bumper cars are phases P1 to P2 only; verify only the criteria those phases claim.

**Do not.** Edit game code, `Config`, or the ledger beyond status, evidence, verifiedBy, verifiedOn and notes; use Studio without the lock; mark `verified` on a partial pass.

**Owner id and claims.** `verifier-overnight-merge`; claim `docs/product/ledger.json` and `docs/reviews/overnight-merge-verify*`.

**Report (at most 15 lines).** Commit hash first; a table of requirement id, result (verified, failed, blocked), evidence path; failures and what stayed unverified and why. Detail goes in `docs/reviews/overnight-merge-verify.md`, ending with the five-line Hand-off block of `docs/product/ticket-template.md`. List every unverified criterion as an outstanding item so the PO can log it as a Backlog card.
