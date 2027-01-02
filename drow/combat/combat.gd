class_name Combat
extends Node3D
## What bullets leave in the world: tracers, sparks and marks on the walls, and who they hurt. One in each world (DrowWorld, the test range).
## Everything is made at the start and used in turn, so nothing is made in the middle of a fight.

## A bullet went from vc3From to vc3To. nodBy: the HitBody of whoever fired, or null. fltLoud: RifleSettings.fltLoud.
signal flew(vc3From: Vector3, vc3To: Vector3, nodBy: HitBody, fltLoud: float)

## The physics layers of whoever can be shot: targets and enemies; you and your team. Bullets of either side pass through their own.
const INT_LAYER: int = 1 << 4
const INT_TEAM_LAYER: int = 1 << 6
## What bullets stop at: the city, the traffic (CarLook.INT_LAYER), and the other side. Not Tower.INT_GLASS_LAYER.
const INT_SHOT_MASK: int = 1 | 4 | INT_LAYER
const INT_GUARD_MASK: int = 1 | 4 | INT_TEAM_LAYER
const INT_TRACERS: int = 48
const INT_FLASHES: int = 10
const INT_SHOTS: int = 12
const FLT_FLASH: float = 0.05
const INT_SPARKS: int = 16
const INT_MARKS: int = 160
const INT_SOUNDS: int = 8
const FLT_TRACER_LONG: float = 5.0
const FLT_TRACER_THICK: float = 0.022
const FLT_MARK: float = 0.09
const INT_BOLTS: int = 10
## Body armour that came off: so many pieces lie about at once.
const INT_PIECES: int = 12
## A spark that jumps on does this share of the damage, and stuns for this share of the time.
const FLT_JUMP_SHARE: float = 0.5


class Tracer:
	extends RefCounted
	var nodStreak: MeshInstance3D
	var vc3From: Vector3 = Vector3.ZERO
	var vc3Way: Vector3 = Vector3.FORWARD
	var fltFar: float = 0.0
	var fltGone: float = 0.0
	var fltSpeed: float = 1.0


## A piece of body armour, falling until it lies.
class Piece:
	extends RefCounted
	var nodMesh: MeshInstance3D
	var vc3Speed: Vector3 = Vector3.ZERO
	var vc3Axis: Vector3 = Vector3.RIGHT
	var fltFloor: float = 0.0
	var bolLies: bool = true


var arrTracers: Array[Tracer] = []
var arrPieces: Array[Piece] = []
var intPiece: int = 0
var arrSparks: Array[GPUParticles3D] = []
var arrSounds: Array[AudioStreamPlayer3D] = []
var nodMarks: MultiMeshInstance3D
## One for each colour.
var dicTracers: Dictionary[Color, StandardMaterial3D] = {}
var arrBolts: Array[ArcBolt] = []
var intBolt: int = 0
var arrFlashes: Array[Sprite3D] = []
var arrFlashLeft: Array[float] = []
var arrShots: Array[AudioStreamPlayer3D] = []
var nodCough: AudioStreamPlayer3D
var nodClank: AudioStreamPlayer3D
var intFlash: int = 0
var intShot: int = 0
var intTracer: int = 0
var intSpark: int = 0
var intMark: int = 0
var intSound: int = 0


