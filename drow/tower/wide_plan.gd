class_name WidePlan
extends TowerPlan
## The wide building: floors nearly three times as big as the Tower's, put together from the hand-made rooms in TowerRooms, and a way through it that
## changes sides on every floor. Plain data, like TowerPlan; Tower builds it.
##
## Each floor has five rooms along its -z side, five along its +z side, two corridors between those, and in the middle four more rooms, open to both
## corridors, and the block with the lift that takes you out. The way down is always at the other end from where you came in: stairs, once a lift
## that passes three floors, and once stairs three floors long in a shaft of their own, with a camera (the quiet way in) that has its switch on the floor above.

const INT_COLUMNS: int = 5
const FLT_COLUMN: float = 12.0
## The middles of the rows of rooms, and the corridors' walls.
const FLT_SIDE_Z: float = 14.125
const FLT_WALL_OUT: float = 8.5
const FLT_WALL_IN: float = 5.5
const FLT_CORRIDOR: float = 7.0
## The stairs: their middle this far from the middle of the building, and the second flight of the long ones beside it.
const FLT_STAIRS_X: float = 28.4
const FLT_SECOND_X: float = 25.7
## Their shaft, along z, either way from its middle.
const FLT_SHAFT_HALF: float = 5.5
## Floors passed by the lift and by the long stairs, not made.
const INT_LIFT_PASSES: int = 3
const INT_STAIRS_PASS: int = 2
const FLT_DOOR_WIDE: float = 1.8
const FLT_HIGH: float = FLT_STOREY - FLT_SLAB
const FLT_THIN: float = 0.07
## Big fans, in the walls at the two ends of a floor: how many a floor has (one of these), how high their middle is, and how far from the middle of the building.
const ARR_FANS: Array[int] = [0, 1, 1, 2]
const FLT_FAN_HIGH: float = 2.45
const FLT_FAN_X: float = 29.62


## A way down: at which end (-1, 1), in which row (-1: along -z, 1: along +z).
class Link:
	extends RefCounted
	var fltEnd: float = 1.0
	var fltRow: float = 1.0
	var enmWay: Way = Way.STAIRS

	func column() -> int:
		return 0 if fltEnd < 0.0 else INT_COLUMNS - 1

	func middle() -> Vector2:
		return Vector2(fltEnd * FLT_STAIRS_X, fltRow * FLT_SIDE_Z)

	## The lift's cabin: at the back of its place, its door towards -z.
	func cabin() -> Vector2:
		return Vector2(fltEnd * 27.4, fltRow * FLT_SIDE_Z + 3.4)


## What is in one place of a floor: a room (one twice as wide is in both its places), or a way down.
class Slot:
	extends RefCounted
	var objRoom: TowerRooms.Room
	var bolLink: bool = false
	## The first and last column it covers.
	var intFrom: int = 0
	var intTo: int = 0
	## Mirrored (-1) or as drawn (1).
	var fltFlip: float = 1.0
	## Nobody gets in (DungeonPlan).
	var bolSealed: bool = false


var arrLinks: Array[Link] = []
var arrKinds: Array[TowerRooms.Kind] = []
var arrHeights: Array[float] = []


static func build(intSeed: int, intNewFloors: int, bolNewQuiet: bool) -> WidePlan:
	var objOut: WidePlan = WidePlan.new()
	objOut.objRandom.seed = intSeed
	objOut.intFloors = maxi(intNewFloors, 3)
	objOut.bolQuiet = bolNewQuiet
	objOut.fltLong = 60.0
	objOut.fltDeep = 40.0
	objOut.vc2Lift = Vector2(0.0, -3.7)
	objOut._choose()
	for intLevel: int in range(objOut.intFloors + 1):
		objOut._level(intLevel)
	objOut._hang_fans(intSeed, 1)
	return objOut


## The way down and what is on each floor, before anything is built.
func _choose() -> void:
	var fltEnd: float = -1.0 if objRandom.randf() < 0.5 else 1.0
	vc2Pad = Vector2(-fltEnd * 14.0, 6.0)
	for intI: int in range(intFloors):
		var objLink: Link = Link.new()
		objLink.fltEnd = fltEnd
		objLink.fltRow = -1.0 if objRandom.randf() < 0.5 else 1.0
		arrLinks.append(objLink)
		fltEnd = -fltEnd
	# From the roof it is always stairs; of the others one is the lift, one the long stairs.
	var intLiftAt: int = objRandom.randi_range(1, intFloors - 1)
	var intLongAt: int = objRandom.randi_range(1, intFloors - 2)
	if intLongAt >= intLiftAt:
		intLongAt += 1
	arrLinks[intLiftAt].enmWay = Way.LIFT
	arrLinks[intLongAt].enmWay = Way.LONG_STAIRS
	var arrPool: Array[TowerRooms.Kind] = [TowerRooms.Kind.OFFICES, TowerRooms.Kind.LABS, TowerRooms.Kind.FLATS, TowerRooms.Kind.SERVERS, TowerRooms.Kind.GUARDS,
		TowerRooms.Kind.STORES, TowerRooms.Kind.BOARD, TowerRooms.Kind.EMPTY]
	for intI: int in range(1, intFloors):
		if arrPool.is_empty():
			arrPool.append(TowerRooms.Kind.OFFICES)
		arrKinds.append(arrPool.pop_at(objRandom.randi_range(0, arrPool.size() - 1)))
	arrKinds.append(TowerRooms.Kind.VAULT)
	arrHeights.resize(intFloors + 1)
	arrHeights[intFloors] = FLT_FOOT
	for intI: int in range(intFloors - 1, -1, -1):
		arrHeights[intI] = arrHeights[intI + 1] + FLT_STOREY * float(1 + _passes(intI))


## How many floors that aren't made are between a level and the next one down.
func _passes(intLevel: int) -> int:
	match arrLinks[intLevel].enmWay:
		Way.LIFT:
			return INT_LIFT_PASSES
		Way.LONG_STAIRS:
			return INT_STAIRS_PASS
	return 0


func height_of(intLevel: int) -> float:
	return arrHeights[intLevel]


## On the long stairs you are on the floor above until the last flight.
func level_at(fltY: float) -> int:
	for intLevel: int in range(intFloors):
		if fltY > arrHeights[intLevel + 1] + FLT_STOREY - 1.0:
			return intLevel
	return intFloors


func storey_of(intLevel: int) -> int:
	var intOut: int = 0
	for intI: int in range(intLevel):
		intOut += 1 + _passes(intI)
	return intOut


## The cabin of the lift down from a level: up there, or where it arrives.
func cabin_of(intLevel: int, _bolBelow: bool) -> Vector2:
	return arrLinks[intLevel].cabin()


## For a lift: in front of its doors, above and below.
func stairs_top(intLevel: int) -> Vector3:
	var objLink: Link = arrLinks[intLevel]
	var vc2At: Vector2 = cabin_of(intLevel, false) - Vector2(0.0, FLT_LIFT_HALF + 1.3) if objLink.enmWay == Way.LIFT else objLink.middle() - Vector2(0.0, FLT_STAIR_HALF + 1.0)
	return Vector3(vc2At.x, height_of(intLevel), vc2At.y)


