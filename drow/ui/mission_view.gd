class_name MissionView
extends Control
## The mission on your screen: what to do next (top), the way to it (a diamond with the distance), how far you are with what takes a while, your
## health and the team's with their orders (bottom left), where shots come from, and how it ended. On the quiet way in also who is about to notice you
## (arcs round the middle, on the side they are), what the floor knows, and the switch for the cameras.

const COL_BACK: Color = Color(0.0, 0.0, 0.0, 0.6)
const COL_GOOD: Color = Color(0.45, 0.9, 1.0)
const COL_BAD: Color = Color(1.0, 0.25, 0.25)
const COL_WAY: Color = Color(1.0, 0.8, 0.3)
const FLT_BAR: float = 216.0
## A team mate's own bar, and the line under what class they are.
const FLT_MATE: float = 60.0
const FLT_CLASS: float = 60.0
const FLT_MARGIN: float = 24.0
const COL_HOT: Color = Color(1.0, 0.45, 0.1)
## The door gun's heat, under the crosshair: how far under the middle, and how big.
const FLT_HEAT_UNDER: float = 62.0
const VC2_HEAT: Vector2 = Vector2(170.0, 9.0)
## The ring that fills while you hold the use key: how far from the middle.
const FLT_RING: float = 34.0
## A hit shows for this long, seconds.
const FLT_HIT: float = 1.4
## For each of Squad.Order: what the team does. The order to cover says what the pairs do.
const ARR_ORDERS: Array[String] = ["Following", "Cover", "Sticking close", "Holding here", "Attacking", "Falling back", "Moving there"]


class Hit:
	extends RefCounted
	var vc3From: Vector3 = Vector3.ZERO
	var fltLeft: float = FLT_HIT


var nodMission: TowerMission
var nodPlayer: DrowPlayer
var nodSquad: Squad
var arrHits: Array[Hit] = []
var fltRed: float = 0.0
var fltOrder: float = 0.0
## What the pairs were doing last; it lights up when that changes.
var strPairs: String = ""
var nodThud: AudioStreamPlayer
var resFont: Font


func setup(nodNewMission: TowerMission) -> void:
	nodMission = nodNewMission
	nodPlayer = nodMission.nodPlayer
	nodSquad = nodMission.nodSquad
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resFont = ThemeDB.fallback_font
	nodThud = AudioStreamPlayer.new()
	nodThud.stream = load("res://drow/sound/hurt.wav") as AudioStream
	nodThud.bus = &"Effects"
	add_child(nodThud)
	nodPlayer.nodBody.hurt.connect(_on_hurt)
	var nodDream: DreamView = DreamView.new()
	nodDream.name = "Dream"
	add_child(nodDream)
	nodDream.setup(nodMission)
	add_child(DialView.new())
	if nodMission.nodExplore != null:
		var nodMap: RaidOverlay = RaidOverlay.new()
		add_child(nodMap)
		nodMap.setup(nodMission.nodExplore)
	if nodMission.nodBoss != null:
		var nodBossView: BossView = BossView.new()
		add_child(nodBossView)
		nodBossView.setup(nodMission.nodBoss, self)
	nodMission.ended.connect(_on_ended)
	nodSquad.ordered.connect(func(_enmNew: Squad.Order) -> void: fltOrder = 2.0)


## Won, it fades to black (_draw_end): over the crosshair, the rounds and the rest too, but under the menus.
func _on_ended(bolWon: bool) -> void:
	var nodDark: Node = get_parent().get_node_or_null("Dark")
	if bolWon and nodDark != null:
		get_parent().move_child(self, nodDark.get_index() - 1)


func _on_hurt(objHit: ShotHit) -> void:
	fltRed = minf(fltRed + 0.35, 1.0)
	nodThud.play()
	var objNew: Hit = Hit.new()
	objNew.vc3From = objHit.vc3Way # The way it came, so nothing has to move with the floating origin.
	arrHits.append(objNew)


func _process(fltDelta: float) -> void:
	fltRed = maxf(fltRed - fltDelta * 0.9, 0.0)
	fltOrder = maxf(fltOrder - fltDelta, 0.0)
	for intI: int in range(arrHits.size() - 1, -1, -1):
		arrHits[intI].fltLeft -= fltDelta
		if arrHits[intI].fltLeft <= 0.0:
			arrHits.remove_at(intI)
	queue_redraw()