func _ready() -> void:
	var mshStreak: BoxMesh = BoxMesh.new()
	mshStreak.size = Vector3(FLT_TRACER_THICK, FLT_TRACER_THICK, 1.0)
	for intI: int in range(INT_TRACERS):
		var objTracer: Tracer = Tracer.new()
		objTracer.nodStreak = MeshInstance3D.new()
		objTracer.nodStreak.mesh = mshStreak
		objTracer.nodStreak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		objTracer.nodStreak.visible = false
		add_child(objTracer.nodStreak)
		arrTracers.append(objTracer)
	for intI: int in range(INT_BOLTS):
		var nodBolt: ArcBolt = ArcBolt.new()
		add_child(nodBolt)
		arrBolts.append(nodBolt)
	var nodFirst: GPUParticles3D = _make_sparks()
	for intI: int in range(INT_SPARKS):
		var nodSpark: GPUParticles3D = nodFirst if intI == 0 else nodFirst.duplicate() as GPUParticles3D
		add_child(nodSpark)
		arrSparks.append(nodSpark)
	_make_marks()
	_make_sounds(arrSounds, INT_SOUNDS, "res://drow/sound/impact.wav", 6.0, 120.0)
	_make_sounds(arrShots, INT_SHOTS, "res://drow/sound/rifle.wav", 14.0, 300.0)
	var arrCoughs: Array[AudioStreamPlayer3D] = []
	_make_sounds(arrCoughs, 1, "res://drow/sound/cough.wav", 5.0, 50.0)
	nodCough = arrCoughs[0]
	nodCough.max_polyphony = 3
	var arrClanks: Array[AudioStreamPlayer3D] = []
	_make_sounds(arrClanks, 1, "res://drow/sound/plate.wav", 9.0, 120.0)
	nodClank = arrClanks[0]
	nodClank.max_polyphony = 4
	for intI: int in range(INT_PIECES):
		var objPiece: Piece = Piece.new()
		objPiece.nodMesh = MeshInstance3D.new()
		objPiece.nodMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		objPiece.nodMesh.visible = false
		add_child(objPiece.nodMesh)
		arrPieces.append(objPiece)
	var texGlow: Texture2D = Rifle.glow()
	for intI: int in range(INT_FLASHES):
		var nodFlash: Sprite3D = Sprite3D.new()
		nodFlash.texture = texGlow
		nodFlash.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		nodFlash.pixel_size = 0.5 / float(texGlow.get_width())
		nodFlash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodFlash.visible = false
		add_child(nodFlash)
		arrFlashes.append(nodFlash)
		arrFlashLeft.append(0.0)


func _make_sounds(arrInto: Array[AudioStreamPlayer3D], intMany: int, strPath: String, fltLoud: float, fltFar: float) -> void:
	for intI: int in range(intMany):
		var nodSound: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		nodSound.stream = load(strPath) as AudioStream
		nodSound.bus = &"Effects"
		nodSound.unit_size = fltLoud
		nodSound.max_distance = fltFar
		add_child(nodSound)
		arrInto.append(nodSound)


## The flash and the bang of somebody else's gun.
func bang(vc3Muzzle: Vector3, colFlash: Color, fltPitch: float, resGun: RifleSettings) -> void:
	var bolQuiet: bool = resGun.fltLoud <= RifleSettings.FLT_QUIET
	var nodFlash: Sprite3D = arrFlashes[intFlash]
	nodFlash.position = to_local(vc3Muzzle)
	nodFlash.modulate = colFlash * 2.0
	nodFlash.scale = Vector3.ONE * randf_range(0.8, 1.3)
	nodFlash.visible = not bolQuiet
	arrFlashLeft[intFlash] = FLT_FLASH
	intFlash = (intFlash + 1) % INT_FLASHES
	var nodShot: AudioStreamPlayer3D = arrShots[intShot]
	intShot = (intShot + 1) % INT_SHOTS
	nodShot.position = nodFlash.position
	nodShot.stream = load(resGun.strShot) as AudioStream
	nodShot.volume_db = resGun.fltVolume
	nodShot.unit_size = 5.0 if bolQuiet else 14.0
	nodShot.pitch_scale = fltPitch * randf_range(0.96, 1.04)
	nodShot.play()


## A dull blow, close by.
func thump(vc3At: Vector3) -> void:
	var nodSound: AudioStreamPlayer3D = arrSounds[intSound]
	intSound = (intSound + 1) % arrSounds.size()
	nodSound.position = to_local(vc3At)
	nodSound.pitch_scale = 0.45
	nodSound.play()


## A lamp that is shot out.
func smash(vc3At: Vector3) -> void:
	_one_off("res://drow/sound/lamp_breaks.wav", vc3At, 8.0)


func _one_off(strPath: String, vc3At: Vector3, fltLoud: float) -> void:
	var nodSound: AudioStreamPlayer3D = arrShots[intShot]
	intShot = (intShot + 1) % INT_SHOTS
	nodSound.position = to_local(vc3At)
	nodSound.stream = load(strPath) as AudioStream
	nodSound.volume_db = 0.0
	nodSound.unit_size = fltLoud
	nodSound.pitch_scale = randf_range(0.9, 1.1)
	nodSound.play()


