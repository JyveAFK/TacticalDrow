class_name DungeonPlan
extends WidePlan
## The raid: a few small floors in a glass top on the skyscraper, a lift from there down into the skyscraper itself, and then wide floors to find your way through.
## Plain data from one number, like the other plans, so the briefing can draw its map before anything is built; Tower builds it floor by floor as you go.
##
## A wide floor is WidePlan's (hand-made rooms, two corridors, rooms in the middle), but some of its rooms are sealed off and its corridors blocked here and there, other ones on
## each floor. On most floors a locked door cuts it in two, and the key card lies somewhere on your side. Now and then a barred door makes a short way back. Off the way,
## there is something worth finding. Whatever is drawn, _is_good() has made sure that all of it can be reached.
##
## The height 0 is the skyscraper's roof: the glass top stands on it, the wide floors are under it. BubbleCity's buildings are walls without an inside, seen only from
## outside, so from in here you look out over the city through our windows. More buildings and bridges between them can join this later: a plan knows nothing of where it stands.

## What is where two pieces of a corridor meet.
enum Cross { OPEN, DOOR, BLOCKED, GATE, BAR }

const FLT_TOP_LONG: float = 36.0
const FLT_TOP_DEEP: float = 24.0
const VC2_TOP_LIFT: Vector2 = Vector2(0.0, 10.0)
const VC2_WIDE_LIFT: Vector2 = Vector2(0.0, -3.7)
## Floors the lift passes on its way down into the building.
const INT_PASSED: int = 3
## Between the skyscraper's roof and the ceiling of the first floor in it.
const FLT_UNDER_ROOF: float = 0.3
## Layouts tried for each floor; the best is taken.
const INT_TRIES: int = 60
const INT_CORE: int = 2
## How often: a room is sealed, a corridor blocked, a door across it, a locked door.
const FLT_SEALED: float = 0.24
const FLT_BLOCKED: float = 0.28
const FLT_DOORS: float = 0.5
const FLT_GATES: float = 0.8
## How many more things a floor has to find besides the first, in rooms off the way, if it has such rooms.
const INT_MORE: int = 2
## What there is of those in the whole building, and on which floors each would rather be. What finds no room is left out; the order is another one each time.
const DIC_MORE: Dictionary[FindKind, Array] = {
	FindKind.PANEL: [TowerRooms.Kind.SERVERS, TowerRooms.Kind.STORES, TowerRooms.Kind.EMPTY],
	FindKind.ARMOURY: [TowerRooms.Kind.GUARDS, TowerRooms.Kind.STORES],
	FindKind.FILES: [TowerRooms.Kind.BOARD, TowerRooms.Kind.OFFICES],
	FindKind.RADIO: [TowerRooms.Kind.GUARDS],
	FindKind.TRINKET: [TowerRooms.Kind.LABS, TowerRooms.Kind.FLATS],
	FindKind.LORE: [TowerRooms.Kind.LABS, TowerRooms.Kind.SERVERS, TowerRooms.Kind.BOARD],
	FindKind.DIARY: [TowerRooms.Kind.FLATS, TowerRooms.Kind.OFFICES],
}
## How big what stands there is, and how far it is from the middle of its free spot, away from you; you stand as far on this side.
const VC3_CONSOLE: Vector3 = Vector3(0.84, 1.75, 0.4)
const VC3_LOCKER: Vector3 = Vector3(1.0, 2.1, 0.5)
const VC3_SHRINE: Vector3 = Vector3(0.9, 1.9, 0.3)
## What you can be sent for that isn't the vault, and its screen.
const VC3_MACHINE: Vector3 = Vector3(1.2, 2.1, 0.7)
const VC2_MACHINE: Vector2 = Vector2(1.0, 0.58)
const FLT_BACK_OFF: float = 0.6
const FLT_BEFORE: float = 0.5
## Doors from one room to the next.
const FLT_SIDE_DOORS: float = 0.4
## The numbers of a floor's places, for finding ways through it: pieces of corridor, rooms along the sides (row by row), rooms in the middle.
const INT_ROOMS: int = 10
const INT_MIDDLE: int = 20
const INT_PLACES: int = 25


## The way down from a small floor: its stairs are where TowerPlan has them.
class TopLink:
	extends Link

	func middle() -> Vector2:
		return Vector2(fltEnd * TowerPlan.FLT_STAIR_X, 0.0)


## Something you can be sent for on one of the floors, for a building you come back to (Campaign): on which, what its screen says, and what rooms that floor has.
class Goal:
	extends RefCounted
	var intLevel: int = 0
	var enmWhat: DisplayKind = DisplayKind.DATA
	var enmRooms: TowerRooms.Kind = TowerRooms.Kind.STORES


## One try at a floor.
class Draft:
	extends RefCounted
	## By row (0: along -z, 1: along +z), then by column. The middle's own: null for the lift's block.
	var arrRows: Array[Array] = []
	var arrMiddle: Array[Slot] = []
	## By row, then by the column on the lower side: what is across the corridor, and whether a door leads from room to room.
	var arrCross: Array[Array] = [[], []]
	var arrSide: Array[Array] = [[], []]
	var arrMidSide: Array[bool] = [false, false, false, false]
	## Where the locked door is; -1: none.
	var intGateRow: int = -1
	var intGateAt: int = -1
	var intStart: int = 0
	var intGoal: int = 0
	## Which places each leads to, but for locked and barred doors; and how far each is from the start (-1: no way).
	var arrNext: Array[Array] = []
	var arrFar: Array[int] = []
	## The same without a card.
	var arrFarShut: Array[int] = []
	var intCard: int = -1
	var intFind: int = -1
	## The room with what you can be sent for, if it is one of those floors.
	var intTask: int = -1
	## Rooms off the way for more of it.
	var arrMore: Array[int] = []
	var fltScore: float = -INF


var intTop: int = 2
var intSmallWas: int = -1
var dicDrafts: Dictionary[int, Draft] = {}
## Whose building it is.
var resClan: ClanLore
## With a boss (drow/boss): the lowest floor is one big hall in place of the vault's, and the rest of the building is the same. Where the boss stands and which way it looks, and
## the wall sockets it recharges from: each at its foot, its front +z.
var resBoss: BossSettings
var vc3Boss: Vector3 = Vector3.ZERO
var fltBossYaw: float = 0.0
var arrSockets: Array[Transform3D] = []
## For a building you come back to: what you are sent for, one after the other, and where you stand at each, by floor. Empty: the vault on the lowest floor is all there is.
var arrGoals: Array[Goal] = []
var dicGoals: Dictionary[int, Vector3] = {}
## What _leaves_way() found, by room, spot and size: it takes a while, and there are not many.
static var dicLeaves: Dictionary[String, bool] = {}


## intNewFloors: all of them, intNewTop of those in the glass top. resNewBoss: whom to build the hall for, or null.
static func raid(intSeed: int, intNewTop: int, intNewFloors: int, bolNewQuiet: bool, resNewBoss: BossSettings = null) -> DungeonPlan:
	var objOut: DungeonPlan = DungeonPlan.new()
	objOut.objRandom.seed = intSeed
	objOut.intTop = maxi(intNewTop, 1)
	objOut.intFloors = maxi(intNewFloors, objOut.intTop + 2)
	objOut.bolQuiet = bolNewQuiet
	objOut.resBoss = resNewBoss
	if resNewBoss != null:
		objOut.resClan = resNewBoss.resClan
	objOut._make_all(intSeed)
	return objOut


## The same building each time you come back to it, whichever way in and whatever you are sent for this time: intNewLast is the floor of that, one of arrNewGoals. The way further down is
## shut. What lies about to be found is other things each time. The one on the lowest floor must be the vault, or a boss's hall: resNewBoss, for the job
## that has one.
static func site(intSeed: int, intNewTop: int, intNewFloors: int, bolNewQuiet: bool, arrNewGoals: Array[Goal], intNewLast: int, resWhose: ClanLore, resNewBoss: BossSettings = null) -> DungeonPlan:
	var objOut: DungeonPlan = DungeonPlan.new()
	objOut.objRandom.seed = intSeed
	objOut.intTop = maxi(intNewTop, 1)
	objOut.intFloors = maxi(intNewFloors, objOut.intTop + 2)
	objOut.intLast = clampi(intNewLast, objOut.intTop + 1, objOut.intFloors)
	objOut.arrGoals = arrNewGoals
	objOut.resClan = resWhose
	objOut.resBoss = resNewBoss
	if resNewBoss != null and objOut.intLast < objOut.intFloors:
		push_error("[DungeonPlan] The boss's hall has no stairs further down: its job must be on the lowest floor")
	# Cameras and their switches take their room either way, or other things would stand elsewhere.
	objOut.bolQuiet = true
	objOut._make_all(intSeed)
	if not bolNewQuiet:
		objOut.bolQuiet = false
		for objLevel: Level in objOut.arrLevels:
			objLevel.arrEyes.clear()
			objLevel.vc3Switch = Vector3.INF
	return objOut


