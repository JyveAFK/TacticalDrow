class_name RifleModel
extends RefCounted
## The placeholder guns, built from boxes: dark steel with violet lines, as the dark elves' buildings. The grip is at the origin and they point along -z.
## hold_of() says where the hands and the eye go on each, in your hands and in the team's.

const COL_STEEL: Color = Color(0.13, 0.12, 0.16)
const COL_DARK: Color = Color(0.05, 0.045, 0.065)
const COL_LINE: Color = Color(0.55, 0.15, 1.0)
## The healer's, the arc gun's, the gas launcher's and the wand's own.
const COL_HEAL: Color = Color(0.2, 1.0, 0.45)
const COL_ARC: Color = Color(0.3, 0.7, 1.0)
const COL_GAS: Color = Color(0.95, 0.6, 0.2)
const COL_WAND: Color = Color(0.8, 0.45, 1.0)
## The render layer it is on, for the muzzle flash to leave it out.
const INT_RENDER_LAYER: int = 1 << 2
## The boxes that move, by name.
const ARR_MOVING: Array[String] = ["Magazine", "Pump", "StringLeft", "StringRight"]


## How the magazine gets in: from below, with the gun up in front of you; out of sight, the gun lowered; or a bolt on top, once the string is drawn.
enum Loads { BELOW, OUT_OF_SIGHT, ON_TOP }

## The string of a crossbow: how far out its ends are and how high it lies; and how far forward it is at rest and drawn, metres.
const VC2_STRING: Vector2 = Vector2(0.312, 0.046)
const VC2_STRING_Z: Vector2 = Vector2(-0.31, -0.06)


## How a gun is held, in its own space.
class Hold:
	extends RefCounted
	## The right hand, on the grip; the left one while it shoots, with the magazine in it, and at the bolt.
	var objGrip: HumanBones.Grasp = HumanBones.Grasp.new(Vector3(0.015, -0.052, 0.036), Vector3(-0.34, -0.28, -0.9), Vector3.LEFT, Vector2(0.42, 0.74))
	var objFore: HumanBones.Grasp
	var objMagazine: HumanBones.Grasp
	var objBolt: HumanBones.Grasp = HumanBones.Grasp.new(Vector3(-0.026, 0.03, 0.0), Vector3(0.55, 0.2, -0.8), Vector3(0.8, -0.2, 0.5), Vector2(0.45, 0.8))
	## For one hand: the left one is free.
	var bolOneHand: bool = false
	## Carried low, the left hand moves back along it as the arms need; not where there is a grip for it.
	var bolSlides: bool = true
	var enmLoads: Loads = Loads.BELOW
	## Where the barrel ends, and how high over the grip the line of sight is, metres.
	var fltMuzzle: float = 0.62
	var fltBarrel: float = 0.028
	var fltSight: float = 0.108
	## Where you carry it, and how far from the eye it is while you aim.
	var vc3Hip: Vector3 = Vector3(0.17, -0.17, -0.42)
	var fltAimed: float = 0.34


	func _init() -> void:
		under(0.003, -0.28)
		magazine(Vector3(0.0, -0.14, -0.132))


	## The left hand under the fore-end: how high its underside is, and how far forward.
	func under(fltHigh: float, fltFar: float) -> void:
		objFore = HumanBones.Grasp.new(Vector3(-0.004, fltHigh, fltFar), Vector3(0.72, 0.12, -0.68), Vector3(0.1, 1.0, 0.05), Vector2(0.72, 0.72))


	## The left hand round an upright grip in front.
	func upright(vc3At: Vector3) -> void:
		objFore = HumanBones.Grasp.new(vc3At + Vector3(-0.015, 0.0, 0.006), Vector3(0.34, 0.05, -0.94), Vector3.RIGHT, Vector2(0.74, 0.74))
		bolSlides = false


	## The underside of the magazine, where the left hand takes it.
	func magazine(vc3At: Vector3) -> void:
		objMagazine = HumanBones.Grasp.new(vc3At, Vector3(0.7, 0.4, -0.6), Vector3(0.6, 0.6, 0.5), Vector2(0.5, 0.6))