## A bullet on body armour that holds.
func clank(vc3At: Vector3) -> void:
	nodClank.position = to_local(vc3At)
	nodClank.pitch_scale = randf_range(0.9, 1.15)
	nodClank.play()


## Body armour that is done for.
func crack(vc3At: Vector3) -> void:
	_one_off("res://drow/sound/plates_crack.wav", vc3At, 12.0)


## A piece of it falls off, in the world: from where, how fast, and down to which height.
func shed(mshPiece: Mesh, trnFrom: Transform3D, vc3Speed: Vector3, fltFloor: float) -> void:
	var objPiece: Piece = arrPieces[intPiece]
	intPiece = (intPiece + 1) % INT_PIECES
	# Its mesh is made where it was worn: turn it about its own middle instead.
	var vc3Middle: Vector3 = mshPiece.get_aabb().get_center()
	objPiece.nodMesh.mesh = mshPiece
	objPiece.nodMesh.global_transform = trnFrom
	objPiece.nodMesh.set_meta(&"middle", vc3Middle)
	objPiece.nodMesh.visible = true
	objPiece.vc3Speed = vc3Speed
	objPiece.vc3Axis = Vector3.UP.cross(vc3Speed).normalized() if absf(vc3Speed.normalized().y) < 0.99 else Vector3.RIGHT
	objPiece.fltFloor = fltFloor
	objPiece.bolLies = false


func _fall(objPiece: Piece, fltDelta: float) -> void:
	objPiece.vc3Speed.y -= 9.8 * fltDelta
	var nodMesh: MeshInstance3D = objPiece.nodMesh
	var vc3Local: Vector3 = nodMesh.get_meta(&"middle")
	var vc3At: Vector3 = nodMesh.global_transform * vc3Local + objPiece.vc3Speed * fltDelta
	var basNow: Basis = Basis(objPiece.vc3Axis, 2.2 * fltDelta) * nodMesh.global_basis
	if vc3At.y < objPiece.fltFloor + 0.14: # Flat on the floor, hollow side down.
		objPiece.bolLies = true
		vc3At.y = objPiece.fltFloor + 0.1
		var vc3Out: Vector3 = Vector3(0.0, 0.0, 1.0 if vc3Local.z >= 0.0 else -1.0)
		basNow = Basis(Quaternion((basNow * vc3Out).normalized(), Vector3.UP)) * basNow
	nodMesh.global_transform = Transform3D(basNow, vc3At - basNow * vc3Local)


## Somebody in tear gas.
func cough(vc3At: Vector3) -> void:
	if nodCough.playing and randf() < 0.5: # A room full of them is enough.
		return
	nodCough.position = to_local(vc3At)
	nodCough.pitch_scale = randf_range(0.8, 1.15)
	nodCough.play()


## The floating origin moved everything by -vc3Offset.
func shift(vc3Offset: Vector3) -> void:
	for objTracer: Tracer in arrTracers:
		objTracer.vc3From -= vc3Offset
		objTracer.nodStreak.position -= vc3Offset
	for objPiece: Piece in arrPieces:
		objPiece.nodMesh.position -= vc3Offset
		objPiece.fltFloor -= vc3Offset.y
	for nodSpark: GPUParticles3D in arrSparks:
		nodSpark.position -= vc3Offset
	for nodSound: AudioStreamPlayer3D in arrSounds + arrShots:
		nodSound.position -= vc3Offset
	for nodBolt: ArcBolt in arrBolts:
		nodBolt.position -= vc3Offset
	for nodFlash: Sprite3D in arrFlashes:
		nodFlash.position -= vc3Offset
	for intI: int in range(INT_MARKS):
		nodMarks.multimesh.set_instance_transform(intI, nodMarks.multimesh.get_instance_transform(intI).translated(-vc3Offset))


