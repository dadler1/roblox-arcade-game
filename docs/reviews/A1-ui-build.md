# A1-ui build report

Date: 2026-11-23. Builder: `a1-batch`. Offline only: no Studio, no Trello, no push. Each commit ran `scripts/check.sh` through `scripts/commit-lock.py`.

## Cards

| Card | Status | Commit |
| --- | --- | --- |
| e5454e IntendedOverlap marks | DONE | a52dfc2 |
| dc8431 Wheels window on UI.window | DONE | 77b6409 |
| 816f59 Quests and Aura re-flow | SKIPPED | none |
| d656dd Drawn flame, gift, lock | DONE | 01fa37c |
| c8e2fb Snack icons | DONE | 9a8ecc4 |
| d778fc Results gap, spinner | DONE | c39bcd7 (the spinner itself is in 01fa37c) |
| f55135 Tournament toast icon | DONE | c6ea9a6 (shared with 38d8ab: one file, Main.client) |
| 8b6022 Arcade rubric calibration | DONE | 9209f0d |
| 38d8ab Counter and readout rule | DONE | c6ea9a6 |
| 8ba094 Wheel list mockup | DONE (judges not run) | 3d19a19 |
| a8a7b4 Goal done icon | DONE | 47d7d8c |
| 71a58a ScreenGui ZIndex spec | DONE | d5dc2e3 |

## Per card

**e5454e.** `shared/LayerReasons` gives every `TableArt` part a reason (key Base and Face, plaque Lip, Base and Bulb, ring, pit, props). `TableArt.box` sets the mark. 

`DrawnIcons` marks each icon root with scope "inside". UIArcade marks the stub notches, Tix and the wheel art. UI marks the two bars of the close X. Spec: `layerreasons`. Not verified: the strict audit reading 0 (needs the Studio verify pass).

**dc8431.** `WheelMenu.openPanel` now builds `UI.window` with the ticket stub and the plus beside the red Close. `WheelLayout.frame` uses `WindowLayout.size` and a 52 px header. Refusals in the tab are the longest words that fit (`WheelLayout.fitMessage`).

Specs: `wheellayout`, `hudlayout`. Not verified: the look and the Studio audit. Wheel detail and reveal panels also moved (they share `openPanel`).

**d656dd.** New drawn kinds gift, flame, spinner. Icons gift, flame, lock and spinner are drawn and have no glyph fallback. `UI.icon` reads an `accent` token. 

Gift captions, the locked Goals note and a locked door badge draw their icon beside the words. 

`UI.setButtonState` shows the drawn spinner. I removed the `door_gift` emoji fallback. Specs: `drawnicons`, `windowlayout`. Not verified: how the icons look.

**c8e2fb.** New kinds bagel, slush, cola. Seven snacks, seven distinct kinds (spec).

**d778fc.** Results `gap` 2 to 4 and `heroGap` 8 to 4, so the card height does not change (the short phone has no spare room). The spec pins the scale, the gaps in the computed layout and the spinner.

**f55135 and 38d8ab.** TournamentService sends the key `trophy`. The client writes the chat line with no icon text and shows a toast with the drawn icon (`announce` spec). 

`HudStepAside.shouldRebuildReadout` is the pure rebuild rule, with a behaviour spec that replays phone, tablet and results card. Only the counter applier writes `ticketButton.Visible` (the spec counts the writes). 

The results handler sets `resultsOpen` and calls `applyHud` where it wrote the counter. The Announce copy is longer than the 6 word toast budget: a Backlog item.

**8b6022.** 13 of 13 planted arcade lines confirmed. The good fixture also got defect votes on 7 lines (A1, A2, A3, A5, A6, A14, A15), so the fixture needs pixel art. Details in `docs/reviews/judge-v2-calibration.md`.

**8ba094.** Wheel list frames show prize chips and the Odds button as built. Two more stale table cells fixed in the board games mockup. Audit: the three wheel frames pass. Not done: the perceptual judges (about 76k tokens each in the old agent, about 18k in the lean one). Details in `docs/reviews/ui-art-and-content-mockup-judge-v2.md`.

**a8a7b4.** New kinds footprints, pin, emote, hanger, frame, note, heart. Icons heart, flag, bolt and shield are drawn. A spec checks every `Config.Quests.Pool` and `Config.Perks.Kinds` icon resolves to a drawn kind. Not done: the capture at three sizes (Studio).

**71a58a.** The `hudcentring` spec lists every Global ScreenGui with a reason. Read and safe: AuraTags, BumperDrive, ClashMeter, FirstHint, FriendPins, MogCutscene, Progress, Seat, Menus, Quests, Tournament, TicketFly, UIKitGallery. Global by design (Door and GameHud layers), spot read only: Hud, Game. Known minor issue: Mog (the report card raises its words by hand, a chunky button's gloss stays at z 1). I switched no gui to Sibling: that needs a Studio capture.

## Skipped: 816f59

The Quests panel already has the mockup's two columns and rows. The differences from `docs/ui/ui-window-family.html` (frames quests-750x381 and quests-401x778) are:
- The mockup puts the reward chip in the bar row, right of the count. The build puts it in its own column left of Go.
- The mockup's Goal days block is a flat column with a divider and 190 px width. The build uses a 196 px card (`weeklyCard`).
- The Aura Battles panel was not compared.
A re-flow changes the pixel layout of two screens. Only Studio can check it. The measured mockup frames pass M1 to M9. Question for the PO: re-flow now and verify in the Studio pass, or accept the current layout?

## Leftovers

- Studio verify pass for e5454e (strict audit 0), dc8431 (Wheels window, all three devices), d656dd, c8e2fb and a8a7b4 (icon looks at three sizes).
- Add a `LockShare` to `Config.Doors` for the lock badge. Another agent held Config, so the lock reuses `TickShare`.
- Announce toast copy over 6 words.
- Mog report card gloss at z 1 (71a58a).
- Mockup judge round for the new wheel chips.
- Calibration fixture needs pixel art.