func _make_all(intSeed: int) -> void:
	_choose()
	for intLevel: int in range(intFloors + 1):
		_level(intLevel)
	vc3Goal = dicGoals.get(last(), vc3Goal)
	_hang_fans(intSeed, intTop + 1)
	_hide_more(intSeed)


func _goal_on(intLevel: int) -> Goal:
	for objGoal: Goal in arrGoals:
		if objGoal.intLevel == intLevel:
			return objGoal
	return null


## What a door is known by, whenever you come back.
static func door_key(intLevel: int, objDoor: Door) -> String:
	return "%d/%.1f/%.1f" % [intLevel, objDoor.vc3At.x, objDoor.vc3At.z]


## The locked and barred doors that were opened before are still open, and nobody has to look for their key cards.
func open_doors(arrKeys: Array[String]) -> void:
	for intLevel: int in range(arrLevels.size()):
		var objLevel: Level = arrLevels[intLevel]
		for objDoor: Door in objLevel.arrDoors:
			if objDoor.enmLock == Lock.NONE or not arrKeys.has(door_key(intLevel, objDoor)):
				continue
			if objDoor.enmLock == Lock.CARD:
				objLevel.arrFinds.assign(objLevel.arrFinds.filter(func(objFind: Find) -> bool: return objFind.enmWhat != FindKind.CARD))
			objDoor.enmLock = Lock.NONE


func is_top(intLevel: int) -> bool:
	return intLevel <= intTop


func size_of(intLevel: int) -> Vector2:
	return Vector2(FLT_TOP_LONG, FLT_TOP_DEEP) if is_top(intLevel) else Vector2(60.0, 40.0)


func shaft_of(intLevel: int) -> Vector2:
	return VC2_TOP_LIFT if is_top(intLevel) else VC2_WIDE_LIFT


## On the lowest small floor the shaft holds the lift down; on the others it only passes.
func is_shaft_shut(intLevel: int) -> bool:
	return intLevel > 0 and intLevel != intTop and intLevel != last()


func cabin_of(intLevel: int, bolBelow: bool) -> Vector2:
	return VC2_TOP_LIFT if intLevel == intTop and not bolBelow else arrLinks[intLevel].cabin()


func _choose() -> void:
	vc2Pad = Vector2(6.5, -2.0)
	var fltEnd: float = -1.0 if objRandom.randf() < 0.5 else 1.0
	for intI: int in range(intFloors):
		var objLink: Link = TopLink.new() if intI < intTop else Link.new()
		if intI < intTop:
			objLink.fltEnd = stairs_side(intI)
			objLink.fltRow = 1.0
		else:
			objLink.fltEnd = fltEnd
			objLink.fltRow = -1.0 if objRandom.randf() < 0.5 else 1.0
			fltEnd = -fltEnd
		arrLinks.append(objLink)
	arrLinks[intTop].enmWay = Way.LIFT
	arrLinks[objRandom.randi_range(intTop + 1, intFloors - 1)].enmWay = Way.LONG_STAIRS
	var arrPool: Array[TowerRooms.Kind] = [TowerRooms.Kind.OFFICES, TowerRooms.Kind.LABS, TowerRooms.Kind.FLATS, TowerRooms.Kind.SERVERS, TowerRooms.Kind.GUARDS,
		TowerRooms.Kind.STORES, TowerRooms.Kind.BOARD, TowerRooms.Kind.EMPTY]
	for intI: int in range(1, intFloors):
		arrKinds.append(TowerRooms.Kind.OFFICES if intI <= intTop or arrPool.is_empty() else arrPool.pop_at(objRandom.randi_range(0, arrPool.size() - 1)))
	arrKinds.append(TowerRooms.Kind.VAULT)
	for objGoal: Goal in arrGoals: # Where you are sent goes before chance: the two floors change places.
		if objGoal.intLevel < intFloors:
			var intOther: int = arrKinds.find(objGoal.enmRooms, intTop)
			if intOther >= 0:
				arrKinds[intOther] = arrKinds[objGoal.intLevel - 1]
			arrKinds[objGoal.intLevel - 1] = objGoal.enmRooms
	arrHeights.resize(intFloors + 1)
	for intI: int in range(intFloors + 1):
		if intI <= intTop:
			arrHeights[intI] = FLT_FOOT + FLT_STOREY * float(intTop - intI)
		elif intI == intTop + 1:
			arrHeights[intI] = -FLT_UNDER_ROOF - FLT_STOREY * float(1 + INT_PASSED)
		else:
			arrHeights[intI] = arrHeights[intI - 1] - FLT_STOREY * float(1 + _passes(intI - 1))


func _passes(intLevel: int) -> int:
	return INT_PASSED if intLevel == intTop else super(intLevel)


# ---------------------------------------------------------------- the levels

func _level(intLevel: int) -> void:
	var vc2Size: Vector2 = size_of(intLevel)
	fltLong = vc2Size.x
	fltDeep = vc2Size.y
	vc2Lift = shaft_of(intLevel)
	objNow = Level.new()
	objNow.fltY = height_of(intLevel)
	objNow.vc2Size = vc2Size
	arrLevels.append(objNow)
	objNow.intPick = arrLevels.size()
	arrTaken.clear()
	if intLevel < intFloors:
		objNow.enmDown = arrLinks[intLevel].enmWay
	if is_top(intLevel):
		_small_level(intLevel)
		return
	_slab(intLevel)
	if intLevel == intTop + 1: # The others have the floor above for a ceiling.
		_span(Vector3(-fltLong * 0.5 + FLT_WALL, FLT_HIGH, -fltDeep * 0.5 + FLT_WALL), Vector3(fltLong * 0.5 - FLT_WALL, FLT_STOREY, fltDeep * 0.5 - FLT_WALL), Look.FLOOR)
	if intLevel < intFloors:
		_way_down(arrLinks[intLevel])
	_way_in(arrLinks[intLevel - 1])
	_outside()
	_fill_floor(intLevel)


## Inside the skyscraper nobody sees the floors that are passed.
func _blind_floors(_fltLow: float, _intPasses: int) -> void:
	pass


## The long stairs' outer side: there are no walls of passed floors here to close it, so it gets windows of its own.
func _long_shaft(objLink: Link) -> void:
	super(objLink)
	for intI: int in range(INT_STAIRS_PASS):
		_windows(objLink.fltEnd, objLink.middle().y - FLT_SHAFT_HALF - 0.2, objLink.middle().y + FLT_SHAFT_HALF + 0.2, -FLT_STOREY * float(intI + 1))


## A storey of outer wall with windows, as _outside() makes them, at one end from z to z. fltLow: where its floor is, under this one.
func _windows(fltEnd: float, fltFrom: float, fltTo: float, fltLow: float) -> void:
	var fltOut: float = fltEnd * fltLong * 0.5
	var fltIn: float = fltOut - fltEnd * FLT_WALL
	var fltHead: float = fltLow + FLT_STOREY - FLT_SLAB - 0.55
	_span(Vector3(fltIn, fltLow, fltFrom), Vector3(fltOut, fltLow + FLT_SILL, fltTo), Look.DARK)
	_span(Vector3(fltIn, fltHead, fltFrom), Vector3(fltOut, fltLow + FLT_STOREY, fltTo), Look.DARK)
	_span(Vector3(fltOut - fltEnd * 0.14, fltLow + FLT_SILL, fltFrom + 0.05), Vector3(fltOut - fltEnd * 0.08, fltHead, fltTo - 0.05), Look.GLASS)
	const INT_BAYS: int = 3
	for intI: int in range(INT_BAYS + 1):
		var fltAt: float = lerpf(fltFrom + 0.12, fltTo - 0.12, float(intI) / float(INT_BAYS))
		_add(Vector3(fltOut - fltEnd * 0.13, (fltLow + FLT_SILL + fltHead) * 0.5, fltAt), Vector3(0.24, fltHead - fltLow - FLT_SILL, 0.24), Look.DARK)


## As the first tower's, but for the way down from the lowest.
func _small_level(intLevel: int) -> void:
	arrTaken.append(Rect2(-2.6, vc2Lift.y - 4.2, 5.2, 7.0)) # In front of the lift.
	_small_slab(intLevel, intLevel == intTop)
	if intLevel > 0:
		_stairs_room(stairs_side(intLevel - 1), true)
	if intLevel < intTop:
		_stairs_room(stairs_side(intLevel), false)
		_flight(stairs_side(intLevel))
	var objArea: Area = _area(Rect2(-fltLong * 0.5, -fltDeep * 0.5, fltLong, fltDeep), AreaKind.ROOM, "")
	if intLevel == 0:
		_roof()
		objArea.strName = objNow.strName
		return
	_outside()
	_lift_shaft(intLevel == intTop)
	_ceiling()
	if intLevel == intTop:
		_mark(vc2Lift)
		_foot()
	# The servers' wall would stand in front of the lift.
	var intKind: int = objRandom.randi_range(0, 2 if intLevel == intTop else 3)
	if intKind == intSmallWas: # Not the same twice.
		intKind = (intKind + 1) % 3
	intSmallWas = intKind
	match intKind:
		0:
			_offices()
		1:
			_lounge()
		2:
			_stores()
		_:
			_servers()
	objArea.strName = objNow.strName


