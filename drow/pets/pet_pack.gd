class_name PetPack
extends Node3D
## The pets of one mate, and what they are told: to follow, to wait, to go somewhere or to go for whoever is there. In that mate, the orders' key is theirs (Squad swaps its list), with the most used orders
## for the team after them. Out of it, whoever made them gives the orders (Necromancy._run_by_itself()). It knows nothing of what its pets are, so other kinds can use it as it is:
## setup_pet() with this pack, and take_in().

## FOLLOW: with their owner, and in a fight a few steps before them. WAIT: where they are now. MOVE: to a spot, past a fight, and they stay there. ATTACK: to a spot, and for whoever is round it.
enum Order { FOLLOW, WAIT, MOVE, ATTACK }

## On the orders' dial theirs are numbered from here, and the team's are Squad.Order.
const INT_FIRST: int = 100
const ARR_WORDS: Array[String] = ["with you", "waiting", "moving there", "attacking"]
const DIC_SIGNS: Dictionary[Order, PersonAnimator.Sign] = {
	Order.FOLLOW: PersonAnimator.Sign.FOLLOW, Order.WAIT: PersonAnimator.Sign.HOLD, Order.MOVE: PersonAnimator.Sign.MOVE, Order.ATTACK: PersonAnimator.Sign.ATTACK,
}
const COL_RING: Color = Color(0.4, 1.9, 0.8)
const FLT_EVERY: float = 0.1
## They stand round a spot this far apart, and that far before their owner in a fight, metres.
const FLT_APART: float = 1.5
const FLT_BEFORE: float = 3.5
## Sent at somebody, they go for whoever is this near the spot, metres, and know where those are, as the team does.
const FLT_GOES_FOR: float = 14.0
## They run when they are this far behind, and are fetched when further than this, or so far under or over their owner, metres, or stuck so many times.
const FLT_RUNS_FROM: float = 7.0
const FLT_LOST: float = 45.0
const FLT_LOST_HIGH: float = 9.0
const INT_LOST_STUCK: int = 5
const FLT_FETCH_AGAIN: float = 2.0
## Out of a lift's cabin, as seen from its middle.
const VC3_OUT_OF_LIFT: Vector3 = Vector3(0.0, 0.0, -3.5)

var nodSquad: Squad
## Whose they are: which of Squad.arrMates.
var intMate: int = 0
var arrPets: Array[Pet] = []
var enmOrder: Order = Order.FOLLOW
var vc3Point: Vector3 = Vector3.ZERO
## Their owner is down: they stand still and do nothing.
var bolDeaf: bool = false
## The order is yours, and not their owner's own.
var bolYours: bool = false
## Where each was when told to wait.
var dicWaits: Dictionary[Pet, Vector3] = {}
var fltWait: float = 0.0
var fltFetchWait: float = 0.0
var intFetched: int = 0
var nodMarker: MeshInstance3D


func setup(nodNewSquad: Squad, intNewMate: int) -> void:
	nodSquad = nodNewSquad
	intMate = intNewMate
	name = "Pets%d" % intMate
	nodMarker = nodSquad.nodMarker.duplicate() as MeshInstance3D
	var mshMark: TorusMesh = TorusMesh.new()
	mshMark.inner_radius = 0.42
	mshMark.outer_radius = 0.5
	var matMark: StandardMaterial3D = StandardMaterial3D.new()
	matMark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matMark.albedo_color = COL_RING
	mshMark.material = matMark
	nodMarker.mesh = mshMark
	nodMarker.visible = false
	add_child(nodMarker)


## What is on the orders' key in a mate with pets, as the game comes.
static func orders_list() -> DialList:
	if DialList.dicAll.has("pet_orders"):
		return DialList.dicAll["pet_orders"]
	var arrAll: Array[DialList.Choice] = [
		DialList.Choice.new(INT_FIRST + Order.FOLLOW, "pets_follow", "Pets: follow me", "With you, and in a fight a few steps before you."),
		DialList.Choice.new(INT_FIRST + Order.ATTACK, "pets_attack", "Pets: attack there", "To the spot you look at, and straight at whoever is round it.", true),
		DialList.Choice.new(INT_FIRST + Order.MOVE, "pets_move", "Pets: move there", "To the spot you look at, past a fight, and they stay there.", true),
		DialList.Choice.new(INT_FIRST + Order.WAIT, "pets_wait", "Pets: wait here", "They stay where they are now, and shoot at whoever comes."),
	]
	for objTeams: DialList.Choice in Squad.orders_list().arrUsual:
		if objTeams.intWhich in [Squad.Order.FOLLOW, Squad.Order.COVER, Squad.Order.HOLD, Squad.Order.ATTACK]:
			arrAll.append(DialList.Choice.new(objTeams.intWhich, "team_" + objTeams.strKey, "Team: " + objTeams.strName.to_lower(), objTeams.strHint, objTeams.bolPoints))
	return DialList.shared("pet_orders", "Orders, with pets", "drow_orders", arrAll)


func owner_body() -> HitBody:
	return nodSquad.nodDream.body_of(intMate)


func is_empty() -> bool:
	return arrPets.is_empty()


