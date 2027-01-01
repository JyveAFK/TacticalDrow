class_name RifleModel
extends RefCounted
## The placeholder guns, built from boxes: dark steel with violet lines, as the dark elves' buildings. The grip is at the origin and they point along -z.
## hold_of() says where the hands and the eye go on each, in your hands and in the team's.

const COL_STEEL: Color = Color(0.13, 0.12, 0.16)
const COL_DARK: Color = Color(0.05, 0.045, 0.065)
const COL_LINE: Color = Color(0.55, 0.15, 1.0)
## The healer's, the arc gun's and the gas launcher's own.
const COL_HEAL: Color = Color(0.2, 1.0, 0.45)
const COL_ARC: Color = Color(0.3, 0.7, 1.0)
const COL_GAS: Color = Color(0.95, 0.6, 0.2)
## The render layer it is on, for the muzzle flash to leave it out.
const INT_RENDER_LAYER: int = 1 << 2


## How a gun is held, in its own space.
class Hold:
	extends RefCounted
	## The left wrist while it shoots, which way the fingers go and the palm faces; and the wrist with the magazine in the hand.
	var vc3Fore: Vector3 = PersonAnimator.VC3_FORE
	var vc3ForeAlong: Vector3 = Vector3(0.45, 0.25, -0.85)
	var vc3ForeFaces: Vector3 = Vector3(0.35, 0.9, 0.2)
	var vc3AtMagazine: Vector3 = PersonAnimator.VC3_AT_MAGAZINE
	## Where the barrel ends, and how high over the grip the line of sight is, metres.
	var fltMuzzle: float = 0.62
	var fltBarrel: float = 0.028
	var fltSight: float = 0.108
	## Where you carry it, and how far from the eye it is while you aim.
	var vc3Hip: Vector3 = Vector3(0.17, -0.17, -0.42)
	var fltAimed: float = 0.34


static func hold_of(enmLook: RifleSettings.Look) -> Hold:
	var objOut: Hold = Hold.new()
	match enmLook:
		RifleSettings.Look.PISTOL: # Both hands round the grip.
			objOut.vc3Fore = Vector3(-0.05, -0.085, 0.085)
			objOut.vc3ForeAlong = Vector3(0.35, 0.3, -0.9)
			objOut.vc3ForeFaces = Vector3(0.95, 0.1, 0.3)
			objOut.vc3AtMagazine = Vector3(-0.03, -0.2, 0.07)
			objOut.fltMuzzle = 0.33
			objOut.fltBarrel = 0.03
			objOut.fltSight = 0.06
			objOut.vc3Hip = Vector3(0.13, -0.16, -0.48)
			objOut.fltAimed = 0.5
		RifleSettings.Look.SMG:
			objOut.vc3Fore = Vector3(-0.03, -0.04, -0.15)
			objOut.vc3AtMagazine = Vector3(-0.045, -0.24, -0.07)
			objOut.fltMuzzle = 0.34
			objOut.fltSight = 0.092
			objOut.vc3Hip = Vector3(0.16, -0.16, -0.42)
		RifleSettings.Look.SHOTGUN:
			objOut.vc3Fore = Vector3(-0.03, -0.062, -0.23)
			objOut.vc3AtMagazine = Vector3(-0.04, -0.09, -0.03)
			objOut.fltMuzzle = 0.66
			objOut.fltBarrel = 0.04
			objOut.fltSight = 0.078
		RifleSettings.Look.MACHINE_GUN:
			objOut.vc3Fore = Vector3(-0.035, -0.05, -0.32)
			objOut.vc3AtMagazine = Vector3(-0.06, -0.25, -0.09)
			objOut.fltMuzzle = 0.76
			objOut.fltBarrel = 0.035
			objOut.fltSight = 0.125
			objOut.vc3Hip = Vector3(0.18, -0.2, -0.38)
		RifleSettings.Look.MINIGUN: # The left hand on a handle on top, the barrels low.
			objOut.vc3Fore = Vector3(-0.035, 0.0, -0.2)
			objOut.vc3AtMagazine = Vector3(-0.1, -0.2, -0.1)
			objOut.fltMuzzle = 0.78
			objOut.fltBarrel = -0.085
			objOut.fltSight = 0.1
			objOut.vc3Hip = Vector3(0.19, -0.19, -0.36)
			objOut.fltAimed = 0.36
		RifleSettings.Look.LAUNCHER:
			objOut.vc3Fore = Vector3(-0.035, -0.055, -0.27)
			objOut.vc3AtMagazine = Vector3(-0.09, -0.06, -0.08)
			objOut.fltMuzzle = 0.53
			objOut.fltBarrel = 0.03
			objOut.fltSight = 0.13
			objOut.vc3Hip = Vector3(0.18, -0.19, -0.4)
		RifleSettings.Look.BURST:
			objOut.fltMuzzle = 0.68
			objOut.fltBarrel = 0.03
			objOut.fltSight = 0.112
		RifleSettings.Look.CROSSBOW:
			objOut.vc3Fore = Vector3(-0.03, -0.05, -0.2)
			objOut.vc3AtMagazine = Vector3(-0.04, 0.0, -0.1)
			objOut.fltMuzzle = 0.5
			objOut.fltBarrel = 0.045
			objOut.fltSight = 0.11
		RifleSettings.Look.COMPACT:
			objOut.vc3Fore = Vector3(-0.03, -0.04, -0.1)
			objOut.vc3AtMagazine = Vector3(-0.03, -0.2, 0.06)
			objOut.fltMuzzle = 0.25
			objOut.fltBarrel = 0.03
			objOut.fltSight = 0.084
			objOut.vc3Hip = Vector3(0.15, -0.16, -0.44)
			objOut.fltAimed = 0.42
		RifleSettings.Look.ARC:
			objOut.vc3Fore = Vector3(-0.035, -0.05, -0.22)
			objOut.vc3AtMagazine = Vector3(-0.06, -0.16, -0.1)
			objOut.fltMuzzle = 0.6
			objOut.fltBarrel = 0.03
			objOut.fltSight = 0.115
		RifleSettings.Look.GAS:
			objOut.vc3Fore = Vector3(-0.035, -0.055, -0.25)
			objOut.vc3AtMagazine = Vector3(-0.09, -0.12, -0.08)
			objOut.fltMuzzle = 0.49
			objOut.fltBarrel = 0.03
			objOut.fltSight = 0.13
			objOut.vc3Hip = Vector3(0.18, -0.19, -0.4)
	return objOut


