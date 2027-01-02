class_name Squad
extends Node3D
## Your team: three team mates, their orders, and what they do between fights. Following, they keep a loose wedge behind you, stand looking outwards
## when you stop, and are fetched when they can't keep up: to a spot behind your back, where you don't see them arrive. They get each other up, and
## you. How each one fights is TeamMate's and Fighter's. The orders are on a dial on one key (KeyDial).

signal ordered(enmNew: Order)

## FOLLOW: all with you. COVER: with you by twos, taking turns (SquadPairs). CLOSE: right behind you. HOLD: at a spot you point at, and round it.
## ATTACK: goes for whoever is on this floor, then goes on as before. FALL_BACK: leaves the fight for a spot behind you, shooting on the way, and
## keeps behind you. MOVE: to a spot you point at, leaving a fight for it; they keep it until you come there, then go on as before.
enum Order { FOLLOW, COVER, CLOSE, HOLD, ATTACK, FALL_BACK, MOVE }

## The hand signal for each: you give it, if your hand is free, and one of them passes it on this much later, seconds.
const DIC_SIGNS: Dictionary[Order, PersonAnimator.Sign] = {
	Order.FOLLOW: PersonAnimator.Sign.FOLLOW, Order.COVER: PersonAnimator.Sign.COVER, Order.CLOSE: PersonAnimator.Sign.CLOSE,
	Order.HOLD: PersonAnimator.Sign.HOLD, Order.ATTACK: PersonAnimator.Sign.ATTACK, Order.FALL_BACK: PersonAnimator.Sign.FALL_BACK,
	Order.MOVE: PersonAnimator.Sign.MOVE,
}
const FLT_ANSWERS: float = 0.6

const INT_MATES: int = 3
const ARR_NAMES: Array[String] = ["Vhaeris", "Szael", "Ilphrin"]
## Where each keeps to: to the right and behind, metres.
const ARR_PLACES: Array[Vector2] = [Vector2(-1.9, 2.0), Vector2(2.0, 2.6), Vector2(-0.3, 4.4)]
## The same, sticking close.
const ARR_PLACES_CLOSE: Array[Vector2] = [Vector2(-1.2, 1.0), Vector2(1.2, 1.2), Vector2(0.0, 2.2)]
## Which way each looks when you stand still, from the way you were going, radians.
const ARR_FACING: Array[float] = [1.2, -1.2, PI]
const ARR_LINES: Array[Color] = [Color(0.1, 0.9, 1.0), Color(1.0, 0.45, 0.1), Color(0.4, 1.0, 0.35)]
## The team is looked at one at a time, this often, seconds.
const FLT_EVERY: float = 0.07
## The team only turns round with you once you have gone some way, metres.
const FLT_TURN_AFTER: float = 1.2
## Behind you is behind where you look: when you turn by more than this (radians; the second while you stand still, looking about) for so long,
## seconds, they come round.
const FLT_LOOKS_AWAY: float = 0.7
const FLT_LOOKS_AWAY_STILL: float = 1.6
const FLT_LOOKS_FOR: float = 0.6
## Fetched when further off than this, or this far under or over you, metres; or after being stuck so many times.
const FLT_LOST: float = 60.0
const FLT_LOST_HIGH: float = 12.0
const INT_LOST_STUCK: int = 5
## How long before the same one is fetched again, seconds.
const FLT_FETCH_AGAIN: float = 3.0
## Left behind by a lift, one turns up behind you after this long, seconds; and with this much health, if it was down.
const FLT_CATCHES_UP: float = 5.0
const FLT_CATCHES_UP_WITH: float = 0.5
## Following, they leave a fight to come along when you are this far off, or on another floor, metres; and are back in it when this near.
const FLT_PULL: float = 11.0
const FLT_PULLED: float = 5.0
## The same, sticking close; and falling back, from the spot behind you.
const FLT_PULL_CLOSE: float = 6.0
const FLT_PULLED_CLOSE: float = 4.0
const FLT_PULL_BACK: float = 6.5
const FLT_PULLED_BACK: float = 2.5
## Falling back is to so far behind you, away from the guards, metres; or less where there is no room. A new spot once you have gone so far.
const ARR_BACK: Array[float] = [8.0, 6.0, 4.0, 2.5]
const FLT_BACK_AGAIN: float = 3.0
const FLT_FLOOR: float = 2.5
## Running, they go this many times as fast as you would; when there is no hurry a quick walk is the most, this many times your own. Further off than
## this, metres, they run all the same.
const FLT_RUNS: float = 1.1
const FLT_BRISK: float = 1.35
const FLT_FAR_BEHIND: float = 14.0
## Sent to a spot, they run on past a fight while further from it than the first, until as near as the second; and it is done once you are this near, metres.
const FLT_PULL_MOVE: float = 6.0
const FLT_PULLED_MOVE: float = 2.6
const FLT_MOVE_DONE: float = 3.5
## The ring where you point is looked for anew this often, seconds; its size, and as the mark of an order, metres.
const FLT_AIM_EVERY: float = 0.05
const FLT_RING: float = 1.7
const FLT_RING_MARK: float = 0.5
const COL_RING: Color = Color(0.3, 1.6, 1.9)
const COL_RING_BAD: Color = Color(1.9, 0.25, 0.2)
## How far they look for cover from where they are to be, for each order.
const ARR_ROAM: Array[float] = [6.5, 6.5, 3.5, 6.0, 10.0, 4.0, 4.0]
## The same for the one going round the side and for the second pair, from their own spots.
const FLT_ROAM_APART: float = 5.0
## Nobody has been seen for this long: they hold their fire again until somebody opens it, seconds.
const FLT_CALM: float = 6.0
## Following, one goes round the side of a group of at least INT_GROUP, at least this far from you, when it has gone on for so long; for a while, and
## not again for a while. How far to the side of your way there, and how much of that way along.
const INT_GROUP: int = 2
const FLT_FLANK_FROM: float = 9.0
const FLT_FLANK_AFTER: float = 5.0
const FLT_FLANK_FOR: float = 12.0
const FLT_FLANK_AGAIN: float = 14.0
const FLT_FLANK_SIDE: float = 6.0
const FLT_FLANK_ALONG: float = 0.45
## Getting somebody up: from how near, metres, and how long it takes, seconds.
const FLT_HELP_NEAR: float = 1.7
const FLT_HELP_SECONDS: float = 3.0

