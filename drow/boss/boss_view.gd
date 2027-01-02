class_name BossView
extends Control
## The boss on your screen, a child of MissionView: its name and bar at the top, with the two vents until they are broken; what it says; and, on the way out, the choice about its gear.

const COL_BAR: Color = Color(1.0, 0.36, 0.14)
const COL_VENT: Color = Color(1.0, 0.75, 0.25)
const COL_SHUT: Color = Color(0.5, 0.48, 0.45)
const COL_SOHL: Color = Color(0.5, 1.0, 0.8)
const VC2_BAR: Vector2 = Vector2(520.0, 12.0)
## Under the top of the screen: the name.
const FLT_UNDER: float = 196.0

var nodBoss: BossFight
var nodView: MissionView
var nodCard: PanelContainer


func setup(nodNewBoss: BossFight, nodNewView: MissionView) -> void:
	name = "Boss"
	nodBoss = nodNewBoss
	nodView = nodNewView
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_fltDelta: float) -> void:
	queue_redraw()
	if nodBoss.bolChoosing:
		if nodCard == null:
			_open_card()
		if not get_tree().paused:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _open_card() -> void:
	nodCard = Ui.card(self, 0.9)
	nodCard.theme = Ui.theme()
	nodCard.custom_minimum_size = Vector2(620.0, 0.0)
	var nodColumn: VBoxContainer = nodCard.get_child(0) as VBoxContainer
	var strGear: String = nodBoss.resBoss.strGear
	nodColumn.add_child(Ui.title("You have %s" % strGear, 34))
	nodColumn.add_child(Ui.main_button("Hand it to your clan", _pick.bind(BossSpoils.Choice.GIVEN)))
	nodColumn.add_child(Ui.soft("They learn from it, and send you one more of each grenade for every mission."))
	nodColumn.add_child(Ui.main_button("Keep it", _pick.bind(BossSpoils.Choice.KEPT)))
	nodColumn.add_child(Ui.soft("You carry its gun as a third one, in every mission."))
	(nodColumn.get_child(1) as Button).grab_focus.call_deferred()


func _pick(enmWhich: BossSpoils.Choice) -> void:
	nodBoss.choose(enmWhich)
	nodCard.queue_free()
	nodCard = null
	nodView.nodPlayer.capture_mouse()


func _draw() -> void:
	if nodView.nodMission.is_over():
		return
	if nodBoss.fltSays > 0.0:
		nodView.words_on(self, "\"%s\"" % nodBoss.strSays, Vector2(size.x * 0.5, size.y * 0.78), 24, Color(COL_SOHL if nodBoss.bolSohl else COL_BAR.lightened(0.3), clampf(nodBoss.fltSays * 2.0, 0.0, 1.0)))
	if not nodBoss.is_on():
		return
	var nodChairman: Chairman = nodBoss.nodChairman
	var vc2At: Vector2 = Vector2(size.x * 0.5 - VC2_BAR.x * 0.5, FLT_UNDER)
	nodView.words_on(self, nodBoss.resBoss.title(), Vector2(size.x * 0.5, vc2At.y - 14.0), 20, COL_BAR.lightened(0.35), false)
	draw_rect(Rect2(vc2At, VC2_BAR).grow(3.0), MissionView.COL_BACK)
	if nodChairman.enmStep == Chairman.Step.ARMOURED:
		# Nothing hurts it yet: one half for each vent, lit while they are open.
		for intI: int in range(2):
			var fltLong: float = VC2_BAR.x * 0.5 - 3.0
			var vc2Half: Vector2 = vc2At + Vector2(float(intI) * (VC2_BAR.x * 0.5 + 3.0), 0.0)
			draw_rect(Rect2(vc2Half, Vector2(fltLong, VC2_BAR.y)), Color(1.0, 1.0, 1.0, 0.12))
			draw_rect(Rect2(vc2Half, Vector2(fltLong * nodChairman.vent_share(intI), VC2_BAR.y)), COL_VENT if nodChairman.are_vents_open() else COL_SHUT)
		nodView.words_on(self, "Vents open" if nodChairman.are_vents_open() else "Vents shut", Vector2(size.x * 0.5, vc2At.y + 27.0), 14, COL_VENT if nodChairman.are_vents_open() else Ui.COL_SOFT, false)
		return
	draw_rect(Rect2(vc2At, VC2_BAR), Color(1.0, 1.0, 1.0, 0.12))
	draw_rect(Rect2(vc2At, Vector2(VC2_BAR.x * nodChairman.nodBody.share(), VC2_BAR.y)), WallSocket.COL_LIVE if nodChairman.enmDoes == Chairman.Does.CHARGES else COL_BAR)
	var fltMark: float = vc2At.x + VC2_BAR.x * nodBoss.resBoss.fltDesperateUnder
	draw_line(Vector2(fltMark, vc2At.y - 2.0), Vector2(fltMark, vc2At.y + VC2_BAR.y + 2.0), Color(1.0, 1.0, 1.0, 0.7), 2.0)
