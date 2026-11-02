# HUD door stickers (ICON1, doors part)

Full-colour sticker PNGs for the HUD doors, 128 x 128, with a baked dark edge and foot
shadow, plus a white silhouette of each for the disabled and pressed tint. They are drawn
from the designer's SVG art in `docs/ui/hud-doors.html`; `scripts/art/door-stickers.html`
renders them (open it through a small local server and call `render(id, px, mode)`).

| File | Icons.luau key | Door |
|---|---|---|
| `door_spin.png`, `door_spin_white.png` | `door_spin` | Spin! (prize wheel) |
| `door_style.png`, `door_style_white.png` | `door_style` | Style (T-shirt) |
| `door_emotes.png`, `door_emotes_white.png` | `door_emotes` | Emotes (dancer) |
| `door_gift.png`, `door_gift_white.png` | `door_gift` | Daily gift |
| `door_goals.png`, `door_goals_white.png` | `door_goals` | Goals (clipboard) |
| `door_mog.png`, `door_mog_white.png` | `door_mog` | Mog (crown and zap) |
| `door_help.png`, `door_help_white.png` | `door_help` | Help (? coin) |
| `plus.png`, `plus_white.png` | `plus` | the shop "+" |

## Uploading (Daniel)

1. Creator Hub > Create > Decals (or Studio's Asset Manager > Images > Bulk Import) with the
   group **Aether Sim Studio** as owner. Upload all 16 files.
2. Each upload gets an asset id. Paste it into `src/client/Icons.luau` as `id = "rbxassetid://<n>"`
   (and `white = "rbxassetid://<n>"`) for the matching key. Until then the emoji glyph shows.
3. Image uploads go through Roblox moderation; if one is rejected, tell Claude which.

The sticker art uses the sticker-only colours Violet, Sky and Coral from the doors brief, which
are added to `UI.Colors` when the doors are built.
