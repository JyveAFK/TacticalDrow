class_name LagRecorder
extends Node
## Always remembers the last half minute of how long everything took, and saves it to a text file when the game gets slow, when one frame takes very
## long, or when you press a key. Knows nothing of the game it is in; how to use it is in README.md beside it.
##
## Each frame: how long it took, the graphics card's share, the scripts', the physics' and the drawing's, and how much was drawn. Four times a second:
## memory, nodes, and what the game says of itself (cbGame). And what the game tells with note(). It all goes into memory set aside at the
## start; nothing is written until a recording is saved, and that is done on another thread.

signal saved(strPath: String, strWhy: String)

## What is kept of each frame, in this order, after which come the game's own clocks. Milliseconds, but for the counts.
enum Col { FRAME, GPU, DRAW, DRAW_CPU, SCRIPTS, PHYSICS, ENGINE, REST, GAP, TICKS, SEEN, SHADOWS, TRIANGLES }
const ARR_COLS: Array[String] = ["frame", "gpu", "draw", "draw_cpu", "scripts", "physics", "engine", "rest", "gap", "ticks", "seen", "shadows", "triangles_k"]
const INT_FIXED: int = 13
const INT_MAX_CLOCKS: int = 8
const INT_COLS: int = INT_FIXED + INT_MAX_CLOCKS
const STR_FOLDER: String = "user://lag_recordings"
const STR_ACTION: String = "lag_recorder_save"
## Room for this many frames a second. Faster than that it remembers less than fltRemembers.
const INT_MOST_FPS: int = 240
const FLT_STATE_EVERY: float = 0.25
## The frame rate is looked at over this long, twice in a row, seconds.
const FLT_WINDOW: float = 0.5
const FLT_TOLD: float = 4.0

## How long it remembers, seconds. Set it before the node is in the tree.
@export var fltRemembers: float = 30.0
## Saves by itself. The key works either way.
@export var bolAuto: bool = true
## Under this many frames a second it is slow; over fltFastFps it is fast again.
@export var fltSlowFps: float = 45.0
@export var fltFastFps: float = 50.0
## Slow for this long, it saves, and once more when it is fast again. Slow for less: one recording, once it is over. Seconds.
@export var fltSlowSaves: float = 20.0
## It waits this long after it is fast again, or after a long frame, so that what came after is in it too.
@export var fltAfter: float = 3.0
## One frame longer than this is a stutter, milliseconds.
@export var fltStutterMs: float = 100.0
## Seconds from one recording of its own to the next: for slow, and for a stutter.
@export var fltSlowAgain: float = 30.0
@export var fltStutterAgain: float = 60.0
## So many of those it saved by itself are kept; those from the key always are.
@export var intKeeps: int = 20
## The key, if the project has no action "lag_recorder_save" yet.
@export var intKey: Key = KEY_F2
## Says on the screen that it has saved one.
@export var bolTells: bool = true

## What the game says of itself, four times a second: func() -> Dictionary of names and numbers, words or yes and no. Keep it quick.
var cbGame: Callable = Callable()
## What stays the same, for the top of the file: func() -> Dictionary. Nothing private: these files are sent to others.
var cbFacts: Callable = Callable()
## Whether it is being played now: func() -> bool. While it isn't (loading, a menu) it goes on recording, but nothing counts as slow.
var cbCounts: Callable = Callable()

static var arrClocks: Array[String] = []
static var pckClocks: PackedInt64Array = PackedInt64Array()

# The frames, as a ring.
var intRows: int = 0
var intNext: int = 0
var intFilled: int = 0
var pckRows: PackedFloat32Array = PackedFloat32Array()
var pckAt: PackedInt64Array = PackedInt64Array()
## Each [when, the numbers of ARR_STATES, what the game said], and each [when, what].
var arrStates: Array[Array] = []
var arrNotes: Array[Array] = []
const ARR_STATES: Array[String] = ["paused", "video_mb", "nodes", "objects", "bodies_awake", "touching", "pipelines_made"]

