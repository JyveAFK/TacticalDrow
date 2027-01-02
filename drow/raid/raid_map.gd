class_name RaidMap
extends Control
## Draws what you know (RaidKnown) of the raid's building: one floor from above, or all of it from the side with the way down. The briefing has one of these for each
## picture; in the mission RaidOverlay puts two on the screen. Bright: you have been there. Dim: you were told. Nothing: you don't know.

const COL_PAPER: Color = Color(0.03, 0.035, 0.08, 0.92)
const COL_EDGE: Color = Color(0.36, 0.42, 0.62)
const COL_TOLD: Color = Color(0.13, 0.2, 0.34)
const COL_SEEN: Color = Color(0.2, 0.42, 0.56)
const COL_WALL: Color = Color(0.5, 0.62, 0.85)
const COL_SHUT: Color = Color(0.075, 0.06, 0.1)
const COL_WAY: Color = Color(1.0, 0.8, 0.3)
const COL_LOCK: Color = Color(1.0, 0.27, 0.2)
const COL_BAR: Color = Color(1.0, 0.56, 0.2)
const COL_GOAL: Color = Color(0.45, 1.0, 0.6)
const COL_YOU: Color = Color(1.0, 1.0, 1.0)
const COL_TEAM: Color = Color(0.75, 0.55, 1.0)
## Room for the words over a picture.
const FLT_HEAD: float = 24.0

var objKnown: RaidKnown
## Which floor, or -1: the building from the side.
var intLevel: int = -1
## The floor you are on, for the side view (-1: not in yet), and in the plan's metres where you and the team are, and which way you look.
var intHere: int = -1
var vc3You: Vector3 = Vector3.INF
var fltYaw: float = 0.0
var pckTeam: PackedVector3Array = PackedVector3Array()
## With a guard's radio: by twos, where somebody is and where they are going.
var pckMoves: PackedVector3Array = PackedVector3Array()
var resFont: Font
var trnMap: Transform2D = Transform2D.IDENTITY


func setup(objNewKnown: RaidKnown, intNewLevel: int, vc2Least: Vector2) -> void:
	objKnown = objNewKnown
	intLevel = intNewLevel
	custom_minimum_size = vc2Least
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resFont = ThemeDB.fallback_font
	queue_redraw()


func _draw() -> void:
	if objKnown == null:
		return
	if intLevel < 0:
		_draw_side()
	else:
		_draw_floor()


func _words(strText: String, vc2At: Vector2, intSize: int, colText: Color, bolMiddle: bool = false) -> void:
	var fltWide: float = resFont.get_string_size(strText, HORIZONTAL_ALIGNMENT_LEFT, -1.0, intSize).x if bolMiddle else 0.0
	draw_string(resFont, vc2At - Vector2(fltWide * 0.5, 0.0), strText, HORIZONTAL_ALIGNMENT_LEFT, -1.0, intSize, colText)


# ---------------------------------------------------------------- a floor from above

func _to_map(vc3At: Vector3) -> Vector2:
	return trnMap * Vector2(vc3At.x, vc3At.z)


