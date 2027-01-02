class_name GearView
extends Control
## The gun in your hands, in yellow, and what is on your weapons' and grenades' keys, over the rounds at the bottom right: the tap, what press and hold gives, and how many grenades are left; over those your spells and your mana. Over
## the crosshair which grenade you are about to throw. And the white of a flashbang, over everything.

const FLT_MARGIN: float = 24.0
const FLT_UP: float = 92.0
const COL_BACK: Color = Color(0.0, 0.0, 0.0, 0.6)
const COL_ON: Color = Color(1.0, 0.8, 0.3)
const COL_NONE: Color = Color(1.0, 0.35, 0.35)
const INT_SIZE: int = 14
const VC2_MANA: Vector2 = Vector2(200.0, 8.0)

var nodRifle: Rifle
var nodGrenades: Grenades
var nodSpells: Spells
var resFont: Font


func setup(nodNewRifle: Rifle, nodNewGrenades: Grenades, nodNewSpells: Spells) -> void:
	nodRifle = nodNewRifle
	nodGrenades = nodNewGrenades
	nodSpells = nodNewSpells
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resFont = ThemeDB.fallback_font


func _process(_fltDelta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if nodRifle.bolReady:
		_draw_grenades(size.y - FLT_UP)
		_draw_guns(size.y - FLT_UP - 26.0)
		_draw_spells(size.y - FLT_UP - 52.0)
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


## Your spells, or those of whoever you are in, with what each costs, red while there isn't enough; and the mana over them.
func _draw_spells(fltY: float) -> void:
	var nodDial: KeyDial = nodSpells.dial()
	if nodDial == null:
		return
	var arrWords: Array[String] = []
	var arrColours: Array[Color] = []
	var arrAll: Array[DialList.Choice] = nodDial.objList.arrChoices
	for intI: int in range(arrAll.size()):
		var strKey: String = _key("drow_ability") + "  " if intI == 0 else ("hold  " if intI == 1 else "")
		var bolSpell: bool = arrAll[intI].intWhich != Spells.INT_SKILL
		arrWords.append(strKey + arrAll[intI].strName + ("  " + nodSpells.price(arrAll[intI].intWhich as Spells.Kind) if bolSpell else "").rstrip(" "))
		var bolCan: bool = nodSpells.can_pay(arrAll[intI].intWhich as Spells.Kind) if bolSpell else nodSpells.nodSquad.nodAbilities.arrWait[nodSpells.nodSquad.nodDream.intIn] <= 0.0
		arrColours.append(COL_NONE if not bolCan else Ui.COL_TEXT if intI == 0 else Ui.COL_SOFT)
	_row(arrWords, arrColours, fltY)
	if not nodSpells.is_caster(nodSpells._slot()): # Cans and a battery, no mana.
		return
	var fltShare: float = nodSpells.mana() / nodSpells.pool()
	var rctBar: Rect2 = Rect2(size.x - FLT_MARGIN - VC2_MANA.x, fltY - 31.0, VC2_MANA.x, VC2_MANA.y)
	draw_rect(rctBar.grow(3.0), COL_BACK)
	draw_rect(Rect2(rctBar.position, Vector2(rctBar.size.x * fltShare, rctBar.size.y)), Spells.COL_MANA)
	var strMana: String = "Mana  %d" % floori(nodSpells.mana())
	draw_string_outline(resFont, rctBar.position + Vector2(-86.0, 9.0), strMana, HORIZONTAL_ALIGNMENT_RIGHT, 76.0, INT_SIZE, 5, COL_BACK)
	draw_string(resFont, rctBar.position + Vector2(-86.0, 9.0), strMana, HORIZONTAL_ALIGNMENT_RIGHT, 76.0, INT_SIZE, Spells.COL_MANA.lightened(0.35))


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
	elif nodSpells.fltNote > 0.0:
		strText = nodSpells.strNote
		if nodSpells.bolGoodNote:
			colText = Necromancy.COL_DEATH.lightened(0.35)
	elif nodSpells.bolPoints:
		var enmKind: Spells.Kind = nodSpells.enmPointed
		if not nodSpells.can_pay(enmKind):
			strText = "No foam left" if enmKind == Spells.Kind.FOAM else "Not enough mana"
		elif nodSpells.vc3Spot == Vector3.INF:
			strText = "Nowhere to blink to there" if enmKind == Spells.Kind.BLINK else "No floor there"
		else:
			strText = "%s   %d m" % [Spells.ARR_NAMES[enmKind], roundi(nodSpells.vc3Spot.distance_to(nodRifle.nodWalker.global_position))]
			var strWind: String = nodGrenades.wind_text(nodSpells.vc3Spot) if enmKind == Spells.Kind.DISEASE else ""
			if strWind != "":
				strText += "   ·   " + strWind
			colText = Spells.ARR_COLOURS[enmKind].lightened(0.35)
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