static func hold_of(enmLook: RifleSettings.Look) -> Hold:
	var objOut: Hold = Hold.new()
	match enmLook:
		RifleSettings.Look.PISTOL: # Both hands round the grip, the left one over the right one's fingers.
			objOut.objGrip.vc3Touch = Vector3(0.014, -0.05, 0.03)
			objOut.objFore = HumanBones.Grasp.new(Vector3(-0.036, -0.06, 0.012), Vector3(0.22, -0.2, -0.95), Vector3.RIGHT, Vector2(0.85, 0.85))
			objOut.bolSlides = false
			objOut.magazine(Vector3(0.0, -0.1, 0.036))
			objOut.fltMuzzle = 0.33
			objOut.fltBarrel = 0.03
			objOut.fltSight = 0.06
			objOut.vc3Hip = Vector3(0.13, -0.16, -0.48)
			objOut.fltAimed = 0.5
		RifleSettings.Look.SMG:
			objOut.under(0.007, -0.235)
			objOut.bolSlides = false
			objOut.magazine(Vector3(0.0, -0.195, -0.135))
			objOut.fltMuzzle = 0.34
			objOut.fltSight = 0.092
			objOut.vc3Hip = Vector3(0.16, -0.16, -0.42)
		RifleSettings.Look.SHOTGUN:
			objOut.under(-0.011, -0.33)
			objOut.bolSlides = false
			objOut.magazine(Vector3(0.0, -0.016, -0.06))
			objOut.fltMuzzle = 0.66
			objOut.fltBarrel = 0.04
			objOut.fltSight = 0.078
		RifleSettings.Look.MACHINE_GUN:
			objOut.under(0.002, -0.36)
			objOut.magazine(Vector3(-0.01, -0.155, -0.15))
			objOut.objBolt.vc3Touch.x = -0.034
			objOut.fltMuzzle = 0.76
			objOut.fltBarrel = 0.035
			objOut.fltSight = 0.125
			objOut.vc3Hip = Vector3(0.18, -0.2, -0.38)
		RifleSettings.Look.MINIGUN: # The left hand on a bar out to the side, as on a handlebar.
			objOut.objFore = HumanBones.Grasp.new(Vector3(-0.135, -0.028, -0.235), Vector3(0.12, -0.3, -0.95), Vector3(0.0, -1.0, 0.2), Vector2(0.9, 0.9))
			objOut.bolSlides = false
			objOut.magazine(Vector3(-0.03, -0.285, -0.16))
			objOut.objBolt.vc3Touch = Vector3(-0.066, -0.03, -0.09)
			objOut.fltMuzzle = 0.78
			objOut.fltBarrel = -0.085
			objOut.fltSight = 0.1
			objOut.vc3Hip = Vector3(0.21, -0.17, -0.36)
			objOut.fltAimed = 0.36
		RifleSettings.Look.LAUNCHER:
			objOut.upright(Vector3(0.0, -0.06, -0.295))
			objOut.enmLoads = Loads.OUT_OF_SIGHT
			objOut.magazine(Vector3(0.0, -0.05, -0.14))
			objOut.fltMuzzle = 0.53
			objOut.fltBarrel = 0.03
			objOut.fltSight = 0.13
			objOut.vc3Hip = Vector3(0.18, -0.19, -0.4)
		RifleSettings.Look.BURST: # On the hand guard, well behind the silencer.
			objOut.under(-0.002, -0.255)
			objOut.bolSlides = false
			objOut.fltMuzzle = 0.68
			objOut.fltBarrel = 0.03
			objOut.fltSight = 0.112
		RifleSettings.Look.CROSSBOW:
			objOut.under(-0.055, -0.26)
			objOut.objFore.vc2Curl = Vector2(0.6, 0.65)
			objOut.enmLoads = Loads.ON_TOP
			objOut.objMagazine = HumanBones.Grasp.new(Vector3(0.0, 0.056, -0.24), Vector3(0.8, -0.25, -0.55), Vector3(0.0, -1.0, 0.0), Vector2(0.7, 0.8))
			objOut.fltMuzzle = 0.5
			objOut.fltBarrel = 0.045
			objOut.fltSight = 0.11
		RifleSettings.Look.COMPACT:
			objOut.bolOneHand = true
			objOut.magazine(Vector3(0.0, -0.185, 0.046))
			objOut.objFore = objOut.objMagazine
			objOut.fltMuzzle = 0.25
			objOut.fltBarrel = 0.03
			objOut.fltSight = 0.084
			objOut.vc3Hip = Vector3(0.17, -0.16, -0.46)
			objOut.fltAimed = 0.46
		RifleSettings.Look.ARC:
			objOut.under(-0.042, -0.29)
			objOut.magazine(Vector3(0.0, -0.105, -0.12))
			objOut.objBolt.vc3Touch.x = -0.029
			objOut.fltMuzzle = 0.6
			objOut.fltBarrel = 0.03
			objOut.fltSight = 0.115
		RifleSettings.Look.GAS:
			objOut.upright(Vector3(0.0, -0.06, -0.275))
			objOut.enmLoads = Loads.OUT_OF_SIGHT
			objOut.magazine(Vector3(0.0, -0.05, -0.14))
			objOut.fltMuzzle = 0.49
			objOut.fltBarrel = 0.03
			objOut.fltSight = 0.13
			objOut.vc3Hip = Vector3(0.18, -0.19, -0.4)
		RifleSettings.Look.WAND: # In one hand, the crystal before you.
			objOut.bolOneHand = true
			objOut.enmLoads = Loads.OUT_OF_SIGHT
			objOut.magazine(Vector3(0.0, 0.0, -0.1))
			objOut.objFore = objOut.objMagazine
			objOut.fltMuzzle = 0.5
			objOut.fltBarrel = 0.03
			objOut.fltSight = 0.1
			objOut.vc3Hip = Vector3(0.17, -0.17, -0.42)
			objOut.fltAimed = 0.44
	return objOut