func _draw_floor() -> void:
	var objPlan: DungeonPlan = objKnown.objPlan
	var objLevel: TowerPlan.Level = objPlan.arrLevels[intLevel]
	var bolAny: bool = objKnown.knows_floor(intLevel)
	var strName: String = "Roof" if intLevel == 0 else "Floor %d%s" % [objPlan.storey_of(intLevel), (": " + objLevel.strName) if bolAny else ""]
	_words(strName, Vector2(4.0, FLT_HEAD - 8.0), 16, Ui.COL_TEXT if bolAny else Ui.COL_SOFT)
	var rctIn: Rect2 = Rect2(0.0, FLT_HEAD, size.x, size.y - FLT_HEAD)
	var fltScale: float = minf(rctIn.size.x / objLevel.vc2Size.x, rctIn.size.y / objLevel.vc2Size.y)
	trnMap = Transform2D(0.0, Vector2(fltScale, fltScale), 0.0, rctIn.get_center())
	var rctFloor: Rect2 = trnMap * Rect2(-objLevel.vc2Size * 0.5, objLevel.vc2Size)
	draw_rect(rctFloor, COL_PAPER)
	if not bolAny:
		draw_rect(rctFloor, COL_EDGE, false, 1.5)
		_words("?", rctFloor.get_center() + Vector2(0.0, 14.0), 40, Color(COL_EDGE, 0.7), true)
		return
	for intI: int in range(objLevel.arrAreas.size()):
		_draw_area(objLevel.arrAreas[intI], objKnown.arrAreas[intLevel][intI] as RaidKnown.State, fltScale)
	_draw_halls(objLevel)
	draw_rect(rctFloor, COL_EDGE, false, 1.5)
	for objDoor: TowerPlan.Door in objLevel.arrDoors:
		if objKnown.knows_door(intLevel, objDoor):
			_draw_door(objDoor, fltScale)
	_draw_ways(objLevel, fltScale)
	for intI: int in range(objLevel.arrFinds.size()):
		if objKnown.arrFinds[intLevel][intI] != RaidKnown.State.UNKNOWN:
			_draw_find(objLevel.arrFinds[intI])
	for intI: int in range(0, pckMoves.size(), 2):
		draw_dashed_line(_to_map(pckMoves[intI]), _to_map(pckMoves[intI + 1]), COL_LOCK, 2.0, 6.0)
		draw_circle(_to_map(pckMoves[intI]), 4.0, COL_LOCK)
		draw_arc(_to_map(pckMoves[intI + 1]), 5.0, 0.0, TAU, 16, COL_LOCK, 2.0)
	for vc3Mate: Vector3 in pckTeam:
		draw_circle(_to_map(vc3Mate), 4.0, COL_TEAM)
	if vc3You != Vector3.INF:
		var trnYou: Transform2D = Transform2D(-fltYaw, _to_map(vc3You))
		draw_colored_polygon(trnYou * PackedVector2Array([Vector2(0.0, -10.0), Vector2(7.0, 8.0), Vector2(0.0, 4.0), Vector2(-7.0, 8.0)]), COL_YOU)


func _draw_area(objArea: TowerPlan.Area, enmState: RaidKnown.State, fltScale: float) -> void:
	if enmState == RaidKnown.State.UNKNOWN:
		return
	var rctHere: Rect2 = trnMap * objArea.rctAt
	if objArea.enmWhat == TowerPlan.AreaKind.SEALED or objArea.enmWhat == TowerPlan.AreaKind.CORE:
		draw_rect(rctHere, COL_SHUT)
		draw_rect(rctHere, Color(COL_EDGE, 0.4), false, 1.0)
		if objArea.enmWhat == TowerPlan.AreaKind.SEALED and rctHere.size.y > rctHere.size.x * 0.4:
			draw_line(rctHere.position, rctHere.end, Color(COL_EDGE, 0.3), 1.0)
			draw_line(Vector2(rctHere.position.x, rctHere.end.y), Vector2(rctHere.end.x, rctHere.position.y), Color(COL_EDGE, 0.3), 1.0)
		return
	draw_rect(rctHere, COL_SEEN if enmState == RaidKnown.State.SEEN else COL_TOLD)
	if objArea.enmWhat == TowerPlan.AreaKind.HALL:
		return
	draw_rect(rctHere, COL_WALL, false, 1.0)
	if objArea.enmWhat == TowerPlan.AreaKind.ROOM and fltScale > 9.0:
		_words(objArea.strName, rctHere.get_center() + Vector2(0.0, 5.0), 13, Color(Ui.COL_TEXT, 0.75), true)


## The corridors' long walls are the rooms'; here is what stands across them: a wall where nobody gets through.
func _draw_halls(objLevel: TowerPlan.Level) -> void:
	for intA: int in range(objLevel.arrAreas.size()):
		for intB: int in range(intA + 1, objLevel.arrAreas.size()):
			var objA: TowerPlan.Area = objLevel.arrAreas[intA]
			var objB: TowerPlan.Area = objLevel.arrAreas[intB]
			if not is_equal_approx(objA.rctAt.position.y, objB.rctAt.position.y) or not is_equal_approx(objA.rctAt.size.y, DungeonPlan.FLT_WALL_OUT - DungeonPlan.FLT_WALL_IN) \
					or not is_equal_approx(objA.rctAt.end.x, objB.rctAt.position.x) or objA.arrBeside.has(intB):
				continue
			if objKnown.arrAreas[intLevel][intA] == RaidKnown.State.UNKNOWN and objKnown.arrAreas[intLevel][intB] == RaidKnown.State.UNKNOWN:
				continue
			var vc2Top: Vector2 = trnMap * objB.rctAt.position
			var vc2Foot: Vector2 = trnMap * Vector2(objB.rctAt.position.x, objB.rctAt.end.y)
			draw_line(vc2Top, vc2Foot, COL_WALL, 3.0)


