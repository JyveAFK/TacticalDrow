class_name AmmoLabel
extends Label
## The rounds left, at the bottom right; and how many more there are, for a gun that runs out.

const COL_LOW: Color = Color(1.0, 0.35, 0.35)

var nodRifle: Rifle


func setup(nodNewRifle: Rifle) -> void:
	nodRifle = nodNewRifle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_size_override("font_size", 30)
	add_theme_stylebox_override("normal", Ui.box(Color(0.0, 0.0, 0.0, 0.6), Color.TRANSPARENT, 0, 10.0))
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_right = -24.0
	offset_bottom = -24.0
	offset_left = offset_right
	offset_top = offset_bottom


func _process(_fltDelta: float) -> void:
	visible = nodRifle.bolReady
	var intSpare: int = nodRifle.objGun.intSpare
	text = "Reloading" if nodRifle.is_reloading() else "%d / %d" % [nodRifle.intRounds, nodRifle.resSettings.intMagazine]
	if intSpare >= 0 and not nodRifle.is_reloading(): # It doesn't last for ever.
		text += "  +%d" % intSpare if intSpare > 0 or nodRifle.intRounds > 0 else "  none left"
	add_theme_color_override("font_color", COL_LOW if nodRifle.intRounds * 4 <= nodRifle.resSettings.intMagazine else Ui.COL_TEXT)
