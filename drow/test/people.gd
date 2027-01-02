class_name PeopleShow
extends Node3D
## The people and all they do, side by side: open drow/test/people.tscn and press F6. Two rows, the team in front and the guards behind; the same is
## done by both, one thing after another under its name. Your own models in user_models are shown too. Arrow keys or the mouse turn the view, the wheel
## goes nearer, Space holds the time, Esc quits. "Grace" at the top is the same slider as on Tab, "Movement", and is kept: the team changes, the guards
## go on as they are.
##
## As a check: godot --headless --path . --fixed-fps 60 res://drow/test/people.tscn -- --check ends in "ALL GOOD" if feet stay put, hands stay on the
## rifle, nothing jumps, and the team walks more lightly than the guards. Pictures (needs a display): -- --out=FOLDER. Both with the game's own grace, or
## --grace=0.3 for another.

## What each one does: its name, and the seconds it is shown for.
const ARR_DOES: Array[String] = ["stand", "ready", "aim", "walk", "run", "back", "left", "right", "turn", "crouch", "creep", "fire", "reload", "hurt", "fall", "lie and get up", "help", "sit",
	"FOLLOW", "COVER", "CLOSE", "HOLD", "ATTACK", "FALL_BACK", "MOVE", "change signals"]
const FLT_APART: float = 1.7
const FLT_ROUND: float = 6.0
## The most a hand may be off the rifle, a planted foot slide and a joint move in 1/60 s, metres.
const FLT_HAND_OFF: float = 0.035
const FLT_SLIDE: float = 0.004
const FLT_JUMP: float = 0.17
const FLT_PALM_OFF: float = 0.008
## In these the left elbow is at least so far out from the shoulder, metres.
const ARR_ELBOW_OUT: Array[String] = ["stand", "ready", "walk", "run", "turn", "crouch", "creep"]
const FLT_ELBOW_OUT: float = 0.03
## In these the team's heads go up and down by less than this share of the guards', and their feet come down slower than this share, as the game comes.
const ARR_LIGHT: Array[String] = ["walk", "run"]
const FLT_LIGHTER: float = 0.75

var arrPeople: Array[PersonAnimator] = []
var arrPlaces: Array[Vector3] = []
var nodCamera: Camera3D
var fltTime: float = 0.0
var vc2Turn: Vector2 = Vector2(0.35, -0.25)
var fltFar: float = 9.0
var bolHolds: bool = false
var bolCheck: bool = false
var strOut: String = ""
var intWrong: int = 0
var dicWorst: Dictionary[String, float] = {}
var fltLeastOut: float = 1.0
var dicOut: Dictionary[String, float] = {}
var arrSaid: Array[String] = []
var dicLast: Dictionary[int, PackedVector3Array] = {}
var fltGrace: float = 0.0
## By who: how low and how high the head was, and how fast a foot came down at the most.
var dicTread: Dictionary[int, Vector3] = {}
var dicFeet: Dictionary[int, float] = {}


func _ready() -> void:
	for strArg: String in OS.get_cmdline_user_args():
		bolCheck = bolCheck or strArg == "--check"
		if strArg.begins_with("--out="):
			strOut = strArg.trim_prefix("--out=")
	var bolTries: bool = bolCheck or strOut != ""
	fltGrace = (load(PaceSettings.STR_USUAL) as PaceSettings).fltGrace if bolTries else PaceSettings.shared().fltGrace
	for strArg: String in OS.get_cmdline_user_args():
		if strArg.begins_with("--grace="):
			fltGrace = float(strArg.trim_prefix("--grace="))
	_stage()
	if not bolTries:
		_slider()
	for intRow: int in range(2):
		for intI: int in range(ARR_DOES.size()):
			var nodNew: PersonAnimator = PersonModel.animated(intRow == 1, Squad.ARR_LINES[intI % 3], Squad.ARR_NAMES[intI % 3] if intRow == 0 else "")
			nodNew.bolAlways = true
			if intRow == 1 and intI % 3 > 0: # Some guards in body armour, some veterans, some both.
				if intI % 3 == 2 or intI % 2 == 1:
					GuardKit.plates(nodNew, null)
				if intI % 3 == 1:
					GuardKit.veteran(nodNew, null)
			var vc3At: Vector3 = Vector3((float(intI % 12) - 5.5) * FLT_APART, 0.0, -float(intRow * 2 + (1 if intI >= 12 else 0)) * 3.0)
			add_child(nodNew)
			nodNew.set_process(false) # step() moves them on. (Not before it is in the tree: that switches it on.)
			nodNew.position = vc3At
			nodNew.rotation.y = PI
			arrPeople.append(nodNew)
			arrPlaces.append(vc3At)
			var nodName: Label3D = Label3D.new()
			nodName.text = ARR_DOES[intI]
			nodName.font_size = 28
			nodName.position = vc3At + Vector3(0.0, 2.15, 0.0)
			nodName.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			add_child(nodName)
	if bolCheck:
		_check.call_deferred()
	elif strOut != "":
		_pictures.call_deferred()


