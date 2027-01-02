class_name HoldButton
extends Node3D
## A button on a wall that you hold the use key for: a ring fills up on your screen, and letting go before it is full cancels it. For lifts, blast doors, and whatever
## else a mission wants opened, called or switched. Its front is +z, its middle is at its origin. Put one anywhere in the scene; the mission finds it (nearest()),
## works it (TowerMission._use_buttons) and the screen shows it (MissionView). Green: it can be used; amber: you hold it, or what it started goes on; red: not now; dark: used up.
##
## To use one: set strWhat, listen to pressed. What takes a while to come (a lift you call, a slow blast door) gets fltTakes: then listen to finished instead, and hold out until then.

## Held long enough.
signal pressed
## fltTakes seconds after that.
signal finished

const STR_GROUP: StringName = &"hold_buttons"
## From how far you reach it, level, and up or down, metres; and how nearly you have to look at it, radians.
const FLT_REACH: float = 2.2
const FLT_REACH_HIGH: float = 1.6
const FLT_LOOKED_AT: float = 0.6
const COL_ON: Color = Color(0.3, 1.0, 0.55)
const COL_OFF: Color = Color(0.9, 0.2, 0.15)
const COL_BUSY: Color = Color(1.0, 0.7, 0.2)
const COL_SPENT: Color = Color(0.03, 0.03, 0.035)

## What it does, for the screen, after "Hold E: ".
@export var strWhat: String = "use"
## How long you hold it, seconds.
@export var fltSeconds: float = 0.9
## How long what it starts then takes, seconds, and what to call that on the screen.
@export var fltTakes: float = 0.0
@export var strTakes: String = "Coming"
## Whether it can be used now. It lights up when it can.
@export var bolOn: bool = true

## What it started is going on; and it has done all it will ever do: dark.
var bolBusy: bool = false
var bolSpent: bool = false
## How far you are, 0 to 1.
var fltShare: float = 0.0
## What is left of fltTakes, or 0.
var fltLeft: float = 0.0
var nodKnob: MeshInstance3D
var matKnob: StandardMaterial3D
var nodSound: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group(STR_GROUP)
	var mshPlate: BoxMesh = BoxMesh.new()
	mshPlate.size = Vector3(0.24, 0.36, 0.04)
	mshPlate.material = Tower._look(Color(0.12, 0.13, 0.16), 0.4, 0.6)
	_add_part(mshPlate).position.z = 0.02
	matKnob = Tower._glow(COL_OFF, 1.6)
	var mshKnob: CylinderMesh = CylinderMesh.new()
	mshKnob.top_radius = 0.07
	mshKnob.bottom_radius = 0.07
	mshKnob.height = 0.05
	mshKnob.material = matKnob
	nodKnob = _add_part(mshKnob)
	nodKnob.rotation.x = PI * 0.5
	nodSound = AudioStreamPlayer3D.new()
	nodSound.stream = load("res://drow/sound/button.wav") as AudioStream
	nodSound.bus = &"Effects"
	nodSound.unit_size = 4.0
	add_child(nodSound)
	_show()


func _add_part(mshPart: Mesh) -> MeshInstance3D:
	var nodPart: MeshInstance3D = MeshInstance3D.new()
	nodPart.mesh = mshPart
	nodPart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodPart)
	return nodPart


func _physics_process(fltDelta: float) -> void:
	if fltLeft > 0.0:
		fltLeft = maxf(fltLeft - fltDelta, 0.0)
		if fltLeft <= 0.0:
			finished.emit()


func _process(_fltDelta: float) -> void:
	_show()


func _show() -> void:
	nodKnob.position.z = lerpf(0.06, 0.035, fltShare)
	var colNow: Color = COL_OFF
	if bolSpent:
		colNow = COL_SPENT
	elif bolBusy or fltLeft > 0.0 or fltShare > 0.0:
		colNow = COL_BUSY
	elif bolOn:
		colNow = COL_ON
	matKnob.albedo_color = colNow
	matKnob.emission = colNow


## Whether it does something now, when held.
func is_usable() -> bool:
	return bolOn and fltLeft <= 0.0


## Whether you stand in front of it, near enough, and look at it.
func in_reach(nodPlayer: DrowPlayer) -> bool:
	if not is_usable() or not is_visible_in_tree() or not nodPlayer.can_shoot() or nodPlayer.bolSeated or nodPlayer.bolBetween:
		return false
	var vc3Eye: Vector3 = nodPlayer.nodBody.eye()
	var vc3Off: Vector3 = global_position - vc3Eye
	if to_local(vc3Eye).z <= 0.0 or absf(vc3Off.y) > FLT_REACH_HIGH or Vector2(vc3Off.x, vc3Off.z).length() > FLT_REACH:
		return false
	return off_look(nodPlayer) < FLT_LOOKED_AT


## How far it is from the middle of your view, radians.
func off_look(nodPlayer: DrowPlayer) -> float:
	var vc3Look: Vector3 = Basis.from_euler(Vector3(nodPlayer.fltCamPitch, nodPlayer.fltCamYaw, 0.0)) * Vector3.FORWARD
	return (global_position - nodPlayer.nodBody.eye()).angle_to(vc3Look)


## Of all there are, the one you look at, or null.
static func nearest(nodPlayer: DrowPlayer) -> HoldButton:
	var nodOut: HoldButton = null
	for nodOne: Node in nodPlayer.get_tree().get_nodes_in_group(STR_GROUP):
		var nodButton: HoldButton = nodOne as HoldButton
		if nodButton.in_reach(nodPlayer) and (nodOut == null or nodButton.off_look(nodPlayer) < nodOut.off_look(nodPlayer)):
			nodOut = nodButton
	return nodOut


## You hold it, for one tick more. True: that was enough.
func hold(fltDelta: float) -> bool:
	fltShare = minf(fltShare + fltDelta / maxf(fltSeconds, 0.01), 1.0)
	if fltShare < 1.0:
		return false
	fltShare = 0.0
	fltLeft = fltTakes
	nodSound.play()
	pressed.emit()
	return true


func let_go() -> void:
	fltShare = 0.0
