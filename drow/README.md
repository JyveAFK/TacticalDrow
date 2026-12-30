# Tactical Drow

You are a dark elf in a tactical team, dropped from a dropship into trouble spots in the city: do the mission with your bot team mates, and evac.

## Status

- **Stage 1, city without the courier** (2026-12-30): title, the city at midnight, walking in first person. Run in Godot 4.8 in the cloud: walking,
  running, jumping, looking, the menu, flying, back to the start and to the title, with traffic and craft in the air. Not tested: real frame rate (no
  graphics card there), how the mouse feels, a gamepad, how it sounds, swimming, manholes.
- Next: 2 gun feel, 3 bots that get around, 4 a firefight, 5 the whole loop (drop, mission, evac), 6 a city that reacts, 7 breadth.

Keys: W A S D and mouse, Shift run, Space jump, E manhole, Esc menu, F3 frame rate, F fly over the city and back.

## What is where

- `title/drow_title.tscn` (+ `drow_title.gd`): the main scene. Deploy, Options (BubbleCity's card, courier options included), Quit.
- `world/drow_world.tscn` (+ `drow_world.gd`, `DrowWorld`): starts the city and puts you on a street. Follows `game/world/world.gd` with the courier's
  steps left out. The time of night is `enmTime`, the starting spot `vc3Start`.
- `player/drow_player.gd` (`DrowPlayer`): you. A `CityPlayer` on foot with the view at the eyes; walking itself is `game/player/walk_controller.gd`.
- `ui/crosshair.gd`, `ui/frame_label.gd` (F3), `ui/drow_cover.gd` (the loading cover without the pizza).

## City updates

BubbleCity's history is in this repo, so its updates merge:

```
git fetch https://github.com/JyveAFK/BubbleCity main
git merge FETCH_HEAD
```

Merge such pull requests with "Create a merge commit". Squashing drops the shared history, and the next update then conflicts everywhere.
After an update, look whether `game/world/world.gd` starts something new that belongs in `DrowWorld` too.

### Changed outside drow/

- `project.godot`: name, description, main scene. The new name also gives this game its own settings folder.
- `game/player/city_player.gd`: the handling files are loaded with `load`, not `preload`. With `preload`, opening any script that uses `DrowPlayer`
  before the city's own scripts were loaded failed on a circle of scripts. Worth sending to BubbleCity.
- `CLAUDE.md`, `README.md`: a part of ours at the top.
