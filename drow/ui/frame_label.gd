class_name FrameLabel
extends Label
## F3: how fast the game runs here, and where you are. The slowest frame matters as much as the usual one: that is what a stutter feels like.
## F3 again: a fuller page, from the recorder's numbers (DrowLag): the graphics card against the processor, what the processor does, and what is drawn. Only while that runs.

enum Page { OFF, SHORT, FULL }
const FLT_EVERY: float = 0.5

var nodOrigin: CityOrigin
var nodStreamer: CityStreamer
var nodCamera: Camera3D
var intSeed: int = 0
var nodLag: DrowLag
var enmPage: Page = Page.OFF
var fltWait: float = 0.0
var intFrames: int = 0
var fltSlowest: float = 0.0
var fltTook: float = 0.0


func setup(nodNewOrigin: CityOrigin, nodNewStreamer: CityStreamer, nodNewCamera: Camera3D, intNewSeed: int, nodNewLag: DrowLag) -> void:
	nodOrigin = nodNewOrigin
	nodStreamer = nodNewStreamer
	nodCamera = nodNewCamera
	intSeed = intNewSeed
	nodLag = nodNewLag
	position = Vector2(16, 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_size_override("font_size", 15)
	add_theme_color_override("font_color", Ui.COL_TEXT)
	# Dark behind it: the windows glow white.
	add_theme_stylebox_override("normal", Ui.box(Color(0.0, 0.0, 0.0, 0.75), Color.TRANSPARENT, 0, 8.0))
	hide()


func next_page() -> void:
	enmPage = ((int(enmPage) + 1) % Page.size()) as Page
	if enmPage == Page.FULL and nodLag.nodRecorder == null:
		enmPage = Page.OFF
	visible = enmPage != Page.OFF
	position.y = 60.0 if enmPage == Page.FULL else 12.0 # It is wide: under what the mission says.
	fltWait = 0.0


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
	if enmPage == Page.FULL and nodLag.nodRecorder != null:
		text += _full()
	reset_size()
	fltWait = FLT_EVERY
	intFrames = 0
	fltTook = 0.0
	fltSlowest = 0.0


func _full() -> String:
	var pckTook: PackedFloat32Array = nodLag.nodRecorder.means(FLT_EVERY)
	var fltCard: float = pckTook[LagRecorder.Col.GPU]
	var fltNodes: float = pckTook[LagRecorder.Col.SCRIPTS] + pckTook[LagRecorder.Col.PHYSICS]
	var fltDrawing: float = pckTook[LagRecorder.Col.DRAW_CPU]
	var fltEngine: float = pckTook[LagRecorder.Col.ENGINE]
	var fltRest: float = pckTook[LagRecorder.Col.REST]
	var fltProcessor: float = fltNodes + fltDrawing + fltEngine + fltRest
	var fltGuards: float = pckTook[LagRecorder.INT_FIXED + DrowLag.intGuards]
	var fltTeam: float = pckTook[LagRecorder.INT_FIXED + DrowLag.intTeam]
	var fltPeople: float = pckTook[LagRecorder.INT_FIXED + DrowLag.intPeople]
	var fltMusic: float = pckTook[LagRecorder.INT_FIXED + DrowLag.intMusic]
	var pckOut: PackedStringArray = PackedStringArray(["", "",
		"Graphics card %s   ·   game (processor) %.1f ms   ·   slower: %s" % ["%.1f ms" % fltCard if fltCard > 0.0 else "not known", fltProcessor,
			"the graphics card" if fltCard > fltProcessor else "the game"],
		"The game's part: guards %.1f   ·   team %.1f   ·   moving people's bones %.1f   ·   music %.1f   ·   other scripts %.1f" % [fltGuards, fltTeam, fltPeople, fltMusic,
			maxf(fltNodes - fltGuards - fltTeam - fltPeople - fltMusic, 0.0)],
		"   physics engine %.1f   ·   drawing %.1f   ·   the rest %.1f   ·   looking for cover (in guards and team) %.1f" % [fltEngine, fltDrawing, fltRest, pckTook[LagRecorder.INT_FIXED + DrowLag.intCover]],
		"Draw calls: %.0f for the picture   ·   %.0f for shadows" % [pckTook[LagRecorder.Col.SEEN], pckTook[LagRecorder.Col.SHADOWS]]])
	var pckSeen: PackedStringArray = PackedStringArray()
	for strWhose: String in nodLag.objInView.dicSeen:
		if nodLag.objInView.dicSeen[strWhose] > 0:
			pckSeen.append("%s %d" % [strWhose, nodLag.objInView.dicSeen[strWhose]])
	pckOut.append("Pieces in view: " + "   ·   ".join(pckSeen))
	if nodLag.nodWorld.nodMission != null:
		var vc4Guards: Vector4i = nodLag.count_guards()
		pckOut.append("Guards up: %d on your floor, %d of them know of you   ·   %d on other floors" % [vc4Guards.x, vc4Guards.y, vc4Guards.z])
	pckOut.append("F2 saves the last half minute for finding lag")
	return "\n".join(pckOut)