func _draw() -> void:
	if nodMission.enmStage == TowerMission.Stage.WAITING or not nodPlayer.is_afoot():
		return
	_draw_red()
	_draw_hits()
	_draw_held()
	if nodMission.is_over():
		_draw_end()
		return
	_draw_task()
	if nodMission.nodQuiet != null and nodMission.enmStage in [TowerMission.Stage.DOWN, TowerMission.Stage.LIFT]:
		_draw_quiet(nodMission.nodQuiet)
	_draw_way()
	if nodMission.nodBoss != null and nodMission.nodBoss.marked() != Vector3.INF:
		_draw_mark(nodMission.nodBoss.marked(), COL_BAD, "Socket")
	_draw_coming()
	if nodMission.nodExplore != null:
		_draw_explore(nodMission.nodExplore)
	if nodMission.fltNote > 0.0:
		_words(nodMission.strNote, Vector2(size.x * 0.5, 124.0), 20, COL_GOOD)
	_draw_busy()
	_draw_aim()
	_draw_team()
	_draw_ride()


func _words(strText: String, vc2Middle: Vector2, intSize: int, colText: Color, bolBox: bool = true) -> void:
	words_on(self, strText, vc2Middle, intSize, colText, bolBox)


## On itself, or on a child that draws.
func words_on(nodOn: Control, strText: String, vc2Middle: Vector2, intSize: int, colText: Color, bolBox: bool = true) -> void:
	var fltWide: float = resFont.get_string_size(strText, HORIZONTAL_ALIGNMENT_LEFT, -1.0, intSize).x
	if bolBox:
		nodOn.draw_rect(Rect2(vc2Middle.x - fltWide * 0.5 - 14.0, vc2Middle.y - float(intSize) * 0.95, fltWide + 28.0, float(intSize) * 1.65), COL_BACK)
	nodOn.draw_string(resFont, vc2Middle + Vector2(-fltWide * 0.5, float(intSize) * 0.25), strText, HORIZONTAL_ALIGNMENT_LEFT, -1.0, intSize, colText)


func _draw_task() -> void:
	_words(nodMission.task(), Vector2(size.x * 0.5, 40.0), 22, Ui.COL_TEXT)


## Red from the edges: from a hit, and while there is not much left of you.
func _draw_red() -> void:
	var fltShare: float = nodPlayer.nodBody.share()
	var fltAmount: float = clampf(fltRed * 0.5 + (1.0 - fltShare) * 0.45, 0.0, 0.75)
	if fltAmount < 0.02:
		return
	_draw_edges(Color(0.7, 0.0, 0.04), fltAmount, 0.24)


## A colour from the edges in, as far as fltFar of the height.
func _draw_edges(colEdge: Color, fltAmount: float, fltFar: float) -> void:
	const INT_BANDS: int = 12
	var fltDeep: float = size.y * fltFar
	for intI: int in range(INT_BANDS):
		var fltAt: float = fltDeep * float(intI) / float(INT_BANDS)
		var colBand: Color = Color(colEdge, fltAmount * pow(1.0 - float(intI) / float(INT_BANDS), 2.0) * 0.8)
		draw_rect(Rect2(Vector2(fltAt, fltAt), size - Vector2(fltAt, fltAt) * 2.0).grow(-fltDeep / float(INT_BANDS) * 0.5), colBand, false, fltDeep / float(INT_BANDS))


## Held up: what it is and what to do, with its colour at the edges. And who is about to do it to you: an arc on the side they are, filling up until it goes off.
func _draw_held() -> void:
	var nodYou: HitBody = nodPlayer.nodBody
	if nodYou.bolDown or nodMission.is_over():
		return
	var nodThreat: GuardSuppressor = nodMission.nodHolds.threat_to(nodYou.global_position)
	var fltY: float = size.y * 0.64
	if nodThreat != null:
		_draw_notice(nodThreat.global_position, maxf(nodThreat.trick_share(), 0.05) if nodThreat.enmTrick != GuardSuppressor.Trick.NONE else 1.0, GuardSuppressor.color_of(nodThreat.enmTrick).lightened(0.2))
	var objHinders: Hindrance = nodYou.objHinders
	if objHinders.is_on(Hindrance.Kind.SNARE):
		var colSnare: Color = Spells.ARR_COLOURS[Spells.Kind.SNARE]
		_draw_edges(colSnare, 0.3, 0.14)
		_words("Snared: you move slower until you are out of it", Vector2(size.x * 0.5, fltY), 17, colSnare.lightened(0.35))
		fltY += 32.0
	if objHinders.is_on(Hindrance.Kind.SLOW):
		var colSlow: Color = Spells.ARR_COLOURS[Spells.Kind.SLOW]
		_draw_edges(colSlow, 0.3, 0.09)
		var nodJammer: GuardSuppressor = nodMission.nodHolds.jammer_at(nodYou)
		var strSlow: String = "Slowed: you shoot and load slower   %d s" % ceili(objHinders.arrLeft[Hindrance.Kind.SLOW])
		if nodJammer != null:
			strSlow = "Brain jammer, %d m from you: you shoot and load slower" % roundi(nodJammer.global_position.distance_to(nodYou.global_position))
		_words(strSlow, Vector2(size.x * 0.5, fltY), 17, colSlow.lightened(0.35))


