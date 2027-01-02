class_name GrenadeSettings
extends Resource
## What your grenades do. Edit drow/grenades/grenades.tres in the Inspector and try them in drow/test/range.tscn (F6).

@export_group("Throwing")
## How many of each kind you have on a mission.
@export var intEach: int = 2
## How fast they leave your hand, metres a second, and how much of that goes up besides where you look.
@export var fltThrow: float = 15.0
@export var fltLob: float = 2.6

@export_group("Explosive")
## Seconds after you throw it.
@export var fltFuse: float = 1.9
## All of the damage up to fltFull metres, none at fltReach. Walls stop it.
@export var fltDamage: float = 190.0
## How hard it hits body armour: the damage to plates is this many times more.
@export var fltBreaks: float = 3.0
@export var fltFull: float = 2.5
@export var fltReach: float = 7.5
## What you, and your team, take of it: they don't know to run from yours.
@export_range(0.0, 1.0) var fltYouShare: float = 0.5
@export_range(0.0, 1.0) var fltTeamShare: float = 0.0
## How far away it is heard, metres.
@export var fltHeard: float = 55.0

@export_group("Flashbang")
@export var fltFlashFuse: float = 1.4
@export var fltFlashReach: float = 15.0
## How long the guards are blind: close by, and at the end of its reach, seconds. Half of that with their backs to it. Your team looks away in time.
@export var fltBlindNear: float = 6.0
@export var fltBlindFar: float = 2.5
## How white it makes your own screen, if you look at it.
@export_range(0.0, 1.0) var fltWhite: float = 0.95

@export_group("Smoke")
## Cubic metres: a floor is 3.9 m high.
@export var fltSmoke: float = 330.0
@export var fltSmokeStays: float = 16.0
## How far anybody sees in it, metres.
@export var fltSmokeSight: float = 1.4

@export_group("Tear gas")
@export var fltGas: float = 330.0
@export var fltGasStays: float = 14.0
@export var fltGasSight: float = 3.0
## What a guard in it loses a second, and how far off their shots go until they have coughed it out, degrees. Your team wears filters.
@export var fltStings: float = 7.0
@export var fltShakes: float = 7.0