var nodPlayer: DrowPlayer
var nodNav: NavTiles
var nodFight: Fight
var nodOrigin: CityOrigin
var arrMates: Array[TeamMate] = []
var arrFetched: Array[float] = [0.0, 0.0, 0.0]
var fltWait: float = 0.0
var fltYaw: float = 0.0
var vc3Turned: Vector3 = Vector3.INF
var fltLooksAway: float = 0.0
## Who is going round the side now, or null; how long the fight has gone on, and how long until the next may go.
var nodFlanker: TeamMate
var fltFlank: float = 0.0
var fltFlankWait: float = 0.0
var fltFighting: float = 0.0
var fltQuiet: float = 0.0
## Whose turn it was last.
var intNext: int = 0
var bolOut: bool = false
## In the gunship: nobody is sent anywhere.
var bolSeated: bool = false
## How many times one was fetched (F4 and the checks).
var intFetched: int = 0
var enmOrder: Order = Order.COVER
## What they go back to after ATTACK.
var enmBefore: Order = Order.COVER
## Where HOLD and ATTACK were pointed.
var vc3Point: Vector3 = Vector3.ZERO
## Sent to a spot, all of them who can walk have got there.
var bolThere: bool = false
## Where FALL_BACK is to, and where you were when that was chosen.
var vc3Back: Vector3 = Vector3.ZERO
var vc3BackBy: Vector3 = Vector3.INF
## Shots have been fired: they shoot at will.
var bolLoose: bool = false
## The quiet way in: they crouch when you do, until the shooting starts.
var bolSneaks: bool = false
## The lift they are to get into, or null (TowerMission).
var nodBoards: TowerLift
var nodMarker: MeshInstance3D
var mshRing: TorusMesh = TorusMesh.new()
var matRing: StandardMaterial3D = StandardMaterial3D.new()
## The key with the orders. While you point with it: where (INF: they can't get there), and how long until that is looked at again.
var nodDial: KeyDial = KeyDial.new()
var vc3Aim: Vector3 = Vector3.INF
var bolAims: bool = false
var fltAimWait: float = 0.0
## You sent them where they can't go: shown for this long, seconds.
var fltNoWay: float = 0.0
var objPairs: SquadPairs = SquadPairs.new(self)
## You, going from one body to another; and what you can do in theirs.
var nodDream: DreamWalk = DreamWalk.new()
var nodAbilities: ClassAbilities = ClassAbilities.new()
## The pets of each mate who has any, and what a necromancer does with the fallen.
var arrPacks: Array[PetPack] = []
var nodNecromancy: Necromancy = Necromancy.new()
## Yours and theirs; it puts itself here.
var nodSpells: Spells


func setup(nodNewPlayer: DrowPlayer, nodNewNav: NavTiles, nodNewFight: Fight, nodNewOrigin: CityOrigin) -> void:
	nodPlayer = nodNewPlayer
	nodNav = nodNewNav
	nodFight = nodNewFight
	nodOrigin = nodNewOrigin
	nodOrigin.origin_shifted.connect(_on_origin_shifted)
	nodFight.nodCombat.flew.connect(func(_vc3From: Vector3, _vc3To: Vector3, nodBy: HitBody, fltLoud: float) -> void:
		if nodBy != null and fltLoud > RifleSettings.FLT_QUIET:
			bolLoose = true)
	_make_marker()
	nodDial.name = "OrdersDial"
	nodDial.setup(orders_list(), is_ready)
	nodDial.chosen.connect(_on_chosen)
	add_child(nodDial)
	nodDream.setup(self)
	add_child(nodDream)
	nodDream.walked.connect(func(_intTo: int, _bolPushed: bool) -> void: apply_classes())
	nodAbilities.setup(self)
	add_child(nodAbilities)
	for intI: int in range(INT_MATES):
		arrPacks.append(PetPack.new())
		arrPacks[-1].setup(self, intI)
		add_child(arrPacks[-1])
	PetPack.orders_list() # For the setup screen.
	nodNecromancy.setup(self)
	add_child(nodNecromancy)
	_name_classes()


## A bang starts the shooting; smoke and tear gas don't.
func on_grenade(enmKind: Grenades.Kind, _vc3At: Vector3) -> void:
	if enmKind in [Grenades.Kind.EXPLOSIVE, Grenades.Kind.FLASH]:
		bolLoose = true