## Arcs round the middle, on the side the shots come from.
func _draw_hits() -> void:
	for objHit: Hit in arrHits:
		var vc3Back: Vector3 = -objHit.vc3From
		var fltWay: float = atan2(-vc3Back.x, -vc3Back.z) - nodPlayer.fltCamYaw
		draw_arc(size * 0.5, size.y * 0.17, -PI * 0.5 - fltWay - 0.28, -PI * 0.5 - fltWay + 0.28, 16, Color(COL_BAD, clampf(objHit.fltLeft / FLT_HIT, 0.0, 1.0)), 6.0)


## Under the task what they know; an arc for each guard and camera that has begun to notice you, filling up from yellow to red; the switch.
func _draw_quiet(nodQuiet: QuietWay) -> void:
	var vc2At: Vector2 = Vector2(size.x * 0.5, 84.0)
	match nodQuiet.mood():
		QuietWay.Mood.WONDERS:
			_words("Somebody saw something" if nodQuiet.is_glimpsed() else "Somebody heard you", vc2At, 18, COL_WAY)
		QuietWay.Mood.KNOWN:
			var fltLeft: float = nodQuiet.time_to_alarm()
			_words("They know you are here" + ("   ·   alarm in %d s" % ceili(fltLeft) if fltLeft < INF else ""), vc2At, 20, COL_HOT)
		QuietWay.Mood.ALARM:
			_words("ALARM", vc2At, 24, COL_BAD)
	for nodGuard: CorpGuard in nodMission.dicGuards.get(nodMission.intHere, []):
		if nodGuard.is_unaware():
			_draw_notice(nodGuard.global_position, nodGuard.fltNotice)
	for nodCamera: SecurityCamera in nodQuiet.arrCameras:
		if nodCamera.bolWatched and nodCamera.bolOn and not nodQuiet.bolAlarm:
			_draw_notice(nodCamera.global_position, nodCamera.fltNotice)
	if nodQuiet.switch_now() != Vector3.INF:
		_draw_mark(nodQuiet.switch_now() + Vector3.UP * 1.3, COL_BAD, "Cameras")


func _draw_notice(vc3From: Vector3, fltNotice: float, colFull: Color = COL_BAD) -> void:
	if fltNotice < 0.04:
		return
	var vc3Off: Vector3 = vc3From - nodPlayer.nodCamera.global_position
	var fltMiddle: float = -PI * 0.5 - (atan2(-vc3Off.x, -vc3Off.z) - nodPlayer.fltCamYaw)
	const FLT_HALF: float = 0.24
	draw_arc(size * 0.5, size.y * 0.21, fltMiddle - FLT_HALF, fltMiddle + FLT_HALF, 16, Color(1.0, 1.0, 1.0, 0.2), 7.0)
	draw_arc(size * 0.5, size.y * 0.21, fltMiddle - FLT_HALF * fltNotice, fltMiddle + FLT_HALF * fltNotice, 16, (COL_WAY if colFull == COL_BAD else colFull).lerp(colFull, fltNotice), 7.0)


func _draw_way() -> void:
	var vc3To: Vector3 = nodMission.target()
	if vc3To != Vector3.INF:
		_draw_mark(vc3To, COL_WAY)


## In the raid: what you just found, and which key has the map.
func _draw_explore(nodExplore: RaidExplore) -> void:
	if nodExplore.fltNote > 0.0 and nodMission.fltNote <= 0.0:
		_words(nodExplore.strNote, Vector2(size.x * 0.5, 124.0), 20, COL_GOOD)
	if nodExplore.nodRadio.fltSays > 0.0:
		_words("Radio:  %s" % nodExplore.nodRadio.strSays, Vector2(size.x * 0.5, 160.0), 16, Ui.COL_TEXT if nodExplore.nodRadio.bolTalk else COL_WAY)
	if nodMission.intHere > 0:
		_words("%s  map" % GameSettings.prompt_text("city_map"), Vector2(size.x - 90.0, 168.0), 15, Ui.COL_SOFT)