func _area(rctAt: Rect2, enmWhat: AreaKind, strName: String) -> Area:
	var objArea: Area = Area.new()
	objArea.rctAt = rctAt
	objArea.enmWhat = enmWhat
	objArea.strName = strName
	objArea.fltSecret = objRandom.randf()
	objNow.arrAreas.append(objArea)
	return objArea


# ---------------------------------------------------------------- a wide floor

func _fill_floor(intLevel: int) -> void:
	var enmKind: TowerRooms.Kind = arrKinds[intLevel - 1]
	objNow.strName = TowerRooms.DIC_NAMES[enmKind]
	objNow.colLamp = TowerRooms.DIC_LAMPS[enmKind]
	var bolEye: bool = objRandom.randf() < 0.6
	var bolWatched: bool = bolEye or enmKind == TowerRooms.Kind.VAULT or objNow.enmDown == Way.LONG_STAIRS
	var bolGate: bool = objRandom.randf() < FLT_GATES
	var objBest: Draft = null
	for intTry: int in range(INT_TRIES * 4):
		if intTry >= INT_TRIES and objBest != null:
			break
		# If it won't work with a locked door, then without.
		var objDraft: Draft = _draft(intLevel, enmKind, bolWatched, bolGate and intTry < INT_TRIES * 2)
		if _is_good(objDraft, bolWatched):
			objDraft.fltScore = _score(objDraft, intLevel)
			if objBest == null or objDraft.fltScore > objBest.fltScore:
				objBest = objDraft
	if objBest == null: # Never seen; the check tries hundreds.
		push_error("[DungeonPlan] No way through floor %d" % intLevel)
		return
	dicDrafts[intLevel] = objBest
	if resBoss != null and intLevel == last():
		_boss_hall(arrLinks[intLevel - 1])
		return
	_make(objBest, arrLinks[intLevel - 1], bolEye)


static func _row_z(intRow: int) -> float:
	return -1.0 if intRow == 0 else 1.0


func _draft(intLevel: int, enmKind: TowerRooms.Kind, bolWatched: bool, bolGate: bool) -> Draft:
	var objOut: Draft = Draft.new()
	var objIn: Link = arrLinks[intLevel - 1]
	var objDown: Link = arrLinks[intLevel] if intLevel < intFloors else null
	for intRow: int in range(2):
		var arrSlots: Array[Slot] = []
		arrSlots.resize(INT_COLUMNS)
		objOut.arrRows.append(arrSlots)
	for objLink: Link in [objIn, objDown] as Array[Link]:
		if objLink != null:
			var objSlot: Slot = _slot(null, objLink.column(), objLink.column())
			objSlot.bolLink = true
			objOut.arrRows[0 if objLink.fltRow < 0.0 else 1][objLink.column()] = objSlot
	objOut.intStart = _room_place(0 if objIn.fltRow < 0.0 else 1, objIn.column())
	if objDown != null:
		objOut.intGoal = _room_place(0 if objDown.fltRow < 0.0 else 1, objDown.column())
	else:
		var intVault: int = 0 if objIn.fltEnd > 0.0 else INT_COLUMNS - 2
		var intVaultRow: int = objRandom.randi_range(0, 1)
		_place(objOut.arrRows[intVaultRow], intVault, _pick(TowerRooms.Kind.VAULT, TowerRooms.INT_WIDER))
		objOut.intGoal = _room_place(intVaultRow, intVault)
	if bolWatched:
		_place(objOut.arrRows[objRandom.randi_range(0, 1)], 1 if objIn.fltEnd < 0.0 else INT_COLUMNS - 2, _pick(TowerRooms.Kind.SECURITY, TowerRooms.INT_WIDE))
	var arrUsed: Array[TowerRooms.Room] = []
	for intRow: int in range(2):
		var arrSlots: Array[Slot] = objOut.arrRows[intRow]
		for intI: int in range(INT_COLUMNS):
			if arrSlots[intI] == null and objRandom.randf() < FLT_SEALED:
				arrSlots[intI] = _slot(null, intI, intI)
				arrSlots[intI].bolSealed = true
		_choose_rooms(arrSlots, enmKind, arrUsed)
		for objSlot: Slot in arrSlots:
			objSlot.fltFlip = -1.0 if objRandom.randf() < 0.5 else 1.0
	var arrCores: Array[TowerRooms.Room] = []
	for intI: int in range(INT_COLUMNS):
		var objSlot: Slot = null
		if intI != INT_CORE:
			objSlot = _slot(_pick(TowerRooms.Kind.CORE, TowerRooms.INT_WIDE, arrCores), intI, intI)
			arrCores.append(objSlot.objRoom)
			objSlot.bolSealed = objRandom.randf() < FLT_SEALED
			objSlot.fltFlip = -1.0 if objRandom.randf() < 0.5 else 1.0
		objOut.arrMiddle.append(objSlot)
	if bolGate:
		objOut.intGateRow = objRandom.randi_range(0, 1)
		# Not right where you come in, nor right before the way down.
		objOut.intGateAt = objRandom.randi_range(1, INT_COLUMNS - 3)
	for intRow: int in range(2):
		for intI: int in range(INT_COLUMNS - 1):
			var enmCross: Cross = Cross.OPEN
			if intI == objOut.intGateAt:
				enmCross = Cross.GATE if intRow == objOut.intGateRow else Cross.BLOCKED
			elif _is_clear_at(objOut, intRow, intI):
				var fltRoll: float = objRandom.randf()
				enmCross = Cross.BLOCKED if fltRoll < FLT_BLOCKED else (Cross.DOOR if fltRoll < FLT_BLOCKED + FLT_DOORS else Cross.OPEN)
			objOut.arrCross[intRow].append(enmCross)
			objOut.arrSide[intRow].append(intI != objOut.intGateAt and objRandom.randf() < FLT_SIDE_DOORS)
	for intI: int in [0, INT_COLUMNS - 2] as Array[int]:
		objOut.arrMidSide[intI] = objRandom.randf() < FLT_SIDE_DOORS
	_join_up(objOut)
	return objOut


static func _room_place(intRow: int, intColumn: int) -> int:
	return INT_ROOMS + intRow * INT_COLUMNS + intColumn


static func _hall_place(intRow: int, intColumn: int) -> int:
	return intRow * INT_COLUMNS + intColumn


## Where a room's doors to a corridor are along x. Of one in the middle: to the corridor of that row.
func _slot_doors(objSlot: Slot, intRow: int, bolMiddle: bool) -> Array[float]:
	if objSlot == null or objSlot.bolSealed:
		return []
	var fltMiddle: float = (_column_x(objSlot.intFrom) + _column_x(objSlot.intTo)) * 0.5
	if objSlot.bolLink:
		return [fltMiddle + (2.6 if objSlot.intFrom == 0 else -2.6)]
	if objSlot.objRoom.bolOpen:
		return []
	return _doors_of(objSlot.objRoom, 0 if bolMiddle and intRow == 0 else TowerRooms.INT_DEEP - 1, fltMiddle, objSlot.fltFlip)


func _is_open(objSlot: Slot) -> bool:
	return objSlot != null and not objSlot.bolSealed and not objSlot.bolLink and objSlot.objRoom.bolOpen


## Whether no door is where something across the corridor would stand, between a column and the next.
func _is_clear_at(objDraft: Draft, intRow: int, intColumn: int) -> bool:
	var fltAt: float = _column_x(intColumn) + FLT_COLUMN * 0.5
	for intI: int in [intColumn, intColumn + 1] as Array[int]:
		for fltDoor: float in _slot_doors(objDraft.arrRows[intRow][intI], intRow, false) + _slot_doors(objDraft.arrMiddle[intI], intRow, true):
			if absf(fltDoor - fltAt) < FLT_DOOR_WIDE * 0.5 + 1.3:
				return false
	return true


## Which place leads to which, and how far each is from where you come in.
func _join_up(objDraft: Draft) -> void:
	for intI: int in range(INT_PLACES):
		objDraft.arrNext.append([])
	for intRow: int in range(2):
		var arrSlots: Array[Slot] = objDraft.arrRows[intRow]
		for intI: int in range(INT_COLUMNS):
			var intHall: int = _hall_place(intRow, intI)
			if intI < INT_COLUMNS - 1 and objDraft.arrCross[intRow][intI] in [Cross.OPEN, Cross.DOOR]:
				_join(objDraft, intHall, intHall + 1)
			for bolMiddle: bool in [false, true] as Array[bool]:
				var objSlot: Slot = objDraft.arrMiddle[intI] if bolMiddle else arrSlots[intI]
				if objSlot == null:
					continue
				var intRoom: int = INT_MIDDLE + intI if bolMiddle else _room_place(intRow, objSlot.intFrom)
				if _is_open(objSlot):
					_join(objDraft, intHall, intRoom)
				for fltDoor: float in _slot_doors(objSlot, intRow, bolMiddle):
					if _column_at(fltDoor) == intI:
						_join(objDraft, intHall, intRoom)
			if intI < INT_COLUMNS - 1 and _is_joined(objDraft, intRow, intI):
				_join(objDraft, _room_place(intRow, arrSlots[intI].intFrom), _room_place(intRow, arrSlots[intI + 1].intFrom))
	for intI: int in [0, INT_COLUMNS - 2] as Array[int]:
		if objDraft.arrMidSide[intI] and not objDraft.arrMiddle[intI].bolSealed and not objDraft.arrMiddle[intI + 1].bolSealed:
			_join(objDraft, INT_MIDDLE + intI, INT_MIDDLE + intI + 1)
	objDraft.arrFarShut = _spread(objDraft, objDraft.intStart)
	if objDraft.intGateAt >= 0:
		var intGate: int = _hall_place(objDraft.intGateRow, objDraft.intGateAt)
		_join(objDraft, intGate, intGate + 1)
	objDraft.arrFar = _spread(objDraft, objDraft.intStart)


