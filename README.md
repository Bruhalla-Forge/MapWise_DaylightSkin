<p align="center">
  <img src="Media/logo.png" alt="MapWise Daylight Skin logo: a folded map with a compass in front of a setting sun over hills" width="128">
</p>

# MapWise Daylight Skin (DaylightUI Plugin)

A World of Warcraft addon for **WoW: Forever** (client 1.60.1, Interface 16001). It gives the **MapWise** world map window [Daylight UI](https://daylightui.com)'s look, and moves MapWise's settings into a section of Daylight UI's options window. MapWise keeps working exactly as before.

Players: the easiest way to get it is **CurseForge** (search for "MapWise Daylight Skin"). Its page has the full feature list and screenshots.

## What it does

- Draws MapWise's buttons, tabs, lists, search boxes and panels in Daylight UI's colours, and puts Daylight UI's window frame around the map window. The map itself (terrain, icons, pins) isn't touched.
- Switches MapWise's text to your Daylight UI font and colours.
- Follows Daylight UI live: change the accent colour, theme or font and the map window updates, even while it's open.
- Adds a MapWise section under **Plugins** in Daylight UI's options. It edits MapWise's own settings, so both addons always agree.
- Fixes two problems that come from running both addons together: a blank quest log after switching tabs, and Daylight UI's resize grip breaking MapWise's layout.

## Requirements

- [Daylight UI](https://daylightui.com)
- MapWise
- Optional: Daylight UI's **Game window skins** module, for the look and the resize grip fix. The settings section works without it.

## Installing from this repo

1. Install Daylight UI and MapWise.
2. Download or clone this repo into the Forever client's `Interface\AddOns` folder. The folder must be named `MapWise_DaylightSkin`, exactly like the `.toc` file, or the game won't load it.
3. Log in, or `/reload` if you're already in game.

`README.md`, `CurseForge.md` and `.gitattributes` aren't part of the addon. The game ignores them, and they're left out of the CurseForge download.

## How it's built

- It is a Daylight UI plugin and uses only Daylight UI's public plugin API.
- It never edits Daylight UI's or MapWise's files. Every change to MapWise is made at runtime through a single wrapper that remembers how to undo it.
- If anything in the skin errors, for example after a Daylight UI or MapWise update, the skin turns itself off and hands everything back. MapWise returns to its own look, and one line in chat says why.
- It never touches protected frames during combat.

| File | What it does |
|---|---|
| `Core.lua` | Chat output, the undo-able wrapper (`ns.Replace`) and the safety switch |
| `Controls.lua` | Paints MapWise's buttons, inputs, list rows, tabs and panels |
| `Text.lua` | Moves MapWise's window text to Daylight UI's font and colours |
| `Shell.lua` | Daylight UI's window frame and accent line around the map window |
| `Fixes.lua` | The resize grip and quest log fixes |
| `Plugin.lua` | Registers the plugin and builds its options section, and points the map's gear button there |
| `Skin.lua` | Registers the skin with Daylight UI and repaints when Daylight UI's style changes |

## Reporting bugs

Open an issue here, or leave a comment on the CurseForge page. A screenshot helps, and so does any error text from BugSack.

## Licence

GPL-3.0. See [LICENSE](LICENSE). Copyright ExGadris.

This is an independent, free plugin. It isn't made by or affiliated with the authors of Daylight UI or MapWise, and it contains no code or art from either. MapWise is by MaeX78.
