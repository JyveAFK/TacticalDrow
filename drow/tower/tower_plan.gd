class_name TowerPlan
extends RefCounted
## The top of the skyscraper you fight your way down: which boxes it is made of, floor by floor, from a number. Plain data; Tower builds it.
##
## Metres, from the middle of its foot; x runs along its long side, -z is its front. Level 0 is the roof, 1 the floor under it, and so on down to
## intFloors, where the objective is. The stairs go down at the two ends in turn, so each floor has to be crossed from one end to the other. The
## lift is in the middle of the +z side.

enum Look { FLOOR, WALL, DARK, METAL, WOOD, PLANT, GLASS, CEILING, LAMP, TRIM, ALARM, SCREEN, PAD, WHITE, CLOTH, GOO }
## How you get down from a level: one flight of stairs, several floors of stairs in a shaft of their own, or a lift. This tower has only stairs.
enum Way { STAIRS, LONG_STAIRS, LIFT }
## What keeps a door shut: nothing, a key card that lies somewhere on the floor, or a bar on its other side.
enum Lock { NONE, CARD, BAR }
## SEALED: nobody gets in there. CORE: the block with the lift out.
enum AreaKind { ROOM, HALL, WAY, CORE, SEALED }
## What lies in the raid's side rooms. A key card for the locked door on its floor; armour for the whole team; what security knows about this floor and the next; a guard's
## radio; a panel for the lights of the floor below; a locked armoury; an executive's files; a trinket with mana in it; what the building's clan writes or sees
## (a terminal or a scrying shrine); somebody's diary. RaidExplore says what each does.
enum FindKind { CARD, ARMOUR, INTEL, RADIO, PANEL, ARMOURY, FILES, TRINKET, LORE, DIARY, HALF }
## These stand there and have a button to hold; the others lie there, and you take them by walking over them.
const ARR_STANDING: Array[FindKind] = [FindKind.PANEL, FindKind.ARMOURY, FindKind.FILES, FindKind.LORE]
## What a screen you use is for (UseScreen): switching a floor's cameras off, the data you came for, and those on what stands in the side rooms.
enum DisplayKind { CAMERAS, DATA, POWER, LOCKER, FILES, ARCHIVE, SHRINE, GENERATOR, SERVERS }
## Those on what you can be sent for.
const ARR_GOALS: Array[DisplayKind] = [DisplayKind.DATA, DisplayKind.GENERATOR, DisplayKind.SERVERS]

## Solid but not drawn: as a wall, and as glass (people stop at it, bullets don't).
const INT_UNSEEN: int = -1
const INT_UNSEEN_GLASS: int = -2
## From one floor to the next, and how thick the slabs are.
const FLT_STOREY: float = 4.2
const FLT_SLAB: float = 0.3
## The screens you use: the cameras' switch and the data vault.
const VC2_SWITCH: Vector2 = Vector2(0.72, 0.42)
const VC2_VAULT: Vector2 = Vector2(1.2, 0.7)
## The closed storey at its foot, over the old roof and what stands on that.
const FLT_FOOT: float = 6.0
const FLT_WALL: float = 0.25
## How high the windows begin.
const FLT_SILL: float = 0.85
## The stairs: how wide, how long from their middle, and where that is along x (at either end).
const FLT_STAIR_WIDE: float = 2.5
const FLT_STAIR_HALF: float = 3.3
const FLT_STAIR_X: float = 16.45
## The lift's inside is this far either way from its middle.
const FLT_LIFT_HALF: float = 1.6
const FLT_LIFT_DOOR: float = 1.9
const FLT_DOOR_HIGH: float = 2.3
const FLT_PARAPET: float = 1.1
## The room kept clear for the gunship, either way from the pad's middle.
const FLT_PAD_HALF: float = 8.5


class Part:
	extends RefCounted
	var vc3At: Vector3 = Vector3.ZERO
	var vc3Size: Vector3 = Vector3.ONE
	var intLook: int = 0
	var bolSolid: bool = true
	## Leaning forward or back about x, radians (the stairs).
	var fltLean: float = 0.0


## A security camera: where it hangs, which way it looks (0: -z) and how far it turns to either side, radians.
class Eye:
	extends RefCounted
	var vc3At: Vector3 = Vector3.ZERO
	var fltYaw: float = 0.0
	var fltSweep: float = 0.8


## A big fan in a wall (TowerFan): its middle, which way it blows (0: +z), and what you did to it, kept while its floor is away.
class Fan:
	extends RefCounted
	var vc3At: Vector3 = Vector3.ZERO
	var fltYaw: float = 0.0
	var bolOn: bool = true
	var bolBroken: bool = false


## A doorway with sliding doors: its middle, on the floor, and how wide it is. bolAcross: in a wall that runs along z.
class Door:
	extends RefCounted
	var vc3At: Vector3 = Vector3.ZERO
	var fltWide: float = 1.8
	var bolAcross: bool = false
	var enmLock: Lock = Lock.NONE
	## BAR: from which side it opens, along the way through it (-1: the lower x or z, 1: the higher).
	var fltOpensFrom: float = 0.0
	## With a light over it: red while it is locked, then green.
	var bolLamp: bool = false


## A part of a floor, for the map: a room, a piece of corridor, a way in or down. Only the raid's floors (DungeonPlan) have them all.
class Area:
	extends RefCounted
	var rctAt: Rect2 = Rect2()
	var enmWhat: AreaKind = AreaKind.ROOM
	var strName: String = ""
	## 0 to 1: how well hidden it is from what you know before you go in.
	var fltSecret: float = 0.0
	## Other areas of the floor you see into from here (their numbers).
	var arrBeside: Array[int] = []


