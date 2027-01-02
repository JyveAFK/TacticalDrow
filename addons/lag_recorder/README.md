# Lag recorder

For any Godot 4.8 game. It always remembers the last 30 seconds of how long everything took, and saves them to a text file when:

- the game is slow (under 45 frames a second): once after 20 seconds of it, and once when it is fast again, so the moment it changes is in the file too;
- one frame takes longer than 100 ms;
- you press **F2**.

The files are in `user://lag_recordings` (`LagRecorder.open_folder()` opens it). The newest 20 it saved by itself are kept, and all of those from the key. They hold the names of
your graphics card, processor and system, and what the game adds; no folders and no names of yours.

## Using it

Copy this folder into `addons/` and add a `LagRecorder` node to your game. There is no plugin to switch on. Every number is in the Inspector. What you can add:

```gdscript
var nodRecorder: LagRecorder = LagRecorder.new()
nodRecorder.cbGame = func() -> Dictionary: return {"enemies": intEnemies, "level": intLevel}  # four times a second
nodRecorder.cbFacts = func() -> Dictionary: return {"seed": intSeed}                          # once, for the top of the file
nodRecorder.cbCounts = func() -> bool: return bolPlaying                                      # false while loading or in a menu: nothing counts as slow
add_child(nodRecorder)
nodRecorder.note("the last enemy is down")                                                    # when something happens
```

A clock of your own, for a part of the game you suspect (8 at most, main thread only):

```gdscript
static var intEnemyClock: int = LagRecorder.clock("enemies")

func _physics_process(fltDelta: float) -> void:
	var intFrom: int = Time.get_ticks_usec()
	_think(fltDelta)
	LagRecorder.add(intEnemyClock, Time.get_ticks_usec() - intFrom)
```

## Reading a file

Each explains its columns at the top. Look at "fast and slow seconds" first: what differs between the two lines is what made it slow. Then "what happened" and "each second" say when. `gpu` near `frame`: the graphics card.
Otherwise the processor: `scripts`, `physics`, `engine` or `draw_cpu`. Work on other threads is not measured.

## What is where

- `lag_recorder.gd` (`LagRecorder`): remembers, and decides when to save. `means()` gives the same numbers for a page on the screen.
- `lag_report.gd` (`LagReport`): writes the file, on another thread.
- `lag_in_view.gd` (`LagInView`): counts the pieces a camera has in front of it, by whose they are. By itself; the recorder doesn't need it.
- `check/check_recorder.gd`: half a minute: `godot --headless --path . -s addons/lag_recorder/check/check_recorder.gd` must end in "ALL GOOD".
