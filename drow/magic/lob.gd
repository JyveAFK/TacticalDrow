class_name Lob
extends MeshInstance3D
## A glowing lump that flies from a hand to a spot that is known already, and then says so: sticky foam, a snare, a disease on its way. Used again (Spells).

const FLT_SPEED: float = 20.0
const FLT_LEAST: float = 0.15
## It flies this much of the way over a straight line, in the middle.
const FLT_ARC: float = 0.05

var vc3From: Vector3 = Vector3.ZERO
var vc3To: Vector3 = Vector3.ZERO
var fltThrough: float = 1.0
var fltLong: float = 1.0
var cbLands: Callable
var matLump: StandardMaterial3D = StandardMaterial3D.new()


func _init() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	matLump.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mshLump: SphereMesh = SphereMesh.new()
	mshLump.radius = 0.09
	mshLump.height = 0.18
	mshLump.radial_segments = 10
	mshLump.rings = 5
	mshLump.material = matLump
	mesh = mshLump
	visible = false


func is_idle() -> bool:
	return not visible


## cbNewLands: func() -> bool, in the tick it gets there, and again each tick until it is true.
func go(vc3NewFrom: Vector3, vc3NewTo: Vector3, colLump: Color, cbNewLands: Callable) -> void:
	vc3From = vc3NewFrom
	vc3To = vc3NewTo
	cbLands = cbNewLands
	fltThrough = 0.0
	fltLong = maxf(vc3From.distance_to(vc3To) / FLT_SPEED, FLT_LEAST)
	matLump.albedo_color = colLump * 1.8
	global_position = vc3From
	show()


func clear() -> void:
	hide()


func shift(vc3Offset: Vector3) -> void:
	vc3From -= vc3Offset
	vc3To -= vc3Offset
	global_position -= vc3Offset


func _physics_process(fltDelta: float) -> void:
	if not visible:
		return
	fltThrough = minf(fltThrough + fltDelta / fltLong, 1.0)
	global_position = vc3From.lerp(vc3To, fltThrough) + Vector3.UP * sin(PI * fltThrough) * vc3From.distance_to(vc3To) * FLT_ARC
	if fltThrough >= 1.0 and bool(cbLands.call()):
		hide()