## Each gun as make() hands it out, once it has been made.
static var _dicJoined: Dictionary[RifleSettings.Look, PackedScene] = {}


## intLayers: the render layers it is on. What is called Magazine comes out to reload, Pump goes back and forth after a shot, and Barrels turn (Rifle, OwnArms).
## All that stays in place is one mesh, with a surface for each material: twenty boxes in the hands of each guard are as many draw calls.
static func make(intLayers: int = INT_RENDER_LAYER, enmLook: RifleSettings.Look = RifleSettings.Look.RIFLE) -> Node3D:
	if not _dicJoined.has(enmLook):
		var nodFirst: Node3D = make_boxes(intLayers, enmLook)
		for nodIn: Node in nodFirst.find_children("Barrels", "", false, false) + [nodFirst]:
			_join(nodIn as Node3D)
		for nodPart: Node in nodFirst.find_children("*", "", true, false):
			nodPart.owner = nodFirst
		var pscGun: PackedScene = PackedScene.new()
		pscGun.pack(nodFirst)
		nodFirst.free()
		_dicJoined[enmLook] = pscGun
	var nodOut: Node3D = _dicJoined[enmLook].instantiate() as Node3D
	for nodPart: Node in nodOut.find_children("*", "MeshInstance3D", true, false):
		(nodPart as MeshInstance3D).layers = intLayers
	return nodOut


## Puts the boxes right under nodIn together, but for those that move.
static func _join(nodIn: Node3D) -> void:
	var dicTools: Dictionary[Material, SurfaceTool] = {}
	for nodPart: Node in nodIn.find_children("*", "MeshInstance3D", false, false):
		if String(nodPart.name) in ARR_MOVING:
			continue
		var nodBox: MeshInstance3D = nodPart as MeshInstance3D
		var matLook: Material = (nodBox.mesh as BoxMesh).material
		if not dicTools.has(matLook):
			dicTools[matLook] = SurfaceTool.new()
		dicTools[matLook].append_from(nodBox.mesh, 0, nodBox.transform)
		nodBox.free()
	var mshAll: ArrayMesh = ArrayMesh.new()
	for matLook: Material in dicTools:
		dicTools[matLook].commit(mshAll)
		mshAll.surface_set_material(mshAll.get_surface_count() - 1, matLook)
	var nodAll: MeshInstance3D = MeshInstance3D.new()
	nodAll.name = "Body"
	nodAll.mesh = mshAll
	nodAll.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodIn.add_child(nodAll)


## The same gun with every box on its own, for the checks.
static func make_boxes(intLayers: int = INT_RENDER_LAYER, enmLook: RifleSettings.Look = RifleSettings.Look.RIFLE) -> Node3D:
	var nodOut: Node3D = Node3D.new()
	nodOut.name = "Model"
	var matSteel: StandardMaterial3D = _metal(COL_STEEL, 0.35)
	var matDark: StandardMaterial3D = _metal(COL_DARK, 0.6)
	var matLine: StandardMaterial3D = _glowing(COL_LINE)
	match enmLook:
		RifleSettings.Look.PISTOL:
			_pistol(nodOut, matSteel, matDark, matLine)
		RifleSettings.Look.SMG:
			_smg(nodOut, matSteel, matDark, matLine)
		RifleSettings.Look.SHOTGUN:
			_shotgun(nodOut, matSteel, matDark, matLine)
		RifleSettings.Look.MACHINE_GUN:
			_machine_gun(nodOut, matSteel, matDark, matLine)
		RifleSettings.Look.MINIGUN:
			_minigun(nodOut, matSteel, matDark, matLine)
		RifleSettings.Look.LAUNCHER:
			_launcher(nodOut, matSteel, matDark, matLine)
		RifleSettings.Look.BURST:
			_burst(nodOut, matSteel, matDark, matLine)
		RifleSettings.Look.CROSSBOW:
			_crossbow(nodOut, matSteel, matDark, matLine)
		RifleSettings.Look.COMPACT:
			_compact(nodOut, matSteel, matDark, _glowing(COL_HEAL))
		RifleSettings.Look.ARC:
			_arc(nodOut, matSteel, matDark, _glowing(COL_ARC))
		RifleSettings.Look.GAS:
			_gas(nodOut, matSteel, matDark, _glowing(COL_GAS))
		RifleSettings.Look.WAND:
			_wand(nodOut, matSteel, matDark, _glowing(COL_WAND))
		_:
			_rifle(nodOut, matSteel, matDark, matLine)
	for nodBox: Node in nodOut.find_children("*", "MeshInstance3D", true, false):
		(nodBox as MeshInstance3D).layers = intLayers
	return nodOut


