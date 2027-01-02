class_name PlateSettings
extends Resource
## Body armour: plates over everything but the head, which take most of a hit until they crack. Edit drow/guards/body_armour.tres in the Inspector.
## How hard each gun hits plates: RifleSettings.fltBreaks; explosions: GrenadeSettings.fltBreaks.

## The damage they take before they crack. An ordinary guard has 100 health.
@export var fltPlates: float = 90.0
## The share of a hit that gets through to whoever wears them meanwhile.
@export_range(0.0, 1.0, 0.05) var fltLets: float = 0.25
## Walking and running in them, as a share of the usual.
@export_range(0.5, 1.0, 0.05) var fltCarry: float = 0.9