## A room, for what its floor, walls and ceiling look like (RoomLooks).
class Zone:
	extends RefCounted
	var rctAt: Rect2 = Rect2()
	## TowerRooms.Kind, or -1: as a corridor.
	var intKind: int = -1
	## Which one of the looks that kind has.
	var intPick: int = 0


## Something to find: where you take it and what it is. Of those that stand there (ARR_STANDING), vc3At is where you stand, and vc3Front the middle of its front, on the
## floor, facing fltYaw (0: +z).
class Find:
	extends RefCounted
	var vc3At: Vector3 = Vector3.ZERO
	var enmWhat: FindKind = FindKind.CARD
	## Of a HALF: whose (SideMission.strKey).
	var strWhich: String = ""
	var vc3Front: Vector3 = Vector3.ZERO
	var fltYaw: float = 0.0

	func is_standing() -> bool:
		return ARR_STANDING.has(enmWhat)


## A screen on something you use: the middle of it, which way it faces (0: +z), and how big it is. vc3Lamp: a strip of light that goes with it, from there; ZERO: none.
class Display:
	extends RefCounted
	var vc3At: Vector3 = Vector3.ZERO
	var fltYaw: float = 0.0
	var vc2Size: Vector2 = Vector2.ONE
	var enmWhat: DisplayKind = DisplayKind.CAMERAS
	var vc3Lamp: Vector3 = Vector3.ZERO
	var vc3LampSize: Vector3 = Vector3.ZERO


class Level:
	extends RefCounted
	var strName: String = ""
	## The height you walk at.
	var fltY: float = 0.0
	var arrParts: Array[Part] = []
	var arrLamps: Array[Vector3] = []
	## Smaller ones, in corridors.
	var arrDim: Array[Vector3] = []
	var colLamp: Color = Color.WHITE
	## Only for the quiet way in: the cameras, and where you stand at the switch for them (Vector3.INF: there is none).
	var arrEyes: Array[Eye] = []
	var vc3Switch: Vector3 = Vector3.INF
	var arrDoors: Array[Door] = []
	var arrFans: Array[Fan] = []
	## The way down from here.
	var enmDown: Way = Way.STAIRS
	## How long and how deep the floor is.
	var vc2Size: Vector2 = Vector2.ZERO
	var arrAreas: Array[Area] = []
	var arrZones: Array[Zone] = []
	## As in Zone, for all that is in none of them.
	var intKind: int = -1
	var intPick: int = 0
	var arrFinds: Array[Find] = []
	var arrDisplays: Array[Display] = []


## How long and how deep it is; the lift that takes you out (x and z of its middle; its door is on the -z side); where the gunship lands. WidePlan has others.
var fltLong: float = 36.0
var fltDeep: float = 24.0
var vc2Lift: Vector2 = Vector2(0.0, 10.0)
var vc2Pad: Vector2 = Vector2(6.5, -2.0)
var intFloors: int = 5
## The floor the objective is on, if it isn't the lowest (a campaign): see last().
var intLast: int = -1
## For the quiet way in, with cameras. The rooms are the same but for what would stand in front of them.
var bolQuiet: bool = false
var arrLevels: Array[Level] = []
## The objective: where you stand at it.
var vc3Goal: Vector3 = Vector3.ZERO
var objRandom: RandomNumberGenerator = RandomNumberGenerator.new()
var objNow: Level
## What is kept clear of furniture on this level, and what has been put there.
var arrTaken: Array[Rect2] = []
## Solid blocks whose inside must not count as a floor to walk on (Tower fills them for the walkable map).
var arrFills: Array[AABB] = []


static func make(intSeed: int, intNewFloors: int, bolNewQuiet: bool = false) -> TowerPlan:
	var objOut: TowerPlan = TowerPlan.new()
	objOut.objRandom.seed = intSeed
	objOut.intFloors = maxi(intNewFloors, 1)
	objOut.bolQuiet = bolNewQuiet
	for intLevel: int in range(objOut.intFloors + 1):
		objOut._level(intLevel)
	return objOut


## The floor the objective is on. You get no further down than that, and the lift out starts there.
func last() -> int:
	return intFloors if intLast < 0 else intLast


func height_of(intLevel: int) -> float:
	return FLT_FOOT + FLT_STOREY * float(intFloors - intLevel)


func top() -> float:
	return height_of(0)


## Which level a height belongs to: from a metre under its floor up to a metre under the next one's.
func level_at(fltY: float) -> int:
	return clampi(ceili((top() - fltY - 1.0) / FLT_STOREY), 0, intFloors)


func size_of(_intLevel: int) -> Vector2:
	return Vector2(fltLong, fltDeep)


## Where the shaft of the lift out is on a level, and whether it only passes there: nobody gets in.
func shaft_of(_intLevel: int) -> Vector2:
	return vc2Lift


func is_shaft_shut(intLevel: int) -> bool:
	return intLevel > 0 and intLevel < intFloors


## The height of the lowest place in it.
func bottom() -> float:
	return minf(height_of(intFloors), FLT_FOOT)


## How many floors under the roof a level is; the lift and the long stairs of the wide building pass some that are not made.
func storey_of(intLevel: int) -> int:
	return intLevel


## Which end the stairs down from a level are at: -1 or 1.
static func stairs_side(intLevel: int) -> float:
	return -1.0 if intLevel % 2 == 0 else 1.0


## Where the stairs down from a level begin (on it), and where they end (on the next).
func stairs_top(intLevel: int) -> Vector3:
	return Vector3(stairs_side(intLevel) * FLT_STAIR_X, height_of(intLevel), -FLT_STAIR_HALF - 1.0)


func stairs_foot(intLevel: int) -> Vector3:
	return Vector3(stairs_side(intLevel) * FLT_STAIR_X, height_of(intLevel + 1), FLT_STAIR_HALF + 1.0)