func stairs_foot(intLevel: int) -> Vector3:
	var objLink: Link = arrLinks[intLevel]
	var vc2At: Vector2 = cabin_of(intLevel, true) - Vector2(0.0, FLT_LIFT_HALF + 1.3) if objLink.enmWay == Way.LIFT else objLink.middle() + Vector2(0.0, FLT_STAIR_HALF + 1.0)
	return Vector3(vc2At.x, height_of(intLevel + 1), vc2At.y)


# ---------------------------------------------------------------- one level

func _level(intLevel: int) -> void:
	objNow = Level.new()
	objNow.fltY = height_of(intLevel)
	arrLevels.append(objNow)
	objNow.intPick = arrLevels.size()
	arrTaken.clear()
	_slab(intLevel)
	if intLevel < intFloors:
		objNow.enmDown = arrLinks[intLevel].enmWay
		_way_down(arrLinks[intLevel])
	if intLevel == 0:
		_wide_roof()
		return
	_way_in(arrLinks[intLevel - 1])
	_outside()
	_fill_floor(intLevel)
	if intLevel == intFloors:
		_foot()


## Up to the outer walls of the floor below, which reach as high as this, with a hole over the stairs.
func _slab(intLevel: int) -> void:
	var intLook: int = Look.DARK if intLevel == 0 else Look.FLOOR
	if intLevel == intFloors:
		_span(Vector3(-fltLong * 0.5, -FLT_SLAB, -fltDeep * 0.5), Vector3(fltLong * 0.5, 0.0, fltDeep * 0.5), intLook)
		return
	var objLink: Link = arrLinks[intLevel]
	_slab_with_hole(0.0, objLink, objLink.enmWay != Way.LIFT, intLook)
	var intPasses: int = _passes(intLevel)
	if intPasses > 0:
		# The floors that are passed: their outer walls, and the ceiling of the next one that is made.
		var fltLow: float = -FLT_STOREY * float(intPasses)
		_slab_with_hole(fltLow, objLink, objLink.enmWay == Way.LONG_STAIRS, Look.FLOOR)
		_blind_floors(fltLow, intPasses)


func _slab_with_hole(fltTop: float, objLink: Link, bolHole: bool, intLook: int) -> void:
	var fltX: float = fltLong * 0.5 - FLT_WALL
	var fltZ: float = fltDeep * 0.5 - FLT_WALL
	if not bolHole:
		_span(Vector3(-fltX, fltTop - FLT_SLAB, -fltZ), Vector3(fltX, fltTop, fltZ), intLook)
		return
	var fltEnd: float = objLink.fltEnd
	var fltIn: float = FLT_STAIRS_X - FLT_STAIR_WIDE * 0.5
	var fltOut: float = FLT_STAIRS_X + FLT_STAIR_WIDE * 0.5
	var fltAt: float = objLink.middle().y
	_span(Vector3(-fltEnd * fltX, fltTop - FLT_SLAB, -fltZ), Vector3(fltEnd * fltIn, fltTop, fltZ), intLook)
	_span(Vector3(fltEnd * fltIn, fltTop - FLT_SLAB, -fltZ), Vector3(fltEnd * fltX, fltTop, fltAt - FLT_STAIR_HALF), intLook)
	_span(Vector3(fltEnd * fltIn, fltTop - FLT_SLAB, fltAt + FLT_STAIR_HALF), Vector3(fltEnd * fltX, fltTop, fltZ), intLook)
	_span(Vector3(fltEnd * fltOut, fltTop - FLT_SLAB, fltAt - FLT_STAIR_HALF), Vector3(fltEnd * fltX, fltTop, fltAt + FLT_STAIR_HALF), intLook)


## From outside, floors like the others, some of their windows lit.
func _blind_floors(fltLow: float, intPasses: int) -> void:
	for fltSide: float in [-1.0, 1.0]:
		for bolLong: bool in [true, false] as Array[bool]:
			var fltOut: float = (fltDeep if bolLong else fltLong) * 0.5
			var fltHalf: float = (fltLong if bolLong else fltDeep) * 0.5
			_ring(bolLong, fltSide, fltOut - FLT_WALL, fltOut, fltHalf, fltLow, 0.0, Look.DARK)
			for intI: int in range(intPasses):
				var fltFloor: float = fltLow + FLT_STOREY * float(intI)
				_ring(bolLong, fltSide, fltOut, fltOut + 0.03, fltHalf, fltFloor + FLT_STOREY - 0.12, fltFloor + FLT_STOREY - 0.06, Look.TRIM, false)
				var intWindows: int = roundi(fltHalf * 0.5)
				for intW: int in range(intWindows):
					var fltAt: float = lerpf(-fltHalf, fltHalf, (float(intW) + 0.5) / float(intWindows))
					var vc3At: Vector3 = Vector3(fltAt, fltFloor + 2.1, fltSide * (fltOut + 0.01))
					_add(vc3At if bolLong else Vector3(vc3At.z, vc3At.y, vc3At.x), Vector3(3.4, 2.3, 0.04) if bolLong else Vector3(0.04, 2.3, 3.4),
						Look.SCREEN if objRandom.randf() < 0.3 else Look.METAL, false)


# ---------------------------------------------------------------- the ways down

## Seen from the floor it leaves from.
func _way_down(objLink: Link) -> void:
	var vc2At: Vector2 = objLink.middle()
	if objLink.enmWay == Way.LIFT:
		_shaft_at(objLink.cabin(), true, FLT_HIGH)
		_mark(objLink.cabin())
		return
	_flight_at(Vector3(vc2At.x, 0.0, vc2At.y), 1.0)
	if arrLevels.size() > 1: # On the roof the hut's walls are the railing.
		var fltIn: float = objLink.fltEnd * (FLT_STAIRS_X - FLT_STAIR_WIDE * 0.5 - 0.1)
		var fltWall: float = objLink.fltEnd * (fltLong * 0.5 - 0.15)
		_span(Vector3(fltIn - 0.06, 0.0, vc2At.y - FLT_STAIR_HALF), Vector3(fltIn + 0.06, 1.05, vc2At.y + FLT_STAIR_HALF), Look.METAL)
		_span(Vector3(fltIn, 0.0, vc2At.y + FLT_STAIR_HALF), Vector3(fltWall, 1.05, vc2At.y + FLT_STAIR_HALF + 0.12), Look.METAL)
		_span(Vector3(fltIn - 0.07, 1.05, vc2At.y - FLT_STAIR_HALF + 0.01), Vector3(fltIn + 0.07, 1.09, vc2At.y + FLT_STAIR_HALF - 0.01), Look.TRIM, false)
	if objLink.enmWay == Way.LONG_STAIRS:
		_long_shaft(objLink)


