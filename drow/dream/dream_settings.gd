class_name DreamSettings
extends Resource
## How dreamwalking works, for the Inspector: drow/dream/dream.tres.

## Off: no jumping, as before there was any.
@export var bolOn: bool = true
## How long a rested team mate lets you stay, seconds.
@export var fltStay: float = 20.0
## How long one takes to be fully rested again, seconds.
@export var fltRests: float = 30.0
## They let you in with at least this much of their rest back, 0 to 1.
@export_range(0.0, 1.0) var fltLeast: float = 0.25
## While your body is down you are handed on from one to the next, and each keeps you for at least this much of fltStay, 0 to 1.
@export_range(0.0, 1.0) var fltHandedOn: float = 0.4
## The push starts to show this long before you are out, seconds.
@export var fltWarns: float = 5.0
## How long your view takes from one pair of eyes to the other, seconds.
@export var fltFlight: float = 0.35