# ---------------------------------------------------------------- parts

func _add(vc3At: Vector3, vc3Size: Vector3, intLook: int, bolSolid: bool = true) -> Part:
	var objPart: Part = Part.new()
	objPart.vc3At = vc3At + Vector3.UP * objNow.fltY
	objPart.vc3Size = vc3Size
	objPart.intLook = intLook
	objPart.bolSolid = bolSolid
	objNow.arrParts.append(objPart)
	return objPart


## Standing on the floor.
func _stand(fltX: float, fltZ: float, vc3Size: Vector3, intLook: int, bolSolid: bool = true) -> Part:
	return _add(Vector3(fltX, vc3Size.y * 0.5, fltZ), vc3Size, intLook, bolSolid)


## A box between two corners.
func _span(vc3A: Vector3, vc3B: Vector3, intLook: int, bolSolid: bool = true) -> Part:
	return _add((vc3A + vc3B) * 0.5, (vc3B - vc3A).abs(), intLook, bolSolid)


## A room between x and x and z and z, in any order, for its looks.
func _zone(vc2A: Vector2, vc2B: Vector2, intKind: int) -> void:
	var objZone: Zone = Zone.new()
	objZone.rctAt = Rect2(vc2A, vc2B - vc2A).abs()
	objZone.intKind = intKind
	# In turn, and from another one on each floor; not by objRandom, which would change the building.
	objZone.intPick = arrLevels.size() * 3 + objNow.arrZones.size()
	objNow.arrZones.append(objZone)


## A screen you use; fltFaces: along z, 1 or -1.
func _display(vc3At: Vector3, vc2Size: Vector2, fltFaces: float, enmWhat: DisplayKind) -> Display:
	var objDisplay: Display = Display.new()
	objDisplay.vc3At = vc3At + Vector3.UP * objNow.fltY
	objDisplay.fltYaw = 0.0 if fltFaces > 0.0 else PI
	objDisplay.vc2Size = vc2Size
	objDisplay.enmWhat = enmWhat
	objNow.arrDisplays.append(objDisplay)
	return objDisplay


## Whether there is room for furniture here; if so it is taken, with fltRoom left round it to walk.
func _take(fltX: float, fltZ: float, vc2Size: Vector2, fltRoom: float = 0.85) -> bool:
	var rctWant: Rect2 = Rect2(Vector2(fltX, fltZ) - vc2Size * 0.5, vc2Size).grow(fltRoom)
	if absf(fltX) + vc2Size.x * 0.5 > fltLong * 0.5 - 1.3 or absf(fltZ) + vc2Size.y * 0.5 > fltDeep * 0.5 - 1.3:
		return false
	for rctOther: Rect2 in arrTaken:
		if rctOther.intersects(rctWant):
			return false
	arrTaken.append(rctWant.grow(-fltRoom))
	return true


# ---------------------------------------------------------------- one level

func _level(intLevel: int) -> void:
	objNow = Level.new()
	objNow.fltY = height_of(intLevel)
	arrLevels.append(objNow)
	objNow.intPick = arrLevels.size()
	arrTaken.clear()
	arrTaken.append(Rect2(-2.6, vc2Lift.y - 4.2, 5.2, 7.0)) # In front of the lift.
	_slab(intLevel)
	if intLevel > 0:
		_stairs_room(stairs_side(intLevel - 1), true)
	if intLevel < intFloors:
		_stairs_room(stairs_side(intLevel), false)
		_flight(stairs_side(intLevel))
	if intLevel == 0:
		_roof()
		return
	_outside()
	_lift_shaft(intLevel == intFloors)
	_ceiling()
	if intLevel == intFloors:
		_vault()
		_foot()
		return
	match (intLevel - 1) % 4:
		0:
			_offices()
		1:
			_servers()
		2:
			_lounge()
		_:
			_stores()


## The floor, with a hole over the stairs down.
func _slab(intLevel: int) -> void:
	_small_slab(intLevel, intLevel == intFloors)


func _small_slab(intLevel: int, bolWhole: bool) -> void:
	var intLook: int = Look.DARK if intLevel == 0 else Look.FLOOR
	if bolWhole:
		_span(Vector3(-fltLong * 0.5, -FLT_SLAB, -fltDeep * 0.5), Vector3(fltLong * 0.5, 0.0, fltDeep * 0.5), intLook)
		return
	# Up to the outer walls of the floor below, which reach as high as this.
	var fltX: float = fltLong * 0.5 - FLT_WALL
	var fltZ: float = fltDeep * 0.5 - FLT_WALL
	var fltSide: float = stairs_side(intLevel)
	var fltIn: float = FLT_STAIR_X - FLT_STAIR_WIDE * 0.5
	var fltOut: float = FLT_STAIR_X + FLT_STAIR_WIDE * 0.5
	_span(Vector3(-fltSide * fltX, -FLT_SLAB, -fltZ), Vector3(fltSide * fltIn, 0.0, fltZ), intLook)
	_span(Vector3(fltSide * fltIn, -FLT_SLAB, -fltZ), Vector3(fltSide * fltX, 0.0, -FLT_STAIR_HALF), intLook)
	_span(Vector3(fltSide * fltIn, -FLT_SLAB, FLT_STAIR_HALF), Vector3(fltSide * fltX, 0.0, fltZ), intLook)
	_span(Vector3(fltSide * fltOut, -FLT_SLAB, -FLT_STAIR_HALF), Vector3(fltSide * fltX, 0.0, FLT_STAIR_HALF), intLook)


## A flight of stairs down from this level: a slope to walk on, and steps to look at.
func _flight(fltSide: float) -> void:
	_flight_at(Vector3(FLT_STAIR_X * fltSide, 0.0, 0.0), 1.0)