## The second and third flight of the long stairs, back and forth in a closed shaft, with a landing after the first. After the second you stand on the ceiling of the floor you are going to.
func _long_shaft(objLink: Link) -> void:
	var fltEnd: float = objLink.fltEnd
	var fltAt: float = objLink.middle().y
	var fltLow: float = -FLT_STOREY * float(INT_STAIRS_PASS)
	_flight_at(Vector3(fltEnd * FLT_SECOND_X, -FLT_STOREY, fltAt), -1.0)
	_flight_at(Vector3(fltEnd * FLT_STAIRS_X, fltLow, fltAt), 1.0)
	var fltIn: float = fltEnd * (FLT_SECOND_X - FLT_STAIR_WIDE * 0.5)
	var fltOut: float = fltEnd * (fltLong * 0.5 - FLT_WALL)
	_span(Vector3(fltIn, -FLT_STOREY - 0.25, fltAt + FLT_STAIR_HALF), Vector3(fltOut, -FLT_STOREY, fltAt + FLT_SHAFT_HALF), Look.FLOOR)
	_span(Vector3(fltIn - fltEnd * 0.2, fltLow, fltAt - FLT_SHAFT_HALF - 0.2), Vector3(fltIn, -FLT_SLAB, fltAt + FLT_SHAFT_HALF + 0.2), Look.WALL)
	for fltSide: float in [-1.0, 1.0]:
		_span(Vector3(fltIn, fltLow, fltAt + fltSide * FLT_SHAFT_HALF), Vector3(fltOut, -FLT_SLAB, fltAt + fltSide * (FLT_SHAFT_HALF + 0.2)), Look.WALL)
	var fltBetween: float = fltEnd * (FLT_STAIRS_X + FLT_SECOND_X) * 0.5
	_span(Vector3(fltBetween - 0.1, fltLow, fltAt - FLT_STAIR_HALF), Vector3(fltBetween + 0.1, -FLT_SLAB, fltAt + FLT_STAIR_HALF), Look.WALL)
	for fltY: float in [-FLT_STOREY, fltLow] as Array[float]:
		var fltLampZ: float = fltAt + (FLT_SHAFT_HALF - 0.03 if fltY == -FLT_STOREY else -FLT_SHAFT_HALF + 0.03)
		_add(Vector3(fltBetween, fltY + 2.7, fltLampZ), Vector3(2.4, 0.14, 0.06), Look.LAMP, false)
		objNow.arrLamps.append(Vector3(fltBetween, objNow.fltY + fltY + 2.4, fltAt + (4.4 if fltY == -FLT_STOREY else -4.4)))
	if bolQuiet: # Over the landing, looking up the first flight and down the second.
		var objEye: Eye = Eye.new()
		objEye.vc3At = Vector3(fltEnd * FLT_SECOND_X, objNow.fltY - FLT_STOREY + 3.1, fltAt + FLT_SHAFT_HALF - 0.35)
		objEye.fltYaw = 0.35 * -fltEnd
		objEye.fltSweep = 0.5
		objNow.arrEyes.append(objEye)


## Seen from the floor it comes down to: a wall hides the stairs until their foot.
func _way_in(objLink: Link) -> void:
	if objLink.enmWay == Way.LIFT:
		_shaft_at(objLink.cabin(), true, FLT_HIGH)
		_mark(objLink.cabin())
		return
	var fltAt: float = objLink.middle().y
	var fltIn: float = objLink.fltEnd * (FLT_STAIRS_X - FLT_STAIR_WIDE * 0.5 - 0.1)
	var fltWall: float = objLink.fltEnd * (fltLong * 0.5 - 0.15)
	_span(Vector3(fltIn - 0.1, 0.0, fltAt - FLT_STAIR_HALF), Vector3(fltIn + 0.1, FLT_HIGH, fltAt + FLT_STAIR_HALF), Look.WALL)
	_span(Vector3(fltIn, 0.0, fltAt - FLT_STAIR_HALF), Vector3(fltWall, FLT_HIGH, fltAt - FLT_STAIR_HALF + 0.2), Look.WALL)
	_span(Vector3(fltIn - 0.12, 2.6, fltAt - FLT_STAIR_HALF + 0.01), Vector3(fltIn + 0.12, 2.66, fltAt + FLT_STAIR_HALF - 0.01), Look.TRIM, false)


## A strip of light over a lift you can take.
func _mark(vc2Cabin: Vector2) -> void:
	_add(Vector3(vc2Cabin.x, FLT_DOOR_HIGH + 0.35, vc2Cabin.y - FLT_LIFT_HALF - 0.21), Vector3(1.6, 0.16, 0.06), Look.LAMP, false)


# ---------------------------------------------------------------- fans

## Hangs the fans, once all floors are made, by a dice of their own: a building has the same rooms with them as without.
func _hang_fans(intSeed: int, intFirst: int) -> void:
	var objDice: RandomNumberGenerator = RandomNumberGenerator.new()
	objDice.seed = hash([intSeed, "fans"])
	for intLevel: int in range(intFirst, intFloors + 1):
		var arrFree: Array[Fan] = []
		for fltEnd: float in [-1.0, 1.0] as Array[float]:
			for fltZ: float in [-FLT_SIDE_Z, -FLT_CORRIDOR, 0.0, FLT_CORRIDOR, FLT_SIDE_Z] as Array[float]:
				if _has_fan_room(intLevel, fltEnd, fltZ):
					var objFan: Fan = Fan.new()
					objFan.vc3At = Vector3(fltEnd * FLT_FAN_X, height_of(intLevel) + FLT_FAN_HIGH, fltZ)
					objFan.fltYaw = -fltEnd * PI * 0.5
					arrFree.append(objFan)
		for intI: int in range(ARR_FANS[objDice.randi_range(0, ARR_FANS.size() - 1)]):
			if arrFree.is_empty():
				break
			var objOne: Fan = arrFree.pop_at(objDice.randi_range(0, arrFree.size() - 1))
			arrLevels[intLevel].arrFans.append(objOne)
			# Not two that blow at each other.
			arrFree = arrFree.filter(func(objOther: Fan) -> bool: return not is_equal_approx(objOther.vc3At.z, objOne.vc3At.z))


## Whether nothing is in the way there: of its wind, of the button under it, and of you at that.
func _has_fan_room(intLevel: int, fltEnd: float, fltZ: float) -> bool:
	var fltY: float = height_of(intLevel)
	for objArea: Area in arrLevels[intLevel].arrAreas:
		if objArea.enmWhat != AreaKind.ROOM and objArea.enmWhat != AreaKind.HALL and objArea.rctAt.has_point(Vector2(fltEnd * 28.5, fltZ)):
			return false
	for objLink: Link in [arrLinks[intLevel - 1], arrLinks[intLevel] if intLevel < intFloors else null] as Array[Link]:
		if objLink != null and objLink.fltEnd == fltEnd and is_equal_approx(objLink.fltRow * FLT_SIDE_Z, fltZ):
			return false
	var aabClear: AABB = AABB(Vector3(minf(fltEnd * 26.0, fltEnd * 29.5), fltY + 0.15, fltZ - 1.1), Vector3(3.5, 3.4, 2.2))
	for objPart: Part in arrLevels[intLevel].arrParts:
		if aabClear.intersects(AABB(objPart.vc3At - objPart.vc3Size * 0.5, objPart.vc3Size)):
			return false
	return true


# ---------------------------------------------------------------- the rooms on a floor