func _on_origin_shifted(vc3Offset: Vector3) -> void:
	for nodMate: TeamMate in arrMates:
		nodMate.shift(vc3Offset)
	vc3Turned -= vc3Offset
	vc3Point -= vc3Offset
	vc3Back -= vc3Offset
	vc3BackBy -= vc3Offset
	nodMarker.position -= vc3Offset
	nodAbilities.shift(vc3Offset)
	nodNecromancy.shift(vc3Offset)
	for nodPack: PetPack in arrPacks:
		nodPack.shift(vc3Offset)
	objPairs.shift(vc3Offset)


## Out of the world until you are next on your feet somewhere, then all of them with you.
func recall() -> void:
	nodDream.clear()
	nodAbilities.clear()
	nodNecromancy.clear()
	for nodMate: TeamMate in arrMates:
		nodMate.queue_free()
	arrMates.clear()
	objPairs.clear()
	bolOut = false
	nodFlanker = null
	bolLoose = false
	bolSeated = false
	nodBoards = null
	order(Order.COVER)


## What you picked on the setup screen counts at once. Whoever you are in: you come home first, or, while your own body is down, once you leave them.
func apply_classes() -> void:
	_name_classes()
	for intI: int in range(arrMates.size()):
		if arrMates[intI].resClass == TeamClass.picked(intI):
			continue
		if intI == nodDream.intIn:
			if not nodDream.home_body().bolDown:
				nodDream.come_home() # Which brings it here again.
			continue
		arrMates[intI].take_class(TeamClass.picked(intI))
		nodAbilities.arrLeft[intI] = 0.0


## Beside their names on the dial to dreamwalk.
func _name_classes() -> void:
	for objChoice: DialList.Choice in nodDream.nodDial.objList.arrUsual:
		if objChoice.intWhich >= 0:
			objChoice.strNote = TeamClass.picked(objChoice.intWhich).strName


# ---------------------------------------------------------------- orders

## vc3At: the spot it is about, for HOLD and ATTACK.
func order(enmNew: Order, vc3At: Vector3 = Vector3.INF) -> void:
	enmOrder = enmNew
	bolThere = false
	if enmOrder in [Order.FOLLOW, Order.COVER, Order.CLOSE]:
		enmBefore = enmOrder
	nodFlanker = null
	objPairs.clear()
	if vc3At != Vector3.INF:
		vc3Point = nodNav.nearest(vc3At)
	if enmOrder == Order.ATTACK:
		bolLoose = true
	if enmOrder == Order.FALL_BACK:
		_pick_back(nodPlayer.nodWalker.global_position)
	_mark_order()
	for nodMate: TeamMate in arrMates:
		nodMate.vc3PlacedBy = Vector3.INF
		nodMate.fltStay = 0.0
		if enmOrder in [Order.CLOSE, Order.FALL_BACK, Order.MOVE]:
			nodMate.drop_cover()
			nodMate.bolPulled = true
		nodMate.alarm()
	ordered.emit(enmOrder)


## What is on the key, as the game comes: a tap, press and hold, and then scrolling.
static func orders_list() -> DialList:
	if DialList.dicAll.has("orders"): # Asked each frame.
		return DialList.dicAll["orders"]
	var arrAll: Array[DialList.Choice] = [
		DialList.Choice.new(Order.FOLLOW, "follow", "Follow me", "All of them with you."),
		DialList.Choice.new(Order.MOVE, "move", "Move there", "To the spot you look at, past a fight. They keep it until you come.", true),
		DialList.Choice.new(Order.COVER, "cover", "Cover", "By twos: two cover while you move up with the other."),
		DialList.Choice.new(Order.CLOSE, "close", "Stick close", "Right behind you."),
		DialList.Choice.new(Order.HOLD, "hold", "Hold", "They stay round the spot you look at until you say otherwise.", true),
		DialList.Choice.new(Order.ATTACK, "attack", "Attack", "They go for whoever is there, where you look.", true),
		DialList.Choice.new(Order.FALL_BACK, "fall_back", "Fall back", "Out of the fight, to behind you."),
	]
	return DialList.shared("orders", "Orders", "drow_orders", arrAll)


## The pets of whoever you are in, or null.
func pack_here() -> PetPack:
	return arrPacks[nodDream.intIn] if nodDream.is_out() and not arrPacks[nodDream.intIn].is_empty() else null


## With pets, the orders' key is theirs, and the team's most used ones come after.
func _mind_dial() -> void:
	var objWant: DialList = PetPack.orders_list() if pack_here() != null else orders_list()
	if nodDial.objList != objWant:
		nodDial.call_off()
		nodDial.objList = objWant


func _on_chosen(objChoice: DialList.Choice) -> void:
	if objChoice.intWhich < PetPack.INT_FIRST:
		give(objChoice.intWhich as Order)
	elif pack_here() != null:
		pack_here().give((objChoice.intWhich - PetPack.INT_FIRST) as PetPack.Order)


## An order from you: with the spot you look at, if it is about one, and a hand signal.
func give(enmNew: Order) -> void:
	var vc3At: Vector3 = Vector3.INF
	if enmNew == Order.MOVE:
		vc3At = find_point()
		if vc3At == Vector3.INF:
			fltNoWay = 1.5
			return
	elif enmNew in [Order.HOLD, Order.ATTACK]:
		vc3At = pointed_at()
	order(enmNew, vc3At)
	if nodPlayer.nodRifle != null:
		nodPlayer.nodRifle.signal_with(DIC_SIGNS[enmNew])
	answer(enmNew)


