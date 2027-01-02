class_name GearPiece
extends Resource
## Something to wear or carry, chosen after a mission and kept (Growth). Anybody can have it, one at a time.

## What it is saved as: never change it once players have it.
@export var strKey: String = ""
@export var strName: String = ""
@export_multiline var strHint: String = ""
## What it gives, by the names in Boosts.
@export var dicGives: Dictionary[StringName, float] = {}
## What it adds to the power of whoever has it. A skill point is 1.
@export var fltPower: float = 0.5
