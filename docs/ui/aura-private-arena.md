## UI brief: aura battle in a private neon ring (small)
Card: casual aura battles move to private rings · Trends brief: not re-read (small copy/fade change, no new trend applied; refs README patterns 2 and 8 only)

**Player goal & moment** — Accepted an aura battle; wants to be in the ring in under 2 s, then back where they were. Nothing to tap.
**Trend & benchmark** — H: sports games hide the loading swap behind a quick colour fade plus one banner line (we reuse our warp). M: matchmaking apps say "busy, try again" with a retry cue, no error tone (we keep it kid-soft, no red). L: lobby games show idle stand-ins as a name tag only (we keep that, no badge). Ours is the same fade both ways, so the player learns it once.
**Layout** — Phone landscape 750x381 first: no panel. Fade is a full-screen Ink frame (existing). Beat line and toast use the existing toast slot, top centre, below the Roblox bar, max width 60% of the screen (360 px on phone landscape, 241 px portrait, 560 px tablet cap), 44 px tall, 16 px text. No new SurfaceGuis. Portrait and tablet: same slot, same content.
**Layout map** — Only one region: Toast (anchor top centre, offset y 8 below the top bar, UIListLayout parent shared with all toasts, 8 px gap between stacked toasts, AutomaticSize Y with UISizeConstraint). Fade layer: full screen, covers everything, IntendedOverlap "warp fade"; controls are locked while it is up. Intended overlaps otherwise: none. No-overlap check: toast 44 px + 8 + 8 inside 323 px usable height on every state and device; a long copy of 40 chars at 16 px is about 290 px, fits 360, 241 wraps to two lines (88 px) and still fits. Stand-in name tag is a world BillboardGui that already exists.
**States** — Warp in: fade, beat line, ring. Warp back: fade, no line. Busy: toast, player stays put and unlocked. Target busy (challenger): existing toast. No regular free: hint shows icon only, no arrow. Error/loading/empty/locked: no change (the fade is the loading).
**Feedback map**
| Trigger | Visual | Sound (existing) | Timing | Reduced motion |
|---|---|---|---|---|
| Accept | Fade to Ink, cut to ring wide shot, fade in | Collect 0.45 (existing name) | 0.3 out, 0.3 in, inside the 1.2 s warp beat | cut with no fade, same line |
| Beat line | "Aura battle!" toast, Back pop 0.25 s, holds 1.2 s | Point 0.5 | at fade-in start | no pop, fade 0.1 s |
| Warp back | same fade, lands at old spot | Point 0.3 pitch 1.3 | 0.6 s total | cut |
| Busy | soft toast, shake none | Denied 0.4 | shows 3 s | static |
| Target busy | existing toast | Denied 0.4 | 3 s | static |
**Reward moment** — none (unchanged payouts).
**Copy** (aura only)
- Beat line: "Aura battle!" (2 words)
- All rings busy: "All aura rings busy. Try again soon!" (36 chars)
- Target busy (kept): "They're busy right now."
- Hint, no free regular: "Find someone to battle" with the existing regular icon, no arrow; Quests fallback: "Try an aura battle" (no arena word, no pad).
**Accessibility & no-chat check** — pass: 16 px text, cream on Panel >= 4.5:1, icon plus words, no chat needed, reduced-motion cuts.
**Ethics check** — pass: no countdown, no loss framing, no payment, busy copy blames nobody.
**Text budget** — Beat toast 2 words (limit 6); busy toast 5 words (6); hint 4 words (6); the ring itself has zero words (no signs).
**Immersion** — Hero visual is the ring seen in the wide shot: Magenta floor ring, Purple walls, Ink floor and roof, 2 spot cans, thin Cyan glows. The idle stand-in is diegetic: the avatar in the arcade with a name tag only. Cover-the-words test: pass (a glowing ring says "fight here").
**Usability and consistency self-check** — U1/U9 two-word copy; U2 no buttons added; U4 n/a (no new targets); U6 the fade starts on accept in 0.1 s; U7 busy and target-busy designed; U8 warp back always happens, Leave pill keeps working; U5 toast stacks, no overlap. S1-S8 reuse the existing toast and MogCutscene fade (references: src/client/MogCutscene.luau warp, existing toast helper in Main.client), tokens UI.Colors.Text/Panel/Ink, UI.Font, text 16, radius 12, spacing 8. References README pattern 2 (outlined toast type) and 8 (even gaps).
**Quality score** — 1 Clarity 5, 2 Feedback 4, 3 Reward n/a (4), 4 Visual 4, 5 Motivation 5, 6 Access 5, 7 Polish 5, 8 Immersion 4, 9 Text load 5, 10 Fun 4: 44/50, none under 4.
**New tokens/components** — none. Copy strings go in Config.
**Acceptance criteria** (tags for the card pack)
- [UI-1] Warp in and back stay within the existing 1.2 s warp beat (fade 0.3 s out + 0.3 s in), measured.
- [UI-2] Beat toast "Aura battle!" shows once per battle; busy toast 5 words, at most 40 chars, 16 px or more, contrast 4.5:1.
- [UI-3] No toast or fade overlap on 750x381, 401x778, 1375x1032 (overlap-audit zero unintended).
- [UI-4] Busy toast appears within 0.1 s of the request, the player stays unlocked; sound is an existing Sfx name.
- [UI-5] Reduced motion: no fade or pop, same text.
- [UI-6] Hint and Quests copy contain no "arena" and no arrow for casual play; all new text says "aura".
- [UI-7] Stand-in at 15 studs shows the name tag only: no badge, no opponent name.
**Mockup** — docs/ui/aura-private-arena.html