## A diamond at a place, or at the edge you have to turn to, with how far it is.
func _draw_mark(vc3To: Vector3, colMark: Color, strName: String = "") -> void:
	var nodCamera: Camera3D = nodPlayer.nodCamera
	var fltFar: float = nodCamera.global_position.distance_to(vc3To)
	if fltFar < 2.0:
		return
	var vc2At: Vector2 = nodCamera.unproject_position(vc3To)
	var vc2Edge: Vector2 = Vector2(60.0, 90.0)
	if nodCamera.is_position_behind(vc3To):
		# At the bottom edge, on the side to turn to.
		vc2At = Vector2(size.x - vc2At.x, size.y)
	vc2At = vc2At.clamp(vc2Edge, size - vc2Edge)
	const FLT_BIG: float = 9.0
	var pckShape: PackedVector2Array = PackedVector2Array([vc2At + Vector2(0.0, -FLT_BIG), vc2At + Vector2(FLT_BIG, 0.0), vc2At + Vector2(0.0, FLT_BIG), vc2At + Vector2(-FLT_BIG, 0.0)])
	draw_colored_polygon(pckShape, Color(colMark, 0.9))
	_words(("%s  %d m" % [strName, roundi(fltFar)]).strip_edges(), vc2At + Vector2(0.0, 24.0), 15, colMark)


func _draw_busy() -> void:
	var strText: String = ""
	var fltShare: float = nodMission.fltDone
	var nodBody: HitBody = nodPlayer.nodBody
	var bolRing: bool = false
	if nodBody.bolDown:
		fltShare = nodBody.fltHelped
		strText = "You are down. Help is on its way (%d s)" % maxi(ceili(nodMission.resSettings.fltBleeds - nodMission.fltDownFor), 0) if nodSquad.standing() > 0 else "You are down, and so is the team"
	elif nodSquad.nodDream.is_out() and nodSquad.nodSpells.is_raising(nodSquad.nodDream.intIn):
		strText = "Raising them: stay near"
		fltShare = nodSquad.nodSpells.raised_share(nodSquad.nodDream.intIn)
		bolRing = true
	elif nodMission.enmStage == TowerMission.Stage.DOWN and nodMission.is_at_goal():
		strText = "Hold %s: %s" % [GameSettings.prompt_text("move_use"), nodMission.resSettings.take()]
		bolRing = true
	elif nodMission.nodQuiet != null and nodMission.nodQuiet.in_reach() != null:
		_words("%s  take them down quietly" % GameSettings.prompt_text("move_use"), Vector2(size.x * 0.5, size.y * 0.66), 20, COL_GOOD)
		return
	elif nodMission.nodQuiet != null and nodMission.nodQuiet.is_at_switch():
		strText = "Hold %s: cameras off" % GameSettings.prompt_text("move_use")
		fltShare = nodMission.nodQuiet.fltShut
		bolRing = true
	elif nodMission.nodButton != null:
		strText = "Hold %s: %s" % [GameSettings.prompt_text("move_use"), nodMission.nodButton.strWhat]
		fltShare = nodMission.nodButton.fltShare
		bolRing = true
		if nodMission.lift_here() != null and nodMission.lift_here().enmPhase == TowerLift.Phase.WAITING:
			strText = "%s     Hold %s: go without them" % [nodMission.lift_text(), GameSettings.prompt_text("move_use")]
	else:
		for nodMate: TeamMate in nodSquad.arrMates:
			if nodMate.nodBody.bolDown and nodMate.global_position.distance_to(nodPlayer.nodWalker.global_position) < Squad.FLT_HELP_NEAR:
				strText = "Getting %s up" % nodSquad.nodDream.name_of(nodMate)
				fltShare = nodMate.nodBody.fltHelped
	var vc2At: Vector2 = Vector2(size.x * 0.5, size.y * 0.66)
	if strText == "":
		if nodMission.lift_text() != "":
			_words(nodMission.lift_text(), vc2At, 20, Ui.COL_SOFT)
		return
	_words(strText, vc2At, 20, Ui.COL_TEXT)
	if bolRing:
		_draw_ring(fltShare)
		return
	draw_rect(Rect2(vc2At.x - 130.0, vc2At.y + 22.0, 260.0, 8.0), COL_BACK)
	draw_rect(Rect2(vc2At.x - 130.0, vc2At.y + 22.0, 260.0 * clampf(fltShare, 0.0, 1.0), 8.0), COL_GOOD)


## Round the crosshair: how long you have held the key. Full, it is done.
func _draw_ring(fltShare: float) -> void:
	if fltShare <= 0.0:
		return
	draw_arc(size * 0.5, FLT_RING, 0.0, TAU, 48, COL_BACK, 9.0, true)
	draw_arc(size * 0.5, FLT_RING, -PI * 0.5, -PI * 0.5 + TAU * clampf(fltShare, 0.0, 1.0), 48, COL_GOOD, 6.0, true)


