class_name StaminaView
extends Control
## How long you can still run: a bar at the bottom in the middle, there only while you are not rested. Out of breath it is red, with a mark where you have
## caught it again.

const VC2_BAR: Vector2 = Vector2(170.0, 5.0)
const FLT_UP: float = 78.0
const COL_BACK: Color = Color(0.0, 0.0, 0.0, 0.6)
const COL_LEFT: Color = Color(0.9, 0.9, 1.0, 0.9)
const COL_WINDED: Color = Color(1.0, 0.35, 0.3)

var objPace: PlayerPace
## func() -> bool: whether you are on your feet, and would want to know.
var cbShown: Callable
var resFont: Font


func setup(objNewPace: PlayerPace, cbNewShown: Callable) -> void:
	objPace = objNewPace
	cbShown = cbNewShown
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resFont = ThemeDB.fallback_font


func _process(_fltDelta: float) -> void:
	visible = objPace.fltStamina < 1.0 and bool(cbShown.call())
	queue_redraw()


func _draw() -> void:
	var vc2At: Vector2 = Vector2((size.x - VC2_BAR.x) * 0.5, size.y - FLT_UP)
	var colBar: Color = COL_WINDED if objPace.bolWinded else COL_LEFT
	draw_rect(Rect2(vc2At, VC2_BAR).grow(3.0), COL_BACK)
	draw_rect(Rect2(vc2At, Vector2(VC2_BAR.x * objPace.fltStamina, VC2_BAR.y)), colBar)
	if not objPace.bolWinded:
		return
	var fltMark: float = vc2At.x + VC2_BAR.x * objPace.resPace.fltCaught
	draw_line(Vector2(fltMark, vc2At.y - 3.0), Vector2(fltMark, vc2At.y + VC2_BAR.y + 3.0), Color.WHITE, 2.0)
	draw_string(resFont, vc2At - Vector2(0.0, 9.0), "Out of breath", HORIZONTAL_ALIGNMENT_CENTER, VC2_BAR.x, 14, COL_WINDED)