func _fill_floor(intLevel: int) -> void:
	var enmKind: TowerRooms.Kind = arrKinds[intLevel - 1]
	objNow.strName = TowerRooms.DIC_NAMES[enmKind]
	objNow.colLamp = TowerRooms.DIC_LAMPS[enmKind]
	var objIn: Link = arrLinks[intLevel - 1]
	var objOut: Link = arrLinks[intLevel] if intLevel < intFloors else null
	# The cameras' switch is near where you come in: on the floor over the long stairs, on that with the vault, and where there is one in a corridor.
	var bolCorridorEye: bool = objRandom.randf() < 0.6
	var bolWatched: bool = bolCorridorEye or enmKind == TowerRooms.Kind.VAULT or objOut != null and objOut.enmWay == Way.LONG_STAIRS
	var dicRows: Dictionary[float, Array] = {}
	for fltRow: float in [-1.0, 1.0] as Array[float]:
		var arrSlots: Array[Slot] = []
		arrSlots.resize(INT_COLUMNS)
		dicRows[fltRow] = arrSlots
	for objLink: Link in [objIn, objOut] as Array[Link]:
		if objLink != null:
			var objSlot: Slot = _slot(null, objLink.column(), objLink.column())
			objSlot.bolLink = true
			dicRows[objLink.fltRow][objLink.column()] = objSlot
	if enmKind == TowerRooms.Kind.VAULT: # As far from the way in as it goes.
		var intVault: int = 0 if objIn.fltEnd > 0.0 else INT_COLUMNS - 2
		_place(dicRows[-1.0 if objRandom.randf() < 0.5 else 1.0], intVault, _pick(TowerRooms.Kind.VAULT, TowerRooms.INT_WIDER))
	if bolWatched:
		_place(dicRows[-1.0 if objRandom.randf() < 0.5 else 1.0], 1 if objIn.fltEnd < 0.0 else INT_COLUMNS - 2, _pick(TowerRooms.Kind.SECURITY, TowerRooms.INT_WIDE))
	var arrUsed: Array[TowerRooms.Room] = []
	for fltRow: float in dicRows:
		_choose_rooms(dicRows[fltRow], enmKind, arrUsed)
	for fltRow: float in dicRows:
		_build_row(dicRows[fltRow], fltRow)
	_build_middle()
	_build_corridors(objIn, bolCorridorEye)


func _slot(objRoom: TowerRooms.Room, intFrom: int, intTo: int) -> Slot:
	var objSlot: Slot = Slot.new()
	objSlot.objRoom = objRoom
	objSlot.intFrom = intFrom
	objSlot.intTo = intTo
	return objSlot


func _place(arrSlots: Array[Slot], intColumn: int, objRoom: TowerRooms.Room) -> void:
	var intTo: int = intColumn + (1 if objRoom.wide() == TowerRooms.INT_WIDER else 0)
	var objSlot: Slot = _slot(objRoom, intColumn, intTo)
	for intI: int in range(intColumn, intTo + 1):
		arrSlots[intI] = objSlot


## One of a kind, rather one that isn't on this floor yet; null if there is none that wide.
func _pick(enmKind: TowerRooms.Kind, intWide: int, arrUsed: Array[TowerRooms.Room] = []) -> TowerRooms.Room:
	var arrOf: Array[TowerRooms.Room] = TowerRooms.of(enmKind, intWide)
	if arrOf.is_empty():
		return null
	var arrNew: Array[TowerRooms.Room] = arrOf.filter(func(objRoom: TowerRooms.Room) -> bool: return not arrUsed.has(objRoom))
	if not arrNew.is_empty():
		arrOf = arrNew
	return arrOf[objRandom.randi_range(0, arrOf.size() - 1)]


## What goes in the places that are left: mostly rooms of the floor's own kind, some of another.
func _choose_rooms(arrSlots: Array[Slot], enmKind: TowerRooms.Kind, arrUsed: Array[TowerRooms.Room]) -> void:
	const ARR_OTHERS: Array[TowerRooms.Kind] = [TowerRooms.Kind.OFFICES, TowerRooms.Kind.STORES, TowerRooms.Kind.SERVERS, TowerRooms.Kind.GUARDS]
	for intI: int in range(INT_COLUMNS):
		if arrSlots[intI] != null:
			continue
		var enmOne: TowerRooms.Kind = enmKind
		if enmKind == TowerRooms.Kind.VAULT or objRandom.randf() < 0.2:
			enmOne = ARR_OTHERS[objRandom.randi_range(0, ARR_OTHERS.size() - 1)]
		var objRoom: TowerRooms.Room = null
		if intI + 1 < INT_COLUMNS and arrSlots[intI + 1] == null and objRandom.randf() < 0.4:
			objRoom = _pick(enmOne, TowerRooms.INT_WIDER, arrUsed)
			if objRoom != null and arrUsed.has(objRoom): # A big one only once.
				objRoom = null
		if objRoom == null:
			objRoom = _pick(enmOne, TowerRooms.INT_WIDE, arrUsed)
		arrUsed.append(objRoom)
		_place(arrSlots, intI, objRoom)


## For _zone().
static func _looks_of(objSlot: Slot) -> int:
	return objSlot.objRoom.enmKind if objSlot.objRoom != null else -1


static func _column_x(intColumn: int) -> float:
	return (float(intColumn) - float(INT_COLUMNS - 1) * 0.5) * FLT_COLUMN


## The rooms along one side, the walls between them and to the corridor, and the doors.
func _build_row(arrSlots: Array[Slot], fltRow: float) -> void:
	var fltFar: float = fltRow * (fltDeep * 0.5 - 0.15)
	var fltWall: float = fltRow * FLT_WALL_OUT
	var intI: int = 0
	while intI < INT_COLUMNS:
		var objSlot: Slot = arrSlots[intI]
		var fltMiddle: float = (_column_x(objSlot.intFrom) + _column_x(objSlot.intTo)) * 0.5
		var fltFrom: float = maxf(_column_x(objSlot.intFrom) - FLT_COLUMN * 0.5, -fltLong * 0.5 + 0.15)
		var fltTo: float = minf(_column_x(objSlot.intTo) + FLT_COLUMN * 0.5, fltLong * 0.5 - 0.15)
		var arrDoors: Array[float] = []
		var bolOpen: bool = false
		if objSlot.bolLink:
			_lobby(objSlot.intFrom, fltRow)
			arrDoors = [fltMiddle + (2.6 if objSlot.intFrom == 0 else -2.6)]
		else:
			bolOpen = objSlot.objRoom.bolOpen
			var bolFlip: bool = objRandom.randf() < 0.5
			_furnish(objSlot.objRoom, Vector2(fltMiddle, fltRow * FLT_SIDE_Z), -1.0 if bolFlip else 1.0, -fltRow,
				Rect2(fltFrom + 0.05, minf(fltWall, fltFar), fltTo - fltFrom - 0.1, absf(fltFar - fltWall)))
			arrDoors = _doors_of(objSlot.objRoom, TowerRooms.INT_DEEP - 1, fltMiddle, -1.0 if bolFlip else 1.0)
		if not bolOpen:
			_wall_line(false, fltWall, fltFrom, fltTo, arrDoors, true)
		# To the next one: nothing between two open ones, or else a wall, sometimes with a door.
		if objSlot.intTo < INT_COLUMNS - 1:
			var objNext: Slot = arrSlots[objSlot.intTo + 1]
			if not (bolOpen and not objNext.bolLink and objNext.objRoom.bolOpen):
				var arrSide: Array[float] = []
				if objRandom.randf() < 0.5:
					arrSide.append(fltRow * FLT_SIDE_Z)
				var fltNear: float = fltRow * (FLT_WALL_OUT + 0.1 if not bolOpen or objNext.bolLink or not objNext.objRoom.bolOpen else FLT_WALL_OUT)
				_wall_line(true, fltTo, minf(fltNear, fltFar), maxf(fltNear, fltFar), arrSide, true)
		_zone(Vector2(fltFrom, fltWall), Vector2(fltTo, fltFar), _looks_of(objSlot))
		for intC: int in range(objSlot.intFrom, objSlot.intTo + 1):
			_lamp(_column_x(intC), fltRow * FLT_SIDE_Z)
		intI = objSlot.intTo + 1