## What a button has set going, and how long until it is there.
func _draw_coming() -> void:
	for nodOne: Node in get_tree().get_nodes_in_group(HoldButton.STR_GROUP):
		var nodButton: HoldButton = nodOne as HoldButton
		if nodButton.fltLeft > 0.0:
			_draw_mark(nodButton.global_position, COL_WAY, "%s in %d s" % [nodButton.strTakes, ceili(nodButton.fltLeft)])


## Under the crosshair, while you point with the orders' key: how far off the spot is, or that they can't get there.
func _draw_aim() -> void:
	var vc2At: Vector2 = Vector2(size.x * 0.5, size.y * 0.5 + 52.0)
	if nodSquad.fltNoWay > 0.0 or (nodSquad.bolAims and nodSquad.vc3Aim == Vector3.INF):
		_words("They can't get there", vc2At, 17, COL_BAD)
	elif nodSquad.bolAims:
		_words("%d m" % roundi(nodSquad.vc3Aim.distance_to(nodPlayer.nodWalker.global_position)), vc2At, 17, COL_GOOD)


## In the gunship: the keys, and how hot the gun is (_draw_heat) or how much the gunship can still take. Outside: how to call it, or get in.
func _draw_ride() -> void:
	var nodRide: GunshipRide = nodMission.nodRide
	var vc2At: Vector2 = Vector2(size.x * 0.5, size.y - 40.0)
	if nodRide.fltNote > 0.0:
		_words(nodRide.strNote, Vector2(size.x * 0.5, 84.0), 20, COL_WAY)
	if not nodRide.is_flying_you():
		if nodMission.enmStage != TowerMission.Stage.DOWN or nodMission.intHere != 0 or nodPlayer.bolSeated:
			return
		if nodRide.can_board():
			_words("%s  get in" % GameSettings.prompt_text("move_use"), vc2At, 17, Ui.COL_TEXT)
		elif nodRide.enmPhase == GunshipRide.Phase.AROUND:
			_words("%s  call the gunship" % GameSettings.prompt_text("drow_call"), vc2At, 15, Ui.COL_SOFT)
		elif nodRide.enmPhase == GunshipRide.Phase.WAITING or nodRide.enmPhase == GunshipRide.Phase.COMING:
			_words("%s  send the gunship off" % GameSettings.prompt_text("drow_call"), vc2At, 15, Ui.COL_SOFT)
		return
	var nodShip: HelicopterController = nodRide.nodShip
	var strLand: String = "%s  land on the roof" % GameSettings.prompt_text("helicopter_land")
	var strKeys: String = ""
	if nodRide.is_pilot():
		strKeys = "%s  to the gun     %s  view     %s     W S A D  fly     Q E  sideways     Space C  up, down" % [GameSettings.prompt_text("helicopter_seat"), GameSettings.prompt_text("helicopter_view"), strLand]
		_draw_ship_health(clampf(nodShip.fltHealth / nodShip.fltMaxHealth, 0.0, 1.0))
	else:
		strKeys = "Right mouse, %s  zoom     %s  other door     %s" % [GameSettings.prompt_text("drow_aim"), GameSettings.prompt_text("helicopter_swap_side"), strLand]
		if not nodShip.bolAutopilotOnly:
			strKeys = "%s  fly it yourself     %s" % [GameSettings.prompt_text("helicopter_seat"), strKeys]
		_draw_heat(nodShip)
	_words(strKeys, vc2At, 15, Ui.COL_TEXT)


## Right under the crosshair, where you look: the bar fills as the gun heats up, from yellow to red, with a mark where it starts to steam and shoot
## wider. Overheated, it says so and empties; it fires again at the other mark. Gone while the gun is cold.
func _draw_heat(nodShip: HelicopterController) -> void:
	if nodShip.fltHeat < 0.02:
		return
	var bolHot: bool = nodShip.bolOverheated
	var vc2Bar: Vector2 = size * 0.5 + Vector2(-VC2_HEAT.x * 0.5, FLT_HEAT_UNDER)
	var colBar: Color = COL_WAY.lerp(COL_HOT, minf(nodShip.hot_share() * 2.0, 1.0)).lerp(COL_BAD, maxf(nodShip.hot_share() * 2.0 - 1.0, 0.0))
	if bolHot:
		colBar = COL_BAD
	draw_rect(Rect2(vc2Bar, VC2_HEAT).grow(3.0), COL_BACK)
	draw_rect(Rect2(vc2Bar, VC2_HEAT), Color(1.0, 1.0, 1.0, 0.14))
	draw_rect(Rect2(vc2Bar, Vector2(VC2_HEAT.x * nodShip.fltHeat, VC2_HEAT.y)), colBar)
	var fltMark: float = vc2Bar.x + VC2_HEAT.x * (nodShip.fltResumeHeat if bolHot else nodShip.fltHotFrom)
	draw_line(Vector2(fltMark, vc2Bar.y - 3.0), Vector2(fltMark, vc2Bar.y + VC2_HEAT.y + 3.0), Color.WHITE, 2.0)
	if bolHot:
		_words("OVERHEATED", vc2Bar + Vector2(VC2_HEAT.x * 0.5, VC2_HEAT.y + 24.0), 20, Ui.COL_TEXT)
	elif nodShip.hot_share() > 0.5:
		_words("Running hot", vc2Bar + Vector2(VC2_HEAT.x * 0.5, VC2_HEAT.y + 22.0), 15, Ui.COL_TEXT)