# The frame that is going on.
var intFrom: int = 0
var bolRan: bool = false
var intScriptsFrom: int = 0
var intPhysicsFrom: int = 0
var intEngineFrom: int = 0
var intDrawFrom: int = 0
var intDrawEnd: int = 0
var fltScripts: float = 0.0
var fltPhysics: float = 0.0
var fltEngine: float = 0.0
var fltDraw: float = 0.0
var intTicks: int = 0
var intStateAt: int = 0
var ridView: RID

## Another window is in front: Godot or the system may slow the game down then.
var bolAway: bool = false

# Whether it is slow.
var bolSlow: bool = false
var bolSaved: bool = false
var fltSlowFor: float = 0.0
var fltWindow: float = 0.0
var intWindow: int = 0
var intBelow: int = 0
var intAbove: int = 0
var fltSinceSlow: float = INF
var fltSinceAny: float = INF
## Seconds until it saves, or less than 0; why, and what sort.
var fltSaveIn: float = -1.0
var strWaiting: String = ""
var strSort: String = ""
var dicMachine: Dictionary = {}
var arrTasks: Array[int] = []
var nodTold: Label
var fltTold: float = 0.0


## Runs after everything else in each frame and tick, as the recorder itself runs before.
class Last:
	extends Node
	var nodRecorder: LagRecorder

	func _process(_fltDelta: float) -> void:
		nodRecorder._end_scripts()

	func _physics_process(_fltDelta: float) -> void:
		nodRecorder._end_physics()


## A clock for a part of the game, by name. Ask once and keep the number. -1: there are too many.
static func clock(strName: String) -> int:
	var intAt: int = arrClocks.find(strName)
	if intAt < 0 and arrClocks.size() < INT_MAX_CLOCKS:
		intAt = arrClocks.size()
		arrClocks.append(strName)
		pckClocks.append(0)
	return intAt


## That part took this long just now: Time.get_ticks_usec() after it, less that before it. Only from the main thread.
static func add(intClock: int, intMicroseconds: int) -> void:
	if intClock >= 0:
		pckClocks[intClock] += intMicroseconds


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000000
	process_physics_priority = -1000000


func _ready() -> void:
	intRows = maxi(int(fltRemembers * INT_MOST_FPS), 1)
	pckRows.resize(intRows * INT_COLS)
	pckAt.resize(intRows)
	pckClocks.fill(0) # They ran on without a recorder.
	var nodLast: Last = Last.new()
	nodLast.name = "Last"
	nodLast.nodRecorder = self
	nodLast.process_priority = 1000000
	nodLast.process_physics_priority = 1000000
	add_child(nodLast)
	if not InputMap.has_action(STR_ACTION):
		InputMap.add_action(STR_ACTION)
		var evKey: InputEventKey = InputEventKey.new()
		evKey.physical_keycode = intKey
		InputMap.action_add_event(STR_ACTION, evKey)
	ridView = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(ridView, true)
	RenderingServer.frame_pre_draw.connect(_start_draw)
	RenderingServer.frame_post_draw.connect(_end_draw)
	dicMachine = _machine()
	if bolTells:
		_make_told()
	intFrom = Time.get_ticks_usec()


func _exit_tree() -> void:
	RenderingServer.viewport_set_measure_render_time(ridView, false)
	if bolAuto and (fltSaveIn >= 0.0 or (bolSlow and not bolSaved and fltSlowFor > fltAfter)):
		_save("The game was left while it was slow" if bolSlow else strWaiting, strSort if fltSaveIn >= 0.0 else "slow", true)
	for intTask: int in arrTasks:
		WorkerThreadPool.wait_for_task_completion(intTask)
	arrTasks.clear()


func _notification(intWhat: int) -> void:
	if intWhat == NOTIFICATION_APPLICATION_FOCUS_OUT:
		bolAway = true
	elif intWhat == NOTIFICATION_APPLICATION_FOCUS_IN:
		bolAway = false


## Something happened, for the recording: "the alarm went off".
func note(strWhat: String) -> void:
	arrNotes.append([Time.get_ticks_usec(), strWhat])