## The spot you look at, or where you stand if that is nowhere to walk to.
func pointed_at() -> Vector3:
	var vc3On: Vector3 = find_point()
	return vc3On if vc3On != Vector3.INF else nodPlayer.nodWalker.global_position


## The spot you look at, or INF if that is nowhere to walk to.
func find_point() -> Vector3:
	var vc3You: Vector3 = nodPlayer.nodWalker.global_position
	var dicHit: Dictionary = _look_at()
	if not dicHit.is_empty():
		var vc3On: Vector3 = nodNav.nearest((dicHit["position"] as Vector3) + (dicHit["normal"] as Vector3) * 0.4)
		if nodNav.walk(vc3You, vc3On, 90.0) < INF:
			return vc3On
	return Vector3.INF


## What you look at, within 60 m.
func _look_at() -> Dictionary:
	var vc3From: Vector3 = nodPlayer.nodCamera.global_position
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, vc3From - nodPlayer.nodCamera.global_basis.z * 60.0, 1))


## While you point: the ring where they would go, red where they can't.
func _process(fltDelta: float) -> void:
	var fltReal: float = fltDelta / maxf(Engine.time_scale, 0.01)
	fltNoWay = maxf(fltNoWay - fltReal, 0.0)
	_mind_dial()
	if not nodDial.is_pointing():
		if bolAims:
			bolAims = false
			_mark_order()
		return
	fltAimWait -= fltReal
	if bolAims and fltAimWait > 0.0:
		return
	bolAims = true
	fltAimWait = FLT_AIM_EVERY
	vc3Aim = find_point()
	if vc3Aim != Vector3.INF:
		_ring(vc3Aim, FLT_RING, COL_RING)
		return
	var dicHit: Dictionary = _look_at()
	nodMarker.visible = not dicHit.is_empty()
	if nodMarker.visible:
		_ring(dicHit["position"] as Vector3, FLT_RING, COL_RING_BAD)


## The mark of the order that is on, if it has one.
func _mark_order() -> void:
	_ring(vc3Point, FLT_RING if enmOrder == Order.MOVE else FLT_RING_MARK, COL_RING)
	nodMarker.visible = enmOrder in [Order.HOLD, Order.MOVE]


func _ring(vc3At: Vector3, fltBig: float, colRing: Color) -> void:
	nodMarker.visible = true
	nodMarker.global_position = vc3At + Vector3.UP * 0.06
	matRing.albedo_color = colRing
	if mshRing.outer_radius != fltBig: # Setting it makes the mesh anew.
		mshRing.inner_radius = fltBig - 0.08
		mshRing.outer_radius = fltBig


## Whether they keep low now, because you do.
func is_sneaking() -> bool:
	return bolSneaks and not bolLoose and nodPlayer.fltLow > 0.5


## Whether you can give orders now.
func is_ready() -> bool:
	return bolOut and not bolSeated and nodPlayer.can_shoot()


## One of them passes your order on with a hand signal: whoever you see best, rather one who isn't shooting.
func answer(enmNew: Order) -> TeamMate:
	var vc3Eye: Vector3 = nodPlayer.nodCamera.global_position
	var vc3Ahead: Vector3 = -nodPlayer.nodCamera.global_basis.z
	var nodBest: TeamMate = null
	var fltBest: float = INF
	for nodMate: TeamMate in arrMates:
		if not nodMate.can_sign():
			continue
		var vc3Off: Vector3 = nodMate.nodBody.eye() - vc3Eye
		var fltCost: float = vc3Off.length() + vc3Off.angle_to(vc3Ahead) * 12.0 + (15.0 if nodMate.bolAlert and nodMate.bolSees else 0.0)
		if fltCost < fltBest:
			fltBest = fltCost
			nodBest = nodMate
	if nodBest != null:
		nodBest.nodPerson.signal_with(DIC_SIGNS[enmNew], vc3Eye, FLT_ANSWERS)
	return nodBest


## Whether the order keeps them with you, wherever you go.
func is_with_you() -> bool:
	return not (enmOrder in [Order.HOLD, Order.ATTACK, Order.MOVE])


## Where a mate looks for cover, and how far round it.
func round_for(nodMate: TeamMate) -> Vector3:
	match enmOrder:
		Order.HOLD, Order.MOVE:
			return vc3Point
		Order.ATTACK:
			return nodMate.global_position.lerp(nodFight.last_seen(HitBody.Party.TEAM, nodMate.nodFoe), 0.4) if nodMate.nodFoe != null else nodMate.global_position
		Order.FALL_BACK:
			return vc3Back
	if nodMate == nodFlanker and nodMate.nodFoe != null:
		return _flank_spot(nodMate, nodFight.last_seen(HitBody.Party.TEAM, nodMate.nodFoe))
	if objPairs.is_second(nodMate):
		return objPairs.spot_of(nodMate)
	return nodPlayer.nodWalker.global_position


