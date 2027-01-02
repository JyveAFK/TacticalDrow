class_name LagReport
extends RefCounted
## One recording, written down (LagRecorder makes it). write() runs on another thread, so everything here is a copy.

const STR_ABOUT: String = """Times are in milliseconds. "t" is seconds from the start of the recording.
  frame      from the start of one frame to the start of the next: 16.7 is 60 a second
  gpu        the graphics card's work, for a frame or two earlier
  draw       drawing on the processor's side, with waiting for the graphics card and the screen
  draw_cpu   the processor's own work in that: the rest of draw is waiting
  scripts    _process of all nodes
  physics    _physics_process of all nodes, all ticks of the frame together
  engine     the physics engine and the walkable maps, between the ticks
  rest       between the scripts and the drawing: timers, tweens, deferred calls
  gap        from the end of drawing to the next frame: the system, input, and waiting if the frame rate has a limit
  ticks      physics ticks in the frame: more than one when it runs behind
  seen, shadows, triangles_k   draw calls for the picture and for shadows; thousands of triangles of both
  other names are the game's own clocks; they lie within scripts or physics, and may lie within each other
Near gpu = frame, the graphics card is what holds it up. If draw_cpu + scripts + physics + engine + rest come near frame, the processor is.
"""

var strWhy: String = ""
var strSort: String = ""
var intKeeps: int = 20
var intNext: int = 0
var intFilled: int = 0
var intEnd: int = 0
var intStart: int = 0
var fltRemembers: float = 30.0
var fltSlowFps: float = 45.0
var pckRows: PackedFloat32Array
var pckAt: PackedInt64Array
var arrStates: Array[Array] = []
var arrNotes: Array[Array] = []
var arrClocks: Array[String] = []
var dicFacts: Dictionary = {}


## Adds up rows.
class Sum:
	var intRows: int = 0
	var fltSlowest: float = 0.0
	var pckSums: PackedFloat64Array = PackedFloat64Array()

	func _init(intCols: int) -> void:
		pckSums.resize(intCols)

	func fps() -> float:
		return 1000.0 * float(intRows) / maxf(pckSums[LagRecorder.Col.FRAME], 0.001)

	func text() -> String:
		var pckOut: PackedStringArray = PackedStringArray(["%.0f" % fps(), "%.1f" % fltSlowest])
		for fltSum: float in pckSums:
			pckOut.append("%.1f" % (fltSum / float(maxi(intRows, 1))))
		return ",".join(pckOut)


## The file's path, or "" if it could not be written.
func write() -> String:
	DirAccess.make_dir_recursive_absolute(LagRecorder.STR_FOLDER)
	var strStem: String = "%s/lag_%s_%s" % [LagRecorder.STR_FOLDER, Time.get_datetime_string_from_system().replace("T", "_").replace(":", "-"), strSort]
	var strPath: String = strStem + ".txt"
	var intTry: int = 2
	while FileAccess.file_exists(strPath):
		strPath = "%s_%d.txt" % [strStem, intTry]
		intTry += 1
	var objFile: FileAccess = FileAccess.open(strPath, FileAccess.WRITE)
	if objFile == null:
		return ""
	objFile.store_string(text())
	objFile.close()
	_drop_old()
	return strPath