## The four rooms in the middle, and the block with the lift.
func _build_middle() -> void:
	var arrUsed: Array[TowerRooms.Room] = []
	const FLT_IN: float = FLT_WALL_IN
	for intI: int in range(INT_COLUMNS):
		var fltMiddle: float = _column_x(intI)
		var fltFrom: float = maxf(fltMiddle - FLT_COLUMN * 0.5, -fltLong * 0.5 + 0.15)
		var fltTo: float = minf(fltMiddle + FLT_COLUMN * 0.5, fltLong * 0.5 - 0.15)
		if intI == (INT_COLUMNS - 1) >> 1:
			_core_block(fltFrom, fltTo)
			continue
		var objRoom: TowerRooms.Room = _pick(TowerRooms.Kind.CORE, TowerRooms.INT_WIDE, arrUsed)
		arrUsed.append(objRoom)
		var fltFlip: float = -1.0 if objRandom.randf() < 0.5 else 1.0
		_zone(Vector2(fltFrom, -FLT_IN), Vector2(fltTo, FLT_IN), objRoom.enmKind)
		_furnish(objRoom, Vector2(fltMiddle, 0.0), fltFlip, 1.0, Rect2(fltFrom + 0.05, -FLT_IN, fltTo - fltFrom - 0.1, FLT_IN * 2.0))
		if not objRoom.bolOpen:
			_wall_line(false, -FLT_IN, fltFrom, fltTo, _doors_of(objRoom, 0, fltMiddle, fltFlip), true)
			_wall_line(false, FLT_IN, fltFrom, fltTo, _doors_of(objRoom, TowerRooms.INT_DEEP - 1, fltMiddle, fltFlip), true)
		if intI == 0 or intI == INT_COLUMNS - 2: # Between the two at an end.
			var arrSide: Array[float] = []
			if objRandom.randf() < 0.5:
				arrSide.append(0.0)
			_wall_line(true, fltTo, -FLT_IN + 0.1, FLT_IN - 0.1, arrSide, true)
		_lamp(fltMiddle, 0.0)


## Closed on all sides but for the lift's door, which only opens on the floor of the objective.
func _core_block(fltFrom: float, fltTo: float) -> void:
	const FLT_IN: float = FLT_WALL_IN
	_lift_shaft(arrLevels.size() - 1 == last())
	var fltOut: float = FLT_LIFT_HALF + 0.2
	var fltFront: float = -FLT_IN - 0.1
	_span(Vector3(fltFrom - 0.1, 0.0, fltFront), Vector3(-fltOut, FLT_HIGH, FLT_IN + 0.1), Look.WALL)
	_span(Vector3(fltOut, 0.0, fltFront), Vector3(fltTo + 0.1, FLT_HIGH, FLT_IN + 0.1), Look.WALL)
	_span(Vector3(-fltOut, 0.0, vc2Lift.y + FLT_LIFT_HALF + 0.15), Vector3(fltOut, FLT_HIGH, FLT_IN + 0.1), Look.WALL)
	_add(Vector3(0.0, 1.2, FLT_IN + 0.11), Vector3(11.0, 0.05, 0.04), Look.TRIM, false)
	for fltSide: float in [-1.0, 1.0]:
		_add(Vector3(fltSide * 4.0, 1.2, fltFront - 0.01), Vector3(3.6, 0.05, 0.04), Look.TRIM, false)
	arrFills.append(AABB(Vector3(fltFrom, objNow.fltY, fltFront + 0.2), Vector3(-fltOut - fltFrom, 0.0, FLT_IN * 2.0)))
	arrFills.append(AABB(Vector3(fltOut, objNow.fltY, fltFront + 0.2), Vector3(fltTo - fltOut, 0.0, FLT_IN * 2.0)))
	arrFills.append(AABB(Vector3(-fltOut, objNow.fltY, vc2Lift.y + FLT_LIFT_HALF + 0.2), Vector3(fltOut * 2.0, 0.0, FLT_IN - vc2Lift.y - FLT_LIFT_HALF - 0.2)))


## The corridors: a wall with a door across each, here and there, so that nobody looks down the whole of it; low things to hide behind; a camera.
func _build_corridors(objIn: Link, bolEye: bool) -> void:
	var fltEyeRow: float = -1.0 if objRandom.randf() < 0.5 else 1.0
	for fltRow: float in [-1.0, 1.0] as Array[float]:
		var arrFree: Array[int] = []
		for intI: int in range(1, INT_COLUMNS):
			if _is_free_across(_column_x(intI) - FLT_COLUMN * 0.5, fltRow):
				arrFree.append(intI)
		var intAcross: int = arrFree[objRandom.randi_range(0, arrFree.size() - 1)] if not arrFree.is_empty() else -1
		for intI: int in arrFree:
			if intI != intAcross and objRandom.randf() > 0.25:
				continue
			var fltX: float = _column_x(intI) - FLT_COLUMN * 0.5
			_wall_line(true, fltX, fltRow * FLT_CORRIDOR - 1.4, fltRow * FLT_CORRIDOR + 1.4, [fltRow * FLT_CORRIDOR] as Array[float], objRandom.randf() < 0.7)
			if bolQuiet and bolEye and fltRow == fltEyeRow and intI == intAcross: # Over it, looking the way you come from.
				_camera(fltX + objIn.fltEnd * 0.5, fltRow * FLT_CORRIDOR, -PI * 0.5 * objIn.fltEnd, 0.35)
		for intI: int in range(INT_COLUMNS):
			_add(Vector3(_column_x(intI), FLT_HIGH - 0.03, fltRow * FLT_CORRIDOR), Vector3(4.0, 0.05, 0.16), Look.LAMP, false)
			objNow.arrDim.append(Vector3(_column_x(intI), objNow.fltY + FLT_HIGH - 0.6, fltRow * FLT_CORRIDOR))
			if objRandom.randf() < 0.55:
				_corridor_cover(_column_x(intI) + objRandom.randf_range(-3.5, 3.5), fltRow)


## Whether no door to this corridor is where a wall across it would stand.
func _is_free_across(fltX: float, fltRow: float) -> bool:
	for objDoor: Door in objNow.arrDoors:
		if not objDoor.bolAcross and absf(objDoor.vc3At.z - fltRow * FLT_CORRIDOR) < 2.0 and absf(objDoor.vc3At.x - fltX) < FLT_DOOR_WIDE * 0.5 + 0.6:
			return false
	return true


## Against one of the corridor's walls, if no door is there: enough to crouch behind, with room to pass.
func _corridor_cover(fltX: float, fltRow: float) -> void:
	var fltSide: float = -1.0 if objRandom.randf() < 0.5 else 1.0
	var fltZ: float = fltRow * FLT_CORRIDOR + fltSide * 1.02
	var rctWant: Rect2 = Rect2(fltX - 1.9, fltZ - 0.8, 3.8, 1.6)
	for objDoor: Door in objNow.arrDoors:
		if rctWant.has_point(Vector2(objDoor.vc3At.x, objDoor.vc3At.z + (0.0 if objDoor.bolAcross else -signf(objDoor.vc3At.z - fltRow * FLT_CORRIDOR) * 0.4))):
			return
	if absf(fltX) < 3.4 and fltRow < 0.0: # Before the lift.
		return
	if objRandom.randf() < 0.5:
		_stand(fltX, fltZ, Vector3(1.8, 0.95, 0.66), Look.DARK)
		_add(Vector3(fltX, 1.12, fltZ), Vector3(1.66, 0.42, 0.52), Look.PLANT, false)
	else:
		_stand(fltX, fltZ, Vector3(1.4, 1.2, 0.7), Look.METAL)


