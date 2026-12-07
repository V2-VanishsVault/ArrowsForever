# Arrows Forever

Set the color, size, style, and visibility of the minimap and world map arrows, and restyle the [TomTom](https://www.curseforge.com/wow/addons/tomtom) and [Zygor Guides](https://zygorguides.com/) waypoint arrows to match. For World of Warcraft retail, WoW: Forever, and Classic (Classic Era and Mists Classic). Formerly Dream Arrows Classic. A big THANK YOU to [Pajlada](https://github.com/pajlada) for the pajminimaparrow addon which inspired this one and from which the base code started life.

## Installation

Copy this folder into the game client's `Interface\AddOns` folder (each version, such as retail, Forever or Classic Era, has its own) and name it **`ArrowsForever`**. The folder name must match `ArrowsForever.toc`, or the game will not load the addon.

## Themes

Every style and color comes in three art sets:

- **classic** - the original Dream Arrows art, matching the Classic and Forever look
- **blizzard** - jewel-toned arrows set in gold, matching Blizzard's retail art
- **ellesmere** - flat arrows with thin dark borders, matching [EllesmereUI](https://ellesmereui.com/)'s own style

The default theme, `auto`, follows the style chosen in EllesmereUI (EllesmereUI Style → ellesmere, Blizzard Style → blizzard, Classic WoW UI or WoW Forever → classic). Without EllesmereUI it uses classic. If you change EllesmereUI's style, `/reload` or run `/af flush` to pick it up.

The blizzard and ellesmere sets are PNG files, made for retail and Forever. They may not show on Classic clients; use classic there.

## Available Commands

`/arrowsforever` works in place of `/af` for every command.

- `/af help` - show the help message listing available commands
- `/af theme [auto, classic, blizzard, ellesmere]` - pick the art set. `auto` is the default
- `/af color [amethyst, aquamarine, citrine, gold, jade, obsidian, ruby, silver]` - set the color of the arrows. `silver` is the default
- `/af flush` - re-apply the arrow textures
- `/af reset` - reset to the addon defaults
- `/af size [1-40]` - set the size of the minimap arrow (e.g. `/af size 20`)
- `/af style [arrow, hollow, orb, tear, 3d]` - set the style of the arrows. `orb` is the default
- `/af wsize [1-40]` - set the size of the world map arrow (e.g. `/af wsize 30`)
- `/af toggle [0-1]` - show or hide the world map arrow (e.g. to hide the arrow use `/af toggle 0`)

## TomTom

With [TomTom](https://www.curseforge.com/wow/addons/tomtom) 4.x installed, Arrows Forever adds an **Arrows Forever** theme to TomTom's waypoint arrow. To use it, type `/tomtom`, open **Waypoint Arrow**, and pick **Arrows Forever** under **Themes**.

- The waypoint arrow uses your Arrows Forever theme, style and color, and changes with them.
- Size it with TomTom's own arrow scale option.
- When you reach the waypoint, the arrow turns to point down and bounces.
- TomTom's red-to-green "facing" colors aren't used, so the arrow keeps the color you picked.
- TomTom's theme menu shows no preview picture for this theme.

TomTom's README lists its theme system as internal, so a future TomTom update could stop this theme from appearing. If that happens, the rest of Arrows Forever keeps working.

## Zygor Guides

With [Zygor Guides](https://zygorguides.com/) installed, Arrows Forever adds an **Arrows Forever** skin to Zygor's waypoint arrow. Pick it in Zygor's options, in the list where you choose the arrow skin (next to Starlight and Stealth).

- The waypoint arrow uses your Arrows Forever theme, style and color, and changes with them.
- Size it with Zygor's own arrow scale option.
- When you reach the waypoint, the arrow turns to point down and bounces.
- Zygor's icons for other states (stairs, boats, flight paths, waiting) still show, borrowed from Zygor's Starlight skin.
- Zygor's red-to-green arrow colors and its "metal" shine aren't used, so the arrow keeps the color you picked.

This was built against Zygor Guides Viewer Forever 1.6. The retail and Classic builds of Zygor use the same arrow skin system as far as is known, but they haven't been checked. If a Zygor build doesn't match, the skin simply doesn't appear and nothing else is affected. Zygor's own files are never changed.

Zygor doesn't change the player's minimap or world map arrow, so Arrows Forever's own minimap and world map arrows work alongside it.

## Minimap arrow on retail and Forever

On Classic clients the addon replaces the minimap arrow outright, as before. Retail and WoW: Forever run on the modern game client, which removed the `Minimap:SetPlayerTexture` function that Dream Arrows Classic used to replace the minimap arrow. Arrows Forever draws its arrow on top of the minimap instead and turns it to match the way you face. Because of this:

- The game's own arrow is still drawn underneath. Larger sizes and the `orb` style cover it best.
- In places where the game hides your facing (some instances and encounters), the custom minimap arrow is hidden and only the default arrow shows.
- If a future client brings `Minimap:SetPlayerTexture` back, the addon uses it automatically and replaces the default arrow outright.

## Editing the arrow art

The blizzard and ellesmere sets are drawn by [tools/generate_arrows.py](tools/generate_arrows.py) (needs ImageMagick 7 with SVG support). Change the colors or shapes there, then run:

```
python3 tools/generate_arrows.py
```

It rewrites `arrows/blizzard` and `arrows/ellesmere` and prints the path of a preview sheet for each. The classic set in `arrows/classic` is the original hand-made art and is never touched by the script.