static func _rifle(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matSteel, Vector3(0.05, 0.075, 0.34), Vector3(0.0, 0.025, -0.08)) # Receiver.
	_box(nodOut, matDark, Vector3(0.044, 0.05, 0.22), Vector3(0.0, 0.028, -0.35)) # Fore-end.
	_box(nodOut, matSteel, Vector3(0.02, 0.02, 0.16), Vector3(0.0, 0.028, -0.53)) # Barrel.
	_box(nodOut, matDark, Vector3(0.03, 0.03, 0.05), Vector3(0.0, 0.028, -0.59)) # Muzzle.
	_grip(nodOut, matSteel, matDark, -0.05)
	_box(nodOut, matDark, Vector3(0.032, 0.14, 0.06), Vector3(0.0, -0.075, -0.12), 0.18, "Magazine")
	_box(nodOut, matSteel, Vector3(0.04, 0.07, 0.17), Vector3(0.0, 0.01, 0.17)) # Stock.
	_box(nodOut, matDark, Vector3(0.018, 0.012, 0.3), Vector3(0.0, 0.069, -0.12)) # Rail.
	for fltSide: float in [-1.0, 1.0]:
		_box(nodOut, matLine, Vector3(0.002, 0.005, 0.26), Vector3(fltSide * 0.0255, 0.04, -0.08))
		_box(nodOut, matLine, Vector3(0.002, 0.004, 0.18), Vector3(fltSide * 0.0225, 0.036, -0.35))
	_sights(nodOut, matDark, matLine, 0.108, 0.075, 0.0, -0.44, 0.054)


static func _pistol(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matSteel, Vector3(0.028, 0.034, 0.2), Vector3(0.0, 0.03, -0.055)) # Slide.
	_box(nodOut, matDark, Vector3(0.024, 0.022, 0.17), Vector3(0.0, 0.003, -0.05)) # Frame.
	_box(nodOut, matDark, Vector3(0.034, 0.034, 0.17), Vector3(0.0, 0.03, -0.24)) # Silencer.
	_box(nodOut, matDark, Vector3(0.026, 0.105, 0.04), Vector3(0.0, -0.045, 0.022), -0.25) # Grip.
	_box(nodOut, matSteel, Vector3(0.018, 0.1, 0.03), Vector3(0.0, -0.053, 0.024), -0.25, "Magazine")
	_trigger(nodOut, matSteel, matDark, -0.008)
	for fltSide: float in [-1.0, 1.0]:
		_box(nodOut, matLine, Vector3(0.002, 0.004, 0.14), Vector3(fltSide * 0.0145, 0.03, -0.055))
		_box(nodOut, matLine, Vector3(0.002, 0.003, 0.012), Vector3(fltSide * 0.0175, 0.03, -0.3))
	_sights(nodOut, matDark, matLine, 0.06, 0.046, 0.03, -0.14, 0.01)


static func _smg(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matSteel, Vector3(0.046, 0.068, 0.26), Vector3(0.0, 0.025, -0.06)) # Receiver.
	_box(nodOut, matDark, Vector3(0.04, 0.042, 0.12), Vector3(0.0, 0.028, -0.245)) # Fore-end.
	_box(nodOut, matDark, Vector3(0.024, 0.024, 0.04), Vector3(0.0, 0.028, -0.32)) # Muzzle.
	_grip(nodOut, matSteel, matDark, -0.05)
	_box(nodOut, matDark, Vector3(0.026, 0.2, 0.038), Vector3(0.0, -0.1, -0.125), 0.08, "Magazine")
	for fltSide: float in [-1.0, 1.0]: # A stock of two rods.
		_box(nodOut, matSteel, Vector3(0.006, 0.01, 0.17), Vector3(fltSide * 0.016, 0.035, 0.15))
		_box(nodOut, matLine, Vector3(0.002, 0.005, 0.18), Vector3(fltSide * 0.0235, 0.036, -0.06))
	_box(nodOut, matDark, Vector3(0.04, 0.085, 0.012), Vector3(0.0, 0.012, 0.235))
	_sights(nodOut, matDark, matLine, 0.092, 0.059, 0.0, -0.27, 0.046)