func _lamp(fltX: float, fltZ: float) -> void:
	_add(Vector3(fltX, FLT_HIGH - 0.03, fltZ), Vector3(5.0, 0.05, 0.22), Look.LAMP, false)
	objNow.arrLamps.append(Vector3(fltX, objNow.fltY + FLT_HIGH - 0.7, fltZ))


## A wall along x (at a z) or, bolAcross, along z (at an x), with doorways at these spots along it, and sliding doors in them.
func _wall_line(bolAcross: bool, fltAt: float, fltFrom: float, fltTo: float, arrDoors: Array[float], bolSliding: bool) -> void:
	arrDoors.sort()
	var fltHalf: float = FLT_DOOR_WIDE * 0.5
	var fltStart: float = fltFrom
	for fltDoor: float in arrDoors + [INF] as Array[float]:
		var fltEnd: float = minf(fltDoor - fltHalf, fltTo)
		_strip(bolAcross, fltAt, 0.1, fltStart, fltEnd, 0.0, FLT_HIGH, Look.WALL)
		if fltDoor == INF:
			break
		_strip(bolAcross, fltAt, 0.1, fltDoor - fltHalf, fltDoor + fltHalf, FLT_DOOR_HIGH, FLT_HIGH, Look.WALL)
		_strip(bolAcross, fltAt, 0.13, fltDoor - fltHalf - 0.06, fltDoor + fltHalf + 0.06, FLT_DOOR_HIGH - 0.04, FLT_DOOR_HIGH + 0.02, Look.TRIM, false)
		if bolSliding:
			var objDoor: Door = Door.new()
			objDoor.vc3At = Vector3(fltAt, objNow.fltY, fltDoor) if bolAcross else Vector3(fltDoor, objNow.fltY, fltAt)
			objDoor.fltWide = FLT_DOOR_WIDE
			objDoor.bolAcross = bolAcross
			objNow.arrDoors.append(objDoor)
		fltStart = fltDoor + fltHalf


func _strip(bolAcross: bool, fltAt: float, fltThick: float, fltFrom: float, fltTo: float, fltLow: float, fltHigh: float, intLook: int, bolSolid: bool = true) -> void:
	if fltTo - fltFrom < 0.01:
		return
	if bolAcross:
		_span(Vector3(fltAt - fltThick, fltLow, fltFrom), Vector3(fltAt + fltThick, fltHigh, fltTo), intLook, bolSolid)
	else:
		_span(Vector3(fltFrom, fltLow, fltAt - fltThick), Vector3(fltTo, fltHigh, fltAt + fltThick), intLook, bolSolid)


# ---------------------------------------------------------------- from letters to things

## Where a room's doors are along x.
func _doors_of(objRoom: TowerRooms.Room, intRow: int, fltMiddle: float, fltFlip: float) -> Array[float]:
	var arrOut: Array[float] = []
	var strRow: String = objRoom.arrRows[intRow]
	for intI: int in range(strRow.length()):
		if strRow[intI] == "^":
			arrOut.append(fltMiddle + fltFlip * (float(intI) - float(strRow.length() - 1) * 0.5))
	return arrOut


## fltAway: which way along z the last row is (the corridor). rctIn: the room between its walls, a bit into them.
func _furnish(objRoom: TowerRooms.Room, vc2Middle: Vector2, fltFlip: float, fltAway: float, rctIn: Rect2) -> void:
	_letters(objRoom.arrRows, vc2Middle, fltFlip, fltAway, rctIn)


## Beside the way in or down.
func _lobby(intColumn: int, fltRow: float) -> void:
	var arrRows: Array[String] = []
	arrRows.assign(TowerRooms.ARR_LOBBIES[objRandom.randi_range(0, TowerRooms.ARR_LOBBIES.size() - 1)])
	var fltEnd: float = -1.0 if intColumn == 0 else 1.0
	var vc2Middle: Vector2 = Vector2(fltEnd * 21.0, fltRow * FLT_SIDE_Z)
	_letters(arrRows, vc2Middle, fltEnd, -fltRow, Rect2(vc2Middle - Vector2(2.5, 5.5), Vector2(5.0, 11.0)))


func _letters(arrRows: Array[String], vc2Middle: Vector2, fltFlip: float, fltAway: float, rctIn: Rect2) -> void:
	var intWide: int = arrRows[0].length()
	var intDeep: int = arrRows.size()
	var vc2Half: Vector2 = Vector2(float(intWide), float(intDeep)) * 0.5
	var dicDone: Dictionary[Vector2i, bool] = {}
	for intZ: int in range(intDeep):
		for intX: int in range(intWide):
			var strOne: String = arrRows[intZ][intX]
			if strOne in ".^-|+=H" or dicDone.has(Vector2i(intX, intZ)):
				continue
			# As wide as the same letter goes on, then as deep as all of that does.
			var intTo: int = intX
			while intTo + 1 < intWide and arrRows[intZ][intTo + 1] == strOne and not dicDone.has(Vector2i(intTo + 1, intZ)):
				intTo += 1
			var intDown: int = intZ
			while intDown + 1 < intDeep and arrRows[intDown + 1].substr(intX, intTo - intX + 1) == strOne.repeat(intTo - intX + 1) and not dicDone.has(Vector2i(intX, intDown + 1)):
				intDown += 1
			for intA: int in range(intX, intTo + 1):
				for intB: int in range(intZ, intDown + 1):
					dicDone[Vector2i(intA, intB)] = true
			var vc2Size: Vector2 = Vector2(float(intTo - intX + 1), float(intDown - intZ + 1))
			var vc2At: Vector2 = (Vector2(float(intX), float(intZ)) + vc2Size * 0.5 - vc2Half) * Vector2(fltFlip, fltAway) + vc2Middle
			_thing(strOne, vc2At, vc2Size, fltAway, intDown < intDeep >> 1)
	for bolAcross: bool in [false, true] as Array[bool]:
		_thin_walls(arrRows, bolAcross, vc2Middle, Vector2(fltFlip, fltAway), vc2Half, rctIn)