## Saves the last half minute now.
func save_now(strWhy: String = "You pressed the key") -> void:
	_save(strWhy, "key", false)


static func open_folder() -> void:
	DirAccess.make_dir_recursive_absolute(STR_FOLDER)
	OS.shell_open(ProjectSettings.globalize_path(STR_FOLDER))


## Each column (Col, or INT_FIXED + a clock) on average over the last so many seconds.
func means(fltSeconds: float) -> PackedFloat32Array:
	var pckOut: PackedFloat32Array = PackedFloat32Array()
	pckOut.resize(INT_COLS)
	var intMany: int = _rows_in(fltSeconds)
	for intI: int in range(1, intMany + 1):
		var intAt: int = posmod(intNext - intI, intRows) * INT_COLS
		for intCol: int in range(INT_FIXED + pckClocks.size()):
			pckOut[intCol] += pckRows[intAt + intCol]
	for intCol: int in range(INT_COLS):
		pckOut[intCol] /= float(maxi(intMany, 1))
	return pckOut


func _rows_in(fltSeconds: float) -> int:
	var intSince: int = Time.get_ticks_usec() - int(fltSeconds * 1000000.0)
	var intMany: int = 0
	while intMany < intFilled and pckAt[posmod(intNext - intMany - 1, intRows)] >= intSince:
		intMany += 1
	return intMany


func _unhandled_key_input(evInput: InputEvent) -> void:
	if evInput.is_action_pressed(STR_ACTION):
		get_viewport().set_input_as_handled()
		save_now()


# ---------------------------------------------------------------- the clock, in the order things happen in a frame

func _physics_process(_fltDelta: float) -> void:
	var intNow: int = Time.get_ticks_usec()
	_begin(intNow)
	intTicks += 1
	intPhysicsFrom = intNow


func _end_physics() -> void:
	intEngineFrom = Time.get_ticks_usec()
	fltPhysics += float(intEngineFrom - intPhysicsFrom) * 0.001


func _process(fltDelta: float) -> void:
	var intNow: int = Time.get_ticks_usec()
	_begin(intNow)
	intScriptsFrom = intNow
	if nodTold != null and nodTold.visible:
		fltTold -= fltDelta / maxf(Engine.time_scale, 0.01)
		nodTold.visible = fltTold > 0.0


func _end_scripts() -> void:
	fltScripts = float(Time.get_ticks_usec() - intScriptsFrom) * 0.001
	bolRan = true


func _start_draw() -> void:
	intDrawFrom = Time.get_ticks_usec()


func _end_draw() -> void:
	intDrawEnd = Time.get_ticks_usec()
	fltDraw += float(intDrawEnd - intDrawFrom) * 0.001


