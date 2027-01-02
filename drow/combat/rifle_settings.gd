class_name RifleSettings
extends Resource
## Everything that makes a gun feel the way it does, whichever gun it is. Edit drow/combat/rifle.tres and the files in drow/combat/weapons/ in the Inspector and
## try them in drow/test/range.tscn (F6). What is set here is the rifle.

enum Weight { LIGHT, MEDIUM, HEAVY }
## How it is built and held (RifleModel).
enum Look { RIFLE, PISTOL, SMG, SHOTGUN, MACHINE_GUN, MINIGUN, LAUNCHER, BURST, CROSSBOW, COMPACT, ARC, GAS, WAND }
## What comes out: bullets (a bolt too), a grenade that goes off where it lands, a can of tear gas, or a spark that jumps on.
enum Fires { BULLET, GRENADE, GAS, ARC }

@export_group("What it is")
@export var strName: String = "Rifle"
@export var strHint: String = "Good at everything, best at nothing."
@export var enmWeight: Weight = Weight.MEDIUM
@export var enmLook: Look = Look.RIFLE
@export_file("*.wav") var strShot: String = "res://drow/sound/rifle.wav"
@export_file("*.wav") var strReload: String = "res://drow/sound/reload.wav"
@export var fltVolume: float = 0.0
## How far its shots are heard, as a share of a rifle's. Under QUIET they don't start the shooting for your team either.
@export var fltLoud: float = 1.0
## Walking and running with it, as a share of the usual.
@export var fltCarry: float = 1.0
## Seconds to put the last one away and have this one up.
@export var fltDraw: float = 0.45

@export_group("Firing")
@export var enmFires: Fires = Fires.BULLET
## Fires on while you hold the trigger. Off: one shot each time you pull it.
@export var bolAutomatic: bool = true
## How many leave the barrel at once, each with fltDamage, and how far apart they go, degrees.
@export var intPellets: int = 1
@export var fltPelletSpread: float = 0.0
@export var fltRoundsPerMinute: float = 680.0
## So many for each pull, and then this long until the next pull counts, seconds.
@export var intBurst: int = 1
@export var fltBurstRest: float = 0.0
## The barrels have to turn for this long first, seconds. Aiming keeps them turning.
@export var fltSpinUp: float = 0.0
@export var intMagazine: int = 30
## How many more you have with you for a mission, besides what is in it; less than 0: as many as you like.
@export var intSpare: int = -1
@export var fltDamage: float = 34.0
## The damage to a head is this many times more.
@export var fltHeadTimes: float = 3.0
## How hard it hits body armour: the damage to plates is this many times more, until they crack.
@export var fltBreaks: float = 1.0
@export var fltRange: float = 400.0
## All of the damage up to here, metres; from there it goes down to this share of it, at the second.
@export var fltFullTo: float = 400.0
@export var fltWeakFrom: float = 400.0
@export_range(0.0, 1.0) var fltWeakShare: float = 1.0
@export var fltReloadSeconds: float = 1.9
## Loaded one at a time: fltReloadSeconds is for each, and firing breaks it off.
@export var bolSingly: bool = false
## Loads by itself once it is empty: a crossbow.
@export var bolLoadsItself: bool = false

@export_group("Special")
## Whoever it hits can't do anything for this long, seconds.
@export var fltStuns: float = 0.0
## A spark jumps on to so many others within so many metres, with half of the damage.
@export var intJumps: int = 0
@export var fltJumpsFar: float = 0.0
## Grenades and gas: how fast they leave the barrel, metres a second, and an explosion's damage and reach as a share of a thrown one's.
@export var fltThrow: float = 30.0
@export_range(0.0, 1.0) var fltPower: float = 1.0
## Aiming it at one of the team close by heals them instead, this much a second, from this far off, metres; the other hand goes on shooting.
@export var fltHeals: float = 0.0
@export var fltHealsFar: float = 0.0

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
## Looking round, as a share of the usual, while you aim; and walking, against the rifle's 0.6 (how fast that is: PaceSettings).
@export var fltAimedLook: float = 0.6
@export var fltAimedWalk: float = FLT_RIFLE_AIMED_WALK

@export_group("Tracer")
@export var bolTracer: bool = true
@export var fltTracerSpeed: float = 320.0
@export var colTracer: Color = Color(0.75, 0.35, 1.0)

## What the walk while aiming (PaceSettings) is meant for: a gun with more of fltAimedWalk than this lets you go faster, with less slower.
const FLT_RIFLE_AIMED_WALK: float = 0.6
## Quieter than this is a silenced gun.
const FLT_QUIET: float = 0.3


## What one bullet does after this many metres.
func damage_at(fltFar: float) -> float:
	return fltDamage * lerpf(1.0, fltWeakShare, clampf((fltFar - fltFullTo) / maxf(fltWeakFrom - fltFullTo, 0.01), 0.0, 1.0))


func weight_name() -> String:
	return ["light", "medium", "heavy"][enmWeight]
