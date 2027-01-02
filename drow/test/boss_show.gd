class_name BossShow
extends Node
## Pictures of the fight with the Chairman, in the city (needs a display): godot --path . res://drow/test/boss_show.tscn -- --out=FOLDER
## Each step from where you stand: asleep, winding up, the vents from behind, at a socket, rushing with the blade, and the choice at the end.

const VC2_SIZE: Vector2i = Vector2i(1280, 720)

var nodWorld: DrowWorld
var nodChairman: Chairman
var nodEye: Camera3D
var strOut: String = ""


func _ready() -> void:
	for strArg: String in OS.get_cmdline_user_args():
		if strArg.begins_with("--out="):
			strOut = strArg.trim_prefix("--out=")
	if strOut == "":
		print("Say where the pictures go: -- --out=FOLDER")
		get_tree().quit(1)
		return
	BossSpoils.strPath = "user://drow_spoils_check.cfg"
	get_window().size = VC2_SIZE
	_show.call_deferred()


func _ticks(intMany: int) -> void:
	get_tree().root.disable_3d = true
	for intI: int in range(intMany):
		await get_tree().physics_frame


## Nothing is drawn while it waits for something: that is quicker.
func _until(cbTrue: Callable, intMost: int) -> void:
	get_tree().root.disable_3d = true
	for intI: int in range(intMost):
		if cbTrue.call():
			break
		await get_tree().physics_frame


func _snap(strName: String) -> void:
	nodWorld.nodMission.fltNote = 0.0
	get_tree().root.disable_3d = false
	for intI: int in range(2):
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [strOut, strName])
	print("[Show] ", strName)


## You stand there and look at it.
func _stand(vc3At: Vector3, vc3To: Vector3) -> void:
	var nodPlayer: DrowPlayer = nodWorld.nodPlayer
	nodPlayer.nodWalker.teleport(Transform3D(Basis.IDENTITY, vc3At + Vector3.UP * 0.05))
	var vc3Way: Vector3 = vc3To - (vc3At + Vector3.UP * 1.66)
	nodPlayer.fltCamYaw = atan2(-vc3Way.x, -vc3Way.z)
	nodPlayer.fltCamPitch = atan2(vc3Way.y, Vector2(vc3Way.x, vc3Way.z).length())


func _off(fltAhead: float, fltAside: float) -> Vector3:
	return nodChairman.global_position - nodChairman.global_basis.z * fltAhead + nodChairman.global_basis.x * fltAside


func _show() -> void:
	TowerMissionSettings.enmBuilding = TowerMissionSettings.Building.BOSS
	TowerMissionSettings.chosen().intSeed = 1
	nodWorld = (load("res://drow/world/drow_world.tscn") as PackedScene).instantiate() as DrowWorld
	nodWorld.resCitySettings = nodWorld.resCitySettings.duplicate() as CitySettings
	nodWorld.resCitySettings.fltRingRadius = 420.0
	nodWorld.intCellsCloser = 0
	add_child(nodWorld)
	nodWorld.nodUi.get_node("Frames").hide()
	nodWorld.nodCover.fltMaxWait = INF
	while not nodWorld.nodCover.bolIsCleared or nodWorld.nodMission == null or nodWorld.nodMission.enmStage != TowerMission.Stage.DOWN:
		await get_tree().process_frame
	var nodBoss: BossFight = nodWorld.nodMission.nodBoss
	await _until(func() -> bool: return nodBoss.nodChairman != null, 1200)
	nodChairman = nodBoss.nodChairman
	nodWorld.nodPlayer.nodBody.fltLeast = 60.0
	for nodGuard: CorpGuard in nodWorld.nodMission.dicGuards[nodBoss.level()]:
		if nodGuard != nodChairman:
			nodGuard.queue_free()
	nodWorld.nodMission.dicGuards[nodBoss.level()] = [nodChairman]
	for nodMate: TeamMate in nodWorld.nodSquad.arrMates:
		nodMate.set_physics_process(false)
	_stand(_off(15.0, 4.0), nodChairman.nodBody.chest())
	await _ticks(90)
	await _snap("1_hall")
	nodBoss.fltSays = 0.0
	nodChairman.wake()
	_stand(_off(7.0, 1.5), nodChairman.nodBody.chest())
	await _ticks(30)
	_stand(_off(3.2, 1.2), nodChairman.nodBody.chest())
	await _ticks(4)
	await _snap("2_front")
	_stand(_off(9.0, 1.0), nodChairman.nodBody.chest())
	await _until(func() -> bool: return nodChairman.enmDoes == Chairman.Does.WINDS_UP and nodChairman.fltTime > 0.6, 1200)
	_stand(_off(9.0, 2.5), nodChairman.nodBody.chest())
	await _ticks(3)
	await _snap("3_winds_up")
	await _until(func() -> bool: return nodChairman.are_vents_open() and nodChairman.fltTime > 0.7, 1200)
	_stand(_off(-4.0, 1.4), nodChairman.nodBody.chest())
	await _ticks(6)
	await _snap("4_vents")
	nodChairman.arrVents = [0.0, 0.0]
	nodChairman.nodGear.break_vent(0)
	nodChairman.nodGear.break_vent(1)
	await _until(func() -> bool: return nodChairman.enmStep == Chairman.Step.OPEN and nodChairman.enmDoes != Chairman.Does.STAGGERS, 600)
	nodChairman.nodBody.fltHealth = nodChairman.nodBody.fltMost * 0.55
	nodChairman.fltSinceSocket = 100.0
	await _until(func() -> bool: return nodChairman.enmDoes == Chairman.Does.CHARGES and nodChairman.fltTime > 0.8, 1800)
	_stand(_off(-4.5, 2.5), nodChairman.nodBody.chest())
	await _ticks(5)
	await _snap("5_socket")
	nodChairman.nodBody.fltHealth = nodChairman.nodBody.fltMost * 0.2
	await _until(func() -> bool: return nodChairman.enmDoes == Chairman.Does.SETS_OFF, 900)
	_stand(_off(9.0, 0.5), nodChairman.nodBody.chest())
	await _until(func() -> bool: return nodChairman.enmDoes == Chairman.Does.RAISES and nodChairman.fltTime > 0.25, 900)
	_stand(_off(2.3, 0.3), nodChairman.nodBody.chest())
	await _ticks(2)
	await _snap("6_strikes")
	nodBoss.bolChoosing = true
	await _ticks(5)
	await _snap("7_choice")
	get_tree().quit()