func _stage() -> void:
	var nodSun: DirectionalLight3D = DirectionalLight3D.new()
	nodSun.rotation = Vector3(-0.9, 0.5, 0.0)
	nodSun.shadow_enabled = true
	add_child(nodSun)
	var resAir: Environment = Environment.new()
	resAir.background_mode = Environment.BG_COLOR
	resAir.background_color = Color(0.33, 0.35, 0.42)
	resAir.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	resAir.ambient_light_color = Color(0.7, 0.75, 0.9)
	resAir.ambient_light_energy = 0.7
	var nodAir: WorldEnvironment = WorldEnvironment.new()
	nodAir.environment = resAir
	add_child(nodAir)
	var nodGround: StaticBody3D = StaticBody3D.new()
	var shpFlat: BoxShape3D = BoxShape3D.new()
	shpFlat.size = Vector3(80.0, 1.0, 80.0)
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = shpFlat
	nodGround.add_child(nodShape)
	var mshFlat: BoxMesh = BoxMesh.new()
	mshFlat.size = shpFlat.size
	var matGrid: ShaderMaterial = ShaderMaterial.new()
	matGrid.shader = load("res://neon_vehicles/player/test/test_grid.gdshader") as Shader
	mshFlat.material = matGrid
	var nodFlat: MeshInstance3D = MeshInstance3D.new()
	nodFlat.mesh = mshFlat
	nodGround.add_child(nodFlat)
	nodGround.position.y = -0.5
	add_child(nodGround)
	nodCamera = Camera3D.new()
	add_child(nodCamera)
	nodCamera.fov = 42.0
	_look()


func _slider() -> void:
	var nodLayer: CanvasLayer = CanvasLayer.new()
	add_child(nodLayer)
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.position = Vector2(24.0, 18.0)
	nodRow.add_theme_constant_override("separation", 12)
	nodLayer.add_child(nodRow)
	var nodName: Label = Label.new()
	nodName.text = "Grace  %.2f" % fltGrace
	nodName.custom_minimum_size.x = 110.0
	var nodSlider: HSlider = HSlider.new()
	nodSlider.max_value = 1.0
	nodSlider.step = PaceSettings.FLT_STEP
	nodSlider.value = fltGrace
	nodSlider.custom_minimum_size.x = 340.0
	nodSlider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nodSlider.focus_mode = Control.FOCUS_NONE # The arrow keys turn the view.
	nodSlider.value_changed.connect(func(fltNew: float) -> void:
		fltGrace = fltNew
		nodName.text = "Grace  %.2f" % fltNew
		PaceSettings.shared().fltGrace = fltNew
		PaceSettings.shared().save_own())
	nodRow.add_child(nodName)
	nodRow.add_child(nodSlider)


func _look() -> void:
	var vc3To: Vector3 = Vector3(0.0, 0.9, -3.0)
	nodCamera.position = vc3To + Basis.from_euler(Vector3(vc2Turn.y, vc2Turn.x, 0.0)) * Vector3(0.0, 0.0, fltFar)
	nodCamera.look_at(vc3To)