## What the gunship can still take, at the bottom right.
func _draw_ship_health(fltShare: float) -> void:
	var vc2Bar: Vector2 = Vector2(size.x - FLT_MARGIN - FLT_BAR, size.y - FLT_MARGIN - 14.0)
	draw_rect(Rect2(vc2Bar - Vector2(14.0, 30.0), Vector2(FLT_BAR + 28.0, 56.0)), COL_BACK)
	draw_string(resFont, vc2Bar - Vector2(0.0, 10.0), "Gunship", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, Ui.COL_TEXT)
	draw_rect(Rect2(vc2Bar, Vector2(FLT_BAR, 12.0)), Color(1.0, 1.0, 1.0, 0.14))
	draw_rect(Rect2(vc2Bar, Vector2(FLT_BAR * fltShare, 12.0)), COL_GOOD if fltShare > 0.35 else COL_BAD)


## You, or your own body while you are out of it, at the bottom; over it the team, each with, under their health, how rested they are for you to jump into
## them, and the mana of who casts. Whoever you are in is lit.
func _draw_team() -> void:
	var nodDream: DreamWalk = nodSquad.nodDream
	var fltY: float = size.y - FLT_MARGIN - 14.0
	var fltHigh: float = 168.0 if nodDream.resSettings.bolOn else 146.0
	draw_rect(Rect2(FLT_MARGIN, fltY + 28.0 - fltHigh, FLT_BAR + 28.0, fltHigh), COL_BACK)
	_bar(Vector2(FLT_MARGIN + 14.0, fltY), 12.0, nodDream.home_body(), DreamWalk.COL_DREAM if nodDream.is_out() else COL_GOOD)
	for intI: int in range(nodSquad.arrMates.size()):
		var nodBody: HitBody = nodDream.body_of(intI)
		var fltRow: float = fltY - 62.0 + float(intI) * 18.0
		var colMate: Color = COL_BAD if nodBody.bolDown else Squad.ARR_LINES[intI]
		if intI == nodDream.intIn:
			draw_rect(Rect2(FLT_MARGIN + 4.0, fltRow - 9.0, FLT_BAR + 20.0, 18.0), Color(DreamWalk.COL_DREAM, 0.35))
		var strMate: String = nodSquad.arrMates[intI].name
		draw_string(resFont, Vector2(FLT_MARGIN + 20.0, fltRow + 5.0), strMate, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, colMate)
		if nodBody.bolDown:
			draw_string(resFont, Vector2(FLT_MARGIN + 90.0, fltRow + 5.0), "down", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, COL_BAD)
			continue
		_bar(Vector2(FLT_MARGIN + 90.0, fltRow - 3.0), 6.0, nodBody, Squad.ARR_LINES[intI], FLT_MATE)
		if nodBody.objHinders.is_on(Hindrance.Kind.SNARE): # Held up: a spot before the name.
			draw_circle(Vector2(FLT_MARGIN + 11.0, fltRow - 3.0), 3.0, Spells.ARR_COLOURS[Spells.Kind.SNARE])
		if nodBody.objHinders.is_on(Hindrance.Kind.SLOW):
			draw_circle(Vector2(FLT_MARGIN + 11.0, fltRow + 4.0), 3.0, Spells.ARR_COLOURS[Spells.Kind.SLOW])
		_draw_class(intI, Vector2(FLT_MARGIN + 98.0 + FLT_MATE, fltRow + 5.0))
		if nodDream.resSettings.bolOn:
			draw_rect(Rect2(FLT_MARGIN + 90.0, fltRow + 4.0, FLT_MATE * nodDream.arrRest[intI], 2.0), DreamWalk.COL_DREAM)
		if nodSquad.nodSpells.is_caster(intI + 1):
			draw_rect(Rect2(FLT_MARGIN + 90.0, fltRow + 7.0, FLT_MATE * nodSquad.nodSpells.arrMana[intI + 1] / nodSquad.nodSpells.pool(intI + 1), 2.0), Spells.COL_MANA)
	if nodDream.resSettings.bolOn:
		_draw_jump(nodDream, Vector2(FLT_MARGIN + 14.0, fltY - 121.0))
	var strOrder: String = ARR_ORDERS[nodSquad.enmOrder]
	if nodSquad.enmOrder == Squad.Order.MOVE and nodSquad.bolThere:
		strOrder = "There, waiting for you"
	if nodSquad.enmOrder == Squad.Order.COVER:
		strOrder = nodSquad.objPairs.text(nodPlayer.nodWalker.global_position)
		if strOrder != strPairs:
			strPairs = strOrder
			fltOrder = maxf(fltOrder, 1.2)
	draw_string(resFont, Vector2(FLT_MARGIN + 14.0, fltY - 100.0), strOrder, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, COL_WAY if fltOrder > 0.0 else Ui.COL_SOFT)
	_draw_keys(Vector2(FLT_MARGIN + 14.0, fltY - 80.0))
	_draw_pets(fltY + 28.0 - fltHigh - 10.0)


