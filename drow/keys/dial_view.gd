class_name DialView
extends Control
## The menu of whichever KeyDial you hold, beside the crosshair: the tap at the bottom, and up from there what scrolling up brings.

const FLT_BESIDE: float = 150.0
const FLT_ROW: float = 32.0
const FLT_WIDE: float = 250.0

var resFont: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resFont = ThemeDB.fallback_font


func _process(_fltDelta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var nodDial: KeyDial = KeyDial.nodHeld
	if nodDial == null or not nodDial.bolOpen:
		return
	var arrChoices: Array[DialList.Choice] = nodDial.objList.on_key()
	var fltHigh: float = float(arrChoices.size()) * FLT_ROW
	var vc2At: Vector2 = Vector2(size.x * 0.5 + FLT_BESIDE, size.y * 0.5 - fltHigh * 0.5)
	draw_rect(Rect2(vc2At, Vector2(FLT_WIDE, fltHigh)).grow(8.0), Color(0.0, 0.0, 0.0, 0.62))
	for intI: int in range(arrChoices.size()):
		var bolPicked: bool = intI == nodDial.intAt
		var vc2Row: Vector2 = vc2At + Vector2(0.0, fltHigh - float(intI + 1) * FLT_ROW)
		if bolPicked:
			draw_rect(Rect2(vc2Row, Vector2(FLT_WIDE, FLT_ROW)), Color(Ui.COL_ACCENT, 0.28))
			draw_rect(Rect2(vc2Row, Vector2(4.0, FLT_ROW)), Ui.COL_ACCENT)
		var strName: String = ("%s  %s" % [arrChoices[intI].strName, arrChoices[intI].strNote]).strip_edges()
		draw_string(resFont, vc2Row + Vector2(16.0, 22.0), strName, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 19, Color.WHITE if bolPicked else Ui.COL_SOFT)
		if intI < 2:
			draw_string(resFont, vc2Row + Vector2(0.0, 21.0), "tap" if intI == 0 else "hold", HORIZONTAL_ALIGNMENT_RIGHT, FLT_WIDE - 12.0, 14, Ui.COL_SOFT)
	var vc2Hint: Vector2 = vc2At + Vector2(0.0, fltHigh + 28.0)
	for strLine: String in ["Scroll, or LB and RB, to choose", "Let go to pick, aim to call it off"] as Array[String]:
		draw_string_outline(resFont, vc2Hint, strLine, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, 5, Color(0.0, 0.0, 0.0, 0.7))
		draw_string(resFont, vc2Hint, strLine, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, Ui.COL_TEXT)
		vc2Hint.y += 19.0