## A flight that starts at height vc3At.y and goes down one storey, its middle at vc3At. fltWay: towards +z (1) or -z (-1).
func _flight_at(vc3At: Vector3, fltWay: float) -> void:
	var fltLean: float = atan2(FLT_STOREY, FLT_STAIR_HALF * 2.0)
	var fltSlope: float = Vector2(FLT_STOREY, FLT_STAIR_HALF * 2.0).length()
	var vc3Down: Vector3 = Vector3(0.0, -cos(fltLean), -sin(fltLean) * fltWay) * 0.1
	var objSlope: Part = _add(vc3At + Vector3(0.0, -FLT_STOREY * 0.5, 0.0) + vc3Down, Vector3(FLT_STAIR_WIDE, 0.2, fltSlope), Look.DARK)
	objSlope.fltLean = fltLean * fltWay
	const INT_STEPS: int = 22
	for intI: int in range(INT_STEPS):
		var fltShare: float = (float(intI) + 0.5) / float(INT_STEPS)
		_add(vc3At + Vector3(0.0, -FLT_STOREY * fltShare - 0.04, lerpf(-FLT_STAIR_HALF, FLT_STAIR_HALF, fltShare) * fltWay),
			Vector3(FLT_STAIR_WIDE, 0.1, FLT_STAIR_HALF * 2.0 / float(INT_STEPS) + 0.02), Look.METAL if intI % 2 == 0 else Look.DARK, false)


## Round the stairs at one end. bolBelow: this is the floor they come down to, where a wall hides them until their foot; otherwise the floor they
## leave from, with a railing round the hole.
func _stairs_room(fltSide: float, bolBelow: bool) -> void:
	var fltIn: float = fltSide * (FLT_STAIR_X - FLT_STAIR_WIDE * 0.5 - 0.1)
	# To the window: in the sill, not through it.
	var fltEnd: float = fltSide * (fltLong * 0.5 - 0.15)
	arrTaken.append(Rect2(fltSide * FLT_STAIR_X - 2.8, -FLT_STAIR_HALF - 3.0, 5.6, FLT_STAIR_HALF * 2.0 + 6.0))
	if bolBelow:
		_span(Vector3(fltIn - 0.1, 0.0, -FLT_STAIR_HALF), Vector3(fltIn + 0.1, FLT_STOREY - FLT_SLAB, FLT_STAIR_HALF), Look.WALL)
		_span(Vector3(fltIn, 0.0, -FLT_STAIR_HALF), Vector3(fltEnd, FLT_STOREY - FLT_SLAB, -FLT_STAIR_HALF + 0.2), Look.WALL)
		_span(Vector3(fltIn - 0.12, 2.6, -FLT_STAIR_HALF + 0.01), Vector3(fltIn + 0.12, 2.66, FLT_STAIR_HALF - 0.01), Look.TRIM, false)
		return
	if arrLevels.size() == 1: # On the roof the hut's walls are the railing.
		return
	_span(Vector3(fltIn - 0.06, 0.0, -FLT_STAIR_HALF), Vector3(fltIn + 0.06, 1.05, FLT_STAIR_HALF), Look.METAL)
	_span(Vector3(fltIn, 0.0, FLT_STAIR_HALF), Vector3(fltEnd, 1.05, FLT_STAIR_HALF + 0.12), Look.METAL)
	_span(Vector3(fltIn - 0.07, 1.05, -FLT_STAIR_HALF + 0.01), Vector3(fltIn + 0.07, 1.09, FLT_STAIR_HALF - 0.01), Look.TRIM, false)


## The outer walls: a sill, windows all round, a lintel and columns.
func _outside() -> void:
	var fltHead: float = FLT_STOREY - FLT_SLAB - 0.55
	for fltSide: float in [-1.0, 1.0]:
		for bolLong: bool in [true, false] as Array[bool]:
			var fltOut: float = (fltDeep if bolLong else fltLong) * 0.5
			var fltHalf: float = (fltLong if bolLong else fltDeep) * 0.5
			_ring(bolLong, fltSide, fltOut - FLT_WALL, fltOut, fltHalf, 0.0, FLT_SILL, Look.DARK)
			_ring(bolLong, fltSide, fltOut - FLT_WALL, fltOut, fltHalf, fltHead, FLT_STOREY, Look.DARK)
			_ring(bolLong, fltSide, fltOut - 0.14, fltOut - 0.08, fltHalf, FLT_SILL, fltHead, Look.GLASS)
			_ring(bolLong, fltSide, fltOut, fltOut + 0.03, fltHalf, FLT_STOREY - 0.12, FLT_STOREY - 0.06, Look.TRIM, false)
			var intColumns: int = roundi(fltLong / 4.5) if bolLong else roundi(fltDeep / 4.0)
			for intI: int in range(intColumns + 1):
				var fltAt: float = lerpf(-fltHalf + 0.2, fltHalf - 0.2, float(intI) / float(intColumns))
				var vc3At: Vector3 = Vector3(fltAt, (FLT_SILL + fltHead) * 0.5, fltSide * (fltOut - 0.15))
				_add(vc3At if bolLong else Vector3(vc3At.z, vc3At.y, vc3At.x), Vector3(0.36, fltHead - FLT_SILL, 0.36), Look.DARK)


## A strip along one side of the tower.
func _ring(bolLong: bool, fltSide: float, fltFrom: float, fltTo: float, fltHalf: float, fltLow: float, fltHigh: float, intLook: int, bolSolid: bool = true) -> void:
	if bolLong:
		_span(Vector3(-fltHalf, fltLow, fltSide * fltFrom), Vector3(fltHalf, fltHigh, fltSide * fltTo), intLook, bolSolid)
	else:
		_span(Vector3(fltSide * fltFrom, fltLow, -fltHalf), Vector3(fltSide * fltTo, fltHigh, fltHalf), intLook, bolSolid)