## The walls and glass inside a room: from the middle of a + to the middle of the next, or to the end of the letters, or, at the edge, to the room's wall.
func _thin_walls(arrRows: Array[String], bolAcross: bool, vc2Middle: Vector2, vc2Way: Vector2, vc2Half: Vector2, rctIn: Rect2) -> void:
	var intLong: int = arrRows.size() if bolAcross else arrRows[0].length()
	var intLines: int = arrRows[0].length() if bolAcross else arrRows.size()
	for intLine: int in range(intLines):
		var strLine: String = ""
		for intI: int in range(intLong):
			strLine += arrRows[intI][intLine] if bolAcross else arrRows[intLine][intI]
		for strWall: String in ["|", "H"] if bolAcross else ["-", "="]:
			var intI: int = 0
			while intI < intLong:
				if not strLine[intI] in strWall + "+":
					intI += 1
					continue
				var intTo: int = intI
				while intTo + 1 < intLong and strLine[intTo + 1] in strWall + "+":
					intTo += 1
				if strLine.substr(intI, intTo - intI + 1).contains(strWall):
					var fltFrom: float = float(intI) + (0.5 if strLine[intI] == "+" else (-1.0 if intI == 0 else 0.0))
					var fltTo: float = float(intTo) + (0.5 if strLine[intTo] == "+" else (2.0 if intTo == intLong - 1 else 1.0))
					var fltLine: float = float(intLine) + 0.5
					var vc2A: Vector2 = ((Vector2(fltLine, fltFrom) if bolAcross else Vector2(fltFrom, fltLine)) - vc2Half) * vc2Way + vc2Middle
					var vc2B: Vector2 = ((Vector2(fltLine, fltTo) if bolAcross else Vector2(fltTo, fltLine)) - vc2Half) * vc2Way + vc2Middle
					vc2A = vc2A.clamp(rctIn.position, rctIn.end)
					vc2B = vc2B.clamp(rctIn.position, rctIn.end)
					var fltA: float = minf(vc2A.y, vc2B.y) if bolAcross else minf(vc2A.x, vc2B.x)
					var fltB: float = maxf(vc2A.y, vc2B.y) if bolAcross else maxf(vc2A.x, vc2B.x)
					var fltAt: float = vc2A.x if bolAcross else vc2A.y
					if strWall in "|-":
						_strip(bolAcross, fltAt, FLT_THIN if bolAcross else FLT_THIN + 0.01, fltA, fltB, 0.0, FLT_HIGH, Look.WALL)
					else:
						_strip(bolAcross, fltAt, 0.05, fltA, fltB, 0.0, 0.12, Look.METAL)
						_strip(bolAcross, fltAt, 0.02, fltA + 0.02, fltB - 0.02, 0.12, 2.5, Look.GLASS)
						_strip(bolAcross, fltAt, 0.05, fltA, fltB, 2.5, 2.6, Look.METAL)
				intI = intTo + 1


## Puts one part of a thing: vc3Off from its middle, turned a quarter if bolTurn.
func _bit(vc2At: Vector2, bolTurn: bool, vc3Off: Vector3, vc3Size: Vector3, intLook: int, bolSolid: bool = true) -> void:
	if bolTurn:
		vc3Off = Vector3(vc3Off.z, vc3Off.y, vc3Off.x)
		vc3Size = Vector3(vc3Size.z, vc3Size.y, vc3Size.x)
	_add(Vector3(vc2At.x, 0.0, vc2At.y) + vc3Off, vc3Size, intLook, bolSolid)


## vc2Size: how many letters. fltAway: towards the corridor. bolFar: it stands in the half of the room away from it, so its back is there.
func _thing(strOne: String, vc2At: Vector2, vc2Size: Vector2, fltAway: float, bolFar: bool) -> void:
	var bolTurn: bool = vc2Size.y > vc2Size.x
	var fltLong2: float = maxf(vc2Size.x, vc2Size.y)
	var fltDeep2: float = minf(vc2Size.x, vc2Size.y)
	var fltBack: float = (-1.0 if bolFar else 1.0) * fltAway
	if bolTurn:
		fltBack = -1.0 if vc2At.x < 0.0 else 1.0
	match strOne:
		"d":
			_bench(vc2At, bolTurn, fltLong2 - 0.2, fltDeep2, fltBack, Look.WOOD)
		"l":
			_bench(vc2At, bolTurn, fltLong2 - 0.2, fltDeep2, fltBack, Look.WHITE)
		"t":
			_bit(vc2At, bolTurn, Vector3(0.0, 0.72, 0.0), Vector3(fltLong2 - 0.3, 0.07, fltDeep2 - 0.2), Look.WOOD)
			_bit(vc2At, bolTurn, Vector3(0.0, 0.34, 0.0), Vector3(fltLong2 - 1.0, 0.68, maxf(fltDeep2 - 0.9, 0.3)), Look.DARK)
			if fltLong2 > 3.0:
				for fltSide: float in [-1.0, 1.0]:
					for intI: int in range(floori(fltLong2 / 1.2)):
						_bit(vc2At, bolTurn, Vector3(-fltLong2 * 0.5 + 0.8 + float(intI) * 1.2, 0.42, fltSide * (fltDeep2 * 0.5 + 0.12)), Vector3(0.45, 0.84, 0.42), Look.CLOTH, false)
		"b":
			_bit(vc2At, bolTurn, Vector3(0.0, 0.53, 0.0), Vector3(fltLong2 - 0.1, 1.06, minf(fltDeep2, 0.8)), Look.WOOD)
			_bit(vc2At, bolTurn, Vector3(0.0, 1.085, 0.0), Vector3(fltLong2, 0.05, minf(fltDeep2, 0.8) + 0.12), Look.METAL, false)
		"r":
			_bit(vc2At, bolTurn, Vector3(0.0, 1.1, 0.0), Vector3(fltLong2, 2.2, minf(fltDeep2, 0.9)), Look.DARK)
			for fltY: float in [0.5, 1.0, 1.5, 2.0]:
				_bit(vc2At, bolTurn, Vector3(0.0, fltY, 0.0), Vector3(fltLong2 - 0.3, 0.03, minf(fltDeep2, 0.9) + 0.02), Look.TRIM, false)
		"k":
			_bit(vc2At, bolTurn, Vector3(0.0, 1.0, 0.0), Vector3(fltLong2 - 0.06, 2.0, 0.6 if fltDeep2 < 1.5 else fltDeep2 - 0.4), Look.METAL)
			for fltY: float in [0.55, 1.1, 1.65]:
				_bit(vc2At, bolTurn, Vector3(0.0, fltY, 0.0), Vector3(fltLong2 - 0.2, 0.05, (0.6 if fltDeep2 < 1.5 else fltDeep2 - 0.4) + 0.03), Look.DARK, false)
		"T":
			_stand(vc2At.x, vc2At.y, Vector3(vc2Size.x - 0.4, 0.5, vc2Size.y - 0.4), Look.METAL)
			_add(Vector3(vc2At.x, 1.4, vc2At.y), Vector3(vc2Size.x - 0.55, 1.8, vc2Size.y - 0.55), Look.GLASS)
			_add(Vector3(vc2At.x, 0.52, vc2At.y), Vector3(vc2Size.x - 0.6, 0.06, vc2Size.y - 0.6), Look.GOO, false)
			_add(Vector3(vc2At.x, 2.4, vc2At.y), Vector3(vc2Size.x - 0.4, 0.2, vc2Size.y - 0.4), Look.METAL)
			# Whatever that was.
			var fltHigh2: float = objRandom.randf_range(0.7, 1.4)
			_add(Vector3(vc2At.x, 0.6 + fltHigh2 * 0.5, vc2At.y), Vector3(0.36, fltHigh2, 0.3), Look.GOO, false)
			_add(Vector3(vc2At.x + objRandom.randf_range(-0.2, 0.2), 0.75 + fltHigh2, vc2At.y), Vector3(0.26, 0.3, 0.26), Look.GOO, false)
		"c", "C":
			var vc3Size: Vector3 = Vector3(vc2Size.x - 0.2, 1.15 if strOne == "c" else 2.3, vc2Size.y - 0.2)
			_stand(vc2At.x, vc2At.y, vc3Size, Look.METAL)
			_add(Vector3(vc2At.x, vc3Size.y * 0.5, vc2At.y), Vector3(vc3Size.x + 0.02, 0.12, vc3Size.z + 0.02), Look.DARK, false)
		"p":
			_stand(vc2At.x, vc2At.y, Vector3(vc2Size.x - 0.15, 0.95, vc2Size.y - 0.15), Look.DARK)
			_add(Vector3(vc2At.x, 1.12, vc2At.y), Vector3(vc2Size.x - 0.3, 0.42, vc2Size.y - 0.3), Look.PLANT, false)
			_add(Vector3(vc2At.x, 0.08, vc2At.y), Vector3(vc2Size.x - 0.12, 0.03, vc2Size.y - 0.12), Look.TRIM, false)
		"P":
			_stand(vc2At.x, vc2At.y, Vector3(0.9, FLT_HIGH, 0.9), Look.WALL)
			_add(Vector3(vc2At.x, 1.2, vc2At.y), Vector3(0.93, 0.04, 0.93), Look.TRIM, false)
		"s":
			_bit(vc2At, bolTurn, Vector3(0.0, 0.22, 0.0), Vector3(fltLong2 - 0.1, 0.44, 0.95), Look.CLOTH)
			_bit(vc2At, bolTurn, Vector3(0.0, 0.66, fltBack * 0.36), Vector3(fltLong2 - 0.12, 0.44, 0.22), Look.CLOTH)
		"B":
			_stand(vc2At.x, vc2At.y, Vector3(vc2Size.x - 0.2, 0.4, vc2Size.y - 0.1), Look.WOOD)
			_add(Vector3(vc2At.x, 0.5, vc2At.y), Vector3(vc2Size.x - 0.3, 0.2, vc2Size.y - 0.2), Look.CLOTH, false)
			_add(Vector3(vc2At.x, 0.64, vc2At.y - fltAway * (vc2Size.y * 0.5 - 0.4) * (1.0 if bolFar else -1.0)), Vector3(vc2Size.x - 0.7, 0.1, 0.42), Look.WHITE, false)
		"a":
			_stand(vc2At.x, vc2At.y, Vector3(vc2Size.x, 0.3, vc2Size.y), Look.DARK)
			_stand(vc2At.x, vc2At.y, Vector3(vc2Size.x - 1.0, 1.05, maxf(vc2Size.y - 1.0, 0.7)), Look.DARK)
			_add(Vector3(vc2At.x, 1.1, vc2At.y), Vector3(vc2Size.x - 1.2, 0.08, 0.3), Look.GOO, false)
			for fltSide: float in [-1.0, 1.0]:
				_add(Vector3(vc2At.x + fltSide * (vc2Size.x * 0.5 - 0.25), 1.2, vc2At.y - fltAway * 0.5), Vector3(0.16, 1.8, 0.16), Look.ALARM, false)
			_add(Vector3(vc2At.x, 2.2, vc2At.y - fltAway * (vc2Size.y * 0.5 - 0.1)), Vector3(1.3, 1.6, 0.08), Look.CLOTH, false)
		"#":
			_stand(vc2At.x, vc2At.y, Vector3(vc2Size.x, FLT_HIGH, vc2Size.y), Look.METAL)
		"S":
			_cabinet(vc2At, fltAway)
		"O":
			_stand(vc2At.x, vc2At.y, Vector3(1.6, 0.9, 0.8), Look.DARK)
			_add(Vector3(vc2At.x, 1.25, vc2At.y - fltAway * 0.25), Vector3(1.26, 0.76, 0.08), Look.DARK, false)
			_display(Vector3(vc2At.x, 1.25, vc2At.y - fltAway * 0.2), VC2_VAULT, fltAway, DisplayKind.DATA)
			vc3Goal = Vector3(vc2At.x, objNow.fltY, vc2At.y + fltAway * 1.0)
		"e":
			if bolQuiet:
				_camera(vc2At.x, vc2At.y, 0.0 if fltAway > 0.0 else PI, 0.25)