## Over the team, up from fltY: each mate's pets. Those who last by name, with their health, and under it how much they cost by now: full and green as at first, and red when it is more than comes back. A
## crowd in one line, with how long it still has.
func _draw_pets(fltY: float) -> void:
	for nodPack: PetPack in nodSquad.arrPacks:
		if nodPack.is_empty():
			continue
		var arrLast: Array[Pet] = nodPack.lasting()
		var arrCrowd: Array[Pet] = nodPack.lasting(false)
		var fltHigh: float = 26.0 + 18.0 * float(arrLast.size() + mini(arrCrowd.size(), 1))
		fltY -= fltHigh
		draw_rect(Rect2(FLT_MARGIN, fltY, FLT_BAR + 28.0, fltHigh), COL_BACK)
		var strWhat: String = "%s's pets: %s" % [nodSquad.arrMates[nodPack.intMate].name, PetPack.ARR_WORDS[nodPack.enmOrder]]
		if nodPack.bolDeaf:
			strWhat = "%s is down: nobody tells them" % nodSquad.arrMates[nodPack.intMate].name
		draw_string(resFont, Vector2(FLT_MARGIN + 14.0, fltY + 17.0), strWhat, HORIZONTAL_ALIGNMENT_LEFT, FLT_BAR, 13, Necromancy.COL_DEATH.lightened(0.3) if not nodPack.bolDeaf else COL_BAD)
		var fltRow: float = fltY + 31.0
		for nodPet: Pet in arrLast:
			var fltFresh: float = nodSquad.nodNecromancy.freshness(nodPet)
			draw_string(resFont, Vector2(FLT_MARGIN + 20.0, fltRow + 5.0), nodPet.strCalled, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, Ui.COL_TEXT if nodPet.fltStarved < 0.5 else COL_BAD)
			_bar(Vector2(FLT_MARGIN + 90.0, fltRow - 3.0), 6.0, nodPet.nodBody, Necromancy.COL_DEATH, FLT_MATE)
			draw_rect(Rect2(FLT_MARGIN + 90.0, fltRow + 5.0, FLT_MATE * fltFresh, 2.0), Pet.COL_SPENT.lerp(Pet.COL_FULL, fltFresh))
			draw_string(resFont, Vector2(FLT_MARGIN + 98.0 + FLT_MATE, fltRow + 5.0), "%.1f mana/s" % nodSquad.nodNecromancy.cost_of(nodPet), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Ui.COL_SOFT)
			fltRow += 18.0
		if not arrCrowd.is_empty():
			var fltLeft: float = 0.0
			for nodPet: Pet in arrCrowd:
				fltLeft = maxf(fltLeft, nodPet.fltLasts)
			draw_string(resFont, Vector2(FLT_MARGIN + 20.0, fltRow + 5.0), "%d more, for %d s" % [arrCrowd.size(), ceili(fltLeft)], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, Ui.COL_TEXT)
		fltY -= 6.0