## Those who last, or those of a crowd.
func lasting(bolLast: bool = true) -> Array[Pet]:
	return arrPets.filter(func(nodPet: Pet) -> bool: return (nodPet.fltLasts == INF) == bolLast)


func take_in(nodPet: Pet) -> void:
	if is_empty(): # What the last ones were told is nothing to these.
		order(Order.FOLLOW)
	arrPets.append(nodPet)
	nodPet.ended.connect(_on_ended)
	if enmOrder == Order.WAIT:
		dicWaits[nodPet] = nodPet.global_position


func _on_ended(nodPet: Pet) -> void:
	arrPets.erase(nodPet)
	dicWaits.erase(nodPet)
	if is_empty():
		order(Order.FOLLOW)


## All of them drop where they are.
func drop_all() -> void:
	for nodPet: Pet in arrPets.duplicate():
		nodPet.drop()


## Out of the world at once.
func clear() -> void:
	for nodChild: Node in get_children():
		if nodChild is Pet:
			nodChild.queue_free()
	arrPets.clear()
	bolDeaf = false
	order(Order.FOLLOW)


func shift(vc3Offset: Vector3) -> void:
	for nodChild: Node in get_children():
		if nodChild is Pet:
			(nodChild as Pet).shift(vc3Offset)
	vc3Point -= vc3Offset
	nodMarker.position -= vc3Offset
	for nodPet: Pet in dicWaits:
		dicWaits[nodPet] -= vc3Offset


# ---------------------------------------------------------------- orders

## An order from you, with the spot you look at, as Squad.give().
func give(enmNew: Order) -> void:
	var vc3At: Vector3 = Vector3.INF
	if enmNew == Order.MOVE or enmNew == Order.ATTACK:
		vc3At = nodSquad.find_point()
		if vc3At == Vector3.INF:
			nodSquad.fltNoWay = 1.5
			return
	order(enmNew, vc3At)
	bolYours = true
	if nodSquad.nodPlayer.nodRifle != null:
		nodSquad.nodPlayer.nodRifle.signal_with(DIC_SIGNS[enmNew])


func order(enmNew: Order, vc3At: Vector3 = Vector3.INF) -> void:
	enmOrder = enmNew
	bolYours = false
	dicWaits.clear()
	if vc3At != Vector3.INF:
		vc3Point = nodSquad.nodNav.nearest(vc3At)
		nodMarker.position = vc3Point + Vector3.UP * 0.06
	nodMarker.visible = enmOrder == Order.MOVE or enmOrder == Order.ATTACK
	if enmOrder == Order.WAIT:
		for nodPet: Pet in arrPets:
			dicWaits[nodPet] = nodPet.global_position
	if enmOrder == Order.ATTACK:
		nodSquad.bolLoose = true
		for nodPet: Pet in arrPets:
			nodPet.alarm()


## Whom one of them goes for, or null.
func prey_of(nodPet: Pet) -> HitBody:
	var nodOut: HitBody = null
	var fltBest: float = INF
	for nodFoe: HitBody in nodSquad.nodFight.foes_of(HitBody.Party.TEAM):
		var vc3At: Vector3 = nodFoe.global_position
		if absf(vc3At.y - vc3Point.y) < Squad.FLT_FLOOR and vc3At.distance_to(vc3Point) < FLT_GOES_FOR and vc3At.distance_to(nodPet.global_position) < fltBest:
			fltBest = vc3At.distance_to(nodPet.global_position)
			nodOut = nodFoe
	return nodOut


## Where one of them is to be now.
func place_for(nodPet: Pet) -> Vector3:
	if bolDeaf:
		return nodPet.global_position
	var intI: int = arrPets.find(nodPet)
	match enmOrder:
		Order.WAIT:
			return dicWaits.get(nodPet, nodPet.global_position)
		Order.MOVE:
			return _round(vc3Point, intI)
		Order.ATTACK:
			var nodPrey: HitBody = prey_of(nodPet)
			if nodPrey == null:
				return _round(vc3Point, intI)
			var bolThere: bool = nodPet.bolSees and nodPrey.global_position.distance_to(nodPet.global_position) < Pet.FLT_NEAR
			return nodPet.global_position if bolThere else nodPrey.global_position
	return _with_owner(nodPet, intI)


## In a ring round a spot, or right at it where there is no room.
func _round(vc3At: Vector3, intI: int) -> Vector3:
	if intI <= 0:
		return vc3At
	var vc3Want: Vector3 = vc3At + Vector3(FLT_APART * (1.0 + floorf(float(intI - 1) / 6.0)), 0.0, 0.0).rotated(Vector3.UP, TAU * float(intI - 1) / 6.0)
	var vc3On: Vector3 = nodSquad.nodNav.nearest(vc3Want)
	return vc3On if vc3On.distance_to(vc3Want) < 0.8 else vc3At