## To the side of your way to the foe, on the side it is on already.
func _flank_spot(nodMate: TeamMate, vc3Foe: Vector3) -> Vector3:
	var vc3You: Vector3 = nodPlayer.nodWalker.global_position
	var vc3Way: Vector3 = Vector3(vc3Foe.x - vc3You.x, 0.0, vc3Foe.z - vc3You.z)
	var vc3Side: Vector3 = Vector3(-vc3Way.z, 0.0, vc3Way.x).normalized()
	if vc3Side.dot(nodMate.global_position - vc3You) < 0.0:
		vc3Side = -vc3Side
	return vc3You + vc3Way * FLT_FLANK_ALONG + vc3Side * FLT_FLANK_SIDE


func roam_for(nodMate: TeamMate) -> float:
	return FLT_ROAM_APART if nodMate == nodFlanker or objPairs.is_second(nodMate) else ARR_ROAM[enmOrder]


## Where a mate is to be while there is nobody to fight.
func place_for(nodMate: TeamMate) -> Vector3:
	var intI: int = arrMates.find(nodMate)
	match enmOrder:
		Order.HOLD, Order.FALL_BACK, Order.MOVE:
			var vc3Middle: Vector3 = vc3Back if enmOrder == Order.FALL_BACK else vc3Point
			var vc3Want: Vector3 = vc3Middle + Vector3(1.6, 0.0, 0.0).rotated(Vector3.UP, TAU * float(intI) / float(INT_MATES))
			var vc3On: Vector3 = nodNav.nearest(vc3Want)
			return vc3On if vc3On.distance_to(vc3Want) < 1.0 else vc3Middle
		Order.ATTACK:
			var nodFoe: HitBody = _next_foe(nodMate.global_position)
			return nodFoe.global_position if nodFoe != null else nodNav.nearest(vc3Point)
	if objPairs.is_second(nodMate):
		return objPairs.spot_of(nodMate)
	return _place(intI, nodPlayer.nodWalker.global_position)


## The spot to fall back to: as far behind you as there is room for, away from the guards they know of.
func _pick_back(vc3You: Vector3) -> void:
	vc3BackBy = vc3You
	var basBack: Basis = Basis(Vector3.UP, objPairs.front(vc3You))
	for fltFar: float in ARR_BACK:
		for fltTurn: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
			var vc3Want: Vector3 = vc3You + basBack * Vector3(0.0, 0.0, fltFar).rotated(Vector3.UP, fltTurn)
			var vc3On: Vector3 = nodNav.nearest(vc3Want)
			if vc3On.distance_to(vc3Want) < 1.0 and _is_beside(vc3You, vc3On):
				vc3Back = vc3On
				return
	vc3Back = nodNav.nearest(vc3You)


## The nearest of them on the same floor, seen or not: that is what they are sent to find.
func _next_foe(vc3At: Vector3) -> HitBody:
	var nodOut: HitBody = null
	var fltBest: float = 50.0
	for nodFoe: HitBody in nodFight.foes_of(HitBody.Party.TEAM):
		var fltFar: float = nodFoe.global_position.distance_to(vc3At)
		if fltFar < fltBest and absf(nodFoe.global_position.y - vc3At.y) < FLT_FLOOR:
			fltBest = fltFar
			nodOut = nodFoe
	return nodOut


# ---------------------------------------------------------------- each tick

func _physics_process(fltDelta: float) -> void:
	for intI: int in range(arrFetched.size()):
		arrFetched[intI] = maxf(arrFetched[intI] - fltDelta, 0.0)
	_help(fltDelta)
	fltWait -= fltDelta
	if fltWait > 0.0:
		return
	fltWait = FLT_EVERY
	if not nodPlayer.is_afoot():
		return
	var vc3You: Vector3 = nodPlayer.nodWalker.global_position
	if not nodNav.has_tile(vc3You):
		return
	if not bolOut:
		if nodPlayer.nodWalker.is_on_floor() and nodNav.nearest(vc3You).distance_to(vc3You) < 1.0:
			_bring_out(vc3You)
		return
	if bolSeated:
		vc3Turned = vc3You
		return
	_turn(vc3You)
	_mind_fight(vc3You)
	if enmOrder == Order.FALL_BACK and vc3You.distance_to(vc3BackBy) > FLT_BACK_AGAIN:
		_pick_back(vc3You)
	if enmOrder == Order.COVER:
		objPairs.tick(vc3You, FLT_EVERY)
	if enmOrder == Order.ATTACK and _next_foe(arrMates[intNext].global_position) == null and arrMates[intNext].global_position.distance_to(vc3Point) < 4.0:
		order(enmBefore)
	if enmOrder == Order.MOVE:
		bolThere = bolThere or arrMates.all(func(nodMate: TeamMate) -> bool: return nodMate.nodBody.bolDown or not nodMate.bolPulled)
		if bolThere and vc3You.distance_to(vc3Point) < FLT_MOVE_DONE:
			order(enmBefore)
	intNext = (intNext + 1) % arrMates.size()
	_think(arrMates[intNext], vc3You)


## How fast this one goes: as you do, whatever the sliders or a heavy gun make of that. It runs, a little faster than you to catch up, when you run, in a
## fight, to get somebody up, when it is far behind or sent somewhere; otherwise a quick walk is the most.
func _keep_pace(nodMate: TeamMate, vc3You: Vector3) -> void:
	var objPace: PlayerPace = nodPlayer.objPace
	var bolCalm: bool = is_with_you() and enmOrder != Order.FALL_BACK and fltFighting <= 0.0 and nodMate.nodHelps == null and nodBoards == null
	nodMate.fltWalkSpeed = objPace.walk_speed()
	nodMate.fltRunSpeed = objPace.run_speed() * FLT_RUNS
	if bolCalm and not nodPlayer.is_running() and nodMate.global_position.distance_to(vc3You) < FLT_FAR_BEHIND:
		nodMate.fltRunSpeed = minf(objPace.walk_speed() * FLT_BRISK, nodMate.fltRunSpeed)


