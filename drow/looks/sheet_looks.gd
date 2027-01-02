class_name SheetLooks
extends Resource
## Which area of your texture sheet the Tower, its lift and the gunship get, by the areas' names in bubble_city/world/materials/sheet_layout.tres.
## The values in use are in drow/looks/sheet_looks.tres: open it in the inspector. A name that isn't on the sheet, or none, leaves that part plain.

@export_group("Tower")
@export var dicTower: Dictionary[TowerPlan.Look, String] = {}
@export var strLift: String = ""

@export_group("Gunship")
@export var strShipBody: String = ""
@export var strShipTrim: String = ""
@export var strShipFloor: String = ""
@export var strShipGuns: String = ""

@export_group("Look")
## How much a part's own colour replaces the sheet's: 0 the sheet's colours, 1 only its light and dark.
@export_range(0.0, 1.0) var fltTint: float = 0.7
## How much of the sheet's metal is left. With all of it, rooms get dark: there is little in them to reflect.
@export_range(0.0, 1.0) var fltMetal: float = 0.5