## intLayers: the render layers it is on. What is called Magazine comes out to reload, Pump goes back and forth after a shot, and Barrels turn (Rifle, OwnArms).
static func make(intLayers: int = INT_RENDER_LAYER, enmLook: RifleSettings.Look = RifleSettings.Look.RIFLE) -> Node3D:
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
	_box(nodOut, matDark, Vector3(0.036, 0.1, 0.045), Vector3(0.0, -0.05, 0.03), 0.3) # Grip.
	_box(nodOut, matDark, Vector3(0.032, 0.14, 0.06), Vector3(0.0, -0.075, -0.12), -0.18, "Magazine")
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
	_box(nodOut, matDark, Vector3(0.03, 0.105, 0.046), Vector3(0.0, -0.045, 0.022), 0.25) # Grip.
	_box(nodOut, matSteel, Vector3(0.022, 0.1, 0.032), Vector3(0.0, -0.053, 0.024), 0.25, "Magazine")
	_box(nodOut, matDark, Vector3(0.008, 0.004, 0.05), Vector3(0.0, -0.032, -0.03)) # Trigger guard.
	for fltSide: float in [-1.0, 1.0]:
		_box(nodOut, matLine, Vector3(0.002, 0.004, 0.14), Vector3(fltSide * 0.0145, 0.03, -0.055))
		_box(nodOut, matLine, Vector3(0.002, 0.003, 0.012), Vector3(fltSide * 0.0175, 0.03, -0.3))
	_sights(nodOut, matDark, matLine, 0.06, 0.046, 0.03, -0.14, 0.01)


static func _smg(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matSteel, Vector3(0.046, 0.068, 0.26), Vector3(0.0, 0.025, -0.06)) # Receiver.
	_box(nodOut, matDark, Vector3(0.04, 0.042, 0.12), Vector3(0.0, 0.028, -0.245)) # Fore-end.
	_box(nodOut, matDark, Vector3(0.024, 0.024, 0.04), Vector3(0.0, 0.028, -0.32)) # Muzzle.
	_box(nodOut, matDark, Vector3(0.034, 0.1, 0.042), Vector3(0.0, -0.05, 0.03), 0.3) # Grip.
	_box(nodOut, matDark, Vector3(0.026, 0.2, 0.038), Vector3(0.0, -0.1, -0.125), -0.08, "Magazine")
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
	_box(nodOut, matDark, Vector3(0.036, 0.1, 0.045), Vector3(0.0, -0.05, 0.03), 0.3) # Grip.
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
	_box(nodOut, matDark, Vector3(0.036, 0.1, 0.045), Vector3(0.0, -0.06, 0.03), 0.3) # Grip.
	_box(nodOut, matDark, Vector3(0.1, 0.13, 0.13), Vector3(-0.01, -0.092, -0.15), 0.0, "Magazine") # A box with the belt in it.
	_box(nodOut, matSteel, Vector3(0.048, 0.09, 0.2), Vector3(0.0, 0.005, 0.19)) # Stock.
	for fltSide: float in [-1.0, 1.0]:
		_box(nodOut, matLine, Vector3(0.002, 0.007, 0.3), Vector3(fltSide * 0.0335, 0.045, -0.1))
		_box(nodOut, matSteel, Vector3(0.01, 0.01, 0.2), Vector3(fltSide * 0.018, -0.005, -0.53)) # The bipod, folded.
	_sights(nodOut, matDark, matLine, 0.125, 0.095, 0.0, -0.49, 0.06)


