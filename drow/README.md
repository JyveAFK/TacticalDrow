# Tactical Drow

You are a dark elf in a tactical team, dropped from a dropship into trouble spots in the city: do the mission with your bot team mates, and evac.

## Status

- **Stage 1, city without the courier** (2026-12-30): title, the city at midnight, walking in first person. Run in Godot 4.8 in the cloud: walking,
  running, jumping, looking, the menu, flying, back to the start and to the title, with traffic and craft in the air. Not tested: real frame rate (no
  graphics card there), how the mouse feels, a gamepad, how it sounds, swimming, manholes.
- **Stage 2, gun feel** (2026-12-30): a rifle with recoil, aiming, reloading, tracers, sparks and marks, targets that fall over, and a test range.
  Run in Godot 4.8 in the cloud, on the range and on a street: single and held fire, reloading, three shots to the body or one to the head at up to
  100 m, no running while firing, and marks and targets staying put when the floating origin moves. Not tested: how it feels at a real frame rate, how it
  sounds, a gamepad. The rifle, targets and sounds are placeholders.
- Played by Jyve on a GTX 1070: the recoil and the feel are good. The first 3 to 4 seconds in the city lagged; fixed (see `DrowWorld._make_next`).
- **Stage 3, team mates who get around** (2026-12-30): three placeholder dark elves who follow you in a loose wedge, find their way over a walkable
  map made in the background round you, wait for cars, run when you run, and are fetched to behind your back when they are lost. They don't shoot yet.
  Run in Godot 4.8 in the cloud: walks through three parts of the city (585 m in all, some walking, some running), where none got stuck or fell more than
  10 m behind; one walled in on purpose is fetched after 7 seconds; starting over, flying off and back, and the floating origin moving. Drawn once.
  Not tested: long stairs, bridges, subway stations and drains; what it costs on a real machine. Cars don't brake for the team; the team waits for them.
- Next: 4 a firefight, 5 the whole loop (drop, mission, evac), 6 a city that reacts, 7 breadth.

Keys: W A S D and mouse, left mouse fire, right mouse aim, R reload, Shift run, Space jump, E manhole, T subway train, Esc menu, F3 frame rate, F4 where bots can walk, F fly over the city and back.
Puddles and reflections: Esc, Options.

## What is where

- `title/drow_title.tscn` (+ `drow_title.gd`): the main scene. Deploy, Options (BubbleCity's card, courier options included), Quit.
- `world/drow_world.tscn` (+ `drow_world.gd`, `DrowWorld`): starts the city and puts you on a street. Follows `game/world/world.gd` with the courier's
  steps left out. While the cover is up it also makes the models of what flies and stands about the streets, which BubbleCity does as you play.
  The time of night is `enmTime`, the starting spot `vc3Start`.
- `player/drow_player.gd` (`DrowPlayer`): you. A `CityPlayer` on foot with the view at the eyes; walking itself is `game/player/walk_controller.gd`.
- `player/drow_controls.gd` (`DrowControls`): the shooter's keys and pad buttons. The triggers fire and aim here instead of driving.
- `combat/rifle.tres` (`RifleSettings`, `rifle_settings.gd`): **every number of the rifle's feel**, for the Inspector.
- `combat/rifle.gd` (`Rifle`): your rifle, on the camera: firing, spread, recoil, aiming, reloading, how it moves in your hands.
  `combat/rifle_model.gd`: its boxes.
- `combat/combat.gd` (`Combat`): where bullets go: the ray, tracers, sparks, marks. Whoever can be shot is on `Combat.INT_LAYER` and has
  `take_hit(ShotHit)` (`combat/shot_hit.gd`).
- `combat/shooting_target.gd`, `combat/street_targets.gd`: a target, and putting some up along the street you start on.
- `nav/nav_tiles.gd` (`NavTiles`): the walkable map: 40 m tiles within 100 m of you, baked from the districts' own collision. `path()`, `walk()`,
  `nearest()`, `has_tile()`. Street level only, and it knows nothing of moving cars.
- `squad/squad.gd` (`Squad`): the team: where each should be, who has to be fetched, which cars are coming.
  `squad/team_mate.gd` (`TeamMate`): one of them: a `WalkController` that finds its own way. `squad/mate_model.gd`: how it looks.
- `gunship/gunship.tscn` (+ `helicopter_controller.gd`, `HelicopterController`): the helicopter for the drop and the pick-up, not yet in the game. It flies
  itself: `fly_along()`, `land_at()`, `hold_at()`, `circle()`; passengers go at `seat_transform(i)`; each side door has a gun. Solid only while it stands.
  The model is a placeholder. The script is the same file as in JyveAFK/VehicleControllers: make any fix in both.
- `test/range.tscn` (+ `range.gd`, `range_player.gd`): the test range. Open it and press F6; it loads at once, without the city.
- `sound/`: placeholder sounds, made by `tools/make_sounds.py`.
- `ui/crosshair.gd` (as wide as the spread, and the hit mark), `ui/ammo_label.gd`, `ui/frame_label.gd` (F3), `ui/drow_cover.gd` (the loading cover without the pizza).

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
