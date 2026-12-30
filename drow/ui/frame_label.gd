class_name FrameLabel
extends Label
## F3: how fast the game runs here, and where you are. The slowest frame matters as much as the usual one: that is what a stutter feels like.

const FLT_EVERY: float = 0.5

var nodOrigin: CityOrigin
var nodStreamer: CityStreamer
var nodCamera: Camera3D
var intSeed: int = 0
var fltWait: float = 0.0
var intFrames: int = 0
var fltSlowest: float = 0.0
var fltTook: float = 0.0


func setup(nodNewOrigin: CityOrigin, nodNewStreamer: CityStreamer, nodNewCamera: Camera3D, intNewSeed: int) -> void:
	nodOrigin = nodNewOrigin
	nodStreamer = nodNewStreamer
	nodCamera = nodNewCamera
	intSeed = intNewSeed
	position = Vector2(16, 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_size_override("font_size", 15)
	add_theme_color_override("font_color", Ui.COL_TEXT)
	# Dark behind it: the windows glow white.
	add_theme_stylebox_override("normal", Ui.box(Color(0.0, 0.0, 0.0, 0.75), Color.TRANSPARENT, 0, 8.0))
	hide()


func _process(fltDelta: float) -> void:
	intFrames += 1
	fltTook += fltDelta
	fltSlowest = maxf(fltSlowest, fltDelta)
	fltWait -= fltDelta
	if fltWait > 0.0:
		return
	var vc3At: Vector3 = nodCamera.global_position
	text = "%.0f frames a second   ·   usual frame %.1f ms   ·   slowest %.1f ms\n%d draw calls   ·   %.1f million triangles   ·   %.0f MB of graphics memory\nDistricts %d built, %d being made   ·   seed %d   ·   x %.0f  z %.0f" % [
		float(intFrames) / maxf(fltTook, 0.001), fltTook * 1000.0 / float(intFrames), fltSlowest * 1000.0,
		roundi(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000000.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		nodStreamer.loaded_count(), nodStreamer.pending_count(), intSeed, nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z)]
	fltWait = FLT_EVERY
	intFrames = 0
	fltTook = 0.0
	fltSlowest = 0.0