## Desks or benches, two back to back if there is room, with a low wall between them to hide behind.
func _bench(vc2At: Vector2, bolTurn: bool, fltLong2: float, fltDeep2: float, fltBack: float, intTop: int) -> void:
	var bolTwo: bool = fltDeep2 > 1.5
	var fltWall: float = 0.0 if bolTwo else fltBack * 0.38
	_bit(vc2At, bolTurn, Vector3(0.0, 0.65, fltWall), Vector3(fltLong2, 1.3, 0.1), Look.DARK)
	_bit(vc2At, bolTurn, Vector3(0.0, 0.36, 0.0), Vector3(fltLong2 - 0.02, 0.72, 1.7 if bolTwo else 0.84), INT_UNSEEN)
	for fltSide: float in [-1.0, 1.0] if bolTwo else [-fltBack]:
		var fltZ: float = fltSide * 0.46 if bolTwo else -fltBack * 0.08
		_bit(vc2At, bolTurn, Vector3(0.0, 0.72, fltZ), Vector3(fltLong2, 0.06, 0.8), intTop, false)
		for intI: int in range(floori(fltLong2 / 1.6)):
			var fltX: float = -fltLong2 * 0.5 + 0.8 + float(intI) * 1.7
			_bit(vc2At, bolTurn, Vector3(fltX, 1.0, fltZ - fltSide * 0.21), Vector3(0.62, 0.36, 0.03), Look.SCREEN, false)
			_bit(vc2At, bolTurn, Vector3(fltX, 0.38, fltZ), Vector3(0.5, 0.6, 0.6), Look.METAL, false)


## The switch for this floor's cameras; you stand on its corridor side.
func _cabinet(vc2At: Vector2, fltAway: float) -> void:
	_add(Vector3(vc2At.x, 0.875, vc2At.y - fltAway * 0.2), Vector3(1.0, 1.75, 0.42), Look.METAL)
	var objDisplay: Display = _display(Vector3(vc2At.x, 1.32, vc2At.y + fltAway * 0.01), VC2_SWITCH, fltAway, DisplayKind.CAMERAS)
	objDisplay.vc3Lamp = Vector3(0.0, 0.455, -0.21)
	objDisplay.vc3LampSize = Vector3(1.04, 0.05, 0.46)
	if bolQuiet:
		objNow.vc3Switch = Vector3(vc2At.x, objNow.fltY, vc2At.y + fltAway * 0.85)


# ---------------------------------------------------------------- the roof

func _wide_roof() -> void:
	_roof_edge()
	_stairs_hut(arrLinks[0].middle())
	_lift_house()
	_pad()
	arrTaken.append(Rect2(-2.6, vc2Lift.y - 5.0, 5.2, 7.4))
	arrTaken.append(Rect2(arrLinks[0].middle() - Vector2(3.2, 7.0), Vector2(6.4, 11.5)))
	for intI: int in range(60):
		var bolLow: bool = objRandom.randf() < 0.65
		var bolTurn: bool = objRandom.randf() < 0.5
		var fltA: float = objRandom.randf_range(2.4, 4.2)
		var fltB: float = objRandom.randf_range(1.3, 1.8)
		_crate(objRandom.randf_range(-27.0, 27.0), objRandom.randf_range(-17.0, 17.0), Vector3(fltB if bolTurn else fltA, 1.25 if bolLow else 2.1, fltA if bolTurn else fltB))