## One bullet from vc3From along vc3Way. The tracer starts at vc3Muzzle. intMask: what can stop it. nodBy: who fires. bolHushed: no sound where it hits (the other pellets
## of a shotgun). Returns what it hit, or null.
func shoot(vc3From: Vector3, vc3Way: Vector3, vc3Muzzle: Vector3, resRifle: RifleSettings, arrSkip: Array[RID], intMask: int = INT_SHOT_MASK, nodBy: HitBody = null, bolHushed: bool = false) -> ShotHit:
	var prmRay: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(vc3From, vc3From + vc3Way * resRifle.fltRange, intMask, arrSkip)
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(prmRay)
	var vc3End: Vector3 = dicHit["position"] if not dicHit.is_empty() else prmRay.to
	if resRifle.bolTracer:
		_trace(vc3Muzzle, vc3End, resRifle)
	flew.emit(vc3From, vc3End, nodBy, resRifle.fltLoud)
	if resRifle.enmFires == RifleSettings.Fires.ARC:
		bolt(vc3Muzzle, vc3End, resRifle.colTracer)
	if dicHit.is_empty():
		return null
	var objHit: ShotHit = ShotHit.new()
	objHit.vc3At = vc3End
	objHit.vc3Normal = dicHit["normal"]
	objHit.vc3Way = vc3Way
	objHit.fltDamage = resRifle.damage_at(vc3From.distance_to(vc3End)) * (nodBy.objBoosts.more(&"damage") if nodBy != null else 1.0)
	objHit.fltHeadTimes = resRifle.fltHeadTimes
	objHit.fltStuns = resRifle.fltStuns
	objHit.fltBreaks = resRifle.fltBreaks
	objHit.intShape = int(dicHit["shape"])
	objHit.nodBy = nodBy
	var objStruck: Object = dicHit["collider"]
	objHit.objStruck = objStruck
	if objStruck.has_method("take_hit"):
		objStruck.call("take_hit", objHit)
	elif objStruck is StaticBody3D and not objStruck is AnimatableBody3D:
		_mark(objHit)
	_spark(objHit, bolHushed)
	if resRifle.intJumps > 0 and objStruck is HitBody:
		_jump_on(objHit, resRifle, intMask)
	return objHit


## From whoever a spark hit to the nearest others with nothing in between, each from the last.
func _jump_on(objFirst: ShotHit, resRifle: RifleSettings, intMask: int) -> void:
	var arrDone: Array[HitBody] = [objFirst.objStruck as HitBody]
	var shpReach: SphereShape3D = SphereShape3D.new()
	shpReach.radius = resRifle.fltJumpsFar
	var prmReach: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	prmReach.shape = shpReach
	prmReach.collision_mask = intMask & (INT_LAYER | INT_TEAM_LAYER)
	for intI: int in range(resRifle.intJumps):
		var vc3From: Vector3 = arrDone[-1].chest()
		prmReach.transform.origin = vc3From
		var nodNext: HitBody = null
		for dicNear: Dictionary in get_world_3d().direct_space_state.intersect_shape(prmReach, 32):
			var nodWho: HitBody = dicNear["collider"] as HitBody
			if nodWho == null or nodWho in arrDone or nodWho.bolDown or (nodNext != null and nodWho.chest().distance_to(vc3From) >= nodNext.chest().distance_to(vc3From)):
				continue
			if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, nodWho.chest(), 1)).is_empty():
				nodNext = nodWho
		if nodNext == null:
			return
		arrDone.append(nodNext)
		bolt(vc3From, nodNext.chest(), resRifle.colTracer)
		var objHit: ShotHit = ShotHit.new()
		objHit.vc3At = nodNext.chest()
		objHit.vc3Way = vc3From.direction_to(objHit.vc3At)
		objHit.vc3Normal = -objHit.vc3Way
		objHit.fltDamage = resRifle.fltDamage * FLT_JUMP_SHARE * (objFirst.nodBy.objBoosts.more(&"damage") if objFirst.nodBy != null else 1.0)
		objHit.fltStuns = resRifle.fltStuns * FLT_JUMP_SHARE
		objHit.nodBy = objFirst.nodBy
		objHit.objStruck = nodNext
		nodNext.take_hit(objHit)


## A jagged spark from one spot to another, gone at once.
func bolt(vc3From: Vector3, vc3To: Vector3, colBolt: Color) -> void:
	arrBolts[intBolt].go(vc3From, vc3To, colBolt)
	intBolt = (intBolt + 1) % INT_BOLTS


