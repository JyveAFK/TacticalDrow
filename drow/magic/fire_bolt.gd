class_name FireBolt
extends Node3D
## One ball of fire: flies straight on until it meets a wall or somebody, and bursts. Made at the start and used again (Spells). What it does to whom is in MagicSettings.

const FLT_RADIUS: float = 0.11
const FLT_LONGEST: float = 3.0
## Its light and its fire after the burst, seconds.
const FLT_BURNS: float = 0.5
const COL_FIRE: Color = Color(1.0, 0.5, 0.15)

## It burst: the best of what it did, or null if it hurt nobody. nodBy: who cast it.
signal burst(objBest: ShotHit, nodBy: HitBody)

var nodFight: Fight
var nodBy: HitBody
var bolFlies: bool = false
var vc3Way: Vector3 = Vector3.FORWARD
var fltAge: float = 0.0
var fltSince: float = 100.0
var nodBall: MeshInstance3D
var nodLight: OmniLight3D
var nodTrail: GPUParticles3D
var nodFire: GPUParticles3D
var nodSparks: GPUParticles3D
var nodFlies: AudioStreamPlayer3D
var nodHits: AudioStreamPlayer3D


func _init() -> void:
	top_level = true
	var matBall: StandardMaterial3D = StandardMaterial3D.new()
	matBall.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matBall.albedo_color = Color(5.0, 2.8, 1.0)
	var mshBall: SphereMesh = SphereMesh.new()
	mshBall.radius = FLT_RADIUS
	mshBall.height = FLT_RADIUS * 2.0
	mshBall.radial_segments = 12
	mshBall.rings = 6
	mshBall.material = matBall
	nodBall = MeshInstance3D.new()
	nodBall.mesh = mshBall
	nodBall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodBall.visible = false
	add_child(nodBall)
	nodLight = OmniLight3D.new()
	nodLight.light_color = COL_FIRE
	nodLight.omni_range = 8.0
	nodLight.light_cull_mask = 0xFFFFF & ~RifleModel.INT_RENDER_LAYER
	nodLight.visible = false
	add_child(nodLight)
	nodTrail = Blast._bits(26, 0.35, Vector2(0.1, 0.6), Vector2(0.14, 0.3), [Color(3.0, 1.4, 0.4, 0.8), Color(1.5, 0.2, 0.0, 0.0)], true, 0.6)
	nodTrail.explosiveness = 0.0
	nodTrail.one_shot = false
	nodTrail.local_coords = false
	nodFire = Blast._bits(16, 0.45, Vector2(1.0, 4.5), Vector2(0.6, 1.3), [Color(5.0, 2.6, 0.8, 1.0), Color(2.0, 0.3, 0.0, 0.0)], true, 0.8)
	nodSparks = Blast._bits(22, 0.7, Vector2(3.0, 9.0), Vector2(0.04, 0.09), [Color(5.0, 2.6, 0.8, 1.0), Color(2.0, 0.4, 0.0, 0.0)], true, -9.8)
	for nodBits: GPUParticles3D in [nodTrail, nodFire, nodSparks] as Array[GPUParticles3D]:
		add_child(nodBits)
	nodFlies = _sound("res://drow/sound/fire_cast.wav", 10.0)
	nodHits = _sound("res://drow/sound/fire_burst.wav", 14.0)


func _sound(strPath: String, fltLoud: float) -> AudioStreamPlayer3D:
	var nodOut: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	nodOut.stream = load(strPath) as AudioStream
	nodOut.bus = &"Effects"
	nodOut.unit_size = fltLoud
	nodOut.max_distance = 150.0
	add_child(nodOut)
	return nodOut


## Nothing of it is to be seen any more.
func is_idle() -> bool:
	return not bolFlies and fltSince > 1.0


func go(vc3From: Vector3, vc3To: Vector3, nodNewBy: HitBody) -> void:
	nodBy = nodNewBy
	global_position = vc3From
	vc3Way = vc3From.direction_to(vc3To)
	fltAge = 0.0
	bolFlies = true
	nodBall.show()
	nodTrail.restart()
	nodTrail.emitting = true
	nodFlies.pitch_scale = randf_range(0.94, 1.06)
	nodFlies.play()


## Gone without a burst: for another go.
func clear() -> void:
	bolFlies = false
	fltSince = 100.0
	nodBall.hide()
	nodLight.hide()
	for nodBits: GPUParticles3D in [nodTrail, nodFire, nodSparks] as Array[GPUParticles3D]:
		nodBits.restart()
		nodBits.emitting = false


