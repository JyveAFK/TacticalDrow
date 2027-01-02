class_name DreamView
extends Control
## Dreamwalking on your screen (DreamWalk): violet at the edges while you are in somebody else, how long they still let you stay, where your own body is,
## and what just happened. Red and beating while you are being pushed out. Part of MissionView.

const COL_BACK: Color = Color(0.0, 0.0, 0.0, 0.6)
const COL_BAD: Color = Color(1.0, 0.25, 0.25)
const FLT_BAR: float = 220.0
## How far over the bottom of the screen, and under the top.
const FLT_UP: float = 104.0
const FLT_NOTE_AT: float = 122.0
const INT_BANDS: int = 12
## What you can do in there, over the line with whose body it is.
const FLT_SKILL_UP: float = 34.0

var nodMission: TowerMission
var nodDream: DreamWalk
var nodPlayer: DrowPlayer
var resFont: Font
var fltClock: float = 0.0


func setup(nodNewMission: TowerMission) -> void:
	nodMission = nodNewMission
	nodDream = nodMission.nodSquad.nodDream
	nodPlayer = nodDream.nodPlayer
	resFont = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(fltDelta: float) -> void:
	fltClock = fmod(fltClock + fltDelta, 100.0)
	visible = nodPlayer.is_afoot() and not nodMission.is_over()
	queue_redraw()


func _draw() -> void:
	var fltPush: float = nodDream.push()
	var fltBeat: float = 0.5 + 0.5 * sin(fltClock * lerpf(6.0, 14.0, fltPush))
	var fltEdge: float = maxf(nodDream.fltFlight, 0.17 + 0.55 * fltPush * fltBeat if nodDream.is_out() else 0.0)
	if fltEdge > 0.01:
		_draw_edges(Color(DreamWalk.COL_DREAM.lerp(COL_BAD, fltPush * 0.7), fltEdge))
	if nodDream.fltNote > 0.0:
		_words(nodDream.strNote, Vector2(size.x * 0.5, FLT_NOTE_AT), 20, DreamWalk.COL_DREAM.lightened(0.45))
	elif nodDream.nodSquad.nodAbilities.fltNote > 0.0:
		_words(nodDream.nodSquad.nodAbilities.strNote, Vector2(size.x * 0.5, FLT_NOTE_AT), 20, DreamWalk.COL_DREAM.lightened(0.45))
	if not nodDream.is_out():
		return
	var bolHomeDown: bool = nodDream.home_body().bolDown
	var vc2At: Vector2 = Vector2(size.x * 0.5, size.y - FLT_UP)
	var strIn: String = "In %s" % nodDream.nodSquad.arrMates[nodDream.intIn].name
	if bolHomeDown:
		_words("%s   ·   your body is down: get it up" % strIn, vc2At, 17, COL_BAD.lightened(0.3))
	elif fltPush > 0.0:
		_words("%s   ·   pushing you out" % strIn, vc2At, 17, Ui.COL_TEXT.lerp(COL_BAD, fltBeat))
	else:
		_words("%s   ·   %s  back to your body" % [strIn, GameSettings.prompt_text("drow_dream")], vc2At, 17, Ui.COL_TEXT)
	var vc2Bar: Vector2 = vc2At + Vector2(-FLT_BAR * 0.5, 21.0)
	draw_rect(Rect2(vc2Bar, Vector2(FLT_BAR, 7.0)).grow(2.0), COL_BACK)
	draw_rect(Rect2(vc2Bar, Vector2(FLT_BAR * nodDream.arrRest[nodDream.intIn], 7.0)), DreamWalk.COL_DREAM.lerp(COL_BAD, fltPush))
	_draw_skill(vc2At + Vector2.UP * FLT_SKILL_UP)
	_draw_home(bolHomeDown)


## What the class of whoever you are in can do: ready, going on for so long, or not for so long.
func _draw_skill(vc2At: Vector2) -> void:
	var nodAbilities: ClassAbilities = nodDream.nodSquad.nodAbilities
	var resClass: TeamClass = nodAbilities.class_of(nodDream.intIn)
	var strHow: String = "ready"
	var colHow: Color = resClass.colLook.lightened(0.2)
	if nodAbilities.arrLeft[nodDream.intIn] > 0.0:
		strHow = "%.0f s left" % ceilf(nodAbilities.arrLeft[nodDream.intIn])
	elif nodAbilities.arrWait[nodDream.intIn] > 0.0:
		strHow = "in %.0f s" % ceilf(nodAbilities.arrWait[nodDream.intIn])
		colHow = Ui.COL_SOFT
	var nodDial: KeyDial = nodDream.nodSquad.nodSpells.dial() # With spells on the key too, it may not be the tap.
	var strKey: String = GameSettings.prompt_text("drow_ability")
	if nodDial != null and nodDial.objList.arrChoices[0].intWhich != Spells.INT_SKILL:
		strKey = "hold " + strKey
	_words("%s   %s  %s" % [strKey, resClass.strAbility, strHow], vc2At, 18, colHow)


## Where your body is: a mark over it, at the edge of the screen if it is out of view.
func _draw_home(bolHomeDown: bool) -> void:
	var nodCamera: Camera3D = nodPlayer.nodCamera
	var vc3At: Vector3 = nodDream.home_body().global_position + Vector3.UP * (0.8 if bolHomeDown else 2.15)
	var fltFar: float = nodCamera.global_position.distance_to(vc3At)
	if fltFar < 1.5:
		return
	var vc2At: Vector2 = nodCamera.unproject_position(vc3At)
	var vc2Edge: Vector2 = Vector2(70.0, 160.0)
	if nodCamera.is_position_behind(vc3At):
		vc2At = Vector2(size.x - vc2At.x, size.y)
	vc2At = vc2At.clamp(vc2Edge, size - vc2Edge)
	var bolHurt: bool = bolHomeDown or nodDream.home_body().fltSinceHurt < 1.5
	var colMark: Color = COL_BAD if bolHurt else DreamWalk.COL_DREAM.lightened(0.3)
	draw_arc(vc2At, 8.0, 0.0, TAU, 20, colMark, 3.0, true)
	_words("Your body  %d m" % roundi(fltFar), vc2At + Vector2(0.0, 24.0), 14, colMark)


func _draw_edges(colEdge: Color) -> void:
	var fltDeep: float = size.y * 0.2
	for intI: int in range(INT_BANDS):
		var fltAt: float = fltDeep * (float(intI) + 0.5) / float(INT_BANDS)
		var fltFade: float = pow(1.0 - float(intI) / float(INT_BANDS), 2.0)
		draw_rect(Rect2(Vector2(fltAt, fltAt), size - Vector2(fltAt, fltAt) * 2.0), Color(colEdge, colEdge.a * fltFade * 0.7), false, fltDeep / float(INT_BANDS))


func _words(strText: String, vc2Middle: Vector2, intSize: int, colText: Color) -> void:
	var fltWide: float = resFont.get_string_size(strText, HORIZONTAL_ALIGNMENT_LEFT, -1.0, intSize).x
	draw_rect(Rect2(vc2Middle.x - fltWide * 0.5 - 12.0, vc2Middle.y - float(intSize) * 0.95, fltWide + 24.0, float(intSize) * 1.65), COL_BACK)
	draw_string(resFont, vc2Middle + Vector2(-fltWide * 0.5, float(intSize) * 0.25), strText, HORIZONTAL_ALIGNMENT_LEFT, -1.0, intSize, colText)