## The lift's walls. bolOpen: with a doorway (TowerLift makes the doors); otherwise a door that stays shut.
func _lift_shaft(bolOpen: bool, fltHigh: float = FLT_STOREY - FLT_SLAB) -> void:
	_shaft_at(vc2Lift, bolOpen, fltHigh)


## A lift's walls round a cabin whose middle is at vc2At.
func _shaft_at(vc2At: Vector2, bolOpen: bool, fltHigh: float) -> void:
	var fltIn: float = FLT_LIFT_HALF
	var fltOut: float = FLT_LIFT_HALF + 0.2
	var fltFront: float = vc2At.y - fltIn
	var fltBack: float = vc2At.y + fltIn + 0.15
	var fltX: float = vc2At.x
	for fltSide: float in [-1.0, 1.0]:
		_span(Vector3(fltX + fltSide * fltIn, 0.0, fltFront - 0.2), Vector3(fltX + fltSide * fltOut, fltHigh, fltBack), Look.WALL)
		_span(Vector3(fltX + fltSide * FLT_LIFT_DOOR * 0.5, 0.0, fltFront - 0.2), Vector3(fltX + fltSide * fltIn, fltHigh, fltFront), Look.WALL)
		_span(Vector3(fltX + fltSide * (FLT_LIFT_DOOR * 0.5 + 0.08), 0.0, fltFront - 0.23), Vector3(fltX + fltSide * FLT_LIFT_DOOR * 0.5, FLT_DOOR_HIGH, fltFront - 0.2), Look.TRIM, false)
	_span(Vector3(fltX - FLT_LIFT_DOOR * 0.5, FLT_DOOR_HIGH, fltFront - 0.2), Vector3(fltX + FLT_LIFT_DOOR * 0.5, fltHigh, fltFront), Look.WALL)
	_span(Vector3(fltX - fltIn, 0.0, fltBack - 0.15), Vector3(fltX + fltIn, fltHigh, fltBack), Look.WALL)
	if not bolOpen:
		_span(Vector3(fltX - FLT_LIFT_DOOR * 0.5, 0.0, fltFront - 0.12), Vector3(fltX + FLT_LIFT_DOOR * 0.5, FLT_DOOR_HIGH, fltFront - 0.04), Look.METAL)


## Under the slab above: strips of light, and where the lamps hang.
func _ceiling() -> void:
	var fltY: float = FLT_STOREY - FLT_SLAB
	for fltX: float in [-11.0, 0.0, 11.0]:
		for fltZ: float in [-6.5, 4.5]:
			_add(Vector3(fltX, fltY - 0.03, fltZ), Vector3(5.0, 0.05, 0.22), Look.LAMP, false)
			objNow.arrLamps.append(Vector3(fltX, objNow.fltY + fltY - 0.7, fltZ))


## A wall across the tower at x, with doorways 2.2 m wide at these z.
func _wall_across(fltX: float, arrDoors: Array[float], intLook: int = Look.WALL) -> void:
	var fltFrom: float = -fltDeep * 0.5 + FLT_WALL
	var fltHigh: float = FLT_STOREY - FLT_SLAB
	for fltDoor: float in arrDoors + [INF] as Array[float]:
		var fltTo: float = minf(fltDoor - 1.1, fltDeep * 0.5 - FLT_WALL)
		if fltTo > fltFrom:
			_span(Vector3(fltX - 0.1, 0.0, fltFrom), Vector3(fltX + 0.1, fltHigh, fltTo), intLook)
			arrTaken.append(Rect2(fltX - 0.1, fltFrom, 0.2, fltTo - fltFrom))
		if fltDoor < INF:
			_span(Vector3(fltX - 0.1, FLT_DOOR_HIGH + 0.2, fltDoor - 1.1), Vector3(fltX + 0.1, fltHigh, fltDoor + 1.1), Look.WALL)
			_span(Vector3(fltX - 0.12, FLT_DOOR_HIGH + 0.16, fltDoor - 1.1), Vector3(fltX + 0.12, FLT_DOOR_HIGH + 0.2, fltDoor + 1.1), Look.TRIM, false)
			arrTaken.append(Rect2(fltX - 1.4, fltDoor - 1.1, 2.8, 2.2))
			fltFrom = fltDoor + 1.1


# ---------------------------------------------------------------- cameras

## A camera under the ceiling, with nothing tall right in front of it.
func _camera(fltX: float, fltZ: float, fltYaw: float, fltSweep: float) -> void:
	var objEye: Eye = Eye.new()
	objEye.vc3At = Vector3(fltX, objNow.fltY + 3.3, fltZ)
	objEye.fltYaw = fltYaw
	objEye.fltSweep = fltSweep
	objNow.arrEyes.append(objEye)
	var vc3Ahead: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, fltYaw) * 2.2
	arrTaken.append(Rect2(fltX + vc3Ahead.x - 2.0, fltZ + vc3Ahead.z - 2.0, 4.0, 4.0))


## The switch for this floor's cameras: a cabinet against the wall on the +z side.
func _switch(fltX: float) -> void:
	var fltBack: float = fltDeep * 0.5 - FLT_WALL - 0.12
	_span(Vector3(fltX - 0.5, 0.0, fltBack - 0.42), Vector3(fltX + 0.5, 1.75, fltBack), Look.METAL)
	var objDisplay: Display = _display(Vector3(fltX, 1.32, fltBack - 0.425), VC2_SWITCH, -1.0, DisplayKind.CAMERAS)
	objDisplay.vc3Lamp = Vector3(0.0, 0.455, -0.205)
	objDisplay.vc3LampSize = Vector3(1.04, 0.05, 0.44)
	objNow.vc3Switch = Vector3(fltX, objNow.fltY, fltBack - 1.1)
	arrTaken.append(Rect2(fltX - 0.9, fltBack - 1.7, 1.8, 1.7))


