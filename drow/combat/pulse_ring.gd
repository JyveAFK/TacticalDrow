class_name PulseRing
extends MeshInstance3D
## A ring of light that runs out over the floor from somebody and is gone: a healing wave or pulse, a shockwave.

const FLT_SECONDS: float = 0.5

var fltGone: float = 1.0
var fltReach: float = 1.0
var matRing: StandardMaterial3D = StandardMaterial3D.new()


func _init() -> void:
	matRing.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matRing.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matRing.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var mshRing: TorusMesh = TorusMesh.new()
	mshRing.inner_radius = 0.93
	mshRing.outer_radius = 1.0
	mshRing.rings = 48
	mshRing.ring_segments = 6
	mshRing.material = matRing
	mesh = mshRing
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	visible = false


## From the feet at vc3At, as far as fltFar metres.
func send(vc3At: Vector3, fltFar: float, colRing: Color) -> void:
	fltGone = 0.0
	fltReach = fltFar
	matRing.albedo_color = colRing * 1.5
	global_position = vc3At + Vector3.UP * 0.25
	scale = Vector3.ONE * 0.1
	show()


func _process(fltDelta: float) -> void:
	if not visible:
		return
	fltGone += fltDelta / FLT_SECONDS
	visible = fltGone < 1.0
	scale = Vector3(fltGone * fltReach, 1.0 + fltGone * 2.0, fltGone * fltReach) + Vector3(0.1, 0.0, 0.1)
	matRing.albedo_color.a = 1.0 - clampf(fltGone, 0.0, 1.0)
