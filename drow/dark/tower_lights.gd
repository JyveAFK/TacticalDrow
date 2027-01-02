class_name TowerLights
extends Node3D
## The lights of a Tower, a part of it (Tower.nodLights): whole floors whose lights have been cut, single lamps that were shot out, how well lit any spot is, and on each floor a
## fuse box on a wall, where you cut the lights or a guard puts them on again. What was done to a floor stays when the raid's floors go and come back.
##
## Anything that wants a floor dark calls Tower.cut_lights(), for any floor but the roof, also one that isn't there yet. Who reacts to it is Blackout's business; how far guards see
## by what light there is, CorpGuard.sees_as_far().

signal went_out(intLevel: int)
signal came_on(intLevel: int)
signal broke(vc3At: Vector3)

const COL_DEAD: Color = Color(0.1, 0.1, 0.11)
## What is left of the lines of light when the lamps are off.
const FLT_TRIM: float = 0.15
## A bullet this near to a strip of light breaks it; its lamp hangs no further from its middle, level. Metres.
const FLT_HITS: float = 0.16
const FLT_ITS_LAMP: float = 1.2
## The fuse box: how high, how big; how near the wall must be to somewhere to stand, and how even; how far from where you come in, and from any screen or button.
const FLT_HIGH: float = 1.35
const VC3_BOX: Vector3 = Vector3(0.62, 0.86, 0.16)
const FLT_WALL_NEAR: float = 1.25
const FLT_EVEN: float = 0.02
const VC2_FROM_DOOR: Vector2 = Vector2(9.0, 45.0)
const FLT_FROM_OTHERS: float = 1.8
const INT_TRIES: int = 400
const INT_TRIES_TICK: int = 12


class Box:
	extends RefCounted
	var nodAll: Node3D
	var nodButton: HoldButton
	## Where you stand at it, in the Tower.
	var vc3Stand: Vector3 = Vector3.ZERO


var nodTower: Tower
var objPlan: TowerPlan
## The floors whose lights are out, and by floor the numbers of the broken lamps (arrLamps first, then arrDim).
var dicOut: Dictionary[int, bool] = {}
var dicBroken: Dictionary[int, Array] = {}
var dicBoxes: Dictionary[int, Box] = {}
var dicTried: Dictionary[int, int] = {}
## The floors as you see them, those that are there.
var dicMeshes: Dictionary[int, MeshInstance3D] = {}
## Torches that are on or off; GuardTorch puts itself here.
var arrTorches: Array[GuardTorch] = []
var matDead: StandardMaterial3D
var matTrim: StandardMaterial3D
var objRandom: RandomNumberGenerator = RandomNumberGenerator.new()
var nodSound: AudioStreamPlayer


func setup(nodNewTower: Tower) -> void:
	name = "Lights"
	nodTower = nodNewTower
	objPlan = nodTower.objPlan
	objRandom.seed = objPlan.arrLevels[-1].arrParts.size() * 7919 + objPlan.arrLevels[0].arrParts.size() # Its own, or other things would stand elsewhere.
	matDead = Tower._look(COL_DEAD, 0.6)
	matTrim = Tower._glow((nodTower.arrLooks[TowerPlan.Look.TRIM] as StandardMaterial3D).emission, FLT_TRIM)
	matTrim.albedo_color = COL_DEAD
	nodSound = AudioStreamPlayer.new()
	nodSound.bus = &"Effects"
	add_child(nodSound)


# ---------------------------------------------------------------- asking

func is_dark(intLevel: int) -> bool:
	return dicOut.has(intLevel)


func is_broken(intLevel: int, intLamp: int) -> bool:
	return dicBroken.has(intLevel) and (dicBroken[intLevel] as Array).has(intLamp)


## How well the lamps light a spot in the world: 1 as it should be, 0 not at all. Out of doors, and where there never was a lamp, 1.
func light_at(vc3At: Vector3) -> float:
	var intLevel: int = nodTower.level_of(vc3At)
	if intLevel <= 0:
		return 1.0
	if is_dark(intLevel):
		return 0.0
	if not dicBroken.has(intLevel):
		return 1.0
	var vc3Here: Vector3 = nodTower.to_local(vc3At)
	var objLevel: TowerPlan.Level = objPlan.arrLevels[intLevel]
	var fltAll: float = 0.0
	var fltLit: float = 0.0
	for intI: int in range(objLevel.arrLamps.size() + objLevel.arrDim.size()):
		var bolDim: bool = intI >= objLevel.arrLamps.size()
		var vc3Lamp: Vector3 = lamp_at(intLevel, intI)
		var fltShare: float = 1.0 - vc3Here.distance_to(vc3Lamp) / (Tower.FLT_DIM_REACH if bolDim else Tower.FLT_LAMP_REACH)
		if fltShare > 0.0:
			fltAll += fltShare * fltShare
			fltLit += 0.0 if is_broken(intLevel, intI) else fltShare * fltShare
	return fltLit / fltAll if fltAll > 0.0 else 1.0