## Nothing left of what was shot: for another go.
func clear() -> void:
	nodMarks.multimesh.visible_instance_count = 0
	intMark = 0
	for objTracer: Tracer in arrTracers:
		objTracer.fltGone = INF
		objTracer.nodStreak.visible = false
	for objPiece: Piece in arrPieces:
		objPiece.nodMesh.visible = false
		objPiece.bolLies = true
	for nodFlash: Sprite3D in arrFlashes:
		nodFlash.visible = false
	for nodBolt: ArcBolt in arrBolts:
		nodBolt.hide()
	for nodSpark: GPUParticles3D in arrSparks:
		nodSpark.restart()
		nodSpark.emitting = false


## How many marks there are on the walls.
func marks() -> int:
	return nodMarks.multimesh.visible_instance_count


func _process(fltDelta: float) -> void:
	for intI: int in range(INT_FLASHES):
		if arrFlashes[intI].visible:
			arrFlashLeft[intI] -= fltDelta
			arrFlashes[intI].visible = arrFlashLeft[intI] > 0.0
	for objPiece: Piece in arrPieces:
		if not objPiece.bolLies:
			_fall(objPiece, fltDelta)
	for objTracer: Tracer in arrTracers:
		if not objTracer.nodStreak.visible:
			continue
		objTracer.fltGone += objTracer.fltSpeed * fltDelta
		_place(objTracer)


func _trace(vc3Muzzle: Vector3, vc3End: Vector3, resRifle: RifleSettings) -> void:
	var objTracer: Tracer = arrTracers[intTracer]
	objTracer.nodStreak.material_override = _tracer_look(resRifle.colTracer)
	intTracer = (intTracer + 1) % arrTracers.size()
	objTracer.vc3From = to_local(vc3Muzzle)
	objTracer.fltFar = vc3Muzzle.distance_to(vc3End)
	objTracer.vc3Way = vc3Muzzle.direction_to(vc3End)
	objTracer.fltSpeed = resRifle.fltTracerSpeed
	objTracer.fltGone = 1.0
	_place(objTracer)


func _tracer_look(colTracer: Color) -> StandardMaterial3D:
	if not dicTracers.has(colTracer):
		var matTracer: StandardMaterial3D = StandardMaterial3D.new()
		matTracer.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		matTracer.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		matTracer.albedo_color = colTracer * 2.5
		dicTracers[colTracer] = matTracer
	return dicTracers[colTracer]


## The streak between where its tail and its head have got to; gone once the tail is there too.
func _place(objTracer: Tracer) -> void:
	var fltHead: float = minf(objTracer.fltGone, objTracer.fltFar)
	var fltTail: float = maxf(objTracer.fltGone - FLT_TRACER_LONG, 0.0)
	objTracer.nodStreak.visible = fltTail < fltHead - 0.05
	if not objTracer.nodStreak.visible:
		return
	var vc3Up: Vector3 = Vector3.RIGHT if absf(objTracer.vc3Way.y) > 0.99 else Vector3.UP
	objTracer.nodStreak.transform = Transform3D(Basis.looking_at(objTracer.vc3Way, vc3Up) * Basis.from_scale(Vector3(1.0, 1.0, fltHead - fltTail)),
		objTracer.vc3From + objTracer.vc3Way * (fltHead + fltTail) * 0.5)


func _spark(objHit: ShotHit, bolHushed: bool) -> void:
	var nodSpark: GPUParticles3D = arrSparks[intSpark]
	intSpark = (intSpark + 1) % arrSparks.size()
	# Mostly off the wall, partly the way it would bounce. Up (y) is the way they fly.
	var vc3Out: Vector3 = (objHit.vc3Normal + objHit.vc3Way.bounce(objHit.vc3Normal) * 0.6).normalized()
	nodSpark.transform = Transform3D(Basis(Quaternion(Vector3.UP, vc3Out) if vc3Out.y > -0.999 else Quaternion(Vector3.RIGHT, PI)),
		to_local(objHit.vc3At + objHit.vc3Normal * 0.02))
	nodSpark.restart()
	nodSpark.emitting = true
	if bolHushed:
		return
	var nodSound: AudioStreamPlayer3D = arrSounds[intSound]
	intSound = (intSound + 1) % arrSounds.size()
	nodSound.position = nodSpark.position
	nodSound.pitch_scale = randf_range(0.85, 1.2)
	nodSound.play()