func _think(nodMate: TeamMate, vc3You: Vector3) -> void:
	_keep_pace(nodMate, vc3You)
	if nodMate.bolLeftBehind:
		if arrFetched[intNext] <= 0.0:
			_fetch(intNext, vc3You)
		return
	if nodMate.nodBody.bolDown:
		nodMate.bolPulled = false
		return
	if nodMate.nodFoe == null and nodFight.arrKnown[HitBody.Party.TEAM].is_empty() and not (enmOrder == Order.ATTACK):
		nodMate.bolAlert = false
	elif bolLoose:
		nodMate.alarm()
	if nodMate.nodHelps != null:
		nodMate.bolCrouch = nodMate.global_position.distance_to(nodMate.nodHelps.global_position) < FLT_HELP_NEAR
		nodMate.bolHurry = true
		nodMate.go_to(nodNav.nearest(nodMate.nodHelps.global_position))
		return
	if nodBoards != null and (nodBoards.is_called() or (is_with_you() and not nodMate.is_fighting())):
		_board(nodMate)
		return
	var vc3Off: Vector3 = nodMate.global_position - vc3You
	var bolAway: bool = absf(vc3Off.y) > FLT_FLOOR
	var fltFar: float = nodMate.global_position.distance_to(vc3Back) if enmOrder == Order.FALL_BACK else vc3Off.length()
	nodMate.bolPulled = is_with_you() and nodMate != nodFlanker and (bolAway or fltFar > _pull(nodMate.bolPulled))
	if enmOrder == Order.MOVE:
		nodMate.bolPulled = nodMate.global_position.distance_to(vc3Point) > (FLT_PULLED_MOVE if nodMate.bolPulled else FLT_PULL_MOVE)
	var bolSecond: bool = objPairs.is_second(nodMate)
	if bolSecond: # They have their own distance to keep, and leave a fight only to come up.
		nodMate.bolPulled = objPairs.is_coming(nodMate)
	if nodMate.is_fighting():
		nodMate.vc3PlacedBy = Vector3.INF
		return
	if bolSecond:
		nodMate.bolHurry = true
		nodMate.fltFace = objPairs.facing(nodMate, vc3You)
		nodMate.vc3PlacedBy = Vector3.INF
		nodMate.go_to(objPairs.spot_of(nodMate))
		if arrFetched[intNext] <= 0.0 and _is_lost(nodMate, vc3You):
			_fetch(intNext, vc3You)
		return
	nodMate.bolHurry = nodPlayer.is_running() or nodMate.bolPulled or enmOrder == Order.ATTACK
	nodMate.fltFace = fltYaw + (0.0 if nodPlayer.nodWalker.fltSpeed > 0.5 or enmOrder == Order.FALL_BACK else ARR_FACING[intNext])
	if nodMate.vc3PlacedBy.distance_to(vc3You) > 0.4 or enmOrder == Order.ATTACK:
		nodMate.vc3PlacedBy = vc3You
		nodMate.go_to(place_for(nodMate))
	if is_with_you() and arrFetched[intNext] <= 0.0 and _is_lost(nodMate, vc3You):
		_fetch(intNext, vc3You)


## Into the lift with you, and to a spot of its own there.
func _board(nodMate: TeamMate) -> void:
	var vc3Spot: Vector3 = nodBoards.spot_for(arrMates.find(nodMate))
	nodMate.bolPulled = true
	nodMate.bolHurry = true
	nodMate.bolKneels = false
	nodMate.drop_cover()
	nodMate.fltFace = nodBoards.facing()
	nodMate.vc3PlacedBy = Vector3.INF
	if nodBoards.is_inside(nodMate.global_position):
		nodMate.go_to(vc3Spot)
	else:
		nodMate.go_right_to(vc3Spot)


## A lift went without this one: it comes after you, and turns up where you don't see it.
func leave_behind(nodMate: TeamMate) -> void:
	nodMate.bolLeftBehind = true
	nodMate.forget_goal()
	nodMate.nodHelps = null
	arrFetched[arrMates.find(nodMate)] = FLT_CATCHES_UP


func is_any_behind() -> bool:
	return arrMates.any(func(nodMate: TeamMate) -> bool: return nodMate.bolLeftBehind)


## How far off one may be before it leaves a fight to come; and, once it is coming, before it is back in it.
func _pull(bolComing: bool) -> float:
	match enmOrder:
		Order.CLOSE:
			return FLT_PULLED_CLOSE if bolComing else FLT_PULL_CLOSE
		Order.FALL_BACK:
			return FLT_PULLED_BACK if bolComing else FLT_PULL_BACK
	return FLT_PULLED if bolComing else FLT_PULL