static func _column_at(fltX: float) -> int:
	return clampi(floori(fltX / FLT_COLUMN + float(INT_COLUMNS) * 0.5), 0, INT_COLUMNS - 1)


## Whether you get from the room in a column to the next one's: a door, or no wall at all.
func _is_joined(objDraft: Draft, intRow: int, intColumn: int) -> bool:
	var objHere: Slot = objDraft.arrRows[intRow][intColumn]
	var objNext: Slot = objDraft.arrRows[intRow][intColumn + 1]
	if objHere == objNext or objHere.bolSealed or objNext.bolSealed:
		return false
	return objDraft.arrSide[intRow][intColumn] or _has_no_wall(objDraft, intRow, intColumn)


## Two rooms without a wall to the corridor have none between them either; but there is one where the locked door is.
func _has_no_wall(objDraft: Draft, intRow: int, intColumn: int) -> bool:
	return intColumn != objDraft.intGateAt and _is_open(objDraft.arrRows[intRow][intColumn]) and _is_open(objDraft.arrRows[intRow][intColumn + 1])


static func _join(objDraft: Draft, intA: int, intB: int) -> void:
	if not objDraft.arrNext[intA].has(intB):
		objDraft.arrNext[intA].append(intB)
		objDraft.arrNext[intB].append(intA)


## How many places away each is from one of them; -1 if there is no way.
static func _spread(objDraft: Draft, intFrom: int) -> Array[int]:
	var arrOut: Array[int] = []
	arrOut.resize(INT_PLACES)
	arrOut.fill(-1)
	arrOut[intFrom] = 0
	var arrTodo: Array[int] = [intFrom]
	while not arrTodo.is_empty():
		var intHere: int = arrTodo.pop_front()
		for intOther: int in objDraft.arrNext[intHere]:
			if arrOut[intOther] < 0:
				arrOut[intOther] = arrOut[intHere] + 1
				arrTodo.append(intOther)
	return arrOut


## The places on a shortest way to one.
static func _way_to(objDraft: Draft, intTo: int) -> Array[int]:
	var arrOut: Array[int] = [intTo]
	while objDraft.arrFar[arrOut[-1]] > 0:
		for intOther: int in objDraft.arrNext[arrOut[-1]]:
			if objDraft.arrFar[intOther] == objDraft.arrFar[arrOut[-1]] - 1:
				arrOut.append(intOther)
				break
	return arrOut


## The room in a place, or null if it is a corridor or the second half of a wide one.
static func _slot_in(objDraft: Draft, intPlace: int) -> Slot:
	if intPlace < INT_ROOMS:
		return null
	if intPlace >= INT_MIDDLE:
		return objDraft.arrMiddle[intPlace - INT_MIDDLE]
	var intOff: int = intPlace - INT_ROOMS
	var intColumn: int = intOff % INT_COLUMNS
	@warning_ignore("integer_division") # Which row: whole ones.
	var objSlot: Slot = objDraft.arrRows[intOff / INT_COLUMNS][intColumn]
	return objSlot if objSlot.intFrom == intColumn else null


## Whether a floor works: you get to the way down, though not without the card if there is a locked door, and to what you need before it. What
## can't be reached is sealed. Picks where the card and the other things are.
func _is_good(objDraft: Draft, bolWatched: bool) -> bool:
	if objDraft.arrFar[objDraft.intGoal] < 0:
		return false
	var bolGate: bool = objDraft.intGateAt >= 0
	if bolGate:
		if objDraft.arrFarShut[objDraft.intGoal] >= 0:
			return false
		for intRow: int in range(2):
			if not _is_clear_at(objDraft, intRow, objDraft.intGateAt) or objDraft.arrRows[intRow][objDraft.intGateAt].intTo > objDraft.intGateAt:
				return false
	var objGoal: Goal = _goal_on(arrLevels.size() - 1)
	if (arrLevels.size() - 1 == intFloors or objGoal != null) and objDraft.arrFar[_hall_place(0, INT_CORE)] < 0: # The lift out.
		return false
	var arrGood: Array[int] = []
	var arrOnWay: Array[int] = _way_to(objDraft, objDraft.intGoal)
	for intPlace: int in range(INT_ROOMS, INT_PLACES):
		var objSlot: Slot = _slot_in(objDraft, intPlace)
		if objSlot == null or objSlot.bolLink or objSlot.bolSealed:
			continue
		var bolSecurity: bool = objSlot.objRoom.enmKind == TowerRooms.Kind.SECURITY
		if objDraft.arrFar[intPlace] < 0:
			if bolSecurity:
				return false
			objSlot.bolSealed = true
		elif bolSecurity:
			# The switch must not be behind what it is for.
			if bolWatched and objDraft.arrFarShut[intPlace] < 0:
				return false
		elif objSlot.objRoom.enmKind != TowerRooms.Kind.VAULT and _free_spot(objSlot, intPlace) != Vector2.INF:
			arrGood.append(intPlace)
	if bolGate:
		objDraft.intCard = _furthest(objDraft, arrGood, arrOnWay, objDraft.arrFarShut)
		if objDraft.intCard < 0 or objDraft.arrFarShut[objDraft.intCard] < 3:
			return false
		arrGood.erase(objDraft.intCard)
	if objGoal != null and objGoal.intLevel < intFloors: # Behind the locked door, if there is one.
		objDraft.intTask = _furthest(objDraft, arrGood.filter(func(intPlace: int) -> bool:
			return (not bolGate or objDraft.arrFarShut[intPlace] < 0) and _free_spot(_slot_in(objDraft, intPlace), intPlace, VC3_MACHINE) != Vector2.INF), arrOnWay, objDraft.arrFar)
		if objDraft.intTask < 0:
			return false
		arrGood.erase(objDraft.intTask)
	objDraft.intFind = _furthest(objDraft, arrGood, arrOnWay, objDraft.arrFar)
	objDraft.arrMore.clear()
	for intI: int in range(INT_MORE):
		arrGood.erase(objDraft.intFind if intI == 0 else objDraft.arrMore[-1])
		var intMore: int = _furthest(objDraft, arrGood, arrOnWay, objDraft.arrFar)
		if intMore < 0:
			break
		objDraft.arrMore.append(intMore)
	_bar_one(objDraft)
	return true


## The room that is the furthest off the way, of those there is a way to.
func _furthest(objDraft: Draft, arrPlaces: Array[int], arrOnWay: Array[int], arrFar: Array[int]) -> int:
	var intBest: int = -1
	var fltBest: float = -INF
	for intPlace: int in arrPlaces:
		if arrFar[intPlace] < 0 or arrOnWay.has(intPlace):
			continue
		var fltScore: float = float(arrFar[intPlace]) + (3.0 if objDraft.arrNext[intPlace].size() == 1 else 0.0)
		if fltScore > fltBest:
			fltBest = fltScore
			intBest = intPlace
	return intBest


## Where the corridor is blocked but both sides can be reached a long way round, there can be a barred door instead: a short way back.
func _bar_one(objDraft: Draft) -> void:
	for intRow: int in range(2):
		for intI: int in range(INT_COLUMNS - 1):
			if objDraft.arrCross[intRow][intI] != Cross.BLOCKED or intI == objDraft.intGateAt:
				continue
			var intHere: int = _hall_place(intRow, intI)
			# Both on your side of a locked door, or both behind it: it is no way round that.
			if objDraft.arrFar[intHere] < 0 or objDraft.arrFar[intHere + 1] < 0 or (objDraft.arrFarShut[intHere] < 0) != (objDraft.arrFarShut[intHere + 1] < 0):
				continue
			if absi(objDraft.arrFar[intHere] - objDraft.arrFar[intHere + 1]) >= 3:
				objDraft.arrCross[intRow][intI] = Cross.BAR
				return