static func _shotgun(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matSteel, Vector3(0.046, 0.07, 0.26), Vector3(0.0, 0.02, -0.05)) # Receiver.
	_box(nodOut, matSteel, Vector3(0.025, 0.025, 0.48), Vector3(0.0, 0.04, -0.42)) # Barrel.
	_box(nodOut, matDark, Vector3(0.024, 0.024, 0.4), Vector3(0.0, 0.011, -0.38)) # Tube.
	_box(nodOut, matDark, Vector3(0.046, 0.042, 0.15), Vector3(0.0, 0.01, -0.34), 0.0, "Pump")
	_grip(nodOut, matSteel, matDark, -0.05)
	_box(nodOut, matSteel, Vector3(0.04, 0.08, 0.2), Vector3(0.0, 0.0, 0.18)) # Stock.
	_box(nodOut, matLine, Vector3(0.019, 0.019, 0.055), Vector3(0.0, 0.0, -0.06), 0.0, "Magazine") # A shell: inside until it is loaded.
	for fltSide: float in [-1.0, 1.0]:
		_box(nodOut, matLine, Vector3(0.002, 0.005, 0.18), Vector3(fltSide * 0.0235, 0.036, -0.05))
	_sights(nodOut, matDark, matLine, 0.078, 0.055, 0.02, -0.64, 0.052)


static func _machine_gun(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matSteel, Vector3(0.066, 0.1, 0.38), Vector3(0.0, 0.025, -0.1)) # Receiver.
	_box(nodOut, matDark, Vector3(0.052, 0.056, 0.22), Vector3(0.0, 0.03, -0.4)) # Fore-end.
	_box(nodOut, matSteel, Vector3(0.026, 0.026, 0.24), Vector3(0.0, 0.035, -0.62)) # Barrel.
	_box(nodOut, matDark, Vector3(0.04, 0.04, 0.06), Vector3(0.0, 0.035, -0.73)) # Muzzle.
	_grip(nodOut, matSteel, matDark, -0.06)
	_box(nodOut, matDark, Vector3(0.1, 0.13, 0.13), Vector3(-0.01, -0.092, -0.15), 0.0, "Magazine") # A box with the belt in it.
	_box(nodOut, matSteel, Vector3(0.048, 0.09, 0.2), Vector3(0.0, 0.005, 0.19)) # Stock.
	for fltSide: float in [-1.0, 1.0]:
		_box(nodOut, matLine, Vector3(0.002, 0.007, 0.3), Vector3(fltSide * 0.0335, 0.045, -0.1))
		_box(nodOut, matSteel, Vector3(0.01, 0.01, 0.2), Vector3(fltSide * 0.018, -0.005, -0.53)) # The bipod, folded.
	_sights(nodOut, matDark, matLine, 0.125, 0.075, 0.0, -0.49, 0.06)


static func _minigun(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matSteel, Vector3(0.13, 0.14, 0.26), Vector3(0.0, -0.075, -0.16)) # Motor.
	_box(nodOut, matDark, Vector3(0.1, 0.1, 0.08), Vector3(0.0, -0.085, -0.33))
	_box(nodOut, matDark, Vector3(0.03, 0.03, 0.26), Vector3(0.0, 0.045, -0.19)) # The handle on top.
	for fltZ: float in [-0.07, -0.3]:
		_box(nodOut, matDark, Vector3(0.03, 0.06, 0.03), Vector3(0.0, 0.015, fltZ))
	_grip(nodOut, matSteel, matDark, -0.05)
	_box(nodOut, matSteel, Vector3(0.05, 0.05, 0.1), Vector3(0.0, 0.01, 0.0))
	_box(nodOut, matDark, Vector3(0.12, 0.03, 0.03), Vector3(-0.125, -0.045, -0.24)) # The bar for the left hand.
	_box(nodOut, matSteel, Vector3(0.012, 0.045, 0.045), Vector3(-0.19, -0.045, -0.24))
	_box(nodOut, matDark, Vector3(0.14, 0.14, 0.17), Vector3(0.0, -0.215, -0.16), 0.0, "Magazine") # A drum of rounds under it.
	var nodBarrels: Node3D = Node3D.new()
	nodBarrels.name = "Barrels"
	nodBarrels.position = Vector3(0.0, -0.085, -0.55)
	nodOut.add_child(nodBarrels)
	for intI: int in range(6):
		var vc2At: Vector2 = Vector2.from_angle(TAU * float(intI) / 6.0) * 0.035
		_box(nodBarrels, matSteel, Vector3(0.018, 0.018, 0.44), Vector3(vc2At.x, vc2At.y, 0.0))
	_box(nodBarrels, matDark, Vector3(0.09, 0.09, 0.025), Vector3(0.0, 0.0, -0.17))
	_box(nodBarrels, matDark, Vector3(0.09, 0.09, 0.025), Vector3(0.0, 0.0, 0.05))
	for fltSide: float in [-1.0, 1.0]:
		_box(nodOut, matLine, Vector3(0.002, 0.01, 0.22), Vector3(fltSide * 0.066, -0.04, -0.16))
	_sights(nodOut, matDark, matLine, 0.1, 0.058, -0.08, -0.31, 0.058)


