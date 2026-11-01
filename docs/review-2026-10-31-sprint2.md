# Sprint 2 review, 2026-10-31

Findings from the sprint 2 build (T1, W1, W2, L1, L2, G1, G2, E1), the first-session playtest and the UI review on phone and tablet. Each item is a card you can paste into Trello, with a label. Nothing here is on the board yet (cards are written to Trello only when Daniel asks).

Sources: the `playtester` first-session pass (its report was returned inline; the notes below are from it), the UI review on iPhone 17 Pro landscape (750x381) and portrait (401x778) and an iPad Pro 13in, and the card comments.

---

## Player-facing

### S1. Show a new player what to do first `Onboarding`
- **Problem:** after spawning, a new player sees the HUD buttons and a ticket counter at 0. Nothing says what to do. The nearest game seat (Snake_1) is 115 studs from spawn (about 7 s); the prize wheel prompt is 49 studs away.
- **Acceptance criteria:**
  - [ ] A first-session hint points at one nearby action (a short line plus an arrow or beam to the nearest free game), and goes away after the first match.
  - [ ] Time from spawn to first seat is measured by the `playtester` and is under 15 s for a new profile.
  - [ ] The hint respects reduced motion and doesn't cover the HUD on phone landscape.
- **How to test:** `("resetProfile")`, then a first-session pass; check the hint on phone landscape.

### S2. Give the wheel reveal a way out and a way to spin again `UI`
- **Problem:** after a spin the Prize Wheels window shows the reveal card with only an X; the Spin buttons are gone and the card stays open.
- **Acceptance criteria:**
  - [ ] The reveal shows a primary "Spin again" (when the player can afford it) and a quiet "Done", both 44 px+.
  - [ ] The odds and cost stay visible; no near-miss effects.
- **How to test:** spin each wheel with `("tickets", 500)`; check phone landscape and portrait.

### S3. Stop stations seating players who only walk past `Tech`
- **Problem:** the playtester ended up seated at `RunEscape_3` after seating at `MountainRacers_1` without being told to. `RunEscape_3.Seat1` is a real `Seat` with `Disabled = false`, so touching it can auto-sit a character. Not reproduced.
- **Acceptance criteria:**
  - [ ] Cabinet and table seats are disabled (or sit only through the prompt), so walking over a seat never sits the player.
  - [ ] A Lune or Studio check lists every `GameStation` seat and its `Disabled` state.
- **How to test:** walk through each zone with `character_navigation`; confirm no unexpected `InGame`.

### S4. Phone HUD: readable side buttons, Sprint button on screen `UI`
- **Problem:** on a phone the HUD side buttons (Customize, Emotes, How to Play, Spin!) have tiny captions; in portrait the Sprint touch button sits off-screen (x 403-448 of a 401 px viewport); on phone landscape the ticket pill overlaps the results panel edge by about 14 px.
- **Acceptance criteria:**
  - [ ] HUD captions are 16 px or the buttons are icon-only with a 44 px target.
  - [ ] The Sprint button is fully on screen in portrait and landscape.
  - [ ] Nothing in the HUD overlaps the results panel on phone landscape.
- **How to test:** `scripts/studio/measure-ui.luau` on phone landscape, portrait and tablet.
- **Skills:** `hangout-ui-style` (device matrix), `roblox-mobile-playtest`.

---

## Tech and economy

### S5. Run the economy analysis for the longer Mountain Racers round `Economy`
- **Problem:** L2 sets a clean run to about 70 s (the hand-made track took about 47 s) while payouts stay the same, so tickets per minute drop for Racers; the card said payouts were unchanged and no `economy-analyst` run was done. Run and Escape token points now range 60-90 (hand-made course: 84) and bot drops are not counted in that range.
- **Acceptance criteria:**
  - [ ] `economy-analyst` reports tickets per minute for Racers (practice and place payouts) before and after, and for Run and Escape with bot drops.
  - [ ] If the fair-first targets worsen, `Config.MountainRacers.Gen.TargetSeconds`, the payouts or `TokenPointsMax` are adjusted.
- **How to test:** `lune run tests/run economy`; economy report in the card comment.

### S6. Find and fix the repeating asset error `Tech`
- **Problem:** the console shows `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` three times at every start. The id is not in `src`, so it is in the saved venue (a Decal or texture of the wrong asset type).
- **Acceptance criteria:**
  - [ ] The instance using the id is found (search the Venue for `203785492` in `Texture`, `Image`, `SoundId` and mesh properties) and replaced or removed.
  - [ ] A playtest console is clean at start.

### S7. Upload the icon PNGs and import the CC0 art packs `Art`
- **Problem:** `Icons.luau` draws glyphs because no icon images are uploaded; G2 asked for Kenney sprites that are not imported; E2/E4 need the Kenney and Quaternius packs. These are Daniel's manual steps.
- **Acceptance criteria:**
  - [ ] About 14 white icon PNGs (Lucide, Tabler or Kenney UI, licences noted) are uploaded to the group and their ids set in `Icons.luau`.
  - [ ] The Kenney platformer and sports packs and the Quaternius packs are imported into `ReplicatedStorage.Assets.Venue` (3D Importer), with licence files noted in `docs/`.
  - [ ] G2's sprite criterion is then built: bot, token and door sprites that match the Sim collision boxes.

### S8. Fix the stale compass labels in `docs/design.md` `Docs`
- **Problem:** `design.md` calls the karaoke rooms "south-west" and the Sky Climb "south-middle", but by `Venue.luau`'s compass (north is -z) they are north-west and north-middle (flagged by `game-designer` in `docs/venue-plan.md`).
- **Acceptance criteria:**
  - [ ] The labels in `design.md` match `Venue.luau` and `docs/venue-plan.md`.
  - [x] Daniel's answers to the 5 open questions are recorded in `docs/venue-plan.md` section 8 (2026-10-31).
  - [ ] Daniel signs off the rest of the venue plan before E2-E4 start.