## Long ways, some of it closed but not too much, and other parts than on the floor above.
func _score(objDraft: Draft, intLevel: int) -> float:
	var intSealed: int = 0
	var intOther: int = 0
	var objAbove: Draft = dicDrafts.get(intLevel - 1)
	for intPlace: int in range(INT_ROOMS, INT_PLACES):
		var objSlot: Slot = _slot_in(objDraft, intPlace)
		var bolShut: bool = objSlot != null and objSlot.bolSealed
		intSealed += int(bolShut)
		if objAbove != null:
			var objOver: Slot = _slot_in(objAbove, intPlace)
			intOther += int(bolShut != (objOver != null and objOver.bolSealed))
	var fltOut: float = float(objDraft.arrFar[objDraft.intGoal]) * 1.0 + float(intOther) * 0.6 - absf(float(intSealed) - 4.0) * 1.2
	fltOut += 2.0 if objDraft.intFind >= 0 else 0.0
	for intRow: int in range(2):
		fltOut += 2.5 if objDraft.arrCross[intRow].has(Cross.BAR) else 0.0
	return fltOut


# ---------------------------------------------------------------- the boss's hall

## All of the lowest floor: the lift out in the middle, pillars to stand behind, low things to crouch behind, and at the far end a long table with two chairs.
func _boss_hall(objIn: Link) -> void:
	const FLT_PILLAR: float = 1.5
	const ARR_PILLARS: Array[Vector2] = [Vector2(-18.0, -9.0), Vector2(-18.0, 9.0), Vector2(18.0, -9.0), Vector2(18.0, 9.0), Vector2(-9.5, -11.0), Vector2(-9.5, 11.0), Vector2(9.5, -11.0),
		Vector2(9.5, 11.0), Vector2(0.0, -14.0), Vector2(0.0, 14.0), Vector2(-12.5, 0.0), Vector2(12.5, 0.0)]
	const ARR_LOW: Array[Vector3] = [Vector3(-14.0, -14.5, 0.0), Vector3(-14.0, 14.5, 0.0), Vector3(14.0, -14.5, 0.0), Vector3(14.0, 14.5, 0.0), Vector3(-15.5, -4.6, 1.0), Vector3(-15.5, 4.6, 1.0),
		Vector3(15.5, -4.6, 1.0), Vector3(15.5, 4.6, 1.0), Vector3(-5.0, -9.3, 0.0), Vector3(5.0, -9.3, 0.0), Vector3(-5.0, 9.3, 0.0), Vector3(5.0, 9.3, 0.0), Vector3(-21.5, -13.0, 1.0),
		Vector3(21.5, -13.0, 1.0), Vector3(-21.5, 13.0, 1.0), Vector3(21.5, 13.0, 1.0)]
	var fltFar: float = -objIn.fltEnd
	objNow.strName = "Boardroom"
	objNow.colLamp = Color(1.0, 0.8, 0.66)
	_core_block(-FLT_COLUMN * 0.5, FLT_COLUMN * 0.5)
	_zone(Vector2(-fltLong * 0.5, -fltDeep * 0.5), Vector2(fltLong * 0.5, fltDeep * 0.5), TowerRooms.Kind.BOARD)
	arrTaken.append(Rect2(objIn.middle() - Vector2(4.5, 5.9), Vector2(9.0, 11.8))) # Where you come in.
	for vc2At: Vector2 in ARR_PILLARS:
		_stand(vc2At.x, vc2At.y, Vector3(FLT_PILLAR, FLT_HIGH, FLT_PILLAR), Look.WALL)
		_add(Vector3(vc2At.x, 1.2, vc2At.y), Vector3(FLT_PILLAR + 0.03, 0.04, FLT_PILLAR + 0.03), Look.TRIM, false)
	for vc3Low: Vector3 in ARR_LOW:
		# As high as your shoulder when you crouch, for the gun is higher up than a guard's.
		var vc3Size: Vector3 = Vector3(0.8, 1.2, 2.8) if vc3Low.z > 0.5 else Vector3(2.8, 1.2, 0.8)
		if _take(vc3Low.x, vc3Low.y, Vector2(vc3Size.x, vc3Size.z)):
			_stand(vc3Low.x, vc3Low.y, vc3Size, Look.DARK)
			_add(Vector3(vc3Low.x, 1.22, vc3Low.y), Vector3(vc3Size.x + 0.04, 0.05, vc3Size.z + 0.04), Look.TRIM, false)
	# The table, and the chairs of the two halves of the house, side by side.
	var fltTable: float = fltFar * 25.0
	_add(Vector3(fltTable, 0.72, 0.0), Vector3(1.9, 0.08, 9.0), Look.WOOD)
	_add(Vector3(fltTable, 0.34, 0.0), Vector3(1.0, 0.68, 7.6), Look.DARK)
	for fltSide: float in [-1.0, 1.0] as Array[float]:
		var fltChair: float = fltTable + fltFar * 1.75
		_stand(fltChair, fltSide * 1.0, Vector3(0.9, 0.5, 0.95), Look.DARK)
		_add(Vector3(fltChair + fltFar * 0.38, 1.25, fltSide * 1.0), Vector3(0.18, 1.6, 0.91), Look.CLOTH if fltSide < 0.0 else Look.WHITE)
		_add(Vector3(fltChair + fltFar * 0.38, 2.09, fltSide * 1.0), Vector3(0.2, 0.06, 0.93), Look.TRIM, false)
		for intI: int in range(4):
			_add(Vector3(fltTable + fltSide * 1.35, 0.45, -3.3 + float(intI) * 2.2), Vector3(0.5, 0.9, 0.5), Look.CLOTH, false)
	vc3Boss = Vector3(fltFar * 21.0, objNow.fltY, 0.0)
	fltBossYaw = atan2(fltFar, 0.0) # Towards the way in.
	vc3Goal = vc3Boss
	for fltX: float in [-13.5, 13.5] as Array[float]:
		for intRow: int in range(2):
			var fltRow: float = _row_z(intRow)
			arrSockets.append(Transform3D(Basis(Vector3.UP, 0.0 if intRow == 0 else PI), Vector3(fltX, objNow.fltY, fltRow * (fltDeep * 0.5 - FLT_WALL - 0.3))))
			_stand(fltX, fltRow * (fltDeep * 0.5 - FLT_WALL - 0.3), Vector3(1.3, 2.5, 0.5), Look.METAL)
	for fltX: float in [-23.0, -11.5, 0.0, 11.5, 23.0] as Array[float]:
		for fltZ: float in [-14.5, -4.8, 4.8, 14.5] as Array[float]:
			if fltX != 0.0 or absf(fltZ) > 5.0:
				_lamp(fltX, fltZ)
	# For the map: the two halves, and a passage on either side of the lift.
	_area(Rect2(-FLT_COLUMN * 0.5, -FLT_WALL_IN, FLT_COLUMN, FLT_WALL_IN * 2.0), AreaKind.CORE, "")
	var fltLongSide: float = (fltLong - FLT_COLUMN) * 0.5
	var fltShort: float = fltDeep * 0.5 - FLT_WALL_IN
	var intFirst: int = objNow.arrAreas.size()
	_area(Rect2(-fltLong * 0.5, -fltDeep * 0.5, fltLongSide, fltDeep), AreaKind.ROOM, objNow.strName if fltFar < 0.0 else "")
	_area(Rect2(FLT_COLUMN * 0.5, -fltDeep * 0.5, fltLongSide, fltDeep), AreaKind.ROOM, objNow.strName if fltFar > 0.0 else "")
	_area(Rect2(-FLT_COLUMN * 0.5, -fltDeep * 0.5, FLT_COLUMN, fltShort), AreaKind.HALL, "")
	_area(Rect2(-FLT_COLUMN * 0.5, FLT_WALL_IN, FLT_COLUMN, fltShort), AreaKind.HALL, "")
	for intA: int in range(intFirst, intFirst + 4):
		for intB: int in range(intFirst, intFirst + 4):
			if intA != intB:
				objNow.arrAreas[intA].arrBeside.append(intB)


# ---------------------------------------------------------------- building it

func _make(objDraft: Draft, objIn: Link, bolEye: bool) -> void:
	for intRow: int in range(2):
		_make_row(objDraft, intRow)
	_make_middle(objDraft)
	_make_corridors(objDraft, objIn, bolEye)
	_shut_way_down(objDraft)
	_put_goal(objDraft)
	_put_find(objDraft, objDraft.intCard, FindKind.CARD)
	_put_find(objDraft, objDraft.intFind, FindKind.ARMOUR if objRandom.randf() < 0.5 else FindKind.INTEL)
	_map_out(objDraft)