## Beside and behind them; in a fight in a row before them, to both sides of the way to the foe, so that they still see something.
func _with_owner(nodPet: Pet, intI: int) -> Vector3:
	var vc3Own: Vector3 = owner_body().global_position
	if nodSquad.nodBoards != null: # There is no room for them in the lift: they stay out, and turn up again after.
		var bolInside: bool = nodSquad.nodBoards.is_inside(nodPet.global_position)
		return nodSquad.nodNav.nearest(nodSquad.nodBoards.objFrom.nodAt.to_global(VC3_OUT_OF_LIFT)) if bolInside else nodPet.global_position
	var vc3Ahead: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, nodSquad.fltYaw)
	var fltBefore: float = -2.2 - floorf(float(intI) / 4.0) * FLT_APART
	if nodPet.bolAlert and nodPet.nodFoe != null:
		var vc3Foe: Vector3 = nodSquad.nodFight.last_seen(HitBody.Party.TEAM, nodPet.nodFoe)
		vc3Ahead = Vector3(vc3Foe.x - vc3Own.x, 0.0, vc3Foe.z - vc3Own.z)
		fltBefore = minf(FLT_BEFORE, vc3Ahead.length() - Pet.FLT_NEAR)
	vc3Ahead = vc3Ahead.normalized()
	var fltSide: float = (1.0 + floorf(float(intI % 4) / 2.0) * FLT_APART) * (1.0 if intI % 2 == 0 else -1.0)
	for fltShare: float in [1.0, 0.5] as Array[float]:
		var vc3Want: Vector3 = vc3Own + (vc3Ahead * fltBefore + vc3Ahead.cross(Vector3.UP) * fltSide) * fltShare
		var vc3On: Vector3 = nodSquad.nodNav.nearest(vc3Want)
		if vc3On.distance_to(vc3Want) < 1.0 and absf(vc3On.y - vc3Own.y) < 1.2 and nodSquad._can_see(vc3Own, vc3On):
			return vc3On
	return nodSquad.nodNav.nearest(vc3Own)


## Whether it runs, and doesn't shoot for it.
func is_urgent(nodPet: Pet) -> bool:
	match enmOrder:
		Order.FOLLOW:
			return nodPet.global_position.distance_to(owner_body().global_position) > FLT_RUNS_FROM
		Order.MOVE:
			return nodPet.global_position.distance_to(vc3Point) > FLT_APART * 2.0
		Order.ATTACK:
			return not nodPet.bolSees
	return false


# ---------------------------------------------------------------- each tick

func _physics_process(fltDelta: float) -> void:
	fltFetchWait = maxf(fltFetchWait - fltDelta, 0.0)
	fltWait -= fltDelta
	if fltWait > 0.0 or is_empty() or nodSquad.arrMates.is_empty():
		return
	fltWait = FLT_EVERY
	bolDeaf = owner_body().bolDown
	var bolCalm: bool = nodSquad.nodFight.arrKnown[HitBody.Party.TEAM].is_empty() and enmOrder != Order.ATTACK
	for nodPet: Pet in arrPets:
		if bolCalm and nodPet.nodFoe == null:
			nodPet.bolAlert = false
		elif nodSquad.bolLoose:
			nodPet.alarm()
	if enmOrder == Order.ATTACK and arrPets.all(func(nodPet: Pet) -> bool: return prey_of(nodPet) == null and nodPet.global_position.distance_to(vc3Point) < 4.0):
		order(Order.FOLLOW)
	if bolDeaf or nodSquad.bolSeated or nodSquad.nodBoards != null:
		return
	if fltFetchWait <= 0.0:
		_fetch()


func _is_lost(nodPet: Pet) -> bool:
	var vc3Off: Vector3 = nodPet.global_position - owner_body().global_position
	if absf(vc3Off.y) > FLT_LOST_HIGH or not nodSquad.nodNav.has_tile(nodPet.global_position): # Told to wait two floors up, they come too: those floors may be gone.
		return true
	return enmOrder == Order.FOLLOW and (vc3Off.length() > FLT_LOST or nodPet.intStuck >= INT_LOST_STUCK)


## Whoever can't keep up turns up behind their owner, where you don't look.
func _fetch() -> void:
	var vc3Own: Vector3 = owner_body().global_position
	for nodPet: Pet in arrPets:
		if not _is_lost(nodPet):
			continue
		fltFetchWait = 0.5
		for fltFar: float in [9.0, 6.0, 3.5] as Array[float]:
			for fltTurn: float in [0.0, 0.5, -0.5, 0.9, -0.9] as Array[float]:
				var vc3Want: Vector3 = vc3Own + Basis(Vector3.UP, nodSquad.nodPlayer.fltCamYaw) * Vector3(0.0, 0.0, fltFar).rotated(Vector3.UP, fltTurn)
				var vc3On: Vector3 = nodSquad.nodNav.nearest(vc3Want)
				if vc3On.distance_to(vc3Want) > 1.5 or not nodSquad._is_free(vc3On) or nodSquad.nodNav.walk(vc3On, vc3Own, fltFar * 2.0 + 4.0) == INF:
					continue
				nodPet.put_at(vc3On, nodSquad.nodPlayer.fltCamYaw)
				if enmOrder != Order.FOLLOW:
					order(Order.FOLLOW)
				intFetched += 1
				fltFetchWait = FLT_FETCH_AGAIN if arrPets.size() == 1 else 0.3
				return
		return