# ---------------------------------------------------------------- what is on the floors

## Two desks back to back, with a screen between them to hide behind.
func _desks(fltX: float, fltZ: float) -> void:
	if not _take(fltX, fltZ, Vector2(3.4, 1.7)):
		return
	_stand(fltX, fltZ, Vector3(3.4, 1.3, 0.12), Look.DARK)
	for fltSide: float in [-1.0, 1.0]:
		_add(Vector3(fltX, 0.72, fltZ + fltSide * 0.46), Vector3(3.4, 0.06, 0.8), Look.WOOD, false)
		for fltAt: float in [-0.85, 0.85]:
			_add(Vector3(fltX + fltAt, 1.0, fltZ + fltSide * 0.25), Vector3(0.62, 0.36, 0.03), Look.SCREEN, false)
			_add(Vector3(fltX + fltAt, 0.4, fltZ + fltSide * 0.45), Vector3(0.5, 0.6, 0.6), Look.METAL, false)
	_add(Vector3(fltX, 0.375, fltZ), Vector3(3.4, 0.75, 1.72), INT_UNSEEN)


func _planter(fltX: float, fltZ: float, bolAcross: bool) -> void:
	var vc2Size: Vector2 = Vector2(0.8, 2.8) if bolAcross else Vector2(2.8, 0.8)
	if not _take(fltX, fltZ, vc2Size):
		return
	_stand(fltX, fltZ, Vector3(vc2Size.x, 0.95, vc2Size.y), Look.DARK)
	_add(Vector3(fltX, 1.12, fltZ), Vector3(vc2Size.x - 0.14, 0.42, vc2Size.y - 0.14), Look.PLANT, false)
	_add(Vector3(fltX, 0.08, fltZ), Vector3(vc2Size.x + 0.03, 0.03, vc2Size.y + 0.03), Look.TRIM, false)


func _pillar(fltX: float, fltZ: float) -> void:
	if _take(fltX, fltZ, Vector2(1.1, 1.1)):
		_stand(fltX, fltZ, Vector3(1.1, FLT_STOREY - FLT_SLAB, 1.1), Look.WALL)
		_add(Vector3(fltX, 1.2, fltZ), Vector3(1.13, 0.04, 1.13), Look.TRIM, false)


func _crate(fltX: float, fltZ: float, vc3Size: Vector3) -> void:
	if _take(fltX, fltZ, Vector2(vc3Size.x, vc3Size.z)):
		_stand(fltX, fltZ, vc3Size, Look.METAL)
		_add(Vector3(fltX, vc3Size.y * 0.5, fltZ), Vector3(vc3Size.x + 0.02, 0.12, vc3Size.z + 0.02), Look.DARK, false)


## Open offices, with a meeting room behind glass at either end.
func _offices() -> void:
	objNow.strName = "Offices"
	objNow.intKind = TowerRooms.Kind.OFFICES
	objNow.colLamp = Color(0.8, 0.9, 1.0)
	_wall_across(-6.5, [-7.5, 4.0], Look.WALL)
	_wall_across(7.0, [-3.0, 8.0], Look.WALL)
	for fltZ: float in [-8.0, -3.6, 1.0, 5.6, 9.0]:
		for fltX: float in [-11.0, -2.2, 2.6, 11.6]:
			_desks(fltX + objRandom.randf_range(-0.4, 0.4), fltZ)


## Rows of racks, taller than you.
func _servers() -> void:
	objNow.strName = "Servers"
	objNow.intKind = TowerRooms.Kind.SERVERS
	objNow.colLamp = Color(0.45, 0.75, 1.0)
	_wall_across(0.0, [-8.0, 2.6])
	if bolQuiet: # Over the two doors, on the side you come from.
		var fltFrom: float = stairs_side(arrLevels.size() - 2)
		_camera(fltFrom * 0.45, -2.7, -PI * 0.5 * fltFrom, 0.95)
		_switch(fltFrom * 5.6)
	for fltX: float in [-11.6, -8.4, -5.2, -2.6, 2.6, 5.2, 8.4, 11.6]:
		for fltZ: float in [-8.0, -2.4, 3.2, 8.6]:
			var fltAt: float = fltZ + objRandom.randf_range(-0.7, 0.7)
			if objRandom.randf() < 0.18 or not _take(fltX, fltAt, Vector2(0.9, 3.6), 0.6):
				continue
			_stand(fltX, fltAt, Vector3(0.9, 2.2, 3.6), Look.DARK)
			for fltY: float in [0.5, 1.0, 1.5, 2.0]:
				_add(Vector3(fltX, fltY, fltAt), Vector3(0.92, 0.03, 3.3), Look.TRIM, false)


## The directors' lounge: pillars, planters, sofas and a bar.
func _lounge() -> void:
	objNow.strName = "Lounge"
	objNow.intKind = TowerRooms.Kind.BOARD
	objNow.colLamp = Color(1.0, 0.72, 0.5)
	if _take(0.0, -9.6, Vector2(7.0, 0.8)):
		_stand(0.0, -9.6, Vector3(7.0, 1.12, 0.8), Look.WOOD)
		_add(Vector3(0.0, 1.14, -9.6), Vector3(7.1, 0.05, 0.95), Look.METAL, false)
	for fltX: float in [-8.0, 0.0, 8.0]:
		for fltZ: float in [-5.4, 3.2]:
			_pillar(fltX, fltZ)
	for fltX: float in [-11.6, -4.2, 4.2, 11.6]:
		for fltZ: float in [-8.4, -1.4, 7.6]:
			_planter(fltX + objRandom.randf_range(-0.6, 0.6), fltZ + objRandom.randf_range(-0.6, 0.6), objRandom.randf() < 0.6)
	for fltX: float in [-8.0, 8.0]:
		if _take(fltX, -1.0, Vector2(2.6, 1.1)):
			_stand(fltX, -1.0, Vector3(2.6, 0.45, 1.1), Look.PLANT)
			_add(Vector3(fltX, 0.65, -0.55), Vector3(2.6, 0.5, 0.25), Look.PLANT, false)


