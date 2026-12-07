# Scoreboard

A lightweight, multiplayer-friendly scoreboard for Factorio 2.1. It tracks factory-wide stats and shows them in a compact bar at the top of the screen.

## Features

- **Toggle button** in the top-left mod GUI bar. Click it to show or hide the scoreboard. The scoreboard always sits after other mods' buttons.
- **Five live counters**, shared by every player and updated as events happen:
  | Counter | Counts |
  |---|---|
  | Resources Depleted | Ore patches/resource tiles mined out |
  | Rockets Launched | Rockets launched from any silo |
  | Entities Built | Entities placed by players, construction robots, or other mods' scripts (built or revived). Ghosts are ignored. |
  | Entities Mined | Entities removed by players or robots. Ghosts are ignored. |
  | Enemies Killed | Biters, spitters, and other enemy units and spawners destroyed |
- **Detailed tooltips**: hover over Resources Depleted, Entities Built, or Entities Mined to see a per-entity breakdown with icons. The list shows the top 40 entries, sorted by count.
- **Readable numbers**: large values use dot separators (e.g. `23.847.622`).
- **Save-persistent**: all counts are stored in the save file and carry across sessions and mod updates.