func _make_row(objDraft: Draft, intRow: int) -> void:
	var fltRow: float = _row_z(intRow)
	var fltFar: float = fltRow * (fltDeep * 0.5 - 0.15)
	var fltWall: float = fltRow * FLT_WALL_OUT
	var arrSlots: Array[Slot] = objDraft.arrRows[intRow]
	for intI: int in range(INT_COLUMNS):
		var objSlot: Slot = arrSlots[intI]
		if objSlot.intFrom != intI:
			continue
		var fltMiddle: float = (_column_x(objSlot.intFrom) + _column_x(objSlot.intTo)) * 0.5
		var fltFrom: float = maxf(_column_x(objSlot.intFrom) - FLT_COLUMN * 0.5, -fltLong * 0.5 + 0.15)
		var fltTo: float = minf(_column_x(objSlot.intTo) + FLT_COLUMN * 0.5, fltLong * 0.5 - 0.15)
		if objSlot.bolLink:
			_lobby(objSlot.intFrom, fltRow)
		elif not objSlot.bolSealed:
			_furnish(objSlot.objRoom, Vector2(fltMiddle, fltRow * FLT_SIDE_Z), objSlot.fltFlip, -fltRow,
				Rect2(fltFrom + 0.05, minf(fltWall, fltFar), fltTo - fltFrom - 0.1, absf(fltFar - fltWall)))
		if not _is_open(objSlot):
			_wall_line(false, fltWall, fltFrom, fltTo, _slot_doors(objSlot, intRow, false), true)
		if objSlot.bolSealed:
			_welded(fltMiddle, fltWall - fltRow * 0.1, -fltRow)
		if objSlot.intTo < INT_COLUMNS - 1 and not _has_no_wall(objDraft, intRow, objSlot.intTo):
			var arrSide: Array[float] = []
			if _is_joined(objDraft, intRow, objSlot.intTo):
				arrSide.append(fltRow * FLT_SIDE_Z)
			var fltNear: float = fltRow * (FLT_WALL_OUT if _is_open(objSlot) and _is_open(arrSlots[objSlot.intTo + 1]) else FLT_WALL_OUT + 0.1)
			_wall_line(true, fltTo, minf(fltNear, fltFar), maxf(fltNear, fltFar), arrSide, true)
		if not objSlot.bolSealed:
			_zone(Vector2(fltFrom, fltWall), Vector2(fltTo, fltFar), _looks_of(objSlot))
			for intC: int in range(objSlot.intFrom, objSlot.intTo + 1):
				_lamp(_column_x(intC), fltRow * FLT_SIDE_Z)


func _make_middle(objDraft: Draft) -> void:
	const FLT_IN: float = FLT_WALL_IN
	for intI: int in range(INT_COLUMNS):
		var fltMiddle: float = _column_x(intI)
		var fltFrom: float = maxf(fltMiddle - FLT_COLUMN * 0.5, -fltLong * 0.5 + 0.15)
		var fltTo: float = minf(fltMiddle + FLT_COLUMN * 0.5, fltLong * 0.5 - 0.15)
		if intI == INT_CORE:
			_core_block(fltFrom, fltTo)
			continue
		var objSlot: Slot = objDraft.arrMiddle[intI]
		if not objSlot.bolSealed:
			_zone(Vector2(fltFrom, -FLT_IN), Vector2(fltTo, FLT_IN), _looks_of(objSlot))
			_furnish(objSlot.objRoom, Vector2(fltMiddle, 0.0), objSlot.fltFlip, 1.0, Rect2(fltFrom + 0.05, -FLT_IN, fltTo - fltFrom - 0.1, FLT_IN * 2.0))
			_lamp(fltMiddle, 0.0)
		if not _is_open(objSlot):
			for intRow: int in range(2):
				_wall_line(false, _row_z(intRow) * FLT_IN, fltFrom, fltTo, _slot_doors(objSlot, intRow, true), true)
				if objSlot.bolSealed:
					_welded(fltMiddle, _row_z(intRow) * (FLT_IN + 0.1), _row_z(intRow))
		if intI == 0 or intI == INT_COLUMNS - 2: # Between the two at an end.
			var arrSide: Array[float] = []
			if objDraft.arrMidSide[intI] and not objSlot.bolSealed and not objDraft.arrMiddle[intI + 1].bolSealed:
				arrSide.append(0.0)
			_wall_line(true, fltTo, -FLT_IN + 0.1, FLT_IN - 0.1, arrSide, true)


## On the floor where you are to go no further, a steel shutter closes the lobby of the stairs on down: another time it is open. Only once all else is there, or chance would put other things
## on this floor and those under it.
func _shut_way_down(objDraft: Draft) -> void:
	var intLevel: int = arrLevels.size() - 1
	if intLevel != last() or intLevel == intFloors:
		return
	var objDown: Link = arrLinks[intLevel]
	var intRow: int = 0 if objDown.fltRow < 0.0 else 1
	var fltRow: float = _row_z(intRow)
	for fltX: float in _slot_doors(objDraft.arrRows[intRow][objDown.column()], intRow, false):
		objNow.arrDoors.assign(objNow.arrDoors.filter(func(objDoor: Door) -> bool: return not objDoor.vc3At.is_equal_approx(Vector3(fltX, objNow.fltY, fltRow * FLT_WALL_OUT))))
		var fltZ: float = fltRow * (FLT_WALL_OUT - 0.1)
		_add(Vector3(fltX, FLT_DOOR_HIGH * 0.5, fltZ), Vector3(FLT_DOOR_WIDE + 0.2, FLT_DOOR_HIGH, 0.12), Look.METAL)
		for intI: int in range(6):
			_add(Vector3(fltX, 0.25 + float(intI) * 0.36, fltZ - fltRow * 0.07), Vector3(FLT_DOOR_WIDE + 0.1, 0.06, 0.03), Look.DARK, false)
		_add(Vector3(fltX, FLT_DOOR_HIGH + 0.12, fltZ - fltRow * 0.03), Vector3(FLT_DOOR_WIDE, 0.08, 0.06), Look.ALARM, false)


## A door that was welded shut. fltOut: which way along z it looks.
func _welded(fltX: float, fltZ: float, fltOut: float) -> void:
	_add(Vector3(fltX, FLT_DOOR_HIGH * 0.5, fltZ + fltOut * 0.02), Vector3(FLT_DOOR_WIDE, FLT_DOOR_HIGH, 0.04), Look.METAL, false)
	for fltY: float in [0.7, 1.6] as Array[float]:
		_add(Vector3(fltX, fltY, fltZ + fltOut * 0.05), Vector3(FLT_DOOR_WIDE + 0.5, 0.16, 0.06), Look.DARK, false)
	_add(Vector3(fltX, FLT_DOOR_HIGH + 0.12, fltZ + fltOut * 0.02), Vector3(0.5, 0.07, 0.05), Look.ALARM, false)


func _make_corridors(objDraft: Draft, objIn: Link, bolEye: bool) -> void:
	# One camera, over a door across the corridor on the side you come from, looking your way.
	var arrEyes: Array[Vector2i] = []
	for intRow: int in range(2):
		var fltZ: float = _row_z(intRow) * FLT_CORRIDOR
		for intI: int in range(INT_COLUMNS - 1):
			var fltX: float = _column_x(intI) + FLT_COLUMN * 0.5
			# Between two rooms without a wall there is a hand's width more to close.
			var bolWide: bool = _is_open(objDraft.arrRows[intRow][intI]) and _is_open(objDraft.arrRows[intRow][intI + 1])
			var fltLow: float = fltZ - (1.5 if bolWide and intRow == 0 else 1.4)
			var fltHigh: float = fltZ + (1.5 if bolWide and intRow == 1 else 1.4)
			var enmCross: Cross = objDraft.arrCross[intRow][intI]
			if enmCross != Cross.GATE and (objDraft.arrFar[_hall_place(intRow, intI)] < 0 or objDraft.arrFar[_hall_place(intRow, intI + 1)] < 0):
				enmCross = Cross.BLOCKED # Nobody ever gets there.
			match enmCross:
				Cross.BLOCKED:
					_block_corridor(fltX, fltZ, fltLow, fltHigh)
				Cross.DOOR:
					_wall_line(true, fltX, fltLow, fltHigh, [fltZ] as Array[float], true)
					if objDraft.arrFarShut[_hall_place(intRow, intI)] >= 0 and objDraft.arrFarShut[_hall_place(intRow, intI + 1)] >= 0:
						arrEyes.append(Vector2i(intRow, intI))
				Cross.GATE, Cross.BAR:
					_wall_line(true, fltX, fltLow, fltHigh, [fltZ] as Array[float], true)
					var objDoor: Door = objNow.arrDoors[-1]
					objDoor.enmLock = Lock.CARD if enmCross == Cross.GATE else Lock.BAR
					if enmCross == Cross.BAR: # From the side that is the longer way from where you come in.
						objDoor.fltOpensFrom = 1.0 if objDraft.arrFar[_hall_place(intRow, intI + 1)] > objDraft.arrFar[_hall_place(intRow, intI)] else -1.0
					objDoor.bolLamp = true
	if bolQuiet and bolEye:
		var vc2iEye: Vector2i = arrEyes[objRandom.randi_range(0, arrEyes.size() - 1)] if not arrEyes.is_empty() else Vector2i(-1, -1)
		if vc2iEye.x >= 0:
			_camera(_column_x(vc2iEye.y) + FLT_COLUMN * 0.5 + objIn.fltEnd * 0.5, _row_z(vc2iEye.x) * FLT_CORRIDOR, -PI * 0.5 * objIn.fltEnd, 0.35)
	for intRow: int in range(2):
		for intI: int in range(INT_COLUMNS):
			if objDraft.arrFar[_hall_place(intRow, intI)] < 0:
				continue
			_add(Vector3(_column_x(intI), FLT_HIGH - 0.03, _row_z(intRow) * FLT_CORRIDOR), Vector3(4.0, 0.05, 0.16), Look.LAMP, false)
			objNow.arrDim.append(Vector3(_column_x(intI), objNow.fltY + FLT_HIGH - 0.6, _row_z(intRow) * FLT_CORRIDOR))
			if objRandom.randf() < 0.5:
				_corridor_cover(_column_x(intI) + objRandom.randf_range(-3.0, 3.0), _row_z(intRow))


