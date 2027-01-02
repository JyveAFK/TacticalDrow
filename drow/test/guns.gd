class_name GunsShow
extends Node3D
## Every gun in your hands and in a team mate's. Pictures of each (needs a display): godot --path . res://drow/test/guns.tscn -- --out=FOLDER
## (also --only=crossbow,smg and --left). Each picture: as you carry it, aimed, from its left, from its right, a team mate ready and aiming, and then a reload.

const VC2_PART: Vector2i = Vector2i(560, 400)
const ARR_RELOAD: Array[float] = [0.08, 0.2, 0.32, 0.45, 0.6, 0.75, 0.9, 0.97]

var nodEye: Camera3D
var nodLook: Camera3D
var nodRifle: Rifle
var nodMate: PersonAnimator
var strOut: String = ""
var strOnly: String = ""


func _ready() -> void:
	GameSettings.setup()
	DrowControls.ensure()
	for strArg: String in OS.get_cmdline_user_args():
		if strArg.begins_with("--out="):
			strOut = strArg.trim_prefix("--out=")
		elif strArg.begins_with("--only="):
			strOnly = strArg.trim_prefix("--only=")
		elif strArg == "--left":
			GameSettings.bolLeftHanded = true
	_stage()
	if strOut == "":
		print("Say where the pictures go: -- --out=FOLDER")
		get_tree().quit(1)
		return
	_pictures.call_deferred()


func _stage() -> void:
	var nodSun: DirectionalLight3D = DirectionalLight3D.new()
	nodSun.rotation = Vector3(-0.8, -0.6, 0.0)
	nodSun.light_energy = 1.4
	add_child(nodSun)
	var resAir: Environment = Environment.new()
	resAir.background_mode = Environment.BG_COLOR
	resAir.background_color = Color(0.45, 0.48, 0.55)
	resAir.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	resAir.ambient_light_color = Color(0.85, 0.88, 1.0)
	resAir.ambient_light_energy = 2.2
	var nodAir: WorldEnvironment = WorldEnvironment.new()
	nodAir.environment = resAir
	add_child(nodAir)
	var nodCombat: Combat = Combat.new()
	add_child(nodCombat)
	nodEye = Camera3D.new()
	nodEye.position = Vector3(0.0, 1.66, 0.0)
	add_child(nodEye)
	nodRifle = Rifle.new()
	nodRifle.bolCarriesAll = true
	nodEye.add_child(nodRifle)
	nodRifle.setup(nodEye, nodCombat)
	nodRifle.bolReady = true
	nodMate = PersonModel.animated(false, Squad.ARR_LINES[2], Squad.ARR_NAMES[2])
	nodMate.bolAlways = true
	nodMate.position = Vector3(20.0, 0.0, 0.0)
	add_child(nodMate)
	nodLook = Camera3D.new()
	nodLook.fov = 32.0
	add_child(nodLook)


func _pictures() -> void:
	DirAccess.make_dir_recursive_absolute(strOut)
	get_window().size = VC2_PART
	for strKey: String in Rifle.DIC_GUNS.keys() + Rifle.DIC_CLASS_GUNS.keys():
		if strOnly == "" or strKey in strOnly.split(","):
			await _one(strKey)
	get_tree().quit()


func _one(strKey: String) -> void:
	nodRifle.take(strKey)
	while nodRifle.objNext != null or nodRifle.objGun.strKey != strKey:
		await get_tree().process_frame
	nodMate.take_gun(nodRifle.resSettings.enmLook)
	var imgAll: Image = Image.create_empty(VC2_PART.x * 4, VC2_PART.y * 4, false, Image.FORMAT_RGB8)
	await _wait(20)
	await _shot(imgAll, 0, nodEye)
	var vc3Gun: Vector3 = nodRifle.global_position + Vector3(0.0, -0.01, -0.1)
	await _shot(imgAll, 2, _from(vc3Gun, Vector3(-1.1, 0.25, -0.25)))
	await _shot(imgAll, 3, _from(vc3Gun, Vector3(1.1, 0.1, -0.25)))
	nodMate.bolReady = true
	await _wait(40)
	var vc3Mate: Vector3 = nodMate.position + Vector3(0.0, 1.2, 0.0)
	await _shot(imgAll, 4, _from(vc3Mate, Vector3(-0.9, 0.25, -1.8)))
	await _shot(imgAll, 5, _from(vc3Mate, Vector3(1.0, 0.25, -1.7)))
	nodMate.bolAim = true
	nodMate.vc3Aim = vc3Mate + Vector3(0.0, 0.2, -10.0)
	await _wait(40)
	await _shot(imgAll, 6, _from(vc3Mate, Vector3(-1.9, 0.3, -0.9)))
	await _shot(imgAll, 7, _from(vc3Mate, Vector3(1.6, 0.3, -1.2)))
	nodMate.bolAim = false
	nodMate.bolReady = false
	Input.action_press("drow_aim")
	await _wait(40)
	await _shot(imgAll, 1, nodEye)
	Input.action_release("drow_aim")
	await _wait(40)
	# A reload, from your eyes.
	nodRifle.intRounds = 0
	nodRifle.reload()
	for intI: int in range(ARR_RELOAD.size()):
		while nodRifle.is_reloading() and 1.0 - nodRifle.fltReload / nodRifle.resSettings.fltReloadSeconds < ARR_RELOAD[intI]:
			await get_tree().process_frame
		get_tree().paused = true # So that it is this moment, however slowly it draws.
		await _shot(imgAll, 8 + intI, nodEye)
		get_tree().paused = false
	nodRifle.fltReload = 0.0
	nodRifle.intRounds = nodRifle.resSettings.intMagazine
	imgAll.save_png(strOut.path_join(strKey + ".png"))


func _wait(intFrames: int) -> void:
	for intI: int in range(intFrames):
		await get_tree().process_frame


func _from(vc3To: Vector3, vc3Off: Vector3) -> Camera3D:
	nodLook.position = vc3To + vc3Off
	nodLook.look_at(vc3To)
	return nodLook


func _shot(imgAll: Image, intPart: int, nodCamera: Camera3D) -> void:
	nodCamera.make_current()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var imgShot: Image = get_viewport().get_texture().get_image()
	imgShot.convert(Image.FORMAT_RGB8)
	imgAll.blit_rect(imgShot, Rect2i(Vector2i.ZERO, VC2_PART), Vector2i(intPart % 4, floori(float(intPart) / 4.0)) * VC2_PART)