func _draw_door(objDoor: TowerPlan.Door, fltScale: float) -> void:
	var vc2At: Vector2 = _to_map(objDoor.vc3At)
	var vc2Along: Vector2 = (Vector2.DOWN if objDoor.bolAcross else Vector2.RIGHT) * objDoor.fltWide * 0.5 * fltScale
	if objDoor.enmLock == TowerPlan.Lock.NONE:
		draw_line(vc2At - vc2Along, vc2At + vc2Along, COL_SEEN.lightened(0.45), 3.0)
		return
	var colLock: Color = COL_LOCK if objDoor.enmLock == TowerPlan.Lock.CARD else COL_BAR
	draw_line(vc2At - vc2Along * 1.5, vc2At + vc2Along * 1.5, colLock, 5.0)
	draw_circle(vc2At, 5.0, colLock)


## Where you come in, and where it goes on.
func _draw_ways(objLevel: TowerPlan.Level, fltScale: float) -> void:
	var objPlan: DungeonPlan = objKnown.objPlan
	var fltBig: float = clampf(fltScale * 0.9, 5.0, 11.0)
	if intLevel > 0 and objKnown.is_known(intLevel, objPlan.stairs_foot(intLevel - 1)):
		var vc2In: Vector2 = _to_map(objPlan.stairs_foot(intLevel - 1))
		draw_circle(vc2In, fltBig * 0.7, COL_WALL)
		_name("in", vc2In, fltBig, COL_WALL.lightened(0.3))
	if not objKnown.knows_way_on(intLevel):
		return
	var vc2On: Vector2 = _to_map(objKnown.way_on(intLevel))
	if intLevel == objPlan.last():
		draw_colored_polygon(Transform2D(0.0, vc2On) * PackedVector2Array([Vector2(0.0, -fltBig), Vector2(fltBig, 0.0), Vector2(0.0, fltBig), Vector2(-fltBig, 0.0)]), COL_GOAL)
		_name(objKnown.strGoal, vc2On, fltBig, COL_GOAL)
		return
	draw_colored_polygon(Transform2D(0.0, vc2On) * PackedVector2Array([Vector2(-fltBig, -fltBig * 0.7), Vector2(fltBig, -fltBig * 0.7), Vector2(0.0, fltBig)]), COL_WAY)
	_name("lift" if objLevel.enmDown == TowerPlan.Way.LIFT else "down", vc2On, fltBig, COL_WAY)


## A word over a mark, or under it at the top edge, and never past the sides.
func _name(strWhat: String, vc2At: Vector2, fltBig: float, colText: Color) -> void:
	var rctFloor: Rect2 = trnMap * Rect2(-objKnown.objPlan.size_of(intLevel) * 0.5, objKnown.objPlan.size_of(intLevel))
	var vc2Word: Vector2 = Vector2(clampf(vc2At.x, rctFloor.position.x + 20.0, rctFloor.end.x - 20.0), vc2At.y - fltBig - 3.0)
	if vc2Word.y < rctFloor.position.y + 14.0:
		vc2Word.y = vc2At.y + fltBig + 13.0
	_words(strWhat, vc2Word, 13, colText, true)


func _draw_find(objFind: TowerPlan.Find) -> void:
	var vc2At: Vector2 = _to_map(objFind.vc3At)
	var strOne: String = FindLook.DIC_NAMES[objFind.enmWhat]
	var colOne: Color = FindLook.DIC_COLOURS[objFind.enmWhat]
	draw_rect(Rect2(vc2At - Vector2(5.0, 4.0), Vector2(10.0, 8.0)), colOne)
	_words(strOne, vc2At + Vector2(0.0, -8.0), 12, colOne, true)


# ---------------------------------------------------------------- the building from the side

