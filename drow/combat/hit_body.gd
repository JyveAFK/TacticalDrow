class_name HitBody
extends AnimatableBody3D
## The part of somebody that bullets hit, and how much they can take: a child of the walker of you, a team mate or a guard. Fight knows them all.
##
## At nothing left they are down. On your side somebody can get them up again (help).

signal hurt(objHit: ShotHit)
signal downed(objHit: ShotHit)
signal up_again

enum Party { TEAM, GUARDS }

const FLT_TALL: float = 1.8
const FLT_CROUCHED: float = 1.2
## The shapes: the second is the head.
const INT_HEAD: int = 1

var enmSide: Party = Party.TEAM
var fltMost: float = 100.0
var fltHealth: float = 100.0
## After this long without a hit it comes back, this much a second (0: never).
var fltRestAfter: float = 5.0
var fltRestores: float = 0.0
var bolDown: bool = false
## Not in the world now (you, flying over the city): nobody looks for them.
var bolAbsent: bool = false
## What the class of whoever is in it makes of them (TeamClass): this share of each hit's damage is felt; guards take this many times as long to notice them;
## they get somebody up this many times as fast. And unseen: nobody sees them at all (ClassAbilities).
var fltFeels: float = 1.0
var fltHides: float = 1.0
var fltHelps: float = 1.0
var bolUnseen: bool = false
## What makes them slower now, in moving and in everything else.
var objHinders: Hindrance = Hindrance.new()
## Their own shot lights them up for this much longer, seconds: in the dark guards see them then (TowerLights).
var fltFlash: float = 0.0
## Shots at them go this much wider, degrees (in the gunship).
var fltHarder: float = 0.0
## They keep at least this much (in the gunship).
var fltLeast: float = 0.0
var fltSinceHurt: float = 100.0
## How far somebody is with getting them up, 0 to 1.
var fltHelped: float = 0.0
## How tall it is now, metres.
var fltHigh: float = FLT_TALL
var shpTrunk: BoxShape3D
var nodTrunk: CollisionShape3D
var nodHead: CollisionShape3D


func setup(enmNewSide: Party, fltNewMost: float, fltNewRestores: float) -> void:
	enmSide = enmNewSide
	fltMost = fltNewMost
	fltHealth = fltMost
	fltRestores = fltNewRestores
	collision_mask = 0
	sync_to_physics = false
	shpTrunk = BoxShape3D.new()
	nodTrunk = CollisionShape3D.new()
	nodTrunk.shape = shpTrunk
	add_child(nodTrunk)
	var shpHead: BoxShape3D = BoxShape3D.new()
	shpHead.size = Vector3(0.24, 0.28, 0.26)
	nodHead = CollisionShape3D.new()
	nodHead.shape = shpHead
	add_child(nodHead)
	set_high(FLT_TALL)
	_set_layer()


## Standing or crouched, or in between.
func set_high(fltNew: float) -> void:
	if nodHead == null or (is_equal_approx(fltNew, fltHigh) and nodHead.position.y > 0.0):
		return
	fltHigh = fltNew
	shpTrunk.size = Vector3(0.5, fltHigh - 0.3, 0.34)
	nodTrunk.position.y = (fltHigh - 0.3) * 0.5
	nodHead.position.y = fltHigh - 0.14


func eye() -> Vector3:
	return global_position + Vector3.UP * (fltHigh - 0.14)


func chest() -> Vector3:
	return global_position + Vector3.UP * (fltHigh * 0.68)


func share() -> float:
	return clampf(fltHealth / fltMost, 0.0, 1.0)


func take_hit(objHit: ShotHit) -> void:
	if bolDown:
		return
	fltHealth -= objHit.fltDamage * (objHit.fltHeadTimes if objHit.intShape == INT_HEAD else 1.0) * fltFeels
	fltHealth = maxf(fltHealth, fltLeast)
	fltSinceHurt = 0.0
	if fltHealth > 0.0:
		objHit.enmResult = ShotHit.Result.HURT
		hurt.emit(objHit)
		return
	objHit.enmResult = ShotHit.Result.DOWN
	fltHealth = 0.0
	fltHelped = 0.0
	bolDown = true
	objHinders.clear()
	_set_layer()
	hurt.emit(objHit)
	downed.emit(objHit)


## Somebody is beside them: fltShare more of the way up.
func help(fltShare: float) -> void:
	if not bolDown:
		return
	fltHelped += fltShare
	if fltHelped >= 1.0:
		get_up(0.6)


## So much health more, if there is room for it.
func heal(fltMuch: float) -> void:
	if not bolDown:
		fltHealth = minf(fltHealth + fltMuch, fltMost)


func get_up(fltWith: float) -> void:
	fltHealth = maxf(fltHealth, fltMost * fltWith)
	fltHelped = 0.0
	fltSinceHurt = 0.0
	if bolDown:
		bolDown = false
		_set_layer()
		up_again.emit()


## Whoever is in this body and whoever is in the other change places (DreamWalk): what each can take goes with them. Nobody is told: neither was hit.
func swap_with(nodOther: HitBody) -> void:
	for strPart: StringName in [&"fltMost", &"fltHealth", &"fltRestores", &"bolDown", &"fltSinceHurt", &"fltHelped", &"fltFeels", &"fltHides", &"fltHelps", &"bolUnseen", &"objHinders"] as Array[StringName]:
		var varMine: Variant = get(strPart)
		set(strPart, nodOther.get(strPart))
		nodOther.set(strPart, varMine)
	_set_layer()
	nodOther._set_layer()


func _set_layer() -> void:
	collision_layer = 0 if bolDown else (Combat.INT_TEAM_LAYER if enmSide == Party.TEAM else Combat.INT_LAYER)


func _physics_process(fltDelta: float) -> void:
	fltSinceHurt += fltDelta
	objHinders.tick(fltDelta)
	fltFlash = maxf(fltFlash - fltDelta, 0.0)
	if not bolDown and fltRestores > 0.0 and fltSinceHurt > fltRestAfter:
		fltHealth = minf(fltHealth + fltRestores * fltDelta, fltMost)
