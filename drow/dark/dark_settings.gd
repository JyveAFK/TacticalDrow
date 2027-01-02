class_name DarkSettings
extends Resource
## Darkness and seeing in it: how far guards see in the dark, how they react, your night sight, and the senses. The numbers behind the sliders on the setup screen (Tab, "Sight").
## The game's own are in drow/dark/dark.tres; what you change is kept in user://drow_sight.cfg, and only what differs, as with PaceSettings.

const STR_USUAL: String = "res://drow/dark/dark.tres"
const STR_GROUP: String = "sight"

## How far guards see somebody where no lamp is lit, standing and crouched, metres.
@export var fltSees: float = 4.5
@export var fltSeesLow: float = 2.5
## A shot that isn't silenced, or a fire bolt, lights whoever fired it up for this long, seconds.
@export var fltFlash: float = 0.9
## How bright your night sight is, and how black the dark is without it: 0 pitch black, 1 as indoors with the lamps on but away from them.
@export var fltNight: float = 1.0
@export var fltGloom: float = 0.35
## Somebody goes to put the lights on again this long after they went out while you are there, seconds, and works at it for so long.
@export var fltMendsAfter: float = 6.0
@export var fltMends: float = 5.0
## How many of the guards have heat goggles, as a share. They see in the dark and through smoke.
@export_range(0.0, 1.0, 0.05) var fltGoggles: float = 0.2

@export_group("Not on the sliders")
## Torches: how far they shine, metres, and half of how wide, degrees; guards switch them on so long after it got dark (x to y), seconds; so many of them,
## the nearest, really light things up.
@export var fltTorchFar: float = 13.0
@export var fltTorchHalf: float = 17.0
@export var vc2TorchAfter: Vector2 = Vector2(0.7, 2.4)
@export var intTorches: int = 4
## After one who was on the way to the lights is stopped, the next sets out so much later, seconds.
@export var fltNextAfter: float = 8.0
## On a floor with so many guards at least one has goggles, unless the share is 0.
@export var intSureFrom: int = 6
## How near you take the goggles off one who is down, metres.
@export var fltTakesGoggles: float = 1.5
## Night sight: how far its own light reaches, metres; how much of a dazzle is gone again a second.
@export var fltNightFar: float = 17.0
@export var fltRecovers: float = 0.6
## Goggles show who is warm this far off; a class that senses electronics does so this far, through walls. Metres.
@export var fltHeatFar: float = 45.0
@export var fltTechFar: float = 30.0

## Where your own are kept. The checks use another file, not to touch yours.
static var strPath: String = "user://drow_sight.cfg"
static var resShared: DarkSettings


## The ones in use, yours where you have changed them.
static func shared() -> DarkSettings:
	if resShared == null:
		resShared = (load(STR_USUAL) as DarkSettings).duplicate() as DarkSettings
		PaceSettings.read_own(resShared, dials(), strPath, STR_GROUP)
	return resShared


## What there is a slider for.
static func dials() -> Array[PaceSettings.Dial]:
	return [
		PaceSettings.Dial.new("fltNight", "Night sight", "How bright the dark is with it", 0.2, 3.0, "x"),
		PaceSettings.Dial.new("fltGloom", "Without it", "0: pitch black", 0.0, 1.0, ""),
		PaceSettings.Dial.new("fltSees", "Guards see you", "In the dark, standing", 1.0, 20.0, "m"),
		PaceSettings.Dial.new("fltSeesLow", "Crouched", "In the dark", 1.0, 20.0, "m"),
		PaceSettings.Dial.new("fltFlash", "A shot shows you", "For so long. Silenced ones don't", 0.0, 4.0, "s"),
		PaceSettings.Dial.new("fltMendsAfter", "Lights: they set out", "So long after they went out", 1.0, 60.0, "s"),
		PaceSettings.Dial.new("fltMends", "Lights: work", "How long it takes them", 1.0, 30.0, "s"),
		PaceSettings.Dial.new("fltGoggles", "Guards with goggles", "0.2: one in five. From the next go", 0.0, 1.0, ""),
	]


## As the game comes.
func reset() -> void:
	var resUsual: DarkSettings = load(STR_USUAL) as DarkSettings
	for objDial: PaceSettings.Dial in dials():
		set(objDial.strKey, resUsual.get(objDial.strKey))


func save_own() -> void:
	PaceSettings.changed_from(load(STR_USUAL) as DarkSettings, self, dials(), STR_GROUP).save(strPath)
