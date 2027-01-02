class_name HoldsShow
extends Node
## Pictures of the guards' own Suppressors, in the city (needs a display): godot --path . res://drow/test/holds_show.tscn -- --out=FOLDER
## Both from near, a mage's hand coming up with the ring round your feet, you in the thorns, foam, and the brain jammer.

const VC2_SIZE: Vector2i = Vector2i(1280, 720)

var nodWorld: DrowWorld
var strOut: String = ""
var vc3You: Vector3 = Vector3.ZERO
var vc3There: Vector3 = Vector3.ZERO


func _ready() -> void:
	for strArg: String in OS.get_cmdline_user_args():
		if strArg.begins_with("--out="):
			strOut = strArg.trim_prefix("--out=")
	if strOut == "":
		print("Say where the pictures go: -- --out=FOLDER")
		get_tree().quit(1)
		return
	get_window().size = VC2_SIZE
	_show.call_deferred()


## Nothing is drawn while it waits for something: that is quicker.
func _until(cbTrue: Callable, intMost: int) -> void:
	get_tree().root.disable_3d = true
	for intI: int in range(intMost):
		if cbTrue.call():
			break
		await get_tree().physics_frame


func _ticks(intMany: int) -> void:
	await _until(func() -> bool: return false, intMany)


## intFrames: sparks of earlier hits only burn out while it draws.
func _snap(strName: String, intFrames: int = 2) -> void:
	get_tree().root.disable_3d = false
	for intI: int in range(intFrames):
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [strOut, strName])
	print("[Show] ", strName)


func _stand(vc3At: Vector3, vc3To: Vector3) -> void:
	var nodPlayer: DrowPlayer = nodWorld.nodPlayer
	nodPlayer.nodWalker.teleport(Transform3D(Basis.IDENTITY, vc3At + Vector3.UP * 0.05))
	var vc3Way: Vector3 = vc3To - (vc3At + Vector3.UP * 1.66)
	nodPlayer.fltCamYaw = atan2(-vc3Way.x, -vc3Way.z)
	nodPlayer.fltCamPitch = atan2(vc3Way.y, Vector2(vc3Way.x, vc3Way.z).length())


func _one(enmKind: CorpGuard.Kind, vc3At: Vector3, vc3To: Vector3) -> GuardSuppressor:
	var nodOut: GuardSuppressor = GuardSuppressor.make(enmKind) as GuardSuppressor
	nodOut.setup_guard(nodWorld.nodTower, 1, nodWorld.nodFight, nodWorld.nodNav, enmKind)
	nodWorld.nodMission.add_child(nodOut)
	var vc3Way: Vector3 = vc3To - vc3At
	nodOut.put_at(vc3At, atan2(-vc3Way.x, -vc3Way.z))
	nodOut.fltCoverWait = INF
	nodWorld.nodMission.dicGuards[1].append(nodOut)
	return nodOut


func _clear() -> void:
	for nodGuard: CorpGuard in nodWorld.nodMission.dicGuards[1]:
		nodGuard.queue_free()
	nodWorld.nodMission.dicGuards[1] = []
	nodWorld.nodMission.nodHolds.clear()
	nodWorld.nodPlayer.nodBody.objHinders.clear()


## Two spots on the floor with nothing between them and the most room round them.
func _find_room() -> void:
	var fltBest: float = -1.0
	for intI: int in range(3000):
		var vc3A: Vector3 = nodWorld.nodTower.random_spot(1)
		if vc3A == Vector3.INF:
			continue
		var vc3B: Vector3 = nodWorld.nodNav.nearest(vc3A + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * 7.0)
		if absf(vc3A.distance_to(vc3B) - 7.0) > 0.3 or absf(vc3A.y - vc3B.y) > 0.2 or not nodWorld.nodFight.is_clear(vc3A + Vector3.UP * 0.2, vc3B + Vector3.UP * 0.2):
			continue
		var fltOpen: float = 0.0
		for intJ: int in range(10):
			for vc3Mid: Vector3 in [vc3A, vc3B] as Array[Vector3]:
				fltOpen += float(int(nodWorld.nodFight.is_clear(vc3Mid + Vector3.UP * 0.5, vc3Mid + Vector3.UP * 0.5 + Vector3.RIGHT.rotated(Vector3.UP, TAU * float(intJ) / 10.0) * 3.0)))
		if fltOpen > fltBest:
			fltBest = fltOpen
			vc3You = vc3A
			vc3There = vc3B