static func _minigun(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matSteel, Vector3(0.13, 0.14, 0.26), Vector3(0.0, -0.075, -0.16)) # Motor.
	_box(nodOut, matDark, Vector3(0.1, 0.1, 0.08), Vector3(0.0, -0.085, -0.33))
	_box(nodOut, matDark, Vector3(0.03, 0.03, 0.26), Vector3(0.0, 0.045, -0.19)) # The handle on top.
	for fltZ: float in [-0.07, -0.3]:
		_box(nodOut, matDark, Vector3(0.03, 0.06, 0.03), Vector3(0.0, 0.015, fltZ))
	_box(nodOut, matDark, Vector3(0.036, 0.1, 0.045), Vector3(0.0, -0.05, 0.03), 0.3) # Grip.
	_box(nodOut, matSteel, Vector3(0.05, 0.05, 0.1), Vector3(0.0, 0.01, 0.0))
	_box(nodOut, matDark, Vector3(0.11, 0.17, 0.17), Vector3(-0.1, -0.15, -0.13), 0.0, "Magazine") # A drum of rounds at its side.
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
	_drum(nodOut, matDark, matLine)
	_box(nodOut, matSteel, Vector3(0.062, 0.062, 0.3), Vector3(0.0, 0.03, -0.36)) # A barrel as wide as what it fires.
	_box(nodOut, matDark, Vector3(0.076, 0.076, 0.03), Vector3(0.0, 0.03, -0.51))
	_box(nodOut, matDark, Vector3(0.036, 0.09, 0.04), Vector3(0.0, -0.045, -0.3), 0.1) # Foregrip.
	_box(nodOut, matDark, Vector3(0.036, 0.1, 0.045), Vector3(0.0, -0.05, 0.03), 0.3) # Grip.
	_box(nodOut, matSteel, Vector3(0.04, 0.08, 0.18), Vector3(0.0, 0.005, 0.17)) # Stock.
	_sights(nodOut, matDark, matLine, 0.13, 0.05, 0.0, -0.48, 0.062)


## The round drum of both launchers: it comes out to load.
static func _drum(nodOut: Node3D, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matDark, Vector3(0.13, 0.13, 0.12), Vector3(0.0, 0.015, -0.14), 0.0, "Magazine")
	for fltSide: float in [-1.0, 1.0]:
		_box(nodOut, matLine, Vector3(0.002, 0.03, 0.03), Vector3(fltSide * 0.067, 0.015, -0.14))


static func _burst(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matSteel, Vector3(0.044, 0.07, 0.42), Vector3(0.0, 0.025, -0.02)) # Receiver and stock in one: the magazine is behind the grip's guard.
	_box(nodOut, matDark, Vector3(0.04, 0.045, 0.2), Vector3(0.0, 0.028, -0.32))
	_box(nodOut, matDark, Vector3(0.04, 0.04, 0.26), Vector3(0.0, 0.03, -0.55)) # Silencer.
	_box(nodOut, matDark, Vector3(0.036, 0.1, 0.045), Vector3(0.0, -0.05, 0.03), 0.3) # Grip.
	_box(nodOut, matDark, Vector3(0.028, 0.13, 0.055), Vector3(0.0, -0.07, -0.12), -0.18, "Magazine")
	_box(nodOut, matDark, Vector3(0.018, 0.012, 0.34), Vector3(0.0, 0.066, -0.12)) # Rail.
	for fltSide: float in [-1.0, 1.0]:
		_box(nodOut, matLine, Vector3(0.002, 0.004, 0.36), Vector3(fltSide * 0.0225, 0.04, -0.02))
	_sights(nodOut, matDark, matLine, 0.112, 0.072, 0.0, -0.4, 0.05)