func _unhandled_input(evInput: InputEvent) -> void:
	if evInput is InputEventMouseMotion and (evInput as InputEventMouseMotion).button_mask != 0:
		vc2Turn -= (evInput as InputEventMouseMotion).relative * 0.006
	elif evInput is InputEventMouseButton and evInput.is_pressed():
		var intButton: int = (evInput as InputEventMouseButton).button_index
		fltFar *= 0.9 if intButton == MOUSE_BUTTON_WHEEL_UP else (1.1 if intButton == MOUSE_BUTTON_WHEEL_DOWN else 1.0)
	elif evInput.is_action_pressed("ui_cancel"):
		get_tree().quit()
	elif evInput is InputEventKey and evInput.is_pressed() and (evInput as InputEventKey).keycode == KEY_SPACE:
		bolHolds = not bolHolds


func _process(fltDelta: float) -> void:
	if bolCheck or strOut != "":
		return
	vc2Turn += Input.get_vector("ui_right", "ui_left", "ui_down", "ui_up") * fltDelta * 1.5
	_look()
	if not bolHolds:
		step(minf(fltDelta, 0.05))


## Everybody on by so many seconds.
func step(fltDelta: float) -> void:
	var fltWas: float = fmod(fltTime, FLT_ROUND)
	fltTime += fltDelta
	var fltNow: float = fmod(fltTime, FLT_ROUND)
	for intI: int in range(arrPeople.size()):
		_do(arrPeople[intI], ARR_DOES[intI % ARR_DOES.size()], arrPlaces[intI], fltWas, fltNow, fltDelta)
		arrPeople[intI].fltGrace = fltGrace if intI < ARR_DOES.size() else 0.0
		arrPeople[intI].animate(fltDelta)


## What one of them does at fltNow in the round.
func _do(nodWho: PersonAnimator, strDoes: String, vc3Place: Vector3, fltWas: float, fltNow: float, fltDelta: float) -> void:
	var bolOn: bool = fltNow > 0.8 and fltNow < 4.6
	var vc3Go: Vector3 = Vector3.ZERO
	nodWho.vc3Aim = vc3Place + Vector3(sin(fltNow * 1.6) * 3.0, 1.4 + sin(fltNow * 0.9) * 2.0, 8.0)
	match strDoes:
		"ready":
			nodWho.bolReady = bolOn
		"aim":
			nodWho.bolAim = bolOn
		"walk":
			vc3Go = Vector3(0.0, 0.0, 2.2)
		"run":
			vc3Go = Vector3(0.0, 0.0, 5.0)
		"back":
			vc3Go = Vector3(0.0, 0.0, -1.8)
			nodWho.bolAim = true
		"left", "right":
			vc3Go = Vector3(1.9 if strDoes == "left" else -1.9, 0.0, 0.0)
			nodWho.bolAim = true
		"turn":
			nodWho.rotation.y += (1.4 if bolOn else 0.0) * fltDelta
		"crouch":
			nodWho.bolCrouch = bolOn
			nodWho.bolReady = true
		"creep":
			nodWho.bolCrouch = true
			nodWho.bolReady = true
			vc3Go = Vector3(0.0, 0.0, 1.5)
		"fire":
			nodWho.bolAim = true
			if bolOn and fmod(fltNow, 1.0) < 0.35 and floorf(fltNow / 0.1) != floorf(fltWas / 0.1):
				nodWho.fire()
		"reload":
			nodWho.bolReady = true
			nodWho.fltReload = (fltNow - 1.0) / 2.6 if fltNow > 1.0 and fltNow < 3.6 else -1.0
		"hurt":
			nodWho.bolReady = true
			if floorf(fltNow / 1.5) != floorf(fltWas / 1.5):
				nodWho.hurt(Vector3(0.0, 0.0, -1.0) if fltNow < 3.0 else Vector3(1.0, 0.0, 0.3))
		"fall", "lie and get up":
			if fltWas < 0.8 and fltNow >= 0.8:
				nodWho.fall(Vector3(0.0, 0.0, 1.0 if strDoes == "fall" else -1.0))
			nodWho.fltHelped = clampf((fltNow - 2.2) / 2.2, 0.0, 1.0) if strDoes == "lie and get up" else 0.0
			if fltWas < 4.4 and fltNow >= 4.4:
				nodWho.rise()
		"help":
			nodWho.bolHelps = bolOn
			nodWho.vc3Helps = vc3Place + Vector3(0.0, 0.0, 0.9)
		"sit":
			nodWho.position.y = 0.6 if bolOn else 0.0
			nodWho.bolSits = bolOn
		"change signals": # Each before the last is over, and then a shot.
			for intI: int in range(1, PersonAnimator.Sign.size()):
				var fltAt: float = 0.3 + float(intI) * 0.6
				if fltWas < fltAt and fltNow >= fltAt:
					nodWho.signal_with(intI as PersonAnimator.Sign, vc3Place + Vector3(1.0, 1.7, 6.0))
			if fltWas < 4.5 and fltNow >= 4.5:
				nodWho.fire()
		"stand":
			pass
		_:
			if fltWas < 0.8 and fltNow >= 0.8:
				nodWho.signal_with(PersonAnimator.Sign.keys().find(strDoes) as PersonAnimator.Sign, vc3Place + Vector3(1.0, 1.7, 6.0))
	nodWho.vc3Speed = vc3Go if bolOn else Vector3.ZERO
	nodWho.position += nodWho.vc3Speed * fltDelta
	if fltNow < fltWas: # Back to their places for the next round.
		nodWho.position = vc3Place
		nodWho.rotation.y = PI


