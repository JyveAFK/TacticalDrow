class_name RifleSettings
extends Resource
## Everything that makes a rifle feel the way it does. Edit drow/combat/rifle.tres in the Inspector and try it in drow/test/range.tscn (F6).

@export_group("Firing")
@export var fltRoundsPerMinute: float = 680.0
@export var intMagazine: int = 30
@export var fltDamage: float = 34.0
## The damage to a head is this many times more.
@export var fltHeadTimes: float = 3.0
@export var fltRange: float = 400.0
@export var fltReloadSeconds: float = 1.9

@export_group("Spread")
## How far off the middle a shot can go, degrees: from the hip, aiming, added while running at full speed, and added by each shot.
@export var fltHip: float = 1.1
@export var fltAimed: float = 0.06
@export var fltMoving: float = 1.6
@export var fltPerShot: float = 0.22
@export var fltMostBloom: float = 1.8
## How quickly what the shots added goes away, degrees a second.
@export var fltSettles: float = 5.0

@export_group("Recoil")
## Each shot's kick up, and to either side at most, degrees.
@export var fltKickUp: float = 0.62
@export var fltKickSide: float = 0.28
## The share of it that stays, for you to pull down; the rest comes back by itself, this quickly.
@export_range(0.0, 1.0) var fltKickStays: float = 0.35
@export var fltKickBack: float = 9.0
## Aiming, the kick is this many times as much.
@export var fltAimedKick: float = 0.7
## How far the rifle itself jumps back, metres.
@export var fltShove: float = 0.045

@export_group("Aiming")
@export var fltAimSeconds: float = 0.16
@export var fltAimedView: float = 48.0
## Looking round and walking, as a share of the usual, while you aim.
@export var fltAimedLook: float = 0.6
@export var fltAimedWalk: float = 0.6

@export_group("Tracer")
@export var fltTracerSpeed: float = 320.0
@export var colTracer: Color = Color(0.75, 0.35, 1.0)