## The first thing that runs, a tick or the frame itself. If the last frame is over, it is written down.
func _begin(intNow: int) -> void:
	if intEngineFrom > 0:
		fltEngine += float(intNow - intEngineFrom) * 0.001
		intEngineFrom = 0
	if not bolRan:
		return
	bolRan = false
	var fltFrame: float = float(intNow - intFrom) * 0.001
	var fltGap: float = float(intNow - intDrawEnd) * 0.001 if intDrawEnd > 0 else 0.0
	intDrawEnd = 0
	intFrom = intNow
	var nodView: Viewport = get_viewport()
	var intAt: int = intNext * INT_COLS
	pckAt[intNext] = intNow
	pckRows[intAt + Col.FRAME] = fltFrame
	pckRows[intAt + Col.GPU] = RenderingServer.viewport_get_measured_render_time_gpu(ridView)
	pckRows[intAt + Col.DRAW] = fltDraw
	pckRows[intAt + Col.DRAW_CPU] = RenderingServer.viewport_get_measured_render_time_cpu(ridView) + RenderingServer.get_frame_setup_time_cpu()
	pckRows[intAt + Col.SCRIPTS] = fltScripts
	pckRows[intAt + Col.PHYSICS] = fltPhysics
	pckRows[intAt + Col.ENGINE] = fltEngine
	pckRows[intAt + Col.REST] = maxf(fltFrame - fltDraw - fltScripts - fltPhysics - fltEngine - fltGap, 0.0)
	pckRows[intAt + Col.GAP] = fltGap
	pckRows[intAt + Col.TICKS] = float(intTicks)
	pckRows[intAt + Col.SEEN] = float(nodView.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	pckRows[intAt + Col.SHADOWS] = float(nodView.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	pckRows[intAt + Col.TRIANGLES] = (nodView.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
			+ nodView.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)) * 0.001
	for intClock: int in range(pckClocks.size()):
		pckRows[intAt + INT_FIXED + intClock] = float(pckClocks[intClock]) * 0.001
		pckClocks[intClock] = 0
	intNext = (intNext + 1) % intRows
	intFilled = mini(intFilled + 1, intRows)
	fltScripts = 0.0
	fltPhysics = 0.0
	fltEngine = 0.0
	fltDraw = 0.0
	intTicks = 0
	if intNow - intStateAt >= int(FLT_STATE_EVERY * 1000000.0):
		intStateAt = intNow
		_look_round(intNow)
	_watch(fltFrame * 0.001)


func _look_round(intNow: int) -> void:
	var intMade: int = 0
	for intKind: int in range(Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION + 1):
		intMade += int(Performance.get_monitor(intKind as Performance.Monitor))
	arrStates.append([intNow, int(get_tree().paused), roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)), int(Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)),
		intMade, cbGame.call() if cbGame.is_valid() else {}])
	var intOldest: int = intNow - int(fltRemembers * 1000000.0)
	for arrOld: Array[Array] in [arrStates, arrNotes] as Array[Array]:
		while not arrOld.is_empty() and int(arrOld[0][0]) < intOldest:
			arrOld.pop_front()
	for intI: int in range(arrTasks.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(arrTasks[intI]):
			WorkerThreadPool.wait_for_task_completion(arrTasks[intI])
			arrTasks.remove_at(intI)


# ---------------------------------------------------------------- when to save

func _watch(fltTook: float) -> void:
	if not bolAuto:
		return
	if bolAway or get_tree().paused or (cbCounts.is_valid() and not bool(cbCounts.call())):
		fltWindow = -FLT_WINDOW # The first moment after it doesn't count either.
		intWindow = 0
		intBelow = 0
		intAbove = 0
		return
	fltSinceSlow += fltTook
	fltSinceAny += fltTook
	if bolSlow:
		fltSlowFor += fltTook
		if not bolSaved and fltSlowFor >= fltSlowSaves:
			bolSaved = true
			_save("Slow for %.0f seconds, and still slow" % fltSlowFor, "slow", false)
	if fltSaveIn >= 0.0:
		fltSaveIn -= fltTook
		if fltSaveIn < 0.0:
			_save(strWaiting, strSort, false)
	fltWindow += fltTook
	if fltWindow - fltTook < 0.0:
		return
	if fltTook * 1000.0 >= fltStutterMs and not bolSlow and fltSaveIn < 0.0 and fltSinceAny >= fltStutterAgain:
		_save_soon("One frame took %.0f ms" % (fltTook * 1000.0), "stutter")
	intWindow += 1
	if fltWindow < FLT_WINDOW:
		return
	var fltFps: float = float(intWindow) / fltWindow
	intBelow = intBelow + 1 if fltFps < fltSlowFps else 0
	intAbove = intAbove + 1 if fltFps > fltFastFps else 0
	fltWindow = 0.0
	intWindow = 0
	if not bolSlow and intBelow >= 2:
		if fltSaveIn >= 0.0 and strSort == "slow": # Slow again before that was saved: it goes on.
			bolSlow = true
			fltSaveIn = -1.0
		elif fltSinceSlow >= fltSlowAgain:
			bolSlow = true
			bolSaved = false
			fltSlowFor = 0.0
			fltSaveIn = -1.0 # What made it stutter is in this one.
		if bolSlow:
			note("[recorder] slow: %.0f frames a second" % fltFps)
	elif bolSlow and intAbove >= 2:
		bolSlow = false
		note("[recorder] fast again: %.0f frames a second" % fltFps)
		_save_soon("Slow for %.0f seconds, then fast again" % fltSlowFor, "slow")


func _save_soon(strWhy: String, strNewSort: String) -> void:
	strWaiting = strWhy
	strSort = strNewSort
	fltSaveIn = fltAfter


func _save(strWhy: String, strNewSort: String, bolWait: bool) -> void:
	if intFilled == 0:
		return
	fltSinceAny = 0.0
	if strNewSort == "slow":
		fltSinceSlow = 0.0
	fltSaveIn = -1.0
	var objOut: LagReport = LagReport.new()
	objOut.strWhy = strWhy
	objOut.strSort = strNewSort
	objOut.intKeeps = intKeeps
	objOut.intNext = intNext
	objOut.intFilled = intFilled
	objOut.intEnd = Time.get_ticks_usec()
	objOut.fltRemembers = fltRemembers
	objOut.fltSlowFps = fltSlowFps
	# Copies: the recorder goes on while the other thread reads these.
	objOut.pckRows = pckRows.duplicate()
	objOut.pckAt = pckAt.duplicate()
	objOut.arrStates = arrStates.duplicate()
	objOut.arrNotes = arrNotes.duplicate()
	objOut.arrClocks = arrClocks.duplicate()
	objOut.dicFacts = dicMachine.duplicate()
	objOut.dicFacts.merge(_picture())
	if cbFacts.is_valid():
		objOut.dicFacts.merge(cbFacts.call() as Dictionary, true)
	if bolWait:
		objOut.write()
		return
	arrTasks.append(WorkerThreadPool.add_task(func() -> void:
		var strPath: String = objOut.write()
		_on_written.call_deferred(strPath, strWhy), true, "Lag recording"))


func _on_written(strPath: String, strWhy: String) -> void:
	if strPath == "":
		push_warning("[LagRecorder] Could not write a recording in %s" % STR_FOLDER)
	elif nodTold != null:
		nodTold.text = "Lag recording saved. %s" % strWhy
		nodTold.show()
		fltTold = FLT_TOLD
	saved.emit(strPath, strWhy)


# ---------------------------------------------------------------- the machine

func _machine() -> Dictionary:
	var dicGodot: Dictionary = Engine.get_version_info()
	return {
		"graphics card": RenderingServer.get_video_adapter_name(),
		"processor": "%s, %d threads" % [OS.get_processor_name().strip_edges(), OS.get_processor_count()],
		"system": "%s %s" % [OS.get_name(), OS.get_version()],
		"godot": "%s, %s%s" % [dicGodot["string"], "debug" if OS.is_debug_build() else "release", ", run from the editor" if EngineDebugger.is_active() else ""],
		"renderer": "%s, %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name()],
	}


## What may change while it runs.
func _picture() -> Dictionary:
	var nodView: Viewport = get_viewport()
	var fltScreen: float = DisplayServer.screen_get_refresh_rate() # Not always known.
	return {
		"picture": "%s, 3D at %.0f%%, msaa %d" % [DisplayServer.window_get_size(), nodView.scaling_3d_scale * 100.0, nodView.msaa_3d],
		"waits for the screen": "%s, screen at %s, at most %s frames a second" % [
			"no" if DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED else "yes", "%.0f Hz" % fltScreen if fltScreen > 0.0 else "an unknown rate",
			str(Engine.max_fps) if Engine.max_fps > 0 else "any number of"],
		"ticks a second": Engine.physics_ticks_per_second,
	}


func _make_told() -> void:
	var nodLayer: CanvasLayer = CanvasLayer.new()
	nodLayer.name = "Told"
	nodLayer.layer = 100
	add_child(nodLayer)
	nodTold = Label.new()
	nodTold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodTold.add_theme_font_size_override("font_size", 15)
	nodTold.add_theme_color_override("font_outline_color", Color.BLACK)
	nodTold.add_theme_constant_override("outline_size", 6)
	nodTold.hide()
	nodLayer.add_child(nodTold)
	nodTold.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 64)
	nodTold.grow_horizontal = Control.GROW_DIRECTION_BOTH