func lamp_at(intLevel: int, intLamp: int) -> Vector3:
	var objLevel: TowerPlan.Level = objPlan.arrLevels[intLevel]
	return objLevel.arrLamps[intLamp] if intLamp < objLevel.arrLamps.size() else objLevel.arrDim[intLamp - objLevel.arrLamps.size()]


## Whether a torch shines on somebody, their chest or their head, with nothing in between.
func is_torchlit(nodWho: HitBody) -> bool:
	for nodTorch: GuardTorch in arrTorches:
		if nodTorch.shines_on(nodWho.chest()) or nodTorch.shines_on(nodWho.eye()):
			return true
	return false


## Where somebody stands at a floor's fuse box, in the world, or INF: it has none (yet).
func box_at(intLevel: int) -> Vector3:
	return nodTower.to_global(dicBoxes[intLevel].vc3Stand) if dicBoxes.has(intLevel) else Vector3.INF


# ---------------------------------------------------------------- out and on

func cut(intLevel: int) -> void:
	if intLevel <= 0 or intLevel >= objPlan.arrLevels.size() or is_dark(intLevel):
		return
	dicOut[intLevel] = true
	_play(intLevel, "power_down")
	_show_floor(intLevel)
	went_out.emit(intLevel)


## This share of all lamps under the roof has been dead since before you came: the same ones each time for the same building. Before any floor is there.
func wreck(fltShare: float) -> void:
	var objDice: RandomNumberGenerator = RandomNumberGenerator.new()
	for intLevel: int in range(1, objPlan.arrLevels.size()):
		objDice.seed = hash([roundi(objPlan.height_of(intLevel) * 10.0), intLevel, "lamps"])
		var arrDead: Array[int] = []
		for intI: int in range(objPlan.arrLevels[intLevel].arrLamps.size() + objPlan.arrLevels[intLevel].arrDim.size()):
			if objDice.randf() < fltShare:
				arrDead.append(intI)
		dicBroken[intLevel] = arrDead


## Broken lamps stay broken.
func mend(intLevel: int) -> void:
	if not is_dark(intLevel):
		return
	dicOut.erase(intLevel)
	_play(intLevel, "lights_on")
	_show_floor(intLevel)
	came_on.emit(intLevel)


func _play(intLevel: int, strSound: String) -> void:
	if nodTower.level_of(nodTower.nodCamera.global_position) == intLevel:
		nodSound.stream = load("res://drow/sound/%s.wav" % strSound) as AudioStream
		nodSound.play()


## A bullet: it breaks the lamp if it ended in one (Combat.flew).
func on_shot(_vc3From: Vector3, vc3To: Vector3, _nodBy: HitBody, _fltLoud: float) -> void:
	var intLevel: int = nodTower.level_of(vc3To + Vector3.DOWN * 1.5) # Right under a ceiling counts as the floor above.
	if intLevel <= 0:
		return
	var vc3Here: Vector3 = nodTower.to_local(vc3To)
	if vc3Here.y < objPlan.height_of(intLevel) + 2.3: # All of them hang higher.
		return
	for objPart: TowerPlan.Part in objPlan.arrLevels[intLevel].arrParts:
		if objPart.intLook != TowerPlan.Look.LAMP or not AABB(objPart.vc3At - objPart.vc3Size * 0.5, objPart.vc3Size).grow(FLT_HITS).has_point(vc3Here):
			continue
		for intI: int in range(objPlan.arrLevels[intLevel].arrLamps.size() + objPlan.arrLevels[intLevel].arrDim.size()):
			var vc3Off: Vector3 = lamp_at(intLevel, intI) - objPart.vc3At
			if Vector2(vc3Off.x, vc3Off.z).length() < FLT_ITS_LAMP and absf(vc3Off.y) < 1.5:
				_break(intLevel, intI, objPart)
				return


func _break(intLevel: int, intLamp: int, objPart: TowerPlan.Part) -> void:
	if is_broken(intLevel, intLamp):
		return
	if not dicBroken.has(intLevel):
		dicBroken[intLevel] = []
	dicBroken[intLevel].append(intLamp)
	_cover_strip(intLevel, objPart)
	_show_floor(intLevel)
	broke.emit(nodTower.to_global(objPart.vc3At))


## All strips of light are one surface, so a dead one is hidden under a dark one.
func _cover_strip(intLevel: int, objPart: TowerPlan.Part) -> void:
	if not dicMeshes.has(intLevel):
		return
	var mshStrip: BoxMesh = BoxMesh.new()
	mshStrip.size = objPart.vc3Size + Vector3.ONE * 0.02
	mshStrip.material = matDead
	var nodStrip: MeshInstance3D = MeshInstance3D.new()
	nodStrip.mesh = mshStrip
	nodStrip.position = objPart.vc3At
	nodStrip.layers = Tower.ARR_RENDER_LAYERS[intLevel % 2]
	nodStrip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dicMeshes[intLevel].add_child(nodStrip) # It goes with its floor.


