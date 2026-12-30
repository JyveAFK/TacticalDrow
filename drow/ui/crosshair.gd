class_name Crosshair
extends Control
## The mark in the middle of the screen. Hidden while you fly.

const COL_MARK: Color = Color(0.85, 0.75, 1.0, 0.85)
const COL_EDGE: Color = Color(0.0, 0.0, 0.0, 0.85)
const FLT_GAP: float = 5.0
const FLT_LONG: float = 7.0

var nodPlayer: DrowPlayer


func setup(nodNewPlayer: DrowPlayer) -> void:
	nodPlayer = nodNewPlayer
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_fltDelta: float) -> void:
	visible = nodPlayer.bolPlaying and not nodPlayer.bolWaiting


func _draw() -> void:
	var vc2Middle: Vector2 = size * 0.5
	for vc2Way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(vc2Middle + vc2Way * (FLT_GAP - 1.0), vc2Middle + vc2Way * (FLT_GAP + FLT_LONG + 1.0), COL_EDGE, 4.0)
		draw_line(vc2Middle + vc2Way * FLT_GAP, vc2Middle + vc2Way * (FLT_GAP + FLT_LONG), COL_MARK, 2.0)
