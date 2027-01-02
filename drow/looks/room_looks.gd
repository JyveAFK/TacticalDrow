class_name RoomLooks
extends Resource
## The floors, walls and ceilings of each kind of room. The values in use are in drow/looks/room_looks.tres: open it in the inspector.
## Everything else in the Tower (furniture, window frames, doors) has its colours in Tower._make_looks(), and its areas in sheet_looks.tres.

enum Where { FLOOR, WALL, CEILING }

@export var dicRooms: Dictionary[TowerRooms.Kind, RoomLook] = {}
## Corridors, the ways in and down, and whatever is in no room.
@export var resCorridor: RoomLook = null


## intKind: TowerRooms.Kind, or -1 for a corridor. intPick: which one of several.
func surface(intKind: int, intPick: int, enmWhere: Where) -> SurfaceLook:
	for resRoom: RoomLook in [dicRooms.get(intKind), resCorridor] as Array[RoomLook]:
		if resRoom == null:
			continue
		var arrOf: Array[SurfaceLook] = [resRoom.arrFloors, resRoom.arrWalls, resRoom.arrCeilings][enmWhere]
		if not arrOf.is_empty():
			# Not in step, so that the same floor comes with other walls.
			return arrOf[(intPick if enmWhere == Where.FLOOR else intPick >> 1) % arrOf.size()]
	return SurfaceLook.new()