func text() -> String:
	var intRows: int = pckAt.size()
	var intCols: int = LagRecorder.INT_FIXED + arrClocks.size()
	var intFirst: int = posmod(intNext - intFilled, intRows)
	intStart = intEnd - int(fltRemembers * 1000000.0)
	var pckFrames: PackedStringArray = PackedStringArray()
	var arrSeconds: Array[Sum] = []
	for intI: int in range(intFilled):
		var intRow: int = (intFirst + intI) % intRows
		if pckAt[intRow] < intStart:
			continue
		if pckFrames.is_empty():
			intStart = pckAt[intRow] # Less than fltRemembers so far, or more frames than there was room for.
		var fltAt: float = float(pckAt[intRow] - intStart) / 1000000.0
		while arrSeconds.size() <= int(fltAt):
			arrSeconds.append(Sum.new(intCols))
		var objSecond: Sum = arrSeconds[int(fltAt)]
		objSecond.intRows += 1
		var pckLine: PackedStringArray = PackedStringArray(["%.3f" % fltAt])
		for intCol: int in range(intCols):
			var fltOne: float = pckRows[intRow * LagRecorder.INT_COLS + intCol]
			objSecond.pckSums[intCol] += fltOne
			pckLine.append("%.2f" % fltOne if intCol < LagRecorder.Col.TICKS or intCol >= LagRecorder.INT_FIXED else "%.0f" % fltOne)
		objSecond.fltSlowest = maxf(objSecond.fltSlowest, pckRows[intRow * LagRecorder.INT_COLS])
		pckFrames.append(",".join(pckLine))
	var strCols: String = ",".join(PackedStringArray(LagRecorder.ARR_COLS) + PackedStringArray(arrClocks))
	var pckOut: PackedStringArray = PackedStringArray(["LAG RECORDING 1", "Why: " + strWhy, "When: " + Time.get_datetime_string_from_system(false, true), ""])
	for varName: Variant in dicFacts:
		pckOut.append("%s: %s" % [varName, dicFacts[varName]])
	pckOut.append_array(PackedStringArray(["", STR_ABOUT, "== WHAT HAPPENED ==", "t,what"]))
	for arrNote: Array in arrNotes:
		if int(arrNote[0]) >= intStart:
			pckOut.append("%.3f,%s" % [_at(arrNote), arrNote[1]])
	pckOut.append_array(PackedStringArray(["", "== FAST AND SLOW SECONDS, ON AVERAGE (slow: under %.0f frames a second) ==" % fltSlowFps, "which,seconds,fps,slowest," + strCols]))
	for bolSlow: bool in [false, true] as Array[bool]:
		var objAll: Sum = Sum.new(intCols)
		var intMany: int = 0
		for objSecond: Sum in arrSeconds:
			if objSecond.intRows > 0 and (objSecond.fps() < fltSlowFps) == bolSlow:
				intMany += 1
				objAll.intRows += objSecond.intRows
				objAll.fltSlowest = maxf(objAll.fltSlowest, objSecond.fltSlowest)
				for intCol: int in range(intCols):
					objAll.pckSums[intCol] += objSecond.pckSums[intCol]
		if intMany > 0:
			pckOut.append("%s,%d,%s" % ["slow" if bolSlow else "fast", intMany, objAll.text()])
	pckOut.append_array(PackedStringArray(["", "== EACH SECOND, ON AVERAGE ==", "t,fps,slowest," + strCols]))
	for intSecond: int in range(arrSeconds.size()):
		if arrSeconds[intSecond].intRows > 0:
			pckOut.append("%d,%s" % [intSecond, arrSeconds[intSecond].text()])
	pckOut.append_array(PackedStringArray(["", "== THE GAME, FOUR TIMES A SECOND =="]))
	_add_states(pckOut)
	pckOut.append_array(PackedStringArray(["", "== EACH FRAME ==", "t," + strCols]))
	pckOut.append_array(pckFrames)
	pckOut.append("")
	return "\n".join(pckOut)


func _at(arrOne: Array) -> float:
	return float(int(arrOne[0]) - intStart) / 1000000.0


func _add_states(pckOut: PackedStringArray) -> void:
	var intGame: int = LagRecorder.ARR_STATES.size() + 1
	var dicNames: Dictionary = {}
	for arrState: Array in arrStates:
		dicNames.merge(arrState[intGame] as Dictionary)
	var pckNames: PackedStringArray = PackedStringArray(["t"]) + PackedStringArray(LagRecorder.ARR_STATES)
	for varName: Variant in dicNames:
		pckNames.append(str(varName))
	pckOut.append(",".join(pckNames))
	for arrState: Array in arrStates:
		if int(arrState[0]) < intStart:
			continue
		var pckLine: PackedStringArray = PackedStringArray(["%.3f" % _at(arrState)])
		for intI: int in range(1, intGame):
			pckLine.append(str(arrState[intI]))
		var dicGame: Dictionary = arrState[intGame]
		for varName: Variant in dicNames:
			pckLine.append(str(dicGame.get(varName, "")).replace(",", ";"))
		pckOut.append(",".join(pckLine))


## The oldest of those it saved by itself. Their names start with the time, so they are in order.
func _drop_old() -> void:
	var arrOwn: Array[String] = []
	for strFile: String in DirAccess.get_files_at(LagRecorder.STR_FOLDER):
		if strFile.begins_with("lag_") and strFile.ends_with(".txt") and ("_slow" in strFile or "_stutter" in strFile):
			arrOwn.append(strFile)
	arrOwn.sort()
	while arrOwn.size() > intKeeps:
		DirAccess.remove_absolute(LagRecorder.STR_FOLDER.path_join(arrOwn.pop_front() as String))