## Security's stores: crates, high and low.
func _stores() -> void:
	objNow.strName = "Stores"
	objNow.intKind = TowerRooms.Kind.STORES
	objNow.colLamp = Color(1.0, 0.85, 0.6)
	_wall_across(-3.6, [-3.4, 8.2])
	_wall_across(6.0, [-8.2, 3.6])
	if bolQuiet: # On the second wall you come to.
		var fltFrom: float = stairs_side(arrLevels.size() - 2)
		_camera(-3.15 if fltFrom > 0.0 else 5.55, 2.4 if fltFrom > 0.0 else -2.3, -PI * 0.5 * fltFrom, 0.95)
		_switch(fltFrom * 9.5)
	for intI: int in range(34):
		var fltHigh: float = 2.4 if objRandom.randf() < 0.3 else 1.15
		_crate(objRandom.randf_range(-13.0, 13.0), objRandom.randf_range(-10.0, 10.0),
			Vector3(objRandom.randf_range(1.2, 2.6), fltHigh, objRandom.randf_range(1.0, 1.8)))


## The bottom floor: the vault in the middle with what you came for, and barriers round it.
func _vault() -> void:
	objNow.strName = "Vault"
	objNow.intKind = TowerRooms.Kind.VAULT
	objNow.colLamp = Color(1.0, 0.45, 0.4)
	var fltHigh: float = FLT_STOREY - FLT_SLAB
	const FLT_X: float = 4.5
	const FLT_FRONT: float = -7.5
	const FLT_BACK: float = 3.0
	for fltSide: float in [-1.0, 1.0]:
		_span(Vector3(fltSide * FLT_X - 0.15, 0.0, FLT_FRONT), Vector3(fltSide * FLT_X + 0.15, fltHigh, FLT_BACK), Look.METAL)
		for fltZ: float in [FLT_FRONT, FLT_BACK]:
			_span(Vector3(fltSide * 1.2, 0.0, fltZ - 0.15), Vector3(fltSide * (FLT_X + 0.15), fltHigh, fltZ + 0.15), Look.METAL)
			_span(Vector3(fltSide * 1.18, 0.0, fltZ - 0.17), Vector3(fltSide * 1.28, 2.5, fltZ + 0.17), Look.ALARM, false)
	for fltZ: float in [FLT_FRONT, FLT_BACK]:
		_span(Vector3(-1.2, 2.5, fltZ - 0.15), Vector3(1.2, fltHigh, fltZ + 0.15), Look.METAL)
	arrTaken.append(Rect2(-FLT_X - 0.2, FLT_FRONT - 1.6, FLT_X * 2.0 + 0.4, FLT_BACK - FLT_FRONT + 3.2))
	# The core.
	_stand(0.0, -2.2, Vector3(1.6, 0.9, 1.0), Look.DARK)
	_add(Vector3(0.0, 1.25, -2.45), Vector3(1.26, 0.76, 0.08), Look.DARK, false)
	_display(Vector3(0.0, 1.25, -2.4), VC2_VAULT, 1.0, DisplayKind.DATA)
	_stand(-2.9, -2.2, Vector3(1.2, 2.3, 3.0), Look.DARK)
	_stand(2.9, -2.2, Vector3(1.2, 2.3, 3.0), Look.DARK)
	for fltSide: float in [-1.0, 1.0]:
		_add(Vector3(fltSide * 2.28, 1.4, -2.2), Vector3(0.04, 1.2, 2.6), Look.ALARM, false)
	vc3Goal = Vector3(0.0, objNow.fltY, -1.1)
	if bolQuiet: # In the core, over the door at the back: it looks at the computer.
		_camera(0.0, FLT_BACK - 0.5, 0.0, 0.25)
		_switch(-stairs_side(intFloors - 1) * 9.5)
	for fltX: float in [-11.4, -7.6, 7.6, 11.4]:
		for fltZ: float in [-8.6, -4.2, 0.6, 5.0, 9.0]:
			if objRandom.randf() < 0.75:
				_crate(fltX + objRandom.randf_range(-0.5, 0.5), fltZ + objRandom.randf_range(-0.6, 0.6), Vector3(0.7, 1.15, 2.4) if objRandom.randf() < 0.6 else Vector3(1.2, 2.4, 1.2))


## The closed storey between the old roof and the lowest floor.
func _foot() -> void:
	var fltX: float = fltLong * 0.5
	var fltZ: float = fltDeep * 0.5
	for fltSide: float in [-1.0, 1.0]:
		_span(Vector3(-fltX, -FLT_FOOT - 0.5, fltSide * (fltZ - FLT_WALL)), Vector3(fltX, -FLT_SLAB, fltSide * fltZ), Look.DARK)
		_span(Vector3(fltSide * (fltX - FLT_WALL), -FLT_FOOT - 0.5, -fltZ), Vector3(fltSide * fltX, -FLT_SLAB, fltZ), Look.DARK)
		for fltY: float in [-2.0, -4.0]:
			_ring(true, fltSide, fltZ, fltZ + 0.04, fltX, fltY - 0.05, fltY + 0.05, Look.TRIM, false)
			_ring(false, fltSide, fltX, fltX + 0.04, fltZ, fltY - 0.05, fltY + 0.05, Look.TRIM, false)