func _process(fltDelta: float) -> void:
	fltSince += fltDelta
	nodLight.visible = bolFlies or fltSince < FLT_BURNS
	nodLight.light_energy = 2.5 * randf_range(0.85, 1.15) if bolFlies else 7.0 * pow(maxf(1.0 - fltSince / FLT_BURNS, 0.0), 2.0)


func _physics_process(fltDelta: float) -> void:
	if not bolFlies:
		return
	fltAge += fltDelta
	var vc3Next: Vector3 = global_position + vc3Way * MagicSettings.shared().fltBoltSpeed * fltDelta
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, vc3Next, Combat.INT_SHOT_MASK))
	var nodStruck: Node3D = null
	if not dicHit.is_empty():
		vc3Next = (dicHit["position"] as Vector3) - vc3Way * 0.08
		nodStruck = dicHit["collider"] as Node3D
	else:
		nodStruck = _brushes(vc3Next)
	global_position = vc3Next
	if nodStruck != null or fltAge > FLT_LONGEST:
		_burst(nodStruck)


## Whoever it passes so near that it takes them along, or null.
func _brushes(vc3Next: Vector3) -> Node3D:
	for dicNear: Dictionary in _near(vc3Next, MagicSettings.shared().fltBoltThick):
		var nodWho: Node3D = dicNear["collider"] as Node3D
		if nodWho != null and nodWho.has_method("take_hit") and not (nodWho is HitBody and (nodWho as HitBody).bolDown):
			return nodWho
	return null


func _near(vc3At: Vector3, fltFar: float) -> Array[Dictionary]:
	var shpReach: SphereShape3D = SphereShape3D.new()
	shpReach.radius = fltFar
	var prmReach: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	prmReach.shape = shpReach
	prmReach.transform.origin = vc3At
	prmReach.collision_mask = Combat.INT_LAYER # Your own side stands in the fire unharmed.
	return get_world_3d().direct_space_state.intersect_shape(prmReach, 32)


## All of it for whoever it struck, some for those round them with no wall in between.
func _burst(nodStruck: Node3D) -> void:
	var resMagic: MagicSettings = MagicSettings.shared()
	bolFlies = false
	fltSince = 0.0
	nodBall.hide()
	nodTrail.emitting = false
	nodFire.restart()
	nodSparks.restart()
	nodHits.pitch_scale = randf_range(0.94, 1.06)
	nodHits.play()
	var fltDamage: float = resMagic.fltBoltDamage * (nodBy.objBoosts.more(&"spells") if is_instance_valid(nodBy) else 1.0)
	var objBest: ShotHit = null
	if nodStruck != null and nodStruck.has_method("take_hit"):
		objBest = _hurt(nodStruck, fltDamage)
	var arrDone: Array[Node3D] = [nodStruck]
	for dicNear: Dictionary in _near(global_position, resMagic.fltBurst):
		var nodWho: Node3D = dicNear["collider"] as Node3D
		if nodWho == null or nodWho in arrDone or not nodWho.has_method("take_hit"):
			continue
		arrDone.append(nodWho)
		var vc3To: Vector3 = (nodWho as HitBody).chest() if nodWho is HitBody else nodWho.global_position + Vector3.UP
		if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, vc3To, 1)).is_empty():
			continue
		var fltShare: float = resMagic.fltBurstShare * clampf(1.4 - global_position.distance_to(vc3To) / resMagic.fltBurst, 0.2, 1.0)
		var objHit: ShotHit = _hurt(nodWho, fltDamage * fltShare)
		if objBest == null or objHit.enmResult > objBest.enmResult:
			objBest = objHit
	if nodFight != null and nodBy != null:
		nodFight.noise(nodBy, global_position, resMagic.fltBurstHeard)
	burst.emit(objBest, nodBy)


func _hurt(nodWho: Node3D, fltDamage: float) -> ShotHit:
	var objHit: ShotHit = ShotHit.new()
	objHit.vc3At = global_position
	objHit.vc3Way = vc3Way
	objHit.vc3Normal = -vc3Way
	objHit.fltDamage = fltDamage
	objHit.bolBlast = true
	objHit.objStruck = nodWho
	objHit.nodBy = nodBy
	nodWho.call("take_hit", objHit)
	return objHit