## As in Jyve's sketch: small floors on top, the shaft of the lift, and wide floors with stairs at one end and then the other.
func _draw_side() -> void:
	var objPlan: DungeonPlan = objKnown.objPlan
	var fltTop: float = objPlan.top() + 5.0
	var fltFoot: float = objPlan.bottom() - 14.0
	var fltScaleY: float = size.y / (fltTop - fltFoot)
	var fltScaleX: float = minf((size.x - 8.0) / 68.0, fltScaleY * 2.4)
	trnMap = Transform2D(Vector2(fltScaleX, 0.0), Vector2(0.0, -fltScaleY), Vector2(size.x * 0.5, fltTop * fltScaleY))
	var rctBody: Rect2 = trnMap * Rect2(-33.0, fltFoot, 66.0, -fltFoot)
	draw_rect(rctBody, Color(0.06, 0.05, 0.11))
	for intI: int in range(int(rctBody.size.y / 9.0)): # Its rows of windows.
		draw_line(rctBody.position + Vector2(0.0, 9.0 * float(intI)), rctBody.position + Vector2(rctBody.size.x, 9.0 * float(intI)), Color(COL_EDGE, 0.1), 1.0)
	draw_rect(trnMap * Rect2(-18.0, 0.0, 36.0, objPlan.top()), Color(0.1, 0.17, 0.28))
	draw_polyline(trnMap * PackedVector2Array([Vector2(-33.0, fltFoot), Vector2(-33.0, 0.0), Vector2(-18.0, 0.0), Vector2(-18.0, objPlan.top()), Vector2(18.0, objPlan.top()), Vector2(18.0, 0.0),
		Vector2(33.0, 0.0), Vector2(33.0, fltFoot)]), COL_EDGE, 1.5)
	for intOn: int in range(1, objPlan.intFloors + 1):
		_draw_storey(objPlan, intOn)
	for intOn: int in range(objPlan.last()):
		if objKnown.fltIntel > 0.0 and objKnown.knows_way_on(intOn):
			_draw_down(objPlan, intOn)
	var vc2Pad: Vector2 = trnMap * Vector2(objPlan.vc2Pad.x, objPlan.top())
	draw_line(vc2Pad - Vector2(16.0, 1.0), vc2Pad + Vector2(16.0, -1.0), COL_GOAL, 4.0)
	_words("land here", vc2Pad - Vector2(0.0, 8.0), 14, COL_GOAL, true)
	if objKnown.fltIntel <= 0.0 and intHere <= 0:
		_words("?", trnMap * Vector2(0.0, fltFoot * 0.55), 64, Color(COL_EDGE, 0.7), true)


func _draw_storey(objPlan: DungeonPlan, intOn: int) -> void:
	var bolAny: bool = objKnown.knows_floor(intOn)
	if not bolAny and objKnown.fltIntel <= 0.0:
		return
	var vc2Size: Vector2 = objPlan.size_of(intOn)
	var rctHere: Rect2 = trnMap * Rect2(-vc2Size.x * 0.5, objPlan.height_of(intOn), vc2Size.x, TowerPlan.FLT_STOREY - 0.4)
	if intOn == intHere:
		draw_rect(rctHere, Color(COL_SEEN, 0.95))
	elif bolAny:
		draw_rect(rctHere, COL_TOLD.lerp(COL_SEEN, objKnown.share(intOn) * 0.4))
	else:
		draw_rect(rctHere, COL_PAPER)
	draw_rect(rctHere, COL_WALL if bolAny else Color(COL_EDGE, 0.6), false, 1.0)
	if objPlan.is_top(intOn):
		return
	var strWhat: String = objPlan.arrLevels[intOn].strName if bolAny else "?"
	_words("%d  %s" % [objPlan.storey_of(intOn), strWhat], Vector2(rctHere.position.x + rctHere.size.x * 0.12, rctHere.get_center().y + 5.0), 13, Ui.COL_TEXT if bolAny else Ui.COL_SOFT)
	if intOn == objPlan.last() and objKnown.knows_way_on(intOn):
		var vc2Data: Vector2 = trnMap * Vector2(objPlan.vc3Goal.x, objPlan.height_of(intOn) + 1.8)
		draw_colored_polygon(Transform2D(0.0, vc2Data) * PackedVector2Array([Vector2(0.0, -7.0), Vector2(7.0, 0.0), Vector2(0.0, 7.0), Vector2(-7.0, 0.0)]), COL_GOAL)


func _draw_down(objPlan: DungeonPlan, intOn: int) -> void:
	var fltFrom: float = objPlan.height_of(intOn) + 1.0
	var fltTo: float = objPlan.height_of(intOn + 1) + 1.0
	if objPlan.arrLevels[intOn].enmDown == TowerPlan.Way.LIFT:
		var rctShaft: Rect2 = trnMap * Rect2(-1.6, fltTo, 3.2, fltFrom - fltTo)
		draw_rect(rctShaft, Color(COL_WAY, 0.25))
		draw_rect(rctShaft, COL_WAY, false, 1.5)
		return
	var fltX: float = objPlan.stairs_top(intOn).x
	var intFlights: int = objPlan.storey_of(intOn + 1) - objPlan.storey_of(intOn)
	var pckLine: PackedVector2Array = PackedVector2Array()
	for intI: int in range(intFlights * 2 + 1):
		pckLine.append(trnMap * Vector2(fltX + (1.6 if intI % 2 == 0 else -1.6), lerpf(fltFrom, fltTo, float(intI) / float(intFlights * 2))))
	draw_polyline(pckLine, COL_WAY, 2.5)