# ---------------------------------------------------------------- the check

func _check() -> void:
	for intI: int in range(int(FLT_ROUND * 60.0) - 2):
		step(1.0 / 60.0)
		for intWho: int in range(arrPeople.size()):
			_look_at_one(intWho, ARR_DOES[intWho % ARR_DOES.size()])
	_check_light()
	# Far off or unseen they are moved seldom, in big steps.
	for intI: int in range(int(FLT_ROUND * 10.0)):
		step(0.1)
		for intWho: int in range(arrPeople.size()):
			var nodBones: Skeleton3D = arrPeople[intWho].objBones.nodBones
			if not nodBones.get_bone_global_pose(arrPeople[intWho].objBones.pckAt[HumanBones.Bone.HEAD]).is_finite() or not is_finite(arrPeople[intWho]._vc2Flinch.length()):
				_wrong(ARR_DOES[intWho % ARR_DOES.size()], "goes wrong in big steps")
	print("hand off the rifle %.3f m, foot slid %.4f m, moved in a frame %.3f m, at the most" % [_most("hand"), _most("slide"), _most("jump")])
	print("left elbow at least %.3f m out from the shoulder: %s" % [fltLeastOut, dicOut])
	_check_skin()
	_check_own()
	_check_guns()
	var intStart: int = Time.get_ticks_usec()
	for intI: int in range(60):
		step(1.0 / 60.0)
	print("one person takes %.3f ms a frame here" % (float(Time.get_ticks_usec() - intStart) / 60000.0 / float(arrPeople.size())))
	print("ALL GOOD" if intWrong == 0 else "%d WRONG" % intWrong)
	get_tree().quit(0 if intWrong == 0 else 1)


## The team against the guards, who do the same the old way.
func _check_light() -> void:
	for strDoes: String in ARR_LIGHT:
		var vc3Elf: Vector3 = dicTread[ARR_DOES.find(strDoes)]
		var vc3Guard: Vector3 = dicTread[ARR_DOES.find(strDoes) + ARR_DOES.size()]
		print("%s: the head goes up and down %.3f m (a guard's %.3f), a foot comes down at %.2f m/s (%.2f)" % [strDoes, vc3Elf.y - vc3Elf.x, vc3Guard.y - vc3Guard.x, vc3Elf.z, vc3Guard.z])
		if fltGrace >= 0.5 and (vc3Elf.y - vc3Elf.x > (vc3Guard.y - vc3Guard.x) * FLT_LIGHTER or vc3Elf.z > vc3Guard.z * FLT_LIGHTER):
			_wrong(strDoes, "the team doesn't walk more lightly than the guards")


