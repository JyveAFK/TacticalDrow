class_name GearView
extends Control
## The gun in your hands, in yellow, and what is on your weapons' and grenades' keys, over the rounds at the bottom right: the tap, what press and hold gives, and how many grenades are left. Over
## the crosshair which grenade you are about to throw. And the white of a flashbang, over everything.

const FLT_MARGIN: float = 24.0
const FLT_UP: float = 92.0
const COL_BACK: Color = Color(0.0, 0.0, 0.0, 0.6)
const COL_ON: Color = Color(1.0, 0.8, 0.3)
const COL_NONE: Color = Color(1.0, 0.35, 0.35)
const INT_SIZE: int = 14

var nodRifle: Rifle
var nodGrenades: Grenades
var resFont: Font


func setup(nodNewRifle: Rifle, nodNewGrenades: Grenades) -> void:
	nodRifle = nodNewRifle
	nodGrenades = nodNewGrenades
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resFont = ThemeDB.fallback_font


func _process(_fltDelta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if nodRifle.bolReady:
		_draw_grenades(size.y - FLT_UP)
		_draw_guns(size.y - FLT_UP - 26.0)
		_draw_aim()
	if nodGrenades.fltWhite > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 1.0, 1.0, smoothstep(0.0, 0.75, nodGrenades.fltWhite)))


func _draw_guns(fltY: float) -> void:
	var arrWords: Array[String] = []
	var arrColours: Array[Color] = []
	var strNow: String = (nodRifle.objNext if nodRifle.objNext != null else nodRifle.objGun).strKey
	var arrAll: Array[DialList.Choice] = nodRifle.dial().objList.on_key()
	for intI: int in range(mini(arrAll.size(), 2)):
		arrWords.append("%s  %s" % [_key("drow_weapons") if intI == 0 else "hold", arrAll[intI].strName])
		arrColours.append(COL_ON if arrAll[intI].strKey == strNow else Ui.COL_SOFT)
	if not COL_ON in arrColours: # One of the many further on, on the test range.
		arrWords.push_front(Rifle.settings_of(strNow).strName)
		arrColours.push_front(COL_ON)
	_row(arrWords, arrColours, fltY)


func _draw_grenades(fltY: float) -> void:
	if nodRifle.bolBorrowed:
		return
	var arrWords: Array[String] = []
	var arrColours: Array[Color] = []
	var arrAll: Array[DialList.Choice] = nodGrenades.nodDial.objList.arrChoices
	for intI: int in range(arrAll.size()):
		var strKey: String = _key("drow_grenades") + "  " if intI == 0 else ("hold  " if intI == 1 else "")
		arrWords.append(("%s%s %s" % [strKey, arrAll[intI].strName, arrAll[intI].strNote]).strip_edges())
		arrColours.append(COL_NONE if nodGrenades.arrLeft[arrAll[intI].intWhich] <= 0 else Ui.COL_TEXT if intI == 0 else Ui.COL_SOFT)
	_row(arrWords, arrColours, fltY)


## Side by side, up to the right edge.
func _row(arrWords: Array[String], arrColours: Array[Color], fltY: float) -> void:
	const FLT_GAP: float = 16.0
	var fltWide: float = -FLT_GAP
	for strWord: String in arrWords:
		fltWide += resFont.get_string_size(strWord, HORIZONTAL_ALIGNMENT_LEFT, -1.0, INT_SIZE).x + FLT_GAP
	var fltX: float = size.x - FLT_MARGIN - 10.0 - fltWide
	draw_rect(Rect2(fltX - 10.0, fltY - 17.0, fltWide + 20.0, 24.0), COL_BACK)
	for intI: int in range(arrWords.size()):
		draw_string(resFont, Vector2(fltX, fltY), arrWords[intI], HORIZONTAL_ALIGNMENT_LEFT, -1.0, INT_SIZE, arrColours[intI])
		fltX += resFont.get_string_size(arrWords[intI], HORIZONTAL_ALIGNMENT_LEFT, -1.0, INT_SIZE).x + FLT_GAP


func _draw_aim() -> void:
	var strText: String = ""
	var colText: Color = COL_NONE
	if nodGrenades.fltNote > 0.0:
		strText = nodGrenades.strNote
	elif nodGrenades.nodDial.is_pointing():
		var objPicked: DialList.Choice = nodGrenades.nodDial.picked()
		if nodGrenades.bolShows:
			strText = objPicked.strName
			colText = Grenades.ARR_COLOURS[objPicked.intWhich]
			if nodGrenades.vc3Lands != Vector3.INF:
				strText += "   %d m" % roundi(nodGrenades.vc3Lands.distance_to(nodGrenades.nodCamera.global_position))
				var strWind: String = nodGrenades.wind_text(nodGrenades.vc3Lands) if nodGrenades.dicClouds.has(objPicked.intWhich) else ""
				if strWind != "":
					strText += "   ·   " + strWind
		else:
			strText = "No %s left" % objPicked.strName.to_lower()
	if strText == "":
		return
	var fltWide: float = resFont.get_string_size(strText, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17).x
	var vc2At: Vector2 = Vector2(size.x * 0.5 - fltWide * 0.5, size.y * 0.5 - 58.0)
	draw_rect(Rect2(vc2At.x - 12.0, vc2At.y - 19.0, fltWide + 24.0, 27.0), COL_BACK)
	draw_string(resFont, vc2At, strText, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, colText)


## Without the pad's: there is no room for it here.
static func _key(strAction: String) -> String:
	return GameSettings.prompt_text(strAction).get_slice(",", 0)