# ---------------------------------------------------------------- what you see of it

## A floor is there, or there again: as it was left.
func take_floor(intLevel: int, nodMesh: MeshInstance3D) -> void:
	dicMeshes[intLevel] = nodMesh
	nodMesh.tree_exiting.connect(func() -> void:
		if dicMeshes.get(intLevel) == nodMesh:
			dicMeshes.erase(intLevel))
	if dicBroken.has(intLevel):
		for intLamp: int in dicBroken[intLevel] as Array:
			for objPart: TowerPlan.Part in objPlan.arrLevels[intLevel].arrParts:
				var vc3Off: Vector3 = lamp_at(intLevel, intLamp) - objPart.vc3At
				if objPart.intLook == TowerPlan.Look.LAMP and Vector2(vc3Off.x, vc3Off.z).length() < FLT_ITS_LAMP and absf(vc3Off.y) < 1.5:
					_cover_strip(intLevel, objPart)
	_show_floor(intLevel)


func _show_floor(intLevel: int) -> void:
	nodTower.fltWait = 0.0 # The lamps themselves: Tower._process.
	if not dicMeshes.has(intLevel):
		return
	var nodMesh: MeshInstance3D = dicMeshes[intLevel]
	var bolOut: bool = is_dark(intLevel)
	for intI: int in range(nodMesh.mesh.get_surface_count()):
		var matWas: Material = nodMesh.mesh.surface_get_material(intI)
		if matWas == nodTower.arrLooks[TowerPlan.Look.LAMP] or matWas == nodTower.arrLooks[TowerPlan.Look.SCREEN]:
			nodMesh.set_surface_override_material(intI, matDead if bolOut else null)
		elif matWas == nodTower.arrLooks[TowerPlan.Look.TRIM]:
			nodMesh.set_surface_override_material(intI, matTrim if bolOut else null)


# ---------------------------------------------------------------- the fuse boxes

func _physics_process(_fltDelta: float) -> void:
	if not nodTower.bolNavReady:
		return
	for intLevel: int in dicBoxes:
		var objBox: Box = dicBoxes[intLevel]
		objBox.nodAll.visible = nodTower.is_floor_ready(intLevel)
		objBox.nodButton.strWhat = "put the lights on" if is_dark(intLevel) else "cut the lights"
	for intLevel: int in range(1, objPlan.arrLevels.size()):
		if not dicBoxes.has(intLevel) and dicTried.get(intLevel, 0) < INT_TRIES and nodTower.is_floor_ready(intLevel):
			_look_for_wall(intLevel) # One floor a tick.
			return


## A bare piece of wall beside somewhere you can walk to without a key card.
func _look_for_wall(intLevel: int) -> void:
	var vc2Half: Vector2 = objPlan.size_of(intLevel) * 0.5 - Vector2(1.0, 1.0)
	var vc3Door: Vector3 = nodTower.stairs_foot(intLevel - 1)
	for intI: int in range(INT_TRIES_TICK):
		dicTried[intLevel] = dicTried.get(intLevel, 0) + 1
		var vc3Want: Vector3 = nodTower.to_global(Vector3(objRandom.randf_range(-vc2Half.x, vc2Half.x), objPlan.height_of(intLevel), objRandom.randf_range(-vc2Half.y, vc2Half.y)))
		var vc3At: Vector3 = nodTower.nodNav.nearest(vc3Want)
		if absf(vc3At.y - vc3Want.y) > 0.4 or nodTower.level_of(vc3At) != intLevel or nodTower.is_in_lift(vc3At) or vc3At.distance_to(vc3Door) < VC2_FROM_DOOR.x:
			continue
		var vc3Way: Vector3 = nodTower.global_basis * Vector3.RIGHT.rotated(Vector3.UP, PI * 0.5 * float(objRandom.randi_range(0, 3)))
		var fltFar: float = _bare_wall(vc3At, vc3Way)
		if fltFar == INF or _is_near_others(intLevel, vc3At + vc3Way * fltFar):
			continue
		if nodTower.nodNav.walk(vc3Door, vc3At, VC2_FROM_DOOR.y * (1.0 if dicTried[intLevel] < 200 else 3.0)) == INF:
			continue
		_hang_box(intLevel, vc3At, vc3Way, fltFar)
		return


