class_name RoomLook
extends Resource
## What a kind of room is made of (RoomLooks). With more than one in a list, rooms of the kind take them in turn.

@export var arrFloors: Array[SurfaceLook] = []
@export var arrWalls: Array[SurfaceLook] = []
@export var arrCeilings: Array[SurfaceLook] = []