## What somebody is, in its colour while what they can do is ready or going on, and filling up again under it.
func _draw_class(intI: int, vc2At: Vector2) -> void:
	var nodAbilities: ClassAbilities = nodSquad.nodAbilities
	var resClass: TeamClass = nodAbilities.class_of(intI)
	var bolReady: bool = nodAbilities.arrWait[intI] <= 0.0 or nodAbilities.arrLeft[intI] > 0.0
	draw_string(resFont, vc2At, resClass.strShort if resClass.strShort != "" else resClass.strName, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, resClass.colLook.lightened(0.15) if bolReady else Ui.COL_SOFT)
	if not bolReady:
		draw_rect(Rect2(vc2At + Vector2(0.0, 3.0), Vector2(FLT_CLASS * nodAbilities.share(intI), 1.0)), resClass.colLook)


## Where the key to dreamwalk takes you now.
func _draw_jump(nodDream: DreamWalk, vc2At: Vector2) -> void:
	var intTo: int = nodDream.next() if nodDream.is_ready() else -2
	var strTo: String = "nobody can take you in"
	if intTo == DreamWalk.HOME:
		strTo = "back to your body"
	elif intTo >= 0:
		strTo = "into %s" % nodSquad.arrMates[intTo].name
	draw_string(resFont, vc2At, "%s  %s" % [GameSettings.prompt_text("drow_dream"), strTo], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, DreamWalk.COL_DREAM.lightened(0.35) if intTo != -2 else Ui.COL_SOFT)


## The orders' key: what a tap gives, and what press and hold; the one that is on is lit.
func _draw_keys(vc2At: Vector2) -> void:
	var objList: DialList = nodSquad.nodDial.objList
	var nodPack: PetPack = nodSquad.pack_here()
	var fltX: float = vc2At.x
	for intI: int in range(2):
		var objChoice: DialList.Choice = objList.arrChoices[intI]
		var strText: String = "%s  %s" % [_first_key(objList.strAction) if intI == 0 else "hold", objChoice.strName if intI == 0 else objChoice.strName.trim_prefix("Pets: ")]
		draw_string(resFont, Vector2(fltX, vc2At.y), strText, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, COL_WAY if objChoice.intWhich == (nodSquad.enmOrder as int if nodPack == null else PetPack.INT_FIRST + nodPack.enmOrder) else Ui.COL_SOFT)
		fltX += resFont.get_string_size(strText, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12).x + 16.0


## Without the pad's: there is no room for it here.
static func _first_key(strAction: String) -> String:
	return GameSettings.prompt_text(strAction).get_slice(",", 0)


func _bar(vc2At: Vector2, fltHigh: float, nodBody: HitBody, colBar: Color, fltLong: float = FLT_BAR) -> void:
	draw_rect(Rect2(vc2At, Vector2(fltLong, fltHigh)), Color(1.0, 1.0, 1.0, 0.14))
	draw_rect(Rect2(vc2At, Vector2(fltLong * nodBody.share(), fltHigh)), colBar if nodBody.share() > 0.35 else COL_BAD)


func _draw_end() -> void:
	var bolWon: bool = nodMission.enmStage == TowerMission.Stage.WON
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, smoothstep(0.0, 1.0, nodMission.dark())) if bolWon else Color(0.0, 0.0, 0.02, 0.55))
	_words("Mission complete" if bolWon else "Mission failed", size * 0.5 - Vector2(0.0, 30.0), 54, COL_GOOD if bolWon else COL_BAD, false)
	_words("%d guards down" % nodMission.intKilled, size * 0.5 + Vector2(0.0, 24.0), 22, Ui.COL_TEXT, false)
	if nodMission.nodQuiet != null:
		_words(_how_quiet(nodMission.nodQuiet), size * 0.5 + Vector2(0.0, 56.0), 20, Ui.COL_TEXT, false)
	var fltBelow: float = 64.0 if nodMission.nodQuiet == null else 96.0
	if nodMission.strAfter != "":
		_words(nodMission.strAfter, size * 0.5 + Vector2(0.0, fltBelow), 20, COL_GOOD, false)
		fltBelow += 40.0
	if nodMission.strGains != "":
		_words(nodMission.strGains, size * 0.5 + Vector2(0.0, fltBelow - 8.0), 20, Ui.COL_ACCENT, false)
		fltBelow += 34.0
	_words(nodMission.strAgain, size * 0.5 + Vector2(0.0, fltBelow), 20, Ui.COL_SOFT, false)


func _how_quiet(nodQuiet: QuietWay) -> String:
	var strOut: String = "Nobody ever knew you were there"
	if nodQuiet.intAlarms > 0:
		strOut = "The alarm went off once" if nodQuiet.intAlarms == 1 else "The alarm went off %d times" % nodQuiet.intAlarms
	elif nodQuiet.bolKnown:
		strOut = "Seen, but never an alarm"
	return "%s   ·   %d taken down from behind" % [strOut, nodQuiet.intTaken]