func _show() -> void:
	TowerMissionSettings.enmBuilding = TowerMissionSettings.Building.TOWER
	TowerMissionSettings.chosen().intSeed = 1
	TowerMissionSettings.enmAsked = TowerMissionSettings.Way.QUIET # Nobody on the roof.
	nodWorld = (load("res://drow/world/drow_world.tscn") as PackedScene).instantiate() as DrowWorld
	nodWorld.resCitySettings = nodWorld.resCitySettings.duplicate() as CitySettings
	nodWorld.resCitySettings.fltRingRadius = 420.0
	nodWorld.intCellsCloser = 0
	add_child(nodWorld)
	nodWorld.nodUi.get_node("Frames").hide()
	nodWorld.nodCover.fltMaxWait = INF
	while not nodWorld.nodCover.bolIsCleared or nodWorld.nodMission == null:
		await get_tree().process_frame
	var nodMission: TowerMission = nodWorld.nodMission
	await _until(func() -> bool: return nodMission.enmStage == TowerMission.Stage.DOWN, 4800)
	for nodGuard: CorpGuard in nodMission.dicGuards.get(0, []):
		nodGuard.queue_free()
	nodMission.dicGuards[0] = []
	for nodMate: TeamMate in nodWorld.nodSquad.arrMates:
		nodMate.set_physics_process(false)
	_stand(nodWorld.nodTower.stairs_foot(0), nodWorld.nodTower.global_position)
	await _ticks(90)
	_clear()
	_find_room()
	nodWorld.nodPlayer.nodBody.fltLeast = 70.0
	# Both from near, one of them from behind.
	var vc3Way: Vector3 = (vc3There - vc3You).normalized()
	var vc3Side: Vector3 = vc3Way.cross(Vector3.UP)
	var arrTwo: Array[GuardSuppressor] = [_one(CorpGuard.Kind.MAGE, vc3There - vc3Side * 0.7, vc3You), _one(CorpGuard.Kind.TECH, vc3There + vc3Side * 0.7, vc3There + vc3Way * 5.0 + vc3Side)]
	_stand(vc3There - vc3Way * 3.0, vc3There + Vector3.UP * 1.1)
	for nodOne: GuardSuppressor in arrTwo:
		nodOne.set_physics_process(false)
	await _ticks(40)
	await _snap("1_both")
	_clear()
	_stand(vc3You, vc3There + Vector3.UP * 0.5)
	var nodYou: HitBody = nodWorld.nodPlayer.nodBody
	var nodMage: GuardSuppressor = _one(CorpGuard.Kind.MAGE, vc3There, vc3You)
	nodYou.objHinders.put(Hindrance.Kind.SLOW, 0.1, 3.0)
	nodMage.hear(nodYou, nodYou.eye())
	await _until(func() -> bool: return nodMage.trick_share() > 0.7, 900)
	nodYou.objHinders.clear()
	await _snap("2_mage_casts")
	await _until(func() -> bool: return nodYou.objHinders.is_on(Hindrance.Kind.SNARE), 300)
	_stand(vc3You, vc3There - vc3Way * 3.0)
	nodWorld.nodMission.fltNote = 0.0
	nodMage.set_physics_process(false) # Or its hits are all there is to see.
	await _ticks(30)
	await _snap("3_snared", 50)
	_clear()
	_stand(vc3You, vc3There + Vector3.UP)
	var nodTech: GuardSuppressor = _one(CorpGuard.Kind.TECH, vc3There, vc3You)
	nodTech.hear(nodYou, nodYou.eye())
	await _until(func() -> bool: return nodYou.objHinders.is_on(Hindrance.Kind.SNARE) and nodTech.is_jamming(), 900)
	_stand(vc3You, vc3There - vc3Way * 2.0)
	nodTech.intRounds = 0
	nodTech.fltReload = 9.0
	await _ticks(22)
	await _snap("4_foam_and_jammer", 50)
	get_tree().quit()
