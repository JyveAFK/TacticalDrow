class_name ArcBolt
extends MeshInstance3D
## A jagged line of light from one spot to another: the arc gun's spark, which is gone at once, or a beam that is drawn anew each frame (draw_to).

const FLT_LASTS: float = 0.16
const FLT_STEP: float = 0.7
const INT_MOST: int = 40

var fltLeft: float = 0.0
var mshLine: ImmediateMesh = ImmediateMesh.new()
var matLine: StandardMaterial3D = StandardMaterial3D.new()


func _init() -> void:
	mesh = mshLine
	matLine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matLine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matLine.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	matLine.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = matLine
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	visible = false


func go(vc3From: Vector3, vc3To: Vector3, colBolt: Color) -> void:
	draw_to(vc3From, vc3To, colBolt, 0.16, 0.02)
	fltLeft = FLT_LASTS


## fltJag: how far off the straight line it goes, metres; fltThick: how thick it is.
func draw_to(vc3From: Vector3, vc3To: Vector3, colBolt: Color, fltJag: float, fltThick: float) -> void:
	matLine.albedo_color = Color(colBolt * 3.0, 1.0)
	global_transform = Transform3D(Basis.IDENTITY, vc3From)
	var vc3Off: Vector3 = vc3To - vc3From
	visible = vc3Off.length() > 0.05
	mshLine.clear_surfaces()
	if not visible:
		return
	var vc3Side: Vector3 = vc3Off.cross(Vector3.UP if absf(vc3Off.normalized().y) < 0.95 else Vector3.RIGHT).normalized()
	var vc3Over: Vector3 = vc3Side.cross(vc3Off).normalized()
	var intSteps: int = clampi(ceili(vc3Off.length() / FLT_STEP), 2, INT_MOST)
	var pckAt: PackedVector3Array = PackedVector3Array([Vector3.ZERO])
	for intI: int in range(1, intSteps):
		pckAt.append(vc3Off * (float(intI) / float(intSteps)) + (vc3Side * randf_range(-1.0, 1.0) + vc3Over * randf_range(-1.0, 1.0)) * fltJag)
	pckAt.append(vc3Off)
	# Two bands across each other, so that it has some width from everywhere.
	for vc3Wide: Vector3 in [vc3Side * fltThick, vc3Over * fltThick] as Array[Vector3]:
		mshLine.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for vc3At: Vector3 in pckAt:
			mshLine.surface_add_vertex(vc3At - vc3Wide)
			mshLine.surface_add_vertex(vc3At + vc3Wide)
		mshLine.surface_end()


func _process(fltDelta: float) -> void:
	if fltLeft <= 0.0:
		return
	fltLeft -= fltDelta
	matLine.albedo_color.a = clampf(fltLeft / FLT_LASTS, 0.0, 1.0)
	visible = fltLeft > 0.0