static func _launcher(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matSteel, Vector3(0.05, 0.06, 0.16), Vector3(0.0, 0.02, 0.0))
	_drum(nodOut, matSteel, matDark, matLine)
	_box(nodOut, matSteel, Vector3(0.062, 0.062, 0.3), Vector3(0.0, 0.03, -0.36)) # A barrel as wide as what it fires.
	_box(nodOut, matDark, Vector3(0.076, 0.076, 0.03), Vector3(0.0, 0.03, -0.51))
	_box(nodOut, matDark, Vector3(0.028, 0.12, 0.04), Vector3(0.0, -0.055, -0.295)) # Foregrip.
	_grip(nodOut, matSteel, matDark, -0.05)
	_box(nodOut, matSteel, Vector3(0.04, 0.08, 0.18), Vector3(0.0, 0.005, 0.17)) # Stock.
	_sights(nodOut, matDark, matLine, 0.13, 0.05, 0.0, -0.48, 0.062)


## The round drum of both launchers: it comes out to load.
static func _drum(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matDark, Vector3(0.13, 0.13, 0.12), Vector3(0.0, 0.015, -0.14), 0.0, "Magazine")
	# The frame round it, which holds the barrel while the drum is out.
	_box(nodOut, matSteel, Vector3(0.03, 0.012, 0.17), Vector3(0.0, 0.088, -0.14))
	_box(nodOut, matSteel, Vector3(0.03, 0.012, 0.17), Vector3(0.0, -0.058, -0.14))
	for fltZ: float in [-0.068, -0.212]:
		_box(nodOut, matSteel, Vector3(0.03, 0.158, 0.014), Vector3(0.0, 0.015, fltZ))
	for fltSide: float in [-1.0, 1.0]:
		_box(nodOut, matLine, Vector3(0.002, 0.03, 0.03), Vector3(fltSide * 0.067, 0.015, -0.14))


static func _burst(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matSteel, Vector3(0.044, 0.07, 0.42), Vector3(0.0, 0.025, -0.02)) # Receiver and stock in one: the magazine is behind the grip's guard.
	_box(nodOut, matDark, Vector3(0.046, 0.056, 0.17), Vector3(0.0, 0.026, -0.3)) # Hand guard.
	_box(nodOut, matSteel, Vector3(0.05, 0.066, 0.012), Vector3(0.0, 0.022, -0.385)) # Its front edge: no hand goes past it.
	_box(nodOut, matDark, Vector3(0.036, 0.036, 0.29), Vector3(0.0, 0.03, -0.535)) # Silencer.
	_grip(nodOut, matSteel, matDark, -0.05)
	_box(nodOut, matDark, Vector3(0.028, 0.13, 0.055), Vector3(0.0, -0.07, -0.12), 0.18, "Magazine")
	_box(nodOut, matDark, Vector3(0.018, 0.012, 0.34), Vector3(0.0, 0.066, -0.12)) # Rail.
	for fltSide: float in [-1.0, 1.0]:
		_box(nodOut, matLine, Vector3(0.002, 0.004, 0.36), Vector3(fltSide * 0.0225, 0.04, -0.02))
	_sights(nodOut, matDark, matLine, 0.112, 0.072, 0.0, -0.4, 0.05)


static func _crossbow(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matDark, Vector3(0.04, 0.045, 0.48), Vector3(0.0, 0.015, -0.2)) # The rail.
	_box(nodOut, matSteel, Vector3(0.05, 0.06, 0.16), Vector3(0.0, 0.01, 0.02))
	_grip(nodOut, matSteel, matDark, -0.05)
	_box(nodOut, matSteel, Vector3(0.04, 0.07, 0.17), Vector3(0.0, 0.0, 0.17)) # Stock.
	_box(nodOut, matSteel, Vector3(0.044, 0.05, 0.2), Vector3(0.0, -0.03, -0.25)) # What the left hand holds: the fingers stay under the string.
	_box(nodOut, matSteel, Vector3(0.06, 0.045, 0.05), Vector3(0.0, 0.02, -0.43))
	for fltSide: float in [-1.0, 1.0]: # The bow: wide, each arm in two parts that sweep back; and half of the string.
		_box(nodOut, matSteel, Vector3(0.17, 0.034, 0.02), Vector3(fltSide * 0.1, 0.03, -0.415)).rotation.y = fltSide * -0.26
		_box(nodOut, matDark, Vector3(0.16, 0.024, 0.014), Vector3(fltSide * 0.245, 0.03, -0.35)).rotation.y = fltSide * -0.56
		_box(nodOut, matLine, Vector3(0.01, 0.03, 0.01), Vector3(fltSide * VC2_STRING.x, 0.034, VC2_STRING_Z.x))
		_box(nodOut, matLine, Vector3(1.0, 0.004, 0.004), Vector3.ZERO, 0.0, "StringLeft" if fltSide < 0.0 else "StringRight")
	draw_string(nodOut, 1.0)
	_box(nodOut, matLine, Vector3(0.008, 0.008, 0.42), Vector3(0.0, 0.047, -0.27), 0.0, "Magazine") # The bolt.
	_sights(nodOut, matDark, matLine, 0.11, 0.04, 0.0, -0.42, 0.038)