func _roof() -> void:
	_roof_edge()
	_stairs_hut(Vector2(stairs_side(0) * FLT_STAIR_X, 0.0))
	_lift_house()
	_pad()
	# Machinery to hide behind.
	for vc4At: Vector4 in [Vector4(-7.0, -8.6, 3.4, 1.6), Vector4(-7.4, -4.2, 1.6, 3.0), Vector4(-6.6, 1.0, 3.2, 1.5), Vector4(-7.6, 6.2, 1.6, 3.0), Vector4(-11.6, -8.0, 1.6, 2.6),
			Vector4(-11.8, 8.2, 3.0, 1.6), Vector4(-4.4, 8.4, 1.4, 2.2), Vector4(6.0, 9.2, 3.4, 1.5), Vector4(11.6, 9.0, 2.6, 1.4), Vector4(-11.0, 1.4, 1.4, 2.4)]:
		_crate(vc4At.x, vc4At.y, Vector3(vc4At.z, 1.25 if objRandom.randf() < 0.65 else 2.1, vc4At.w))


func _roof_edge() -> void:
	objNow.strName = "Roof"
	objNow.colLamp = Color(1.0, 0.6, 0.35)
	for fltSide: float in [-1.0, 1.0]:
		for bolLong: bool in [true, false] as Array[bool]:
			var fltOut: float = (fltDeep if bolLong else fltLong) * 0.5
			var fltHalf: float = (fltLong if bolLong else fltDeep) * 0.5
			_ring(bolLong, fltSide, fltOut - 0.3, fltOut, fltHalf, 0.0, FLT_PARAPET, Look.DARK)
			_ring(bolLong, fltSide, fltOut - 0.32, fltOut + 0.02, fltHalf, FLT_PARAPET, FLT_PARAPET + 0.05, Look.TRIM, false)
			# Nobody falls off.
			_ring(bolLong, fltSide, fltOut - 0.1, fltOut, fltHalf, FLT_PARAPET, 5.0, INT_UNSEEN_GLASS)


## The hut over the stairs, open on the side they start at.
func _stairs_hut(vc2At: Vector2) -> void:
	var fltAt: float = vc2At.x
	var fltZ: float = vc2At.y
	var fltWide: float = FLT_STAIR_WIDE * 0.5 + 0.1
	for fltSide: float in [-1.0, 1.0]:
		# A little thicker inwards on the parapet's side, to hide that and its trim.
		var fltThick: float = 0.15 if fltSide == signf(fltAt) else 0.1
		_span(Vector3(fltAt + fltSide * (fltWide - fltThick), 0.0, fltZ - FLT_STAIR_HALF - 0.4), Vector3(fltAt + fltSide * (fltWide + 0.1), 2.8, fltZ + FLT_STAIR_HALF + 0.2), Look.WALL)
		_span(Vector3(fltAt + fltSide * fltWide - 0.12, 0.0, fltZ - FLT_STAIR_HALF - 0.44), Vector3(fltAt + fltSide * fltWide + 0.12, 2.8, fltZ - FLT_STAIR_HALF - 0.4), Look.TRIM, false)
	_span(Vector3(fltAt - fltWide, 0.0, fltZ + FLT_STAIR_HALF), Vector3(fltAt + fltWide, 2.8, fltZ + FLT_STAIR_HALF + 0.2), Look.WALL)
	_span(Vector3(fltAt - fltWide - 0.2, 2.8, fltZ - FLT_STAIR_HALF - 0.6), Vector3(fltAt + fltWide + 0.2, 3.0, fltZ + FLT_STAIR_HALF + 0.3), Look.DARK)
	_add(Vector3(fltAt, 2.72, fltZ), Vector3(0.2, 0.05, 3.0), Look.LAMP, false)
	objNow.arrLamps.append(Vector3(fltAt, objNow.fltY + 1.9, fltZ - FLT_STAIR_HALF))


func _lift_house() -> void:
	_lift_shaft(true, 3.0)
	_span(Vector3(vc2Lift.x - FLT_LIFT_HALF - 0.4, 3.0, vc2Lift.y - FLT_LIFT_HALF - 0.5), Vector3(vc2Lift.x + FLT_LIFT_HALF + 0.4, 3.2, vc2Lift.y + FLT_LIFT_HALF + 0.3), Look.DARK)
	objNow.arrLamps.append(Vector3(vc2Lift.x, objNow.fltY + 2.6, vc2Lift.y - FLT_LIFT_HALF - 1.2))


## The pad: marked, and kept clear.
func _pad() -> void:
	arrTaken.append(Rect2(vc2Pad - Vector2.ONE * FLT_PAD_HALF, Vector2.ONE * FLT_PAD_HALF * 2.0).grow(-0.85))
	_add(Vector3(vc2Pad.x, 0.015, vc2Pad.y), Vector3(13.0, 0.03, 13.0), Look.PAD, false)
	for vc2At: Vector2 in [Vector2(-1.4, 0.0), Vector2(1.4, 0.0), Vector2.ZERO]:
		_add(Vector3(vc2Pad.x + vc2At.x, 0.035, vc2Pad.y), Vector3(2.4, 0.02, 0.45) if vc2At == Vector2.ZERO else Vector3(0.45, 0.02, 4.0), Look.LAMP, false)
	for fltX: float in [-1.0, 1.0]:
		for fltZ: float in [-1.0, 1.0]:
			_add(Vector3(vc2Pad.x + fltX * 6.5, 0.06, vc2Pad.y + fltZ * 6.5), Vector3(0.35, 0.12, 0.35), Look.ALARM, false)
			objNow.arrLamps.append(Vector3(vc2Pad.x + fltX * 6.5, objNow.fltY + 1.2, vc2Pad.y + fltZ * 6.5))
