extends SceneTree
## Tries the recorder without a game: fast, slow for a while, fast again, one long frame, the key, leaving while slow. Half a minute, real time:
##   godot --headless --path . -s addons/lag_recorder/check/check_recorder.gd
## Must end in "ALL GOOD". Its recordings are deleted again; yours are left alone.

var intBusyMs: int = 0
var intClock: int = LagRecorder.clock("busy")
var arrSaved: Array[String] = []
var intWrong: int = 0


class Busy:
	extends Node
	var objCheck: Object

	func _physics_process(_fltDelta: float) -> void:
		var intFrom: int = Time.get_ticks_usec()
		OS.delay_msec(int(objCheck.get("intBusyMs")))
		LagRecorder.add(int(objCheck.get("intClock")), Time.get_ticks_usec() - intFrom)


func _initialize() -> void:
	_run()


func _is(bolRight: bool, strWhat: String) -> void:
	print("  %s  %s" % ["ok   " if bolRight else "WRONG", strWhat])
	intWrong += int(not bolRight)


func _wait(fltSeconds: float) -> void:
	await create_timer(fltSeconds).timeout


func _run() -> void:
	await process_frame
	Engine.max_fps = 60
	var dicBefore: Dictionary = {}
	for strOld: String in DirAccess.get_files_at(LagRecorder.STR_FOLDER):
		dicBefore[strOld] = true
	var nodRecorder: LagRecorder = LagRecorder.new()
	nodRecorder.fltRemembers = 8.0
	nodRecorder.fltSlowSaves = 4.0
	nodRecorder.fltAfter = 1.0
	nodRecorder.fltSlowAgain = 1.0
	nodRecorder.fltStutterAgain = 1.0
	nodRecorder.intKeeps = 1000
	nodRecorder.cbGame = func() -> Dictionary: return {"busy_ms": intBusyMs, "words": "a, b"}
	nodRecorder.cbFacts = func() -> Dictionary: return {"what": "the check"}
	nodRecorder.saved.connect(func(strPath: String, _strWhy: String) -> void: arrSaved.append(strPath))
	root.add_child(nodRecorder)
	var nodBusy: Busy = Busy.new()
	nodBusy.objCheck = self
	root.add_child(nodBusy)
	await _wait(3.0)
	_is(arrSaved.is_empty(), "fast: nothing saved")
	_is(absf(nodRecorder.means(1.0)[LagRecorder.Col.FRAME] - 16.7) < 2.0, "60 frames a second are %.1f ms" % nodRecorder.means(1.0)[LagRecorder.Col.FRAME])
	nodRecorder.note("it gets slow")
	intBusyMs = 14 # Each tick: more than a frame has, so ticks pile up as in a real slowdown.
	Engine.max_fps = 30
	await _wait(3.0)
	intBusyMs = 0
	Engine.max_fps = 60
	nodRecorder.note("it gets fast")
	await _wait(3.5)
	_is(arrSaved.size() == 1, "slow for a moment: one recording (%d)" % arrSaved.size())
	if arrSaved.size() == 1:
		_read(arrSaved[0])
	arrSaved.clear()
	Engine.max_fps = 25
	await _wait(6.5)
	_is(arrSaved.size() == 1, "slow for long: one while it lasts (%d)" % arrSaved.size())
	Engine.max_fps = 60
	await _wait(3.0)
	_is(arrSaved.size() == 2, "and one when it is over (%d)" % arrSaved.size())
	arrSaved.clear()
	OS.delay_msec(150)
	await _wait(2.0)
	_is(arrSaved.size() == 1 and "_stutter" in arrSaved[0], "one long frame: %s" % [arrSaved])
	arrSaved.clear()
	nodRecorder.cbCounts = func() -> bool: return false
	Engine.max_fps = 25
	await _wait(2.5)
	_is(arrSaved.is_empty(), "not being played: nothing saved")
	var evKey: InputEventKey = InputEventKey.new()
	evKey.physical_keycode = KEY_F2
	evKey.pressed = true
	Input.parse_input_event(evKey)
	await _wait(0.5)
	_is(arrSaved.size() == 1 and "_key" in arrSaved[0], "the key: %s" % [arrSaved])
	nodRecorder.cbCounts = Callable()
	await _wait(3.5)
	var intFiles: int = DirAccess.get_files_at(LagRecorder.STR_FOLDER).size()
	nodRecorder.free()
	_is(DirAccess.get_files_at(LagRecorder.STR_FOLDER).size() == intFiles + 1, "left while slow: saved on the way out")
	for strNew: String in DirAccess.get_files_at(LagRecorder.STR_FOLDER):
		if not dicBefore.has(strNew):
			DirAccess.remove_absolute(LagRecorder.STR_FOLDER.path_join(strNew))
	print("ALL GOOD" if intWrong == 0 else "%d WRONG" % intWrong)
	quit(intWrong)


func _read(strPath: String) -> void:
	var strText: String = FileAccess.get_file_as_string(strPath)
	_is(strText.contains("it gets slow") and strText.contains("it gets fast") and strText.contains("what: the check"), "what the game told is in it")
	for strPrivate: String in [OS.get_user_data_dir(), OS.get_environment("HOME"), OS.get_environment("USERPROFILE"), ProjectSettings.globalize_path("res://")] as Array[String]:
		_is(strPrivate.length() < 2 or not strText.contains(strPrivate), "no folder of yours in it")
	var dicMeans: Dictionary[String, PackedStringArray] = {}
	var pckNames: PackedStringArray = PackedStringArray()
	for strLine: String in strText.split("\n"):
		if strLine.begins_with("which,"):
			pckNames = strLine.split(",")
		elif strLine.begins_with("fast,") or strLine.begins_with("slow,"):
			dicMeans[strLine.get_slice(",", 0)] = strLine.split(",")
	_is(dicMeans.size() == 2, "fast and slow seconds told apart")
	if dicMeans.size() < 2:
		return
	var intBusy: int = pckNames.find("busy")
	var intTicksAt: int = pckNames.find("ticks")
	_is(float(dicMeans["slow"][intBusy]) > 20.0 and float(dicMeans["fast"][intBusy]) < 5.0,
		"the clock: %s ms slow, %s ms fast, %s ticks a frame slow" % [dicMeans["slow"][intBusy], dicMeans["fast"][intBusy], dicMeans["slow"][intTicksAt]])