## Once they are well on their way: how the head goes up and down, and how fast a foot is in the last moment before it stands.
func _look_at_tread(intWho: int) -> void:
	var bolOn: bool = fltTime > 1.8 and fltTime < 4.5
	var vc3Is: Vector3 = dicTread.get(intWho, Vector3(INF, -INF, 0.0))
	var fltHead: float = arrPeople[intWho].objBones.at(HumanBones.Bone.HEAD).y
	for intI: int in range(2):
		var objFoot: PersonSteps.Foot = arrPeople[intWho].objSteps.arrFeet[intI]
		var intKey: int = intWho * 2 + intI
		if bolOn and dicFeet.has(intKey) and not objFoot.bolSwings:
			vc3Is.z = maxf(vc3Is.z, (dicFeet[intKey] - objFoot.vc3At.y) * 60.0)
		dicFeet.erase(intKey)
		if objFoot.bolSwings:
			dicFeet[intKey] = objFoot.vc3At.y
	if bolOn:
		dicTread[intWho] = Vector3(minf(vc3Is.x, fltHead), maxf(vc3Is.y, fltHead), vc3Is.z)


## No side of the mannequins is inside out: you would look into their limbs.
func _check_skin() -> void:
	for bolGuard: bool in [false, true]:
		var nodModel: Node3D = Mannequin.make(bolGuard, Color.WHITE)
		var mshSkin: Mesh = (nodModel.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		var intOut: int = 0
		for intI: int in range(mshSkin.get_surface_count()):
			var arrAll: Array = mshSkin.surface_get_arrays(intI)
			var pckAt: PackedVector3Array = arrAll[Mesh.ARRAY_VERTEX]
			var pckNormal: PackedVector3Array = arrAll[Mesh.ARRAY_NORMAL]
			var pckOrder: PackedInt32Array = arrAll[Mesh.ARRAY_INDEX]
			for intJ: int in range(0, pckOrder.size(), 3):
				var vc3From: Vector3 = pckAt[pckOrder[intJ]]
				var vc3Side: Vector3 = (pckAt[pckOrder[intJ + 1]] - vc3From).cross(pckAt[pckOrder[intJ + 2]] - vc3From)
				intOut += int(vc3Side.dot(pckNormal[pckOrder[intJ]] + pckNormal[pckOrder[intJ + 1]] + pckNormal[pckOrder[intJ + 2]]) > 1e-9)
		if intOut > 0:
			_wrong("guard" if bolGuard else "drow", "%d triangles are inside out" % intOut)
		nodModel.queue_free()


## Your own arms: a reload, then every signal; the hands on the rifle where they should be, and nothing jumps.
func _check_own() -> void:
	var nodRifle: Node3D = RifleModel.make()
	nodCamera.add_child(nodRifle)
	var trnMagazine: Transform3D = (nodRifle.get_node("Magazine") as Node3D).transform
	var nodArms: OwnArms = OwnArms.new()
	nodCamera.add_child(nodArms)
	nodArms.setup(nodRifle)
	if nodArms.find_children("*", "MeshInstance3D", true, false).all(func(nodPart: Node) -> bool: return not (nodPart as MeshInstance3D).visible):
		_wrong("own arms", "cannot be seen")
	var trnRifle: Transform3D = Transform3D(Basis.IDENTITY, nodArms.objHold.vc3Hip)
	var arrLast: Array[Vector3] = []
	for intI: int in range(60 * 19):
		var fltAt: float = float(intI) / 60.0
		var fltReload: float = (fltAt - 0.5) / 1.9
		if intI >= 180 and intI % 120 == 60:
			nodArms.signal_with(mini(floori(fltAt / 2.0), PersonAnimator.Sign.size() - 1) as PersonAnimator.Sign)
		if intI > 60 * 16 and intI % 35 == 0: # Each before the last is over.
			nodArms.signal_with((1 + intI % (PersonAnimator.Sign.size() - 1)) as PersonAnimator.Sign)
		nodArms.hold(trnRifle, fltReload if fltReload >= 0.0 and fltReload < 1.0 else -1.0, 1.0 / 60.0)
		var arrNow: Array[Vector3] = [nodArms.objBones.at(HumanBones.Bone.L_HAND), nodArms.objBones.at(HumanBones.Bone.R_HAND), nodArms.objBones.at(HumanBones.Bone.L_FOREARM), nodArms.objBones.at(HumanBones.Bone.R_FOREARM)]
		_worst("hand of your own, right", "own arms", arrNow[1].distance_to(trnRifle * nodArms.objBones.wrist(nodArms.objHold.objGrip)), FLT_HAND_OFF)
		if (fltReload < 0.0 or fltReload >= 1.0) and nodArms.fltSigning < 0.01:
			_worst("hand of your own, left", "own arms", arrNow[0].distance_to(trnRifle * nodArms.objBones.wrist(nodArms.objHold.objFore)), FLT_HAND_OFF)
		for intJ: int in range(arrLast.size()):
			_worst("jump of your own, %d" % intJ, "own arms", arrNow[intJ].distance_to(arrLast[intJ]), FLT_JUMP)
		arrLast = arrNow
	if not (nodRifle.get_node("Magazine") as Node3D).visible or not (nodRifle.get_node("Magazine") as Node3D).transform.is_equal_approx(trnMagazine):
		_wrong("own arms", "the magazine is not back in the rifle")
	nodArms.free()
	nodRifle.free()


## Every gun, in your hands and in a team mate's: each palm lies on a part of it, nothing jumps through a reload, and all is in its place after it.
func _check_guns() -> void:
	var nodWho: PersonAnimator = arrPeople[ARR_DOES.find("ready")]
	for strKey: String in Rifle.DIC_GUNS.keys() + Rifle.DIC_CLASS_GUNS.keys():
		var resGun: RifleSettings = Rifle.settings_of(strKey)
		var nodGun: Node3D = RifleModel.make_boxes(RifleModel.INT_RENDER_LAYER, resGun.enmLook)
		nodCamera.add_child(nodGun)
		var objHold: RifleModel.Hold = RifleModel.hold_of(resGun.enmLook)
		_worst("palm off the grip, " + strKey, strKey, _off(nodGun, objHold.objGrip.vc3Touch), FLT_PALM_OFF)
		if not objHold.bolOneHand:
			_worst("left palm off the gun, " + strKey, strKey, _off(nodGun, objHold.objFore.vc3Touch), 0.025 if strKey == "silenced_pistol" else FLT_PALM_OFF) # There it lies on the other hand's fingers.
		if objHold.enmLoads != RifleModel.Loads.OUT_OF_SIGHT:
			_worst("left palm off the magazine, " + strKey, strKey, _off(nodGun, objHold.objMagazine.vc3Touch), FLT_PALM_OFF * 2.0)
		var nodArms: OwnArms = OwnArms.new()
		nodCamera.add_child(nodArms)
		nodArms.setup(nodGun)
		nodArms.objHold = objHold
		var nodMagazine: Node3D = nodGun.get_node("Magazine") as Node3D
		var trnMagazine: Transform3D = nodMagazine.transform
		var intLong: int = ceili(resGun.fltReloadSeconds * 60.0)
		var vc3Last: Vector3 = Vector3.INF
		for intI: int in range(intLong + 40):
			var fltThrough: float = float(intI - 20) / float(intLong)
			var bolLoads: bool = fltThrough >= 0.0 and fltThrough < 1.0
			nodArms.bolSpent = fltThrough < 1.0
			if resGun.bolSingly:
				nodArms.load_one(fltThrough if bolLoads else -1.0, 1.0 / 60.0)
			nodArms.hold(Transform3D(Basis.IDENTITY, objHold.vc3Hip), fltThrough if bolLoads and not resGun.bolSingly else -1.0, 1.0 / 60.0)
			var vc3Hand: Vector3 = nodArms.objBones.at(HumanBones.Bone.L_HAND)
			if vc3Last != Vector3.INF:
				_worst("jump of your own with the " + strKey, strKey, vc3Hand.distance_to(vc3Last), FLT_JUMP)
			vc3Last = vc3Hand
		if not nodMagazine.visible or not nodMagazine.transform.is_equal_approx(trnMagazine):
			_wrong(strKey, "the magazine is not back in it")
		nodArms.free()
		nodGun.free()
		# The team's, from standing to ready and through a reload: the left elbow is not pressed into the body.
		nodWho.take_gun(resGun.enmLook)
		nodWho.vc3Speed = Vector3.ZERO
		for intI: int in range(220):
			nodWho.bolReady = intI > 30
			nodWho.fltReload = float(intI - 90) / 90.0 if intI >= 90 and intI < 180 else -1.0
			nodWho.animate(1.0 / 60.0)
			if nodWho.fltReloading < 0.01 and strKey != "silenced_pistol": # None of them ever has that one in their hands.
				_look_at_elbow(nodWho, strKey)
	nodWho.take_gun(RifleSettings.Look.RIFLE)


## How far a spot is from the surface of the nearest part of a gun, metres.
static func _off(nodGun: Node3D, vc3Spot: Vector3) -> float:
	var fltOut: float = INF
	for nodPart: Node in nodGun.find_children("*", "MeshInstance3D", false, false):
		var nodBox: MeshInstance3D = nodPart as MeshInstance3D
		var vc3Half: Vector3 = (nodBox.mesh as BoxMesh).size * 0.5
		var vc3Past: Vector3 = (nodBox.transform.affine_inverse() * vc3Spot).abs() - vc3Half
		fltOut = minf(fltOut, absf(vc3Past.max(Vector3.ZERO).length() + minf(vc3Past[vc3Past.max_axis_index()], 0.0)))
	return fltOut


func _most(strWhat: String) -> float:
	var fltOut: float = 0.0
	for strKey: String in dicWorst:
		if strKey.begins_with(strWhat):
			fltOut = maxf(fltOut, dicWorst[strKey])
	return fltOut


func _look_at_one(intWho: int, strDoes: String) -> void:
	if strDoes in ARR_LIGHT:
		_look_at_tread(intWho)
	var nodWho: PersonAnimator = arrPeople[intWho]
	var nodBones: Skeleton3D = nodWho.objBones.nodBones
	var trnBones: Transform3D = nodBones.global_transform
	var pckNow: PackedVector3Array = PackedVector3Array()
	for enmBone: HumanBones.Bone in [HumanBones.Bone.HIPS, HumanBones.Bone.HEAD, HumanBones.Bone.L_HAND, HumanBones.Bone.R_HAND, HumanBones.Bone.L_SHIN, HumanBones.Bone.R_SHIN, HumanBones.Bone.L_FOOT, HumanBones.Bone.R_FOOT]:
		pckNow.append(trnBones * nodBones.get_bone_global_pose(nodWho.objBones.pckAt[enmBone]).origin)
	if not pckNow[0].is_finite():
		_wrong(strDoes, "is nowhere")
	if fltTime > 0.5 and nodWho.fltFell < 0.0 and nodWho.fltReloading < 0.05 and nodWho.fltSigning < 0.05 and nodWho.fltHelping < 0.05:
		_worst("hand of " + strDoes, strDoes, pckNow[2].distance_to(nodWho.nodRifle.global_transform * nodWho.vc3ForeNow), FLT_HAND_OFF)
		_worst("hand of " + strDoes, strDoes, pckNow[3].distance_to(nodWho.nodRifle.global_transform * nodWho.objBones.wrist(nodWho.objHold.objGrip)), FLT_HAND_OFF)
	if fltTime > 0.5 and strDoes in ARR_ELBOW_OUT and nodWho.fltAiming < 0.01:
		_look_at_elbow(nodWho, strDoes)
	var pckHere: PackedVector3Array = nodWho.global_transform.affine_inverse() * pckNow
	if dicLast.has(intWho):
		for intI: int in range(pckNow.size()):
			_worst("jump of " + strDoes, "%s, joint %d" % [strDoes, intI], pckHere[intI].distance_to(dicLast[intWho][intI]), FLT_JUMP)
	dicLast[intWho] = pckHere
	for intI: int in range(2):
		var objFoot: PersonSteps.Foot = nodWho.objSteps.arrFeet[intI]
		var vc3Foot: Vector3 = nodWho.global_transform * objFoot.vc3At
		var intKey: int = 1000 + intWho * 2 + intI
		if dicLast.has(intKey) and not objFoot.bolSwings and nodWho.fltFell < 0.0 and nodWho.fltSitting < 0.01:
			_worst("slide of " + strDoes, strDoes, vc3Foot.distance_to(dicLast[intKey][0]), FLT_SLIDE)
		dicLast.erase(intKey)
		if not objFoot.bolSwings:
			dicLast[intKey] = PackedVector3Array([vc3Foot])


## Whether the left elbow is beside the body, not pressed into it: further out than the shoulder, as the chest is turned.
func _look_at_elbow(nodWho: PersonAnimator, strDoes: String) -> void:
	var objBones: HumanBones = nodWho.objBones
	var vc3Across: Vector3 = (objBones.at(HumanBones.Bone.L_ARM) - objBones.at(HumanBones.Bone.R_ARM)).normalized()
	var fltOut: float = (objBones.at(HumanBones.Bone.L_FOREARM) - objBones.at(HumanBones.Bone.L_ARM)).dot(vc3Across)
	fltLeastOut = minf(fltLeastOut, fltOut)
	dicOut[strDoes] = minf(fltOut, dicOut.get(strDoes, 1.0))
	if fltOut < FLT_ELBOW_OUT and not strDoes + " elbow" in arrSaid:
		arrSaid.append(strDoes + " elbow")
		_wrong(strDoes, "the left elbow is only %.3f m out from the shoulder" % fltOut)


func _worst(strWhat: String, strDoes: String, fltIs: float, fltMost: float) -> void:
	if fltIs <= dicWorst.get(strWhat, 0.0):
		return
	dicWorst[strWhat] = fltIs
	if fltIs > fltMost and not strWhat in arrSaid:
		arrSaid.append(strWhat)
		_wrong(strDoes, "%s %.3f m" % [strWhat, fltIs])


## Each thing once for each of the things they do, at its first moment.
func _wrong(strDoes: String, strWhat: String) -> void:
	intWrong += 1
	print("WRONG at %.2f s, %s: %s" % [fmod(fltTime, FLT_ROUND), strDoes, strWhat])


# ---------------------------------------------------------------- pictures

## A strip of moments for each of the team, and of the guards for falling.
func _pictures() -> void:
	DirAccess.make_dir_recursive_absolute(strOut)
	var strOnly: String = ""
	for strArg: String in OS.get_cmdline_user_args():
		if strArg.begins_with("--only="):
			strOnly = strArg.trim_prefix("--only=")
	get_window().size = Vector2i(330, 560)
	for nodChild: Node in get_children():
		if nodChild is Label3D:
			(nodChild as Label3D).visible = false
	for intI: int in range(ARR_DOES.size()):
		if strOnly != "" and not ARR_DOES[intI] in strOnly.split(","):
			continue
		await _strip(intI + (ARR_DOES.size() if ARR_DOES[intI] == "fall" else 0), ARR_DOES[intI])
	get_tree().quit()


func _strip(intWho: int, strDoes: String) -> void:
	var arrAt: Array[float] = [0.6, 1.0, 1.2, 1.4, 1.65, 2.0, 2.5, 3.2]
	if strDoes in ["walk", "run", "back", "left", "right", "creep"]:
		arrAt = [1.6, 1.7, 1.8, 1.9, 2.0, 2.1, 2.2, 2.3]
	elif strDoes == "lie and get up":
		arrAt = [2.0, 3.0, 4.3, 4.6, 4.8, 5.0, 5.2, 5.5]
	elif strDoes == "reload":
		arrAt = [0.9, 1.3, 1.6, 2.0, 2.4, 2.8, 3.2, 3.8]
	for nodWho: PersonAnimator in arrPeople:
		nodWho.visible = nodWho == arrPeople[intWho]
	fltTime = ceilf(fltTime / FLT_ROUND) * FLT_ROUND
	step(0.0)
	var imgAll: Image = Image.create_empty(330 * arrAt.size(), 560, false, Image.FORMAT_RGB8)
	for intShot: int in range(arrAt.size()):
		while fmod(fltTime, FLT_ROUND) < arrAt[intShot]:
			step(1.0 / 60.0)
		var vc3Mid: Vector3 = arrPeople[intWho].global_position + Vector3(0.0, 0.9, 0.0)
		nodCamera.position = vc3Mid + (Vector3(2.9, 0.2, 0.4) if strDoes in ["walk", "run", "back", "creep", "fall"] else Vector3(2.0, 0.35, 2.0))
		nodCamera.look_at(vc3Mid)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var imgShot: Image = get_viewport().get_texture().get_image()
		imgShot.convert(Image.FORMAT_RGB8)
		imgAll.blit_rect(imgShot, Rect2i(0, 0, 330, 560), Vector2i(330 * intShot, 0))
	imgAll.save_png(strOut.path_join(strDoes.replace(" ", "_") + ".png"))