## How far off the wall is that way, if it is flat and bare all over where the box would be; or INF.
func _bare_wall(vc3At: Vector3, vc3Way: Vector3) -> float:
	var fltOut: float = INF
	var vc3Side: Vector3 = vc3Way.cross(Vector3.UP)
	for vc2Off: Vector2 in [Vector2(0.0, FLT_HIGH), Vector2(-0.4, 0.3), Vector2(0.4, 0.3), Vector2(-0.4, 2.1), Vector2(0.4, 2.1), Vector2(-0.4, FLT_HIGH), Vector2(0.4, FLT_HIGH)] as Array[Vector2]:
		var vc3From: Vector3 = vc3At + Vector3.UP * vc2Off.y + vc3Side * vc2Off.x
		var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, vc3From + vc3Way * FLT_WALL_NEAR, 1 | Tower.INT_GLASS_LAYER))
		if dicHit.is_empty() or not dicHit["collider"] is StaticBody3D or (dicHit["collider"] as StaticBody3D).collision_layer != 1 or dicHit["collider"] is AnimatableBody3D:
			return INF
		if (dicHit["normal"] as Vector3).dot(-vc3Way) < 0.99:
			return INF
		var fltFar: float = vc3From.distance_to(dicHit["position"] as Vector3)
		if fltOut != INF and absf(fltFar - fltOut) > FLT_EVEN:
			return INF
		fltOut = fltFar
	return fltOut if fltOut > 0.45 else INF


func _is_near_others(intLevel: int, vc3At: Vector3) -> bool:
	for objDisplay: TowerPlan.Display in objPlan.arrLevels[intLevel].arrDisplays:
		if nodTower.to_global(objDisplay.vc3At).distance_to(vc3At) < FLT_FROM_OTHERS:
			return true
	for objDoor: TowerPlan.Door in objPlan.arrLevels[intLevel].arrDoors:
		if nodTower.to_global(objDoor.vc3At).distance_to(vc3At) < FLT_FROM_OTHERS:
			return true
	for nodOther: Node in get_tree().get_nodes_in_group(HoldButton.STR_GROUP):
		if (nodOther as Node3D).global_position.distance_to(vc3At) < FLT_FROM_OTHERS:
			return true
	return false


func _hang_box(intLevel: int, vc3At: Vector3, vc3Way: Vector3, fltFar: float) -> void:
	var objBox: Box = Box.new()
	objBox.vc3Stand = nodTower.to_local(vc3At)
	objBox.nodAll = Node3D.new()
	objBox.nodAll.name = "FuseBox%d" % intLevel
	nodTower.add_child(objBox.nodAll)
	objBox.nodAll.global_transform = Transform3D(Basis(Vector3.UP, atan2(-vc3Way.x, -vc3Way.z)), vc3At + Vector3.UP * FLT_HIGH + vc3Way * fltFar)
	var mshCase: BoxMesh = BoxMesh.new()
	mshCase.size = VC3_BOX
	mshCase.material = Tower._look(Color(0.5, 0.38, 0.08), 0.6, 0.3)
	_part(objBox.nodAll, mshCase, Vector3(0.0, 0.0, VC3_BOX.z * 0.5), intLevel)
	var mshLine: BoxMesh = BoxMesh.new()
	mshLine.size = Vector3(VC3_BOX.x * 0.86, 0.025, 0.01)
	mshLine.material = Tower._glow(HoldButton.COL_BUSY, 1.6) # On a battery of its own: you find it in the dark.
	_part(objBox.nodAll, mshLine, Vector3(0.0, 0.36, VC3_BOX.z), intLevel)
	var nodWord: Label3D = Label3D.new()
	nodWord.text = "LIGHTS"
	nodWord.font_size = 48
	nodWord.outline_size = 0
	nodWord.pixel_size = 0.0022
	nodWord.modulate = HoldButton.COL_BUSY
	nodWord.double_sided = false
	nodWord.position = Vector3(0.0, 0.28, VC3_BOX.z + 0.004)
	nodWord.visibility_range_end = 20.0
	objBox.nodAll.add_child(nodWord)
	objBox.nodButton = HoldButton.new()
	objBox.nodButton.strWhat = "cut the lights"
	objBox.nodButton.fltSeconds = 1.2
	objBox.nodButton.position = Vector3(0.0, -0.06, VC3_BOX.z)
	objBox.nodButton.pressed.connect(func() -> void:
		if is_dark(intLevel):
			mend(intLevel)
		else:
			cut(intLevel))
	objBox.nodAll.add_child(objBox.nodButton)
	dicBoxes[intLevel] = objBox


func _part(nodIn: Node3D, mshPart: Mesh, vc3At: Vector3, intLevel: int) -> void:
	var nodPart: MeshInstance3D = MeshInstance3D.new()
	nodPart.mesh = mshPart
	nodPart.position = vc3At
	nodPart.layers = Tower.ARR_RENDER_LAYERS[intLevel % 2]
	nodPart.visibility_range_end = 50.0
	nodIn.add_child(nodPart)