## Whoever stands beside somebody who is down gets them up; if nobody does, the nearest mate who can goes.
func _help(fltDelta: float) -> void:
	if not bolOut:
		return
	var arrAll: Array[HitBody] = [nodPlayer.nodBody]
	for nodMate: TeamMate in arrMates:
		arrAll.append(nodMate.nodBody)
	for nodBody: HitBody in arrAll:
		if not nodBody.bolDown:
			for nodMate: TeamMate in arrMates:
				if nodMate.nodHelps == nodBody:
					nodMate.nodHelps = null
					nodMate.vc3PlacedBy = Vector3.INF
			continue
		if nodBody.get_parent() is TeamMate and (nodBody.get_parent() as TeamMate).bolLeftBehind:
			continue
		var fltHelps: float = 0.0 # Whoever is quickest at it.
		for nodOther: HitBody in arrAll:
			if not nodOther.bolDown and nodOther.global_position.distance_to(nodBody.global_position) < FLT_HELP_NEAR:
				fltHelps = maxf(fltHelps, nodOther.fltHelps)
		if fltHelps > 0.0:
			nodBody.help(fltDelta / FLT_HELP_SECONDS * fltHelps)
		_send_helper(nodBody)


func _send_helper(nodBody: HitBody) -> void:
	if nodBoards != null and nodBoards.is_leaving() and not nodBoards.is_inside(nodBody.global_position): # Too late to run back out.
		for nodMate: TeamMate in arrMates:
			if nodMate.nodHelps == nodBody:
				nodMate.nodHelps = null
		return
	var nodBest: TeamMate = null
	var fltBest: float = 40.0
	for nodMate: TeamMate in arrMates:
		if nodMate.nodBody.bolDown or nodMate.bolLeftBehind:
			nodMate.nodHelps = null
			continue
		if nodMate.nodHelps == nodBody:
			return
		var fltFar: float = nodMate.global_position.distance_to(nodBody.global_position) / nodMate.nodBody.fltHelps # A healer rather than others.
		# You come first; for each other they wait for a quiet moment.
		if nodMate.nodHelps == null and fltFar < fltBest and (nodBody == nodPlayer.nodBody or nodBody == nodDream.home_body() or not nodMate.bolSees):
			fltBest = fltFar
			nodBest = nodMate
	if nodBest != null:
		nodBest.drop_cover()
		nodBest.nodHelps = nodBody


## You are somewhere else at once, in another body: the turns by twos begin anew, and nobody goes round the side for now.
func minds_new_you() -> void:
	objPairs.clear()
	nodFlanker = null
	vc3Turned = nodPlayer.nodWalker.global_position
	for nodMate: TeamMate in arrMates:
		nodMate.vc3PlacedBy = Vector3.INF
		nodMate.nodHelps = null # _help() sends whoever is nearest now.


## How many are on their feet.
func standing() -> int:
	var intOut: int = 0
	for nodMate: TeamMate in arrMates:
		if not nodMate.nodBody.bolDown:
			intOut += 1
	return intOut


func _bring_out(vc3You: Vector3) -> void:
	fltYaw = nodPlayer.fltCamYaw
	vc3Turned = vc3You
	bolOut = true
	for intI: int in range(INT_MATES):
		var nodMate: TeamMate = TeamMate.new()
		nodMate.name = ARR_NAMES[intI]
		nodMate.setup_mate(self, nodFight, nodNav, ARR_LINES[intI], TeamClass.picked(intI))
		add_child(nodMate)
		arrMates.append(nodMate)
		var vc3At: Vector3 = _place(intI, vc3You)
		nodMate.put_at(vc3At if _is_free(vc3At) else vc3You, fltYaw)
		_keep_pace(nodMate, vc3You)
		nodMate.go_to(vc3At)
		nodMate.vc3PlacedBy = vc3You


## The way the team faces, and so where behind you is: where you look, but not every glance. Walking backwards or sideways doesn't turn them round.
func _turn(vc3You: Vector3) -> void:
	var fltOff: float = absf(angle_difference(fltYaw, nodPlayer.fltCamYaw))
	var bolMoves: bool = nodPlayer.nodWalker.fltSpeed > 0.5
	fltLooksAway = fltLooksAway + FLT_EVERY if fltOff > (FLT_LOOKS_AWAY if bolMoves else FLT_LOOKS_AWAY_STILL) else 0.0
	if fltLooksAway > FLT_LOOKS_FOR:
		fltLooksAway = 0.0
		fltYaw = nodPlayer.fltCamYaw
		for nodMate: TeamMate in arrMates:
			nodMate.vc3PlacedBy = Vector3.INF
	if vc3You.distance_to(vc3Turned) < FLT_TURN_AFTER:
		return
	vc3Turned = vc3You
	fltYaw = lerp_angle(fltYaw, nodPlayer.fltCamYaw, 0.5)


