class_name SurfaceLook
extends Resource
## How one floor, wall or ceiling looks (RoomLook): its colour, how dull it is, and which area of the texture sheet it gets when a sheet is on.

@export var colOwn: Color = Color(0.3, 0.3, 0.33)
## 1: no shine at all. Under about 0.4 you see the lamps in it. On the sheet this is the average, and the sheet's own map makes some of it duller and some
## shinier, so a shiny sheet doesn't make a shiny room.
@export_range(0.05, 1.0) var fltRough: float = 0.9
## On the sheet: how much of its metal is left.
@export_range(0.0, 1.0) var fltMetal: float = 0.0
## An area's name in bubble_city/world/materials/sheet_layout.tres, or none: plain.
@export var strArea: String = ""
## How much the colour here replaces the sheet's: 0 the sheet's colours, 1 only its light and dark.
@export_range(0.0, 1.0) var fltTint: float = 0.85


func finish() -> Vector3:
	return Vector3(fltRough, fltMetal, fltTint)
