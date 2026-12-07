# Changelog

## 2.0.0 - Arrows Forever

### General

- Renamed from Dream Arrows Classic to Arrows Forever
- One addon for World of Warcraft retail (120107), Forever (16001), Mists Classic (50504) and Classic Era (11509)
- New slash command: `/af` (or `/arrowsforever`) replaces `/da`
- Settings are now saved in one table, `ArrowsForeverDB`. Settings from Dream Arrows Classic do not carry over
- On retail and Forever the minimap arrow is drawn over the minimap and rotated to your facing, because those clients no longer have `Minimap:SetPlayerTexture`. The game's own arrow still shows underneath. Classic clients still replace the arrow outright
- The world map arrow is re-applied each time the map opens
- Three art sets for every style and color: `classic` (the original art), `blizzard` (retail-style, set in gold) and `ellesmere` (flat, for EllesmereUI). Pick one with `/af theme`
- `/af theme auto` (the default) follows the style chosen in EllesmereUI, and uses `classic` without it
- Added `tools/generate_arrows.py`, which draws the blizzard and ellesmere sets
- TomTom support: an "Arrows Forever" theme for TomTom's waypoint arrow, chosen in TomTom's options
- Zygor Guides support: an "Arrows Forever" skin for Zygor's waypoint arrow, chosen in Zygor's arrow skin options

### Bug Fixes / Improvements

- Invalid sizes, colors, and styles are now rejected instead of being saved
- The `style` command's help now lists the `3d` style
- Removed the broken `strata` command, which called a function that did not exist
- The addon no longer creates global variables such as `Color`, `Size`, `split`, and `delay`

## 1.5.1

### Bug Fixes / Improvements

- FIXED: Arrows not loading on startup in some cases

## 1.5.0

### General

- Restructured the project to make it cleaner
- Added reset command to return to the addon defaults
- Added 4 new styles of arrows to choose from (original is 'orb'):
    - arrow (Player Arrow Only)
    - hollow (No-fill arrow with a glow)
    - tear (orb is replaced with a teardrop)
    - 3d (No-fill arrow with a glow that is beveled)

### Notes
If the glow on the hollow and 3d options prove to be received positively I will add glow options to all of the other styles and no glow options to those two

## 1.0.2

### Bug Fixes / Improvements

- Missed one junk file. removed

## 1.0.1

### Bug Fixes/Improvements

- Removed junk files (.DS_Store)

## 1.0.0

### General

- First Public Release

### Feedback

For bug reports and suggestions, please use the issue tracker on GitHub

### Localization

If you would like to see this localized for your primary language, and are willing to help translate it, please use the issue tracker on GitHub
