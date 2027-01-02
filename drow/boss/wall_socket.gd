class_name WallSocket
extends StaticBody3D
## A socket in the wall that the boss recharges from, once: green while there is current in it. A few shots, and it is dead. Its front is +z, its foot at its origin. BossFight puts them up.

signal broken

const COL_LIVE: Color = Color(0.25, 1.0, 0.5)
const COL_BUSY: Color = Color(1.0, 0.75, 0.2)
const COL_DEAD: Color = Color(0.02, 0.02, 0.025)
const FLT_MIDDLE: float = 1.35

var fltHealth: float = 120.0
var bolLive: bool = true
var bolBusy: bool = false
var fltClock: float = 0.0
var matGlow: StandardMaterial3D
var nodLight: OmniLight3D
var nodSparks: CPUParticles3D
var nodSound: AudioStreamPlayer3D


## intLayer: the render layer of its floor.
func setup(trnAt: Transform3D, fltTakes: float, intLayer: int) -> void:
	transform = trnAt
	fltHealth = fltTakes
	collision_layer = Combat.INT_LAYER
	collision_mask = 0
	var shpFront: BoxShape3D = BoxShape3D.new()
	shpFront.size = Vector3(1.2, 1.5, 0.3)
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = shpFront
	nodShape.position = Vector3(0.0, FLT_MIDDLE, 0.27)
	add_child(nodShape)
	matGlow = Tower._glow(COL_LIVE, 2.5)
	var matDark: StandardMaterial3D = Tower._look(Color(0.07, 0.07, 0.09), 0.5, 0.4)
	_part(Vector3(1.0, 1.2, 0.08), Vector3(0.0, FLT_MIDDLE, 0.28), matDark, intLayer)
	for fltSide: float in [-1.0, 1.0] as Array[float]:
		_part(Vector3(0.07, 1.1, 0.05), Vector3(fltSide * 0.42, FLT_MIDDLE, 0.33), matGlow, intLayer)
		_part(Vector3(0.14, 0.14, 0.12), Vector3(fltSide * 0.16, FLT_MIDDLE, 0.34), matGlow, intLayer)
	_part(Vector3(1.24, 0.1, 0.06), Vector3(0.0, 2.3, 0.28), matGlow, intLayer)
	nodLight = OmniLight3D.new()
	nodLight.position = Vector3(0.0, FLT_MIDDLE, 0.8)
	nodLight.omni_range = 4.0
	nodLight.light_energy = 1.6
	nodLight.light_cull_mask = 1 | RifleModel.INT_RENDER_LAYER | intLayer
	add_child(nodLight)
	nodSparks = Chairman.puff(22, 0.5, Color(1.0, 0.85, 0.4), 0.03, Vector2(1.5, 4.0), -9.8)
	nodSparks.position = Vector3(0.0, FLT_MIDDLE, 0.4)
	nodSparks.one_shot = true
	nodSparks.explosiveness = 0.8
	add_child(nodSparks)
	nodSound = AudioStreamPlayer3D.new()
	nodSound.stream = load("res://drow/sound/lamp_breaks.wav") as AudioStream
	nodSound.bus = &"Effects"
	nodSound.unit_size = 8.0
	nodSound.position.y = FLT_MIDDLE
	add_child(nodSound)
	_show()


func _part(vc3Size: Vector3, vc3At: Vector3, matLook: Material, intLayer: int) -> void:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	mshBox.material = matLook
	var nodBox: MeshInstance3D = MeshInstance3D.new()
	nodBox.mesh = mshBox
	nodBox.position = vc3At
	nodBox.layers = intLayer
	nodBox.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodBox)


## Where the boss stands at it, in the world.
func stand() -> Vector3:
	return to_global(Vector3(0.0, 0.0, 1.0))


func middle() -> Vector3:
	return to_global(Vector3(0.0, FLT_MIDDLE, 0.35))


## Anybody's bullet (Combat), a grenade or a fire bolt.
func take_hit(objHit: ShotHit) -> void:
	if not bolLive:
		return
	objHit.enmResult = ShotHit.Result.HURT
	fltHealth -= objHit.fltDamage
	if fltHealth <= 0.0:
		objHit.enmResult = ShotHit.Result.DOWN
		blow()


## No more current: shot, or used.
func blow() -> void:
	if not bolLive:
		return
	bolLive = false
	bolBusy = false
	nodSparks.restart()
	nodSound.play()
	_show()
	broken.emit()


func _show() -> void:
	var colNow: Color = COL_DEAD
	if bolLive:
		colNow = COL_BUSY if bolBusy else COL_LIVE
	matGlow.albedo_color = colNow
	matGlow.emission = colNow
	nodLight.visible = bolLive
	nodLight.light_color = colNow


func _process(fltDelta: float) -> void:
	if not bolLive:
		return
	fltClock += fltDelta
	_show()
	nodLight.light_energy = 1.6 + (sin(fltClock * 24.0) * 0.8 if bolBusy else sin(fltClock * 2.0) * 0.3)