static func _compact(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matSteel, Vector3(0.042, 0.062, 0.24), Vector3(0.0, 0.028, -0.06)) # Receiver.
	_box(nodOut, matDark, Vector3(0.024, 0.024, 0.07), Vector3(0.0, 0.03, -0.21)) # Muzzle.
	_box(nodOut, matDark, Vector3(0.028, 0.11, 0.042), Vector3(0.0, -0.045, 0.022), -0.2) # Grip, with the magazine in it.
	_trigger(nodOut, matSteel, matDark, -0.003)
	_box(nodOut, matDark, Vector3(0.02, 0.18, 0.032), Vector3(0.0, -0.1, 0.032), -0.2, "Magazine")
	for fltSide: float in [-1.0, 1.0]:
		_box(nodOut, matLine, Vector3(0.002, 0.008, 0.18), Vector3(fltSide * 0.022, 0.036, -0.06))
	_sights(nodOut, matDark, matLine, 0.084, 0.059, 0.02, -0.16, 0.059)


static func _arc(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matSteel, Vector3(0.056, 0.08, 0.3), Vector3(0.0, 0.022, -0.06)) # Receiver.
	for intI: int in range(4): # Coils.
		_box(nodOut, matDark, Vector3(0.07, 0.07, 0.02), Vector3(0.0, 0.03, -0.26 - float(intI) * 0.06))
	_box(nodOut, matLine, Vector3(0.03, 0.03, 0.26), Vector3(0.0, 0.03, -0.34)) # What glows between them.
	_box(nodOut, matDark, Vector3(0.044, 0.034, 0.24), Vector3(0.0, -0.025, -0.31)) # Under them, to hold it by.
	for fltSide: float in [-1.0, 1.0]: # Two prongs.
		_box(nodOut, matSteel, Vector3(0.012, 0.02, 0.14), Vector3(fltSide * 0.03, 0.03, -0.53))
		_box(nodOut, matLine, Vector3(0.002, 0.006, 0.22), Vector3(fltSide * 0.029, 0.04, -0.06))
	_grip(nodOut, matSteel, matDark, -0.05)
	_box(nodOut, matDark, Vector3(0.05, 0.09, 0.08), Vector3(0.0, -0.06, -0.12), 0.0, "Magazine") # A battery.
	_box(nodOut, matSteel, Vector3(0.04, 0.07, 0.17), Vector3(0.0, 0.01, 0.17)) # Stock.
	_sights(nodOut, matDark, matLine, 0.115, 0.062, 0.0, -0.44, 0.065)


static func _gas(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matSteel, Vector3(0.05, 0.06, 0.16), Vector3(0.0, 0.02, 0.0))
	_drum(nodOut, matSteel, matDark, matLine)
	_box(nodOut, matDark, Vector3(0.07, 0.07, 0.26), Vector3(0.0, 0.03, -0.34))
	_box(nodOut, matLine, Vector3(0.074, 0.074, 0.014), Vector3(0.0, 0.03, -0.45))
	_box(nodOut, matDark, Vector3(0.028, 0.12, 0.04), Vector3(0.0, -0.055, -0.275)) # Foregrip.
	_grip(nodOut, matSteel, matDark, -0.05)
	for fltSide: float in [-1.0, 1.0]: # A stock of two rods.
		_box(nodOut, matSteel, Vector3(0.006, 0.01, 0.17), Vector3(fltSide * 0.016, 0.03, 0.15))
	_box(nodOut, matDark, Vector3(0.04, 0.085, 0.012), Vector3(0.0, 0.01, 0.235))
	_sights(nodOut, matDark, matLine, 0.13, 0.05, 0.0, -0.42, 0.065)


## A rod with a bent handle, and a crystal between four claws. What would be its magazine is the ring at the handle, which never comes out.
static func _wand(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matDark, Vector3(0.028, 0.11, 0.04), Vector3(0.0, -0.05, 0.03), -0.3) # Handle.
	_box(nodOut, matSteel, Vector3(0.034, 0.016, 0.046), Vector3(0.0, -0.108, 0.048), -0.3)
	_box(nodOut, matSteel, Vector3(0.032, 0.036, 0.07), Vector3(0.0, 0.016, 0.0), 0.2)
	_box(nodOut, matDark, Vector3(0.022, 0.022, 0.32), Vector3(0.0, 0.028, -0.18)) # Rod.
	_box(nodOut, matLine, Vector3(0.03, 0.03, 0.012), Vector3(0.0, 0.028, -0.06), 0.0, "Magazine")
	for fltZ: float in [-0.16, -0.26]:
		_box(nodOut, matSteel, Vector3(0.03, 0.03, 0.014), Vector3(0.0, 0.028, fltZ))
	_box(nodOut, matLine, Vector3(0.026, 0.026, 0.09), Vector3(0.0, 0.03, -0.42)).rotation.z = PI * 0.25 # The crystal.
	_box(nodOut, matLine, Vector3(0.014, 0.014, 0.14), Vector3(0.0, 0.03, -0.42))
	for intI: int in range(4):
		var vc2At: Vector2 = Vector2.from_angle(PI * (0.25 + 0.5 * float(intI))) * 0.03
		_box(nodOut, matSteel, Vector3(0.008, 0.008, 0.1), Vector3(vc2At.x, 0.03 + vc2At.y, -0.39))