## Not near a locked door either, where the walkable map has to end cleanly.
func _corridor_cover(fltX: float, fltRow: float) -> void:
	for objDoor: Door in objNow.arrDoors:
		if objDoor.enmLock != Lock.NONE and Vector2(objDoor.vc3At.x - fltX, objDoor.vc3At.z - fltRow * FLT_CORRIDOR).length() < 3.4:
			return
	super(fltX, fltRow)


## Nobody gets through: the ceiling has come down, or a steel shutter has.
func _block_corridor(fltX: float, fltZ: float, fltLow: float, fltHigh: float) -> void:
	if objRandom.randf() < 0.5:
		_strip(true, fltX, 0.1, fltLow, fltHigh, 0.0, FLT_HIGH, Look.METAL)
		for intI: int in range(6):
			_strip(true, fltX, 0.14, fltLow + 0.1, fltHigh - 0.1, 0.3 + float(intI) * 0.6, 0.36 + float(intI) * 0.6, Look.DARK, false)
		_strip(true, fltX, 0.15, fltZ - 0.6, fltZ + 0.6, 1.95, 2.02, Look.ALARM, false)
		return
	_strip(true, fltX, 0.1, fltLow, fltHigh, 0.0, FLT_HIGH, Look.DARK)
	for intI: int in range(9):
		var fltHigh2: float = objRandom.randf_range(0.5, 2.6)
		var fltOff: float = (1.0 if intI % 2 == 0 else -1.0) * objRandom.randf_range(0.25, 0.35 + (2.6 - fltHigh2) * 0.25)
		var vc3Size: Vector3 = Vector3(objRandom.randf_range(0.5, 0.9), fltHigh2, objRandom.randf_range(0.5, 1.0))
		var objHeap: Part = _stand(fltX + fltOff, fltZ + objRandom.randf_range(-0.85, 0.85), vc3Size, Look.WALL)
		objHeap.fltLean = objRandom.randf_range(-0.12, 0.12)
	_stand(fltX, fltZ, Vector3(1.6, 0.9, 2.6), INT_UNSEEN)


# ---------------------------------------------------------------- things to find, and the map

## A spot with a metre free all round it in a room, near its middle; Vector2.INF if there is none.
## vc3Stands: how big what is to stand there is, if it does: then it is one where that is in nobody's way.
func _free_spot(objSlot: Slot, intPlace: int, vc3Stands: Vector3 = Vector3.ZERO) -> Vector2:
	var arrRows: Array[String] = objSlot.objRoom.arrRows
	var fltWide: float = float(objSlot.objRoom.wide())
	var vc2Best: Vector2 = Vector2.INF
	for intZ: int in range(1, TowerRooms.INT_DEEP - 1):
		for intX: int in range(1, objSlot.objRoom.wide() - 1):
			var bolFree: bool = true
			for intI: int in range(9):
				@warning_ignore("integer_division") # Three rows of three.
				bolFree = bolFree and arrRows[intZ - 1 + intI / 3][intX - 1 + intI % 3] in ".^"
			var vc2Here: Vector2 = Vector2(float(intX) + 0.5 - fltWide * 0.5, float(intZ) + 0.5 - float(TowerRooms.INT_DEEP) * 0.5)
			if bolFree and vc2Here.length() < vc2Best.length() and (vc3Stands == Vector3.ZERO or _leaves_way(objSlot.objRoom, Vector2(float(intX) + 0.5, float(intZ) + 0.5), vc3Stands)):
				vc2Best = vc2Here
	if vc2Best == Vector2.INF:
		return vc2Best
	var fltAway: float = 1.0
	var fltZ2: float = 0.0
	if intPlace < INT_MIDDLE:
		var fltRow: float = -1.0 if intPlace < INT_ROOMS + INT_COLUMNS else 1.0
		fltAway = -fltRow
		fltZ2 = fltRow * FLT_SIDE_Z
	return Vector2((_column_x(objSlot.intFrom) + _column_x(objSlot.intTo)) * 0.5, fltZ2) + vc2Best * Vector2(objSlot.fltFlip, fltAway)


## Whether you still get everywhere in a room, in its drawing, with something standing at this free spot: a room can be the only way through.
static func _leaves_way(objRoom: TowerRooms.Room, vc2Spot: Vector2, vc3Stands: Vector3) -> bool:
	var strKey: String = "%s %s %s %s" % [objRoom.enmKind, objRoom.strName, vc2Spot, vc3Stands]
	if not dicLeaves.has(strKey):
		dicLeaves[strKey] = _find_way(objRoom, vc2Spot, vc3Stands)
	return dicLeaves[strKey]


static func _find_way(objRoom: TowerRooms.Room, vc2Spot: Vector2, vc3Stands: Vector3) -> bool:
	const FLT_STEP: float = 0.25
	const FLT_BODY: float = 0.35 # A little less than people keep from walls: what stands there is smaller than its square metres.
	var rctRoom: Rect2 = Rect2(0.0, 0.0, float(objRoom.wide()), float(TowerRooms.INT_DEEP)).grow(-FLT_BODY)
	var arrSolid: Array[Rect2] = [Rect2(vc2Spot - Vector2(vc3Stands.x * 0.5, _stands_back(vc3Stands) + vc3Stands.z * 0.5), Vector2(vc3Stands.x, vc3Stands.z)).grow(FLT_BODY + 0.25)]
	var arrTo: Array[Vector2] = []
	for intZ: int in range(TowerRooms.INT_DEEP):
		for intX: int in range(objRoom.wide()):
			var bolEnd: bool = intX in [0, objRoom.wide() - 1] and intZ in [4, 5] # Where there may be a door to the next room.
			if not objRoom.arrRows[intZ][intX] in ".^":
				arrSolid.append(Rect2(float(intX), float(intZ), 1.0, 1.0).grow(FLT_BODY))
			elif bolEnd or objRoom.arrRows[intZ][intX] == "^" or (objRoom.bolOpen and intZ == TowerRooms.INT_DEEP - 1):
				arrTo.append(Vector2(float(intX) + 0.5, float(intZ) + 0.5))
	var arrSeen: Array[Dictionary] = []
	for intI: int in range(2): # With it, and without.
		var arrHere: Array[Rect2] = arrSolid.slice(intI)
		var vc2iFrom: Vector2i = Vector2i(((vc2Spot + Vector2(0.0, FLT_BEFORE)) / FLT_STEP).round())
		var dicSeen: Dictionary[Vector2i, bool] = {vc2iFrom: true}
		var arrTodo: Array[Vector2i] = [vc2iFrom]
		while not arrTodo.is_empty():
			var vc2iHere: Vector2i = arrTodo.pop_back()
			for vc2iWay: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN] as Array[Vector2i]:
				var vc2At: Vector2 = Vector2(vc2iHere + vc2iWay) * FLT_STEP
				if dicSeen.has(vc2iHere + vc2iWay) or not rctRoom.has_point(vc2At) or arrHere.any(func(rctOne: Rect2) -> bool: return rctOne.has_point(vc2At)):
					continue
				dicSeen[vc2iHere + vc2iWay] = true
				arrTodo.append(vc2iHere + vc2iWay)
		arrSeen.append(dicSeen)
	for vc2To: Vector2 in arrTo:
		var vc2iTo: Vector2i = Vector2i((vc2To / FLT_STEP).round())
		if arrSeen[1].has(vc2iTo) and not arrSeen[0].has(vc2iTo):
			return false
	return arrTo.any(func(vc2To: Vector2) -> bool: return arrSeen[0].has(Vector2i((vc2To / FLT_STEP).round())))


## How far the middle of what stands at a free spot is from that, away from you.
static func _stands_back(vc3Stands: Vector3) -> float:
	return FLT_BACK_OFF if vc3Stands != VC3_MACHINE else VC3_MACHINE.z * 0.5 + 0.3


func _size_of_find(enmWhat: FindKind) -> Vector3:
	if enmWhat == FindKind.ARMOURY:
		return VC3_LOCKER
	return VC3_SHRINE if enmWhat == FindKind.LORE and resClan.bolShrine else VC3_CONSOLE


func _put_find(objDraft: Draft, intPlace: int, enmWhat: FindKind) -> void:
	if intPlace < 0:
		return
	var objFind: Find = Find.new()
	objFind.enmWhat = enmWhat
	var vc2At: Vector2 = _free_spot(_slot_in(objDraft, intPlace), intPlace, _size_of_find(enmWhat) if objFind.is_standing() else Vector3.ZERO)
	if vc2At == Vector2.INF: # It would be in the way wherever it stood.
		return
	objFind.vc3At = Vector3(vc2At.x, objNow.fltY, vc2At.y)
	if objFind.is_standing():
		_stand_find(objFind, _away(intPlace))
	objNow.arrFinds.append(objFind)