## How the fight goes: calm again, or time for one to go round the side.
func _mind_fight(vc3You: Vector3) -> void:
	var intKnown: int = 0
	for nodFoe: HitBody in nodFight.arrKnown[HitBody.Party.TEAM]:
		if absf(nodFight.last_seen(HitBody.Party.TEAM, nodFoe).y - vc3You.y) < FLT_FLOOR:
			intKnown += 1
	fltFighting = fltFighting + FLT_EVERY if intKnown > 0 else 0.0
	fltQuiet = 0.0 if intKnown > 0 else fltQuiet + FLT_EVERY
	if fltQuiet > FLT_CALM and enmOrder != Order.ATTACK:
		bolLoose = false
	fltFlankWait = maxf(fltFlankWait - FLT_EVERY, 0.0)
	if nodFlanker != null:
		fltFlank -= FLT_EVERY
		if fltFlank <= 0.0 or intKnown == 0 or nodFlanker.nodBody.bolDown or nodFlanker.nodBody.share() < 0.4 or nodFlanker.nodHelps != null:
			nodFlanker.drop_cover()
			nodFlanker.vc3PlacedBy = Vector3.INF
			nodFlanker = null
			fltFlankWait = FLT_FLANK_AGAIN
		return
	if not (enmOrder in [Order.FOLLOW, Order.COVER]) or intKnown < INT_GROUP or fltFighting < FLT_FLANK_AFTER or fltFlankWait > 0.0 or standing() < 2 or nodPlayer.nodBody.bolDown:
		return
	var fltBest: float = 0.75
	for nodMate: TeamMate in arrMates:
		if nodMate.is_fighting() and nodMate.nodBody.share() > fltBest and (nodMate != objPairs.partner() or enmOrder != Order.COVER) \
				and nodFight.last_seen(HitBody.Party.TEAM, nodMate.nodFoe).distance_to(vc3You) > FLT_FLANK_FROM:
			fltBest = nodMate.nodBody.share()
			nodFlanker = nodMate
	if nodFlanker != null:
		fltFlank = FLT_FLANK_FOR
		nodFlanker.drop_cover()


## Where the one with this number should be: its place in the wedge, or closer in where there is a wall in between.
func _place(intI: int, vc3You: Vector3) -> Vector3:
	var basTeam: Basis = Basis(Vector3.UP, fltYaw)
	var bolClose: bool = enmOrder == Order.CLOSE
	var vc2At: Vector2 = ARR_PLACES_CLOSE[intI] if bolClose else ARR_PLACES[intI]
	for fltShare: float in [1.0, 0.6]:
		var vc3Want: Vector3 = vc3You + basTeam * Vector3(vc2At.x * fltShare, 0.0, vc2At.y)
		var vc3On: Vector3 = nodNav.nearest(vc3Want)
		if vc3On.distance_to(vc3Want) < 1.5 and _is_beside(vc3You, vc3On):
			return vc3On
	# In a tight spot: straight behind one another.
	var vc3Behind: Vector3 = nodNav.nearest(vc3You + basTeam * Vector3(0.0, 0.0, 1.1 + float(intI) * 1.0 if bolClose else 1.5 + float(intI) * 1.2))
	return vc3Behind if _is_beside(vc3You, vc3Behind) else nodNav.nearest(vc3You)


## Nothing in between, and a short walk: not up on a terrace or behind a fence.
func _is_beside(vc3You: Vector3, vc3At: Vector3) -> bool:
	return absf(vc3At.y - vc3You.y) < 1.2 and _can_see(vc3You, vc3At) \
			and nodNav.walk(vc3At, vc3You, vc3You.distance_to(vc3At) * 1.6 + 1.0) < INF


## Room to stand, with no car on it.
func _is_free(vc3At: Vector3) -> bool:
	var shpBody: CapsuleShape3D = CapsuleShape3D.new()
	shpBody.radius = 0.3
	shpBody.height = 1.3
	var prmBody: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	prmBody.shape = shpBody
	prmBody.transform.origin = vc3At + Vector3.UP * 1.15
	prmBody.collision_mask = 1 | CarLook.INT_LAYER
	return get_world_3d().direct_space_state.intersect_shape(prmBody, 1).is_empty()


func _can_see(vc3From: Vector3, vc3To: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From + Vector3.UP * 1.2, vc3To + Vector3.UP * 1.2, 1)).is_empty()


func _is_lost(nodMate: TeamMate, vc3You: Vector3) -> bool:
	var vc3Off: Vector3 = nodMate.global_position - vc3You
	return absf(vc3Off.y) > FLT_LOST_HIGH or vc3Off.length() > FLT_LOST or nodMate.intStuck >= INT_LOST_STUCK or not nodNav.has_tile(nodMate.global_position)


## Puts one down behind your back, somewhere it can walk to you from.
func _fetch(intI: int, vc3You: Vector3) -> void:
	var basLook: Basis = Basis(Vector3.UP, nodPlayer.fltCamYaw)
	for fltFar: float in [14.0, 10.0, 6.0, 3.5]:
		for fltTurn: float in [0.0, 0.5, -0.5, 0.9, -0.9]:
			var vc3Want: Vector3 = vc3You + basLook * (Vector3(0.0, 0.0, fltFar).rotated(Vector3.UP, fltTurn))
			var vc3On: Vector3 = nodNav.nearest(vc3Want)
			if vc3On.distance_to(vc3Want) > 2.0:
				continue
			if not _is_free(vc3On) or nodNav.walk(vc3On, vc3You, fltFar * 2.0 + 4.0) == INF:
				continue
			arrMates[intI].put_at(vc3On, nodPlayer.fltCamYaw)
			if arrMates[intI].bolLeftBehind:
				arrMates[intI].bolLeftBehind = false
				if arrMates[intI].nodBody.bolDown:
					arrMates[intI].nodBody.get_up(FLT_CATCHES_UP_WITH)
			arrFetched[intI] = FLT_FETCH_AGAIN
			intFetched += 1
			return
	arrFetched[intI] = 1.0 # Nowhere now; try again soon.


func _make_marker() -> void:
	matRing.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matRing.albedo_color = COL_RING
	mshRing.material = matRing
	nodMarker = MeshInstance3D.new()
	nodMarker.mesh = mshRing
	nodMarker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodMarker.visible = false
	add_child(nodMarker)