static func _crossbow(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matDark, Vector3(0.04, 0.045, 0.48), Vector3(0.0, 0.015, -0.2)) # The rail.
	_box(nodOut, matSteel, Vector3(0.05, 0.06, 0.16), Vector3(0.0, 0.01, 0.02))
	_box(nodOut, matDark, Vector3(0.036, 0.1, 0.045), Vector3(0.0, -0.05, 0.03), 0.3) # Grip.
	_box(nodOut, matSteel, Vector3(0.04, 0.07, 0.17), Vector3(0.0, 0.0, 0.17)) # Stock.
	for fltSide: float in [-1.0, 1.0]: # The limbs, and the string back to the catch.
		_box(nodOut, matSteel, Vector3(0.2, 0.022, 0.03), Vector3(fltSide * 0.1, 0.03, -0.4)).rotation.y = fltSide * -0.4
		_box(nodOut, matLine, Vector3(0.245, 0.004, 0.004), Vector3(fltSide * 0.095, 0.045, -0.215)).rotation.y = fltSide * 0.67
	_box(nodOut, matLine, Vector3(0.008, 0.008, 0.42), Vector3(0.0, 0.045, -0.28), 0.0, "Magazine") # The bolt.
	_sights(nodOut, matDark, matLine, 0.11, 0.04, 0.0, -0.42, 0.038)


static func _compact(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matSteel, Vector3(0.042, 0.062, 0.24), Vector3(0.0, 0.028, -0.06)) # Receiver.
	_box(nodOut, matDark, Vector3(0.024, 0.024, 0.07), Vector3(0.0, 0.03, -0.21)) # Muzzle.
	_box(nodOut, matDark, Vector3(0.036, 0.11, 0.05), Vector3(0.0, -0.045, 0.02), 0.2) # Grip, with the magazine in it.
	_box(nodOut, matDark, Vector3(0.024, 0.18, 0.034), Vector3(0.0, -0.1, 0.03), 0.2, "Magazine")
	for fltSide: float in [-1.0, 1.0]:
		_box(nodOut, matLine, Vector3(0.002, 0.008, 0.18), Vector3(fltSide * 0.022, 0.036, -0.06))
	_sights(nodOut, matDark, matLine, 0.084, 0.059, 0.02, -0.16, 0.059)


static func _arc(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matSteel, Vector3(0.056, 0.08, 0.3), Vector3(0.0, 0.022, -0.06)) # Receiver.
	for intI: int in range(4): # Coils.
		_box(nodOut, matDark, Vector3(0.07, 0.07, 0.02), Vector3(0.0, 0.03, -0.26 - float(intI) * 0.06))
	_box(nodOut, matLine, Vector3(0.03, 0.03, 0.26), Vector3(0.0, 0.03, -0.34)) # What glows between them.
	for fltSide: float in [-1.0, 1.0]: # Two prongs.
		_box(nodOut, matSteel, Vector3(0.012, 0.02, 0.14), Vector3(fltSide * 0.03, 0.03, -0.53))
		_box(nodOut, matLine, Vector3(0.002, 0.006, 0.22), Vector3(fltSide * 0.029, 0.04, -0.06))
	_box(nodOut, matDark, Vector3(0.036, 0.1, 0.045), Vector3(0.0, -0.05, 0.03), 0.3) # Grip.
	_box(nodOut, matDark, Vector3(0.05, 0.09, 0.08), Vector3(0.0, -0.06, -0.12), 0.0, "Magazine") # A battery.
	_box(nodOut, matSteel, Vector3(0.04, 0.07, 0.17), Vector3(0.0, 0.01, 0.17)) # Stock.
	_sights(nodOut, matDark, matLine, 0.115, 0.062, 0.0, -0.44, 0.065)


static func _gas(nodOut: Node3D, matSteel: Material, matDark: Material, matLine: Material) -> void:
	_box(nodOut, matSteel, Vector3(0.05, 0.06, 0.16), Vector3(0.0, 0.02, 0.0))
	_drum(nodOut, matDark, matLine)
	_box(nodOut, matDark, Vector3(0.07, 0.07, 0.26), Vector3(0.0, 0.03, -0.34))
	_box(nodOut, matLine, Vector3(0.074, 0.074, 0.014), Vector3(0.0, 0.03, -0.45))
	_box(nodOut, matDark, Vector3(0.036, 0.09, 0.04), Vector3(0.0, -0.045, -0.28), 0.1) # Foregrip.
	_box(nodOut, matDark, Vector3(0.036, 0.1, 0.045), Vector3(0.0, -0.05, 0.03), 0.3) # Grip.
	for fltSide: float in [-1.0, 1.0]: # A stock of two rods.
		_box(nodOut, matSteel, Vector3(0.006, 0.01, 0.17), Vector3(fltSide * 0.016, 0.03, 0.15))
	_box(nodOut, matDark, Vector3(0.04, 0.085, 0.012), Vector3(0.0, 0.01, 0.235))
	_sights(nodOut, matDark, matLine, 0.13, 0.05, 0.0, -0.42, 0.065)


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