## The string of a crossbow, from lying straight between the ends of the bow (0) to back at the catch (1).
static func draw_string(nodModel: Node3D, fltDrawn: float) -> void:
	for fltSide: float in [-1.0, 1.0]:
		var nodHalf: Node3D = nodModel.get_node_or_null("StringLeft" if fltSide < 0.0 else "StringRight") as Node3D
		if nodHalf == null:
			return
		var vc3End: Vector3 = Vector3(fltSide * VC2_STRING.x, VC2_STRING.y, VC2_STRING_Z.x)
		var vc3Mid: Vector3 = Vector3(0.0, VC2_STRING.y, lerpf(VC2_STRING_Z.x, VC2_STRING_Z.y, fltDrawn))
		var vc3Half: Vector3 = vc3End - vc3Mid
		nodHalf.transform = Transform3D(Basis(Vector3.UP, atan2(-vc3Half.z, vc3Half.x)).scaled_local(Vector3(vc3Half.length(), 1.0, 1.0)), (vc3End + vc3Mid) * 0.5)


## The grip, leaning back into the hand, with the trigger before it. fltHigh: its middle.
static func _grip(nodOut: Node3D, matSteel: Material, matDark: Material, fltHigh: float) -> void:
	_box(nodOut, matDark, Vector3(0.028, 0.1, 0.04), Vector3(0.0, fltHigh, 0.03), -0.3)
	_trigger(nodOut, matSteel, matDark, fltHigh + 0.037)


## fltHigh: the underside of the gun there.
static func _trigger(nodOut: Node3D, matSteel: Material, matDark: Material, fltHigh: float) -> void:
	_box(nodOut, matSteel, Vector3(0.005, 0.024, 0.006), Vector3(0.0, fltHigh - 0.012, -0.018), 0.2)
	_box(nodOut, matDark, Vector3(0.008, 0.004, 0.058), Vector3(0.0, fltHigh - 0.034, -0.025))
	_box(nodOut, matDark, Vector3(0.008, 0.034, 0.004), Vector3(0.0, fltHigh - 0.017, -0.053))


## fltHigh: the line of sight; fltOn and fltFrontOn: what the rear sight and the front one stand on; fltRear and fltFront: where.
static func _sights(nodOut: Node3D, matDark: Material, matLine: Material, fltHigh: float, fltOn: float, fltRear: float, fltFront: float, fltFrontOn: float) -> void:
	for fltSide: float in [-1.0, 1.0]:
		_box(nodOut, matDark, Vector3(0.004, fltHigh + 0.007 - fltOn, 0.008), Vector3(fltSide * 0.012, (fltHigh + 0.007 + fltOn) * 0.5, fltRear))
	_box(nodOut, matDark, Vector3(0.028, 0.012, 0.008), Vector3(0.0, fltOn + 0.006, fltRear))
	_box(nodOut, matDark, Vector3(0.003, fltHigh - 0.004 - fltFrontOn, 0.006), Vector3(0.0, (fltHigh - 0.004 + fltFrontOn) * 0.5, fltFront))
	_box(nodOut, matLine, Vector3(0.004, 0.004, 0.006), Vector3(0.0, fltHigh - 0.002, fltFront)) # Its bright tip.


static func _box(nodIn: Node3D, matLook: Material, vc3Size: Vector3, vc3At: Vector3, fltLean: float = 0.0, strPart: String = "") -> MeshInstance3D:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	mshBox.material = matLook
	var nodBox: MeshInstance3D = MeshInstance3D.new()
	nodBox.mesh = mshBox
	if strPart != "":
		nodBox.name = strPart # PersonAnimator takes it out to reload.
	nodBox.position = vc3At
	nodBox.rotation.x = fltLean
	nodBox.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodIn.add_child(nodBox)
	return nodBox


static func _glowing(colLook: Color) -> StandardMaterial3D:
	var matOut: StandardMaterial3D = _metal(colLook, 0.4)
	matOut.emission_enabled = true
	matOut.emission = colLook
	matOut.emission_energy_multiplier = 2.0
	return matOut


static func _metal(colLook: Color, fltRough: float) -> StandardMaterial3D:
	var matOut: StandardMaterial3D = StandardMaterial3D.new()
	matOut.albedo_color = colLook
	matOut.metallic = 0.5
	matOut.roughness = fltRough
	return matOut
