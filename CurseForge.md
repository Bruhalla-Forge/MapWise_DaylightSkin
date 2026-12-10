# MapWise Daylight Skin (DaylightUI Plugin)

**Gives the MapWise world map Daylight UI's look and moves MapWise's settings into Daylight UI's options window.**

If you play with both [Daylight UI](https://daylightui.com) and **MapWise**, the map window has been the one place that still looked like a different game. This plugin dresses MapWise's map window in Daylight UI's style and gives MapWise a home in Daylight UI's options. MapWise keeps working exactly as before.

Made for **WoW: Forever**.

---

## Features

### Daylight UI's look on the map window
- MapWise's buttons, tabs, lists, search boxes and panels are drawn in Daylight UI's flat colours, with your accent colour on hover and selection.
- Daylight UI's window frame and accent line go around the outside of the map window.
- All of MapWise's text uses your Daylight UI font, outline and text colours. Most coloured text that carries meaning, such as red, green or blue, keeps its colour.
- The map itself (terrain, icons, pins, fog of war) isn't touched.

### Follows your style
- Change your accent colour, theme, window style or font in Daylight UI and the map window switches straight away, even while it's open.

### MapWise's settings in Daylight UI's options
- MapWise gets its own section under **Plugins** in Daylight UI's options window, with its own icon.
- The section has six pages:

| Page | What's on it |
|---|---|
| **Map** | Map mode, map style, zoom options and display toggles |
| **Icons** | Icon size and opacity on the map and the minimap |
| **Filters** | The game's map filters, places, herbs, ore, fishing spots, and gathering other addons' map buttons |
| **Instance positions** | Your position, party members and raid members on dungeon and raid maps |
| **Navigation** | Following, route planner, guides, zone and dungeon lists |
| **About** | The skin's switch, and MapWise's own settings panel |

- The **gear button** on the map opens this section.
- These pages change MapWise's own settings, so the map, MapWise's own settings panel and Daylight UI always agree. Switching Daylight UI profiles doesn't change your map settings.

### Fixes for running both addons together
- **Blank quest log:** with Daylight UI's quest journal, the quest log on MapWise's map could show up empty after you switched tabs and back. This is fixed.
- **Map resize grip:** Daylight UI's resize grip in the map's corner scaled the whole window, which pushed MapWise's toolbar out of the frame and made the text larger. The grip now steps aside while MapWise runs the map. Use MapWise's own resize button instead.

### Built to stay out of trouble
- It only uses Daylight UI's public plugin tools and changes nothing in either addon's files.
- If a future Daylight UI or MapWise update changes something the skin relies on, the skin turns itself off with one line in chat. MapWise goes back to its own look and keeps working.
- It never touches protected frames in combat.

---

## Requirements

- **[Daylight UI](https://daylightui.com)**
- **MapWise**
- Daylight UI's **Game window skins** module, for the look and the resize grip fix. The settings section works without it.

Tested with Daylight UI 2.8.2 and MapWise 3.0.14 on WoW: Forever (client 1.60.1).

---

## Installing

1. Install Daylight UI and MapWise.
2. Install this addon like any other. Its folder is `MapWise_DaylightSkin`.
3. Log in. The map window is styled as soon as you open it.

**Turning the look off:** Daylight UI options > Extras > Game window skins > Other addons > MapWise, then `/reload`. The settings section stays.

---

## Known limits

- The settings pages are in English. The game's map filter names and MapWise's place names show in your game's language.
- On Russian clients, MapWise's text keeps MapWise's own font, so Cyrillic still displays.
- After a theme change, a few parts of the map window that MapWise colours only once may keep the old colour until a `/reload`.

---

## Feedback

Found a bug or something that doesn't look right? Leave a comment with a screenshot, plus any error from BugSack if there is one.

---

*This is an independent, free plugin. It isn't made by or affiliated with the authors of Daylight UI or MapWise, and it contains no code or art from either. MapWise is by MaeX78. You'll need both addons installed to use it.*