## What you can be sent for on this floor, unless that is the vault, which is a room of its own: a machine with a screen, its back to the far side of the room.
func _put_goal(objDraft: Draft) -> void:
	if objDraft.intTask < 0:
		return
	var intLevel: int = arrLevels.size() - 1
	var vc2At: Vector2 = _free_spot(_slot_in(objDraft, objDraft.intTask), objDraft.intTask, VC3_MACHINE)
	var fltAway: float = _away(objDraft.intTask)
	var fltZ: float = vc2At.y - fltAway * _stands_back(VC3_MACHINE)
	var bolRack: bool = _goal_on(intLevel).enmWhat == DisplayKind.SERVERS
	_stand(vc2At.x, fltZ, VC3_MACHINE, Look.DARK if bolRack else Look.METAL)
	if bolRack:
		for fltY: float in [0.3, 0.6, 0.9, 1.7, 1.95] as Array[float]:
			_add(Vector3(vc2At.x, fltY, fltZ), Vector3(VC3_MACHINE.x + 0.02, 0.03, VC3_MACHINE.z + 0.02), Look.TRIM, false)
	else:
		_add(Vector3(vc2At.x, 0.1, fltZ), Vector3(VC3_MACHINE.x + 0.12, 0.2, VC3_MACHINE.z + 0.12), Look.DARK, false)
		_add(Vector3(vc2At.x, VC3_MACHINE.y * 0.84, fltZ), Vector3(VC3_MACHINE.x + 0.03, 0.1, VC3_MACHINE.z + 0.03), Look.ALARM, false)
		for fltSide: float in [-1.0, 1.0] as Array[float]: # Its exhaust, up through the ceiling.
			_add(Vector3(vc2At.x + fltSide * 0.34, (VC3_MACHINE.y + FLT_HIGH) * 0.5, fltZ), Vector3(0.26, FLT_HIGH - VC3_MACHINE.y, 0.26), Look.METAL, false)
			_add(Vector3(vc2At.x + fltSide * 0.34, VC3_MACHINE.y + 0.3, fltZ), Vector3(0.32, 0.08, 0.32), Look.DARK, false)
	_display(Vector3(vc2At.x, 1.32, fltZ + fltAway * (VC3_MACHINE.z * 0.5 + 0.03)), VC2_MACHINE, fltAway, _goal_on(intLevel).enmWhat)
	dicGoals[intLevel] = Vector3(vc2At.x, objNow.fltY, vc2At.y + fltAway * FLT_BEFORE)


## Which way along z the near side of a room is.
static func _away(intPlace: int) -> float:
	return 1.0 if intPlace >= INT_MIDDLE or intPlace < INT_ROOMS + INT_COLUMNS else -1.0


## The rest of what there is to find, once all floors are made, by a dice of its own as the fans: the building is the same with it as without.
func _hide_more(intSeed: int) -> void:
	var objDice: RandomNumberGenerator = RandomNumberGenerator.new()
	objDice.seed = hash([intSeed, "finds"]) if intLast < 0 else hash([intSeed, "finds", intLast])
	if resClan == null:
		var arrClans: Array[ClanLore] = ClanLore.clans()
		resClan = arrClans[objDice.randi_range(0, arrClans.size() - 1)]
	var arrKinds2: Array = DIC_MORE.keys()
	for intI: int in range(arrKinds2.size() - 1, 0, -1):
		var intOther: int = objDice.randi_range(0, intI)
		var enmWas: FindKind = arrKinds2[intI]
		arrKinds2[intI] = arrKinds2[intOther]
		arrKinds2[intOther] = enmWas
	for enmWhat: FindKind in arrKinds2:
		var intBest: int = -1
		var fltBest: float = -INF
		for intLevel: int in range(intTop + 1, last() + 1):
			if dicDrafts[intLevel].arrMore.is_empty() or (enmWhat in [FindKind.PANEL, FindKind.RADIO] and intLevel == last()): # No good on the lowest.
				continue
			var fltLikes: float = objDice.randf() + float(dicDrafts[intLevel].arrMore.size()) + (1.5 if DIC_MORE[enmWhat].has(arrKinds[intLevel - 1]) else 0.0)
			if fltLikes > fltBest:
				fltBest = fltLikes
				intBest = intLevel
		if intBest < 0:
			continue
		objNow = arrLevels[intBest]
		var intPlace: int = dicDrafts[intBest].arrMore.pop_front()
		if resBoss == null or intBest != last(): # Nothing is hidden in the hall.
			_put_find(dicDrafts[intBest], intPlace, enmWhat)


## Turns a find into something that stands there, its back to the far side of the room.
func _stand_find(objFind: Find, fltAway: float) -> void:
	var vc3Size: Vector3 = _size_of_find(objFind.enmWhat)
	var vc3Middle: Vector3 = objFind.vc3At - Vector3(0.0, 0.0, fltAway * FLT_BACK_OFF)
	_stand(vc3Middle.x, vc3Middle.z, vc3Size, Look.METAL if objFind.enmWhat in [FindKind.ARMOURY, FindKind.PANEL] else Look.DARK)
	if vc3Size == VC3_SHRINE: # A step before it, and a horn of light at each side.
		_stand(vc3Middle.x, vc3Middle.z, Vector3(1.3, 0.16, 0.62), Look.DARK, false)
		for fltSide: float in [-1.0, 1.0] as Array[float]:
			_add(Vector3(vc3Middle.x + fltSide * 0.54, 1.1, vc3Middle.z), Vector3(0.08, 1.9, 0.08), Look.GOO, false)
	else:
		_add(Vector3(vc3Middle.x, vc3Size.y + 0.04, vc3Middle.z), Vector3(vc3Size.x + 0.06, 0.08, vc3Size.z + 0.06), Look.TRIM, false)
	objFind.vc3Front = vc3Middle + Vector3(0.0, 0.0, fltAway * vc3Size.z * 0.5)
	objFind.fltYaw = 0.0 if fltAway > 0.0 else PI
	objFind.vc3At.z += fltAway * FLT_BEFORE


## The floor's parts, for the map.
func _map_out(objDraft: Draft) -> void:
	var dicNumber: Dictionary[int, int] = {}
	for intPlace: int in range(INT_PLACES):
		var rctAt: Rect2
		var enmWhat: AreaKind = AreaKind.HALL
		var strName: String = ""
		if intPlace < INT_ROOMS:
			rctAt = Rect2(_column_x(intPlace % INT_COLUMNS) - FLT_COLUMN * 0.5, (-1.0 if intPlace < INT_COLUMNS else 1.0) * FLT_CORRIDOR - (FLT_WALL_OUT - FLT_WALL_IN) * 0.5, FLT_COLUMN, FLT_WALL_OUT - FLT_WALL_IN)
			if objDraft.arrFar[intPlace] < 0:
				enmWhat = AreaKind.SEALED
		elif intPlace == INT_MIDDLE + INT_CORE:
			rctAt = Rect2(-FLT_COLUMN * 0.5, -FLT_WALL_IN, FLT_COLUMN, FLT_WALL_IN * 2.0)
			enmWhat = AreaKind.CORE
		else:
			var objSlot: Slot = _slot_in(objDraft, intPlace)
			if objSlot == null:
				continue
			var fltTop: float = -FLT_WALL_IN if intPlace >= INT_MIDDLE else (-fltDeep * 0.5 if intPlace < INT_ROOMS + INT_COLUMNS else FLT_WALL_OUT)
			rctAt = Rect2(_column_x(objSlot.intFrom) - FLT_COLUMN * 0.5, fltTop, FLT_COLUMN * float(objSlot.intTo - objSlot.intFrom + 1),
				FLT_WALL_IN * 2.0 if intPlace >= INT_MIDDLE else fltDeep * 0.5 - FLT_WALL_OUT)
			if objSlot.bolSealed:
				enmWhat = AreaKind.SEALED
			elif objSlot.bolLink:
				enmWhat = AreaKind.WAY
			else:
				enmWhat = AreaKind.ROOM
				strName = objSlot.objRoom.strName
		dicNumber[intPlace] = objNow.arrAreas.size()
		_area(rctAt, enmWhat, strName)
	for intRow: int in range(2):
		for intI: int in range(INT_COLUMNS - 1):
			if objDraft.arrCross[intRow][intI] == Cross.OPEN:
				var intA: int = dicNumber[_hall_place(intRow, intI)]
				var intB: int = dicNumber[_hall_place(intRow, intI + 1)]
				objNow.arrAreas[intA].arrBeside.append(intB)
				objNow.arrAreas[intB].arrBeside.append(intA)


## Which part of a floor a spot in the plan is in, or -1.
func area_at(intLevel: int, vc3At: Vector3) -> int:
	var arrAreas: Array[Area] = arrLevels[intLevel].arrAreas
	for intI: int in range(arrAreas.size()):
		if arrAreas[intI].rctAt.has_point(Vector2(vc3At.x, vc3At.z)):
			return intI
	return -1