## A dark spot on the wall. Not a Decal: those don't darken the windows, which glow.
func _mark(objHit: ShotHit) -> void:
	var vc3Up: Vector3 = Vector3.RIGHT if absf(objHit.vc3Normal.y) > 0.99 else Vector3.UP
	var basMark: Basis = Basis.looking_at(-objHit.vc3Normal, vc3Up).rotated(objHit.vc3Normal, randf() * TAU) * Basis.from_scale(Vector3.ONE * randf_range(0.8, 1.3))
	nodMarks.multimesh.set_instance_transform(intMark, Transform3D(basMark, to_local(objHit.vc3At + objHit.vc3Normal * 0.012)))
	nodMarks.multimesh.visible_instance_count = maxi(marks(), intMark + 1)
	intMark = (intMark + 1) % INT_MARKS


func _make_marks() -> void:
	var resFade: Gradient = Gradient.new()
	resFade.offsets = PackedFloat32Array([0.0, 0.35, 0.55, 1.0])
	resFade.colors = PackedColorArray([Color(0.0, 0.0, 0.0, 1.0), Color(0.01, 0.01, 0.01, 1.0), Color(0.05, 0.045, 0.045, 0.55), Color(0.05, 0.05, 0.05, 0.0)])
	var texSpot: GradientTexture2D = GradientTexture2D.new()
	texSpot.gradient = resFade
	texSpot.fill = GradientTexture2D.FILL_RADIAL
	texSpot.fill_from = Vector2(0.5, 0.5)
	texSpot.fill_to = Vector2(1.0, 0.5)
	var matMark: StandardMaterial3D = StandardMaterial3D.new()
	matMark.albedo_texture = texSpot
	matMark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matMark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matMark.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mshMark: QuadMesh = QuadMesh.new()
	mshMark.size = Vector2(FLT_MARK, FLT_MARK)
	mshMark.material = matMark
	var resMarks: MultiMesh = MultiMesh.new()
	resMarks.transform_format = MultiMesh.TRANSFORM_3D
	resMarks.mesh = mshMark
	resMarks.instance_count = INT_MARKS
	resMarks.visible_instance_count = 0 # None yet.
	nodMarks = MultiMeshInstance3D.new()
	nodMarks.multimesh = resMarks
	nodMarks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Never culled: they are spread over the whole fight.
	nodMarks.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	add_child(nodMarks)


static func _make_sparks() -> GPUParticles3D:
	var matFlow: ParticleProcessMaterial = ParticleProcessMaterial.new()
	matFlow.direction = Vector3.UP
	matFlow.spread = 38.0
	matFlow.initial_velocity_min = 1.5
	matFlow.initial_velocity_max = 8.0
	matFlow.gravity = Vector3(0.0, -9.8, 0.0)
	matFlow.particle_flag_align_y = true
	matFlow.scale_min = 0.4
	matFlow.scale_max = 1.2
	var resFade: Gradient = Gradient.new()
	resFade.colors = PackedColorArray([Color(1.0, 0.95, 0.8), Color(1.0, 0.45, 0.1, 0.0)])
	var texFade: GradientTexture1D = GradientTexture1D.new()
	texFade.gradient = resFade
	matFlow.color_ramp = texFade
	var matGlow: StandardMaterial3D = StandardMaterial3D.new()
	matGlow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matGlow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	matGlow.vertex_color_use_as_albedo = true
	matGlow.albedo_color = Color(2.5, 2.5, 2.5)
	var mshStreak: BoxMesh = BoxMesh.new()
	mshStreak.size = Vector3(0.012, 0.13, 0.012)
	mshStreak.material = matGlow
	var nodOut: GPUParticles3D = GPUParticles3D.new()
	nodOut.process_material = matFlow
	nodOut.draw_pass_1 = mshStreak
	nodOut.amount = 14
	nodOut.lifetime = 0.35
	nodOut.explosiveness = 1.0
	nodOut.one_shot = true
	nodOut.emitting = false
	nodOut.local_coords = true
	nodOut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodOut.visibility_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
	return nodOut
