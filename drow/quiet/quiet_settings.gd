class_name QuietSettings
extends Resource
## How well guards and cameras notice you while nobody knows you are there: the quiet way in. Edit drow/quiet/quiet.tres in the Inspector. Once they
## know of you, how well they fight is in guards/guard.tres.

@export_group("Guards' eyes")
## How far they see you standing and crouched, metres, and how far to either side of where they look, degrees.
@export var fltSees: float = 20.0
@export var fltSeesLow: float = 9.0
@export var fltAside: float = 55.0
## Seconds in plain sight until they know, at 3 m and at the end of their sight; crouched, or at the edge of their view, it takes this many times longer.
@export var fltNear: float = 0.8
@export var fltFar: float = 4.5
@export var fltLowTimes: float = 2.5
@export var fltEdgeTimes: float = 1.8
## Out of sight, they forget this much of it a second, 0 to 1.
@export var fltForgets: float = 0.22

@export_group("Guards' ears")
## How far off they hear you run and walk, metres; through a wall or a shut door a third of it (Fight.hears_steps). Crouched you make no noise.
@export var fltHearsRun: float = 11.0
@export var fltHearsWalk: float = 3.0
## How quickly noise makes them wonder, a second.
@export var fltNoise: float = 0.9

@export_group("What they do")
## From here on (0 to 1) they stop and look, and then go and see.
@export_range(0.0, 1.0) var fltWonders: float = 0.4
## How fast they stroll, metres a second, and how long they stand at each end, seconds.
@export var fltStroll: float = 1.3
@export var fltStandsLeast: float = 3.0
@export var fltStandsMost: float = 8.0
## How far off they see one of their own lying there, metres.
@export var fltSeesBody: float = 11.0
## They calm down when nobody has been seen or heard for this long after they lost you, seconds.
@export var fltCalms: float = 12.0

@export_group("Alarm")
## A guard who knows of you raises the alarm this much later, seconds, unless nobody who knows is left standing.
@export var fltRadio: float = 7.0
## How many come up then, once on each floor.
@export var intComes: int = 3
## It stops when no guard on your floor has known of you for this long, seconds.
@export var fltStops: float = 5.0

@export_group("Cameras")
## How far they see, metres; half their view, degrees; seconds in it until they give the alarm; and seconds for one sweep.
@export var fltCameraSees: float = 13.0
@export var fltCameraHalf: float = 23.0
@export var fltCameraNotices: float = 2.0
@export var fltCameraSweep: float = 9.0
## Seconds to switch them off.
@export var fltShuts: float = 1.5

@export_group("Taking them down")
## From behind: this near, metres, and at least this far round from where they look, degrees.
@export var fltReach: float = 1.7
@export var fltBehind: float = 100.0
