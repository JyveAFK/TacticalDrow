class_name CorpGuard
extends Fighter
## A corporate security guard: stands about its floor or strolls to another spot now and then, and once it knows of you, tells the others there.
##
## With QuietSettings (the quiet way in) it walks a round, and takes its time to notice you: fltNotice fills while it sees or hears you. Part of the way
## it wonders, and goes to look; when it is full it knows. Before that it doesn't mind your team, only whoever you are in. Losing you, it calms down again.

##
## In a fight, FighterSettings.fltGungHo says how it goes about it (the pairs of numbers under "how gung-ho" below). Ordinary security (Kind) keeps to
## cover near where it stood, walks unless it has to hurry, calls one or two others over, goes on shooting at where it last saw you, and falls back once it
## is hurt. Those with more of it push: towards you, from cover to cover, while a friend keeps you busy, or alone.
##
## Veterans come in pairs (pair_with): they walk together, stay near each other, take turns pushing and come at you from two sides. Any of them may wear body
## armour (Fighter.wear_plates). The mage and the tech one hold you up: they are GuardSuppressors, which GuardSuppressor.make() makes.

## It has begun to wonder about something; it knows somebody is there.
signal wondered
signal learned

enum Kind { SECURITY, VETERAN, ZEALOT, MAGE, TECH }
const DIC_KINDS: Dictionary[Kind, String] = {
	Kind.SECURITY: "res://drow/guards/guard.tres",
	Kind.VETERAN: "res://drow/guards/veteran.tres",
	Kind.ZEALOT: "res://drow/guards/zealot.tres",
	Kind.MAGE: "res://drow/guards/mage.tres",
	Kind.TECH: "res://drow/guards/tech.tres",
}
const STR_PLATES: String = "res://drow/guards/body_armour.tres"

# How gung-ho it is: each pair is what it does at 0 (x) and at 1 (y).
## How fast it runs, metres a second.
const VC2_RUN: Vector2 = Vector2(3.6, 4.6)
## Nearer than this to you it walks, unless it is shot at, pushes or falls back, metres.
const VC2_WARY: Vector2 = Vector2(25.0, 0.0)
## How far off it likes you: times fltLikes.
const VC2_LIKES: Vector2 = Vector2(1.3, 0.4)
## Cover nearer to you than this share of that it only takes when it pushes, or is nearer already.
const FLT_TOO_NEAR: float = 0.6
## How far it goes from where it stood when it heard of you, metres. Those sent after you have no such limit.
const VC2_LEAVES: Vector2 = Vector2(5.0, 45.0)
## How long it waits in cover once it has lost you, before it comes to look, seconds.
const VC2_WAITS: Vector2 = Vector2(9.0, 2.0)
## It falls back, once, with less than this share of its health.
const VC2_FALLS_BACK: Vector2 = Vector2(0.7, 0.0)
## Seconds between two pushes.
const VC2_PUSHES: Vector2 = Vector2(14.0, 3.0)
## From this much it pushes if a friend covers it; from this much alone.
const FLT_IN_PAIRS: float = 0.35
const FLT_ALONE: float = 0.7
## A push: so much nearer to you, no nearer than this, metres; it gives up after FLT_PUSH_LONGEST seconds.
const FLT_PUSH: float = 6.0
const FLT_PUSH_NEAREST: float = 4.5
## Alone, it comes without cover if it has found none for so long, seconds.
const FLT_CHARGES_AFTER: float = 1.0
const FLT_PUSH_LONGEST: float = 7.0
## A friend this near can cover it, metres.
const FLT_FRIEND: float = 15.0
## Veterans in pairs: further from each other than this they close up, metres, and each metre more counts as so many of walking when they look for cover.
const FLT_TOGETHER: float = 7.0
const FLT_APART_COSTS: float = 0.8
## Pushing, cover this far round you from the other one's is best, radians; straight behind it counts as so many metres of walking.
const FLT_TWO_SIDES: float = 1.2
const FLT_SAME_SIDE_COSTS: float = 5.0
## Nobody knows of you: the second walks behind the first, and goes after it from this far off, metres.
const VC2_FOLLOWS: Vector2 = Vector2(1.4, 2.6)
## The other one is down: it doesn't push for this long, seconds, and looks for another alone this near, metres.
const FLT_ALONE_WAITS: float = 8.0
const FLT_NEW_PARTNER: float = 20.0
## Falling back: at least this much further from you, metres, and for no longer than this, seconds.
const FLT_BACK: float = 3.0
const FLT_BACK_LONGEST: float = 6.0
## Those it calls over: how many, from how near and how far, and how near they come, metres.
const INT_CALLS: int = 2
const VC2_CALLS: Vector2 = Vector2(9.0, 30.0)
const FLT_CALLED_NEAR: float = 6.0
## It goes on shooting at where it last saw you for so long, seconds, unless something is right in front of it, metres.
const FLT_PINS: float = 3.5
const FLT_MUZZLE_ROOM: float = 3.0
## All guards together look for cover once in so many ticks; one that finds none waits longer each time, seconds.
const INT_LOOKS_EVERY: int = 6
const VC2_LOOKS_AGAIN: Vector2 = Vector2(0.4, 3.0)

## This near the fuse box it can work at it, metres.
const FLT_AT_BOX: float = 1.3

## Having lost you it looks about: to one side, the other, behind, and back again; so far to the side, radians, and for so long each, seconds.
const FLT_GLANCE: float = 1.3
const VC2_GLANCES: Vector2 = Vector2(0.8, 1.3)

## Seconds from knowing to telling.
const FLT_SHOUT: float = 0.8
## Quiet: how near counts as right in front, metres; how long it looks before it goes to see, and how long it looks about there, seconds.
const FLT_IN_FRONT: float = 3.0
const FLT_STARES: float = 1.3
const FLT_LOOKS_ABOUT: float = 4.0
## Noise alone never tells it more than this.
const FLT_HEARSAY: float = 0.75
const INT_ROUND: int = 3

var intLevel: int = 0
var enmKind: Kind = Kind.SECURITY
var fltGungHo: float = 0.5
## Where it stood when it heard of you: it keeps near there.
var vc3Post: Vector3 = Vector3.INF
var intNoCover: int = 0
## Pushing: for how long, the cover it came from, and who covers it. Covering: whom.
var bolPush: bool = false
var fltPushFor: float = 0.0
var fltPushWait: float = 0.0
var objPushFrom: Fight.Cover
var nodCoveredBy: CorpGuard
var nodCovers: CorpGuard
## The other of its pair, or null; and whether this is the one who walks behind.
var nodPartner: CorpGuard
var bolSecond: bool = false
## Hurt, and on its way back; it does that once.
var bolFallsBack: bool = false
var bolFellBack: bool = false
var fltBackFor: float = 0.0
var vc3Back: Vector3 = Vector3.INF
## It has called others over; it has been called.
var bolCalled: bool = false
var bolComes: bool = false
## Looking about: which way off where it last saw you, radians, how much longer, and how many it has done.
var bolGlances: bool = false
var fltGlance: float = 0.0
var fltGlanceLeft: float = 0.0
var intGlances: int = 0
var fltGlanceSide: float = 1.0
var nodTower: Tower
## For the dark (Blackout): its torch, made once it needs one; heat goggles, and how they look on it. vc3Mends: the fuse box it is on its way to, or INF; for how long it has worked there.
var nodTorch: GuardTorch
var bolGoggles: bool = false
var nodGoggles: Node3D
var vc3Mends: Vector3 = Vector3.INF
var fltMending: float = 0.0
var fltIdle: float = 0.0
var fltShout: float = 0.0
## They come looking for you, wherever on the floor you are.
var bolHunts: bool = false
## Null: it knows at a glance, as when you storm the place.
var resQuiet: QuietSettings
var nodPlayer: DrowPlayer
## The spots it walks between, and which is next.
var arrRound: Array[Vector3] = []
var intRound: int = 0
## Where it thinks it saw or heard something, or Vector3.INF, and for how long it has been looking into that.
var vc3Odd: Vector3 = Vector3.INF
var fltOdd: float = 0.0
## It saw that something; or else it only heard it.
var bolSaw: bool = false
var bolThere: bool = false
## How long it has known of you, or found one of its own, and how long since it lost you.
var fltKnown: float = 0.0
var fltLost: float = 0.0
var bolFoundBody: bool = false
## One of its own lies here, and somebody has seen it.
var bolFound: bool = false
## Nothing of it lies here any more: a necromancer has raised it, and its body is a Pet's now.
var bolRaised: bool = false


func setup_guard(nodNewTower: Tower, intNewLevel: int, nodNewFight: Fight, nodNewNav: NavTiles, enmNewKind: Kind = Kind.SECURITY) -> void:
	nodTower = nodNewTower
	intLevel = intNewLevel
	var resGuard: FighterSettings = load(DIC_KINDS[enmNewKind]) as FighterSettings
	setup_fighter(nodNewFight, nodNewNav, resGuard, HitBody.Party.GUARDS, PersonModel.guard() if resGuard.bolBoxes else PersonModel.animated(true))
	enmKind = enmNewKind
	fltGungHo = resGuard.fltGungHo
	fltRunSpeed = _by_nerve(VC2_RUN) * fltCarry
	if enmKind == Kind.VETERAN:
		GuardKit.veteran(nodPerson, nodPose)
	fltPushWait = randf_range(0.3, 1.0) * _by_nerve(VC2_PUSHES)
	fltIdle = randf_range(1.0, 8.0)


## Something between x, for the most careful, and y, for the most gung-ho.
func _by_nerve(vc2Ends: Vector2) -> float:
	return lerpf(vc2Ends.x, vc2Ends.y, fltGungHo)


## It doesn't know of you yet, and walks a round from where it stands (after put_at).
func keep_watch(resNewQuiet: QuietSettings, nodNewPlayer: DrowPlayer) -> void:
	resQuiet = resNewQuiet
	nodPlayer = nodNewPlayer
	arrRound = [global_position]
	for intI: int in range(INT_ROUND * 6):
		if arrRound.size() >= INT_ROUND:
			break
		var vc3Next: Vector3 = nodTower.random_spot(intLevel, global_position, 13.0)
		if vc3Next != Vector3.INF and vc3Next.distance_to(arrRound[-1]) > 4.0 and vc3Next.distance_to(global_position) < 13.0:
			arrRound.append(vc3Next)
	_be_calm()


## It has fallen, and its body is taken: that moves for somebody else from now on. This is left where it lay, for whoever counts the fallen. Returns what there was to see of it.
func give_body() -> Node3D:
	bolRaised = true
	nodBody.bolAbsent = true
	process_mode = Node.PROCESS_MODE_DISABLED
	hide()
	var nodOut: Node3D = nodPerson if nodPerson != null else nodPose.get_parent() as Node3D
	nodPerson = null
	nodOut.show() # It may have been on another floor (TowerMission._show_guards()).
	remove_child(nodOut)
	return nodOut


func shift(vc3Offset: Vector3) -> void:
	super(vc3Offset)
	vc3Odd -= vc3Offset
	vc3Post -= vc3Offset
	vc3Back -= vc3Offset
	vc3Mends -= vc3Offset
	for intI: int in range(arrRound.size()):
		arrRound[intI] -= vc3Offset


func is_unaware() -> bool:
	return resQuiet != null and not bolAlert and not nodBody.bolDown


func alarm() -> void:
	if not bolAlert:
		fltShout = FLT_SHOUT
		fltLost = 0.0
		fltKnown = 0.0
		bolStrolls = false
		vc3Post = global_position
		fltWalkSpeed = resFighter.fltWalk * fltCarry
		vc3Odd = Vector3.INF
		if resQuiet != null and not nodBody.bolDown:
			learned.emit()
	super()


func _tick(fltDelta: float) -> void:
	if fltShout > 0.0:
		fltShout -= fltDelta * nodBody.objHinders.wits()
		if fltShout <= 0.0 and not nodBody.bolDown:
			for nodBot: Fighter in nodFight.arrBots:
				if nodBot is CorpGuard and (nodBot as CorpGuard).intLevel == intLevel and not nodBot.bolAlert:
					nodBot.alarm()
	if resQuiet != null and bolAlert and not nodBody.bolDown and fltStun <= 0.0: # Stunned, it can't tell anybody either.
		_mind_calm(fltDelta)
	if bolAlert and bolSees and not bolCalled and fltShout <= 0.0 and not nodBody.bolDown:
		_call_others()
	super(fltDelta)


func _idle(fltDelta: float) -> void:
	if is_unaware():
		_keep_round(fltDelta)
		return
	_stop_push()
	bolFallsBack = false
	if _is_mending(fltDelta):
		return
	if not bolAlert and _follows():
		return
	bolHurry = bolAlert
	bolStrolls = bolAlert and not bolHunts and fltGungHo < FLT_ALONE
	fltIdle -= fltDelta
	if fltIdle > 0.0 or not nodTower.is_inside_tree(): # Its building goes first when a mission ends.
		return
	if bolAlert:
		# They are about somewhere: watch the way in, and look round.
		var vc3Off: Vector3 = _flat(nodTower.stairs_foot(intLevel - 1) if intLevel > 0 else nodTower.stairs_top(0))
		fltFace = atan2(-vc3Off.x, -vc3Off.z) + randf_range(-0.4, 0.4)
		fltIdle = randf_range(2.0, 5.0)
	else:
		fltFace = randf() * TAU
		fltIdle = randf_range(4.0, 11.0)
	if randf() < 0.45 or bolHunts:
		var vc3To: Vector3 = nodTower.random_spot(intLevel, global_position, 12.0)
		if bolAlert:
			vc3To = nodTower.random_spot(intLevel) if bolHunts else nodTower.random_spot(intLevel, vc3Post, _by_nerve(VC2_LEAVES))
		if vc3To != Vector3.INF and (bolAlert or vc3To.distance_to(global_position) < 12.0):
			go_to(vc3To)


## Nearer to them once it has lost them for a while.
func _round() -> Vector3:
	if bolFallsBack:
		return vc3Back
	if bolComes:
		return vc3Post
	if bolPush:
		return global_position.move_toward(nodFight.last_seen(HitBody.Party.GUARDS, nodFoe), FLT_PUSH)
	if nodFoe == null or _seen_ago() < 4.0 or not (bolHunts or fltGungHo >= FLT_IN_PAIRS):
		return global_position
	return global_position.lerp(nodFight.last_seen(HitBody.Party.GUARDS, nodFoe), 0.5)


# ---------------------------------------------------------------- how gung-ho

func _fight(fltDelta: float) -> void:
	_mind_hurt(fltDelta)
	_mind_push(fltDelta)
	_mind_friend()
	super(fltDelta)
	_look_about(fltDelta)
	if bolComes and (bolInCover or global_position.distance_to(vc3Post) < FLT_CALLED_NEAR):
		bolComes = false
	if bolFallsBack and bolInCover:
		_stop_falling_back()
	if bolPush and bolInCover and objCover != objPushFrom:
		_stop_push()
	var fltFar: float = global_position.distance_to(nodFight.last_seen(HitBody.Party.GUARDS, nodFoe))
	bolStrolls = not bolPush and not bolFallsBack and fltPressed < 0.3 and fltFar < _by_nerve(VC2_WARY)


## It has lost you: after a while, or once it is over a blink, it looks for you round about it.
func _look_about(fltDelta: float) -> void:
	bolGlances = not bolSees and fltFooled <= 0.0 and _seen_ago() > (resFighter.fltFooledFor if bolWasFooled and nodFooledBy == nodFoe else resFighter.fltWatches)
	if not bolGlances:
		fltGlanceLeft = 0.0
		intGlances = 0
		return
	fltGlanceLeft -= fltDelta
	if fltGlanceLeft <= 0.0:
		if intGlances == 0:
			fltGlanceSide = 1.0 if randf() < 0.5 else -1.0
		var arrWays: Array[float] = [fltGlanceSide * FLT_GLANCE, -fltGlanceSide * FLT_GLANCE, PI, 0.0]
		if resFighter.bolBehindFirst:
			arrWays = [PI, fltGlanceSide * FLT_GLANCE, -fltGlanceSide * FLT_GLANCE, 0.0]
		fltGlance = arrWays[intGlances % arrWays.size()]
		fltGlanceLeft = randf_range(VC2_GLANCES.x, VC2_GLANCES.y)
		intGlances += 1
	fltFace = wrapf(fltFace + fltGlance, -PI, PI)


func _show() -> void:
	super()
	if nodFoe != null and bolGlances and not bolSees: # The rifle goes where it looks.
		nodPerson.vc3Aim = nodBody.eye() - global_basis.z * 8.0


## Badly hurt: out of it, once, to cover further off.
func _mind_hurt(fltDelta: float) -> void:
	if bolFallsBack:
		fltBackFor += fltDelta
		if fltBackFor > FLT_BACK_LONGEST:
			_stop_falling_back()
		return
	if bolFellBack or nodBody.share() >= _by_nerve(VC2_FALLS_BACK):
		return
	_stop_push()
	bolFellBack = true
	bolFallsBack = true
	bolComes = false
	fltBackFor = 0.0
	var vc3Way: Vector3 = -_flat(nodFight.last_seen(HitBody.Party.GUARDS, nodFoe)).normalized()
	vc3Back = nodNav.nearest(global_position + vc3Way * FLT_PUSH)
	drop_cover()
	fltCoverWait = 0.0


func _stop_falling_back() -> void:
	bolFallsBack = false
	vc3Post = global_position


## Towards you, from cover to cover. Two take turns: one goes while the other shoots.
func _mind_push(fltDelta: float) -> void:
	fltPushWait -= fltDelta
	if bolPush:
		fltPushFor += fltDelta
		var bolThereNow: bool = objCover == null and global_position.distance_to(nodFight.last_seen(HitBody.Party.GUARDS, nodFoe)) < FLT_PUSH_NEAREST
		if fltPushFor > FLT_PUSH_LONGEST or bolThereNow:
			_stop_push()
		elif fltGungHo >= FLT_ALONE and fltPushFor > FLT_CHARGES_AFTER and objCover != null and objCover == objPushFrom:
			drop_cover() # No cover that way: then without (_stand).
		return
	if fltPushWait > 0.0 or fltGungHo < FLT_IN_PAIRS or bolFallsBack or bolFellBack or bolComes or nodCovers != null or fltReload > 0.0:
		return
	if global_position.distance_to(nodFight.last_seen(HitBody.Party.GUARDS, nodFoe)) < FLT_PUSH_NEAREST + 2.0:
		return
	if fltGungHo < FLT_ALONE:
		nodCoveredBy = _friend()
		if nodCoveredBy == null:
			fltPushWait = 1.0
			return
		nodCoveredBy.nodCovers = self
	bolPush = true
	fltPushFor = 0.0
	objPushFrom = objCover
	fltStay = 0.0
	fltCoverWait = 0.0


func _stop_push() -> void:
	if not bolPush:
		return
	bolPush = false
	objPushFrom = null
	fltPushWait = randf_range(0.7, 1.3) * _by_nerve(VC2_PUSHES)
	if is_instance_valid(nodCoveredBy) and nodCoveredBy.nodCovers == self:
		nodCoveredBy.nodCovers = null
		nodCoveredBy.fltPushWait = minf(nodCoveredBy.fltPushWait, 0.5)
	nodCoveredBy = null


## Two who work together from now on.
func pair_with(nodOther: CorpGuard) -> void:
	nodPartner = nodOther
	nodOther.nodPartner = self
	bolSecond = false
	nodOther.bolSecond = true


func _has_partner() -> bool:
	return is_instance_valid(nodPartner) and not nodPartner.nodBody.bolDown


## The other of its pair went down.
func _left_alone() -> void:
	nodPartner = null
	bolSecond = false
	if not bolAlert: # It doesn't know yet.
		return
	keep_down(0.6)
	fltPushWait = maxf(fltPushWait, FLT_ALONE_WAITS)
	for nodBot: Fighter in nodFight.arrBots:
		var nodOther: CorpGuard = nodBot as CorpGuard
		if nodOther == null or nodOther == self or nodOther.enmKind != enmKind or nodOther.intLevel != intLevel or nodOther.nodBody.bolDown or nodOther._has_partner():
			continue
		if nodOther.global_position.distance_to(global_position) < FLT_NEW_PARTNER:
			pair_with(nodOther)
			return


## Nobody knows of you: the second of a pair goes where the first goes. True while it is on its way.
func _follows() -> bool:
	if not bolSecond or not _has_partner() or nodPartner.bolAlert:
		return false
	var vc3To: Vector3 = nodPartner.global_position
	var fltFar: float = _flat(vc3To).length()
	if fltFar < (VC2_FOLLOWS.x if bolGoing else VC2_FOLLOWS.y):
		if bolGoing:
			forget_goal()
			fltFace = nodPartner.fltHeading + randf_range(-0.8, 0.8)
		return false
	go_to(vc3To)
	return true


## What it costs to be there while the other one is where it is, in metres of walking.
func _pair_cost(vc3At: Vector3, vc3Foe: Vector3) -> float:
	if not _has_partner() or bolFallsBack or nodPartner.bolFallsBack:
		return 0.0
	var fltOut: float = maxf(vc3At.distance_to(nodPartner.global_position) - FLT_TOGETHER, 0.0) * FLT_APART_COSTS
	if bolPush:
		var vc3Mine: Vector3 = vc3At - vc3Foe
		var vc3Theirs: Vector3 = nodPartner.global_position - vc3Foe
		var fltRound: float = absf(Vector2(vc3Mine.x, vc3Mine.z).angle_to(Vector2(vc3Theirs.x, vc3Theirs.z)))
		fltOut = fltOut * 0.5 + FLT_SAME_SIDE_COSTS * (1.0 - minf(fltRound / FLT_TWO_SIDES, 1.0))
	return fltOut


## Who is in cover and could keep you busy meanwhile, or null: the other of its pair if there is one near, or else the nearest.
func _friend() -> CorpGuard:
	if _has_partner() and not nodPartner.bolFellBack and nodPartner.global_position.distance_to(global_position) < FLT_FRIEND:
		return nodPartner if _could_cover(nodPartner) else null
	var nodOut: CorpGuard = null
	var fltNearest: float = FLT_FRIEND
	for nodBot: Fighter in nodFight.arrBots:
		var nodOther: CorpGuard = nodBot as CorpGuard
		if nodOther == null or nodOther == self or not _could_cover(nodOther):
			continue
		var fltFar: float = nodOther.global_position.distance_to(global_position)
		if fltFar < fltNearest:
			fltNearest = fltFar
			nodOut = nodOther
	return nodOut


func _could_cover(nodOther: CorpGuard) -> bool:
	return nodOther.intLevel == intLevel and not nodOther.nodBody.bolDown and nodOther.nodFoe != null and nodOther.bolInCover and not nodOther.bolPush \
			and nodOther.nodCovers == null and not nodOther.bolFallsBack and nodOther.fltReload <= 0.0 and not nodOther.is_hindered()


func is_hindered() -> bool:
	return fltBlind > 0.0 or bolChokes or fltStun > 0.0


## Covering a friend who pushes: it stays out and shoots, but for bullets too close by.
func _mind_friend() -> void:
	if nodCovers == null:
		return
	if not is_instance_valid(nodCovers) or nodCovers.nodBody.bolDown or not nodCovers.bolPush:
		nodCovers = null
		return
	if bolInCover:
		fltTurnLeft = maxf(fltTurnLeft, 0.3) if bolOut else minf(fltTurnLeft, 0.0)
		fltStay = maxf(fltStay, 1.0)


func _on_downed(objHit: ShotHit) -> void:
	super(objHit)
	_stop_push()
	nodCovers = null
	if is_instance_valid(nodPartner) and nodPartner.nodPartner == self:
		nodPartner._left_alone()


## One or two who have nobody in sight come over.
func _call_others() -> void:
	if fltGungHo >= FLT_ALONE:
		bolCalled = true
		return
	var arrFree: Array[CorpGuard] = []
	for nodBot: Fighter in nodFight.arrBots:
		var nodOther: CorpGuard = nodBot as CorpGuard
		if nodOther == null or nodOther == self or nodOther.intLevel != intLevel or nodOther.nodBody.bolDown or not nodOther.bolAlert:
			continue
		var fltFar: float = nodOther.global_position.distance_to(global_position)
		if not nodOther.bolSees and not nodOther.bolComes and not nodOther.bolHunts and not nodOther.bolFellBack and fltFar > VC2_CALLS.x and fltFar < VC2_CALLS.y:
			arrFree.append(nodOther)
	bolCalled = not arrFree.is_empty() # Nobody free: it goes on trying.
	arrFree.sort_custom(func(nodA: CorpGuard, nodB: CorpGuard) -> bool:
		return nodA.global_position.distance_squared_to(global_position) < nodB.global_position.distance_squared_to(global_position))
	for nodOther: CorpGuard in arrFree.slice(0, INT_CALLS):
		nodOther.come_to(global_position)


func come_to(vc3At: Vector3) -> void:
	vc3Post = vc3At
	bolComes = true
	bolCalled = true # Or those would call the next.
	drop_cover()
	fltCoverWait = 0.0


func likes_from(vc3Foe: Vector3) -> float:
	var fltNow: float = global_position.distance_to(vc3Foe)
	if bolFallsBack:
		return fltNow + FLT_PUSH
	if bolPush:
		return maxf(fltNow - FLT_PUSH, FLT_PUSH_NEAREST)
	return resFighter.fltLikes * _by_nerve(VC2_LIKES)


func spot_cost(vc3At: Vector3, vc3Foe: Vector3) -> float:
	var fltNearer: float = global_position.distance_to(vc3Foe) - vc3At.distance_to(vc3Foe)
	if bolFallsBack:
		return INF if fltNearer > -FLT_BACK else 0.0
	if bolPush:
		return INF if fltNearer < 1.0 else _pair_cost(vc3At, vc3Foe)
	if bolHunts:
		return _pair_cost(vc3At, vc3Foe)
	if fltNearer > 1.0 and vc3At.distance_to(vc3Foe) < likes_from(vc3Foe) * FLT_TOO_NEAR:
		return INF
	# It doesn't come at you unless it pushes, and keeps near where it stood.
	return maxf(fltNearer - 2.0, 0.0) * (1.0 - fltGungHo) + maxf(vc3At.distance_to(vc3Post) - _by_nerve(VC2_LEAVES), 0.0) * 2.0 + _pair_cost(vc3At, vc3Foe)


## Nowhere to hide.
func _stand(vc3Foe: Vector3) -> Vector3:
	if bolFallsBack:
		return vc3Back
	if bolComes:
		return vc3Post
	if bolPush and fltGungHo >= FLT_ALONE:
		return vc3Foe - Vector3.UP * 1.5
	return super(vc3Foe)


## Whether it would come and look for you there.
func _would_go(vc3At: Vector3) -> bool:
	return bolHunts or vc3At.distance_to(vc3Post) < _by_nerve(VC2_LEAVES)


func _search(vc3Foe: Vector3) -> void:
	if bolFallsBack:
		go_to(vc3Back)
	elif bolComes:
		go_to(vc3Post)
	elif _seen_ago() > _by_nerve(VC2_WAITS) and _would_go(vc3Foe):
		super(vc3Foe)
	else: # It waits for you, low.
		bolHasGoal = false
		bolGoing = false
		bolCrouch = true


func _lost(vc3Foe: Vector3) -> void:
	if _seen_ago() > _by_nerve(VC2_WAITS) and _would_go(vc3Foe):
		super(vc3Foe)


func _pins() -> bool:
	if nodFoe == null or bolGlances or not (bolInCover and bolOut) or fltGungHo >= FLT_ALONE or _seen_ago() > FLT_PINS or intRounds < 6:
		return false
	var vc3Way: Vector3 = nodBody.eye().direction_to(nodFight.last_seen(HitBody.Party.GUARDS, nodFoe) + Vector3.UP * 1.25)
	return nodFight.is_clear(nodBody.eye(), nodBody.eye() + vc3Way * FLT_MUZZLE_ROOM)


func _may_look_for_cover() -> bool:
	return absi(Engine.get_physics_frames() - nodFight.intCoverTick) >= INT_LOOKS_EVERY


func _cover_again(bolGot: bool) -> float:
	intNoCover = 0 if bolGot else intNoCover + 1
	return randf_range(0.7, 1.3) * minf(VC2_LOOKS_AGAIN.x * pow(2.0, maxi(intNoCover - 1, 0)), VC2_LOOKS_AGAIN.y)


# ---------------------------------------------------------------- in the dark

func wear_goggles() -> void:
	if bolGoggles:
		return
	bolGoggles = true
	nodGoggles = HeatGoggles.make(nodPerson, nodPose)


func lose_goggles() -> void:
	bolGoggles = false
	if is_instance_valid(nodGoggles): # They go with a body that is raised.
		nodGoggles.queue_free()
		nodGoggles = null


func sees_heat() -> bool:
	return bolGoggles


## Where no lamp is lit only from close by, unless a torch or their own shot lights them up, or with goggles.
func sees_as_far(nodWho: HitBody, fltUsual: float) -> float:
	if bolGoggles or nodWho.fltFlash > 0.0:
		return fltUsual
	var vc3At: Vector3 = nodWho.chest()
	var fltLit: float = nodTower.nodLights.light_at(vc3At)
	if fltLit >= 1.0:
		return fltUsual
	var resDark: DarkSettings = DarkSettings.shared()
	var fltDark: float = minf(resDark.fltSeesLow if nodWho.fltHigh < (HitBody.FLT_TALL + HitBody.FLT_CROUCHED) * 0.5 else resDark.fltSees, fltUsual)
	if nodBody.eye().distance_to(vc3At) > fltDark and nodTower.nodLights.is_torchlit(nodWho):
		return fltUsual
	return lerpf(fltDark, fltUsual, fltLit)


## On its way to the lights (Blackout sends it), or at work there.
func _is_mending(fltDelta: float) -> bool:
	if vc3Mends == Vector3.INF:
		return false
	bolHurry = false
	bolStrolls = true
	bolCrouch = false
	if _flat(vc3Mends).length() > FLT_AT_BOX:
		go_to(vc3Mends)
		return true
	if bolGoing:
		return true
	bolHasGoal = false
	fltMending += fltDelta
	var vc3Box: Vector3 = _flat(nodTower.nodLights.dicBoxes[intLevel].nodAll.global_position)
	fltFace = atan2(-vc3Box.x, -vc3Box.z)
	return true


# ---------------------------------------------------------------- the quiet way in

func _be_calm() -> void:
	bolAlert = false
	bolHunts = false
	_stop_push()
	nodCovers = null
	bolFallsBack = false
	bolCalled = false
	bolComes = false
	bolFoundBody = false
	fltNotice = 0.0
	fltKnown = 0.0
	fltShout = 0.0
	vc3Odd = Vector3.INF
	bolStrolls = true
	bolHurry = false
	fltWalkSpeed = resQuiet.fltStroll
	fltIdle = randf_range(0.5, resQuiet.fltStandsMost)


## Counts how long it has known, until the alarm (TowerMission), and how long since it lost you, until it lets it go.
func _mind_calm(fltDelta: float) -> void:
	if nodFoe != null:
		fltLost = 0.0
	else:
		fltLost += fltDelta
	if nodFoe != null or bolFoundBody:
		fltKnown += fltDelta
	if fltLost > resQuiet.fltCalms:
		_be_calm()


func _look(fltSince: float) -> void:
	if not is_unaware():
		super(fltSince)
		return
	bolSees = false
	nodFoe = null
	_look_for_bodies()
	if bolAlert:
		return
	var fltWas: float = fltNotice
	var fltGain: float = _sight()
	if fltGain > 0.0:
		bolSaw = true
		fltNotice = minf(fltNotice + fltSince * fltGain, 1.0)
	elif is_heard():
		bolSaw = bolSaw and vc3Odd != Vector3.INF
		fltNotice = maxf(fltNotice, minf(fltNotice + fltSince * resQuiet.fltNoise, FLT_HEARSAY))
	else:
		fltNotice = maxf(fltNotice - fltSince * resQuiet.fltForgets, 0.0)
		return
	if fltNotice >= 1.0:
		alarm()
		nodFight.report(HitBody.Party.GUARDS, nodPlayer.nodBody, nodPlayer.nodBody.global_position)
	elif fltNotice >= resQuiet.fltWonders:
		if vc3Odd == Vector3.INF:
			wondered.emit()
			fltOdd = 0.0
		if fltWas < fltNotice:
			vc3Odd = nodPlayer.nodBody.global_position
			bolThere = false


## How much of it a second sight of you gives away now; 0: it doesn't see you.
func _sight() -> float:
	var nodYou: HitBody = nodPlayer.nodBody
	if nodYou.bolDown or nodYou.bolAbsent or is_fooled_by(nodYou):
		return 0.0
	var vc3Off: Vector3 = nodYou.chest() - nodBody.eye()
	var bolLow: bool = nodPlayer.fltLow > 0.5
	var fltReaches: float = resQuiet.fltSeesLow if bolLow else resQuiet.fltSees
	var fltOff: float = rad_to_deg((-global_basis.z).angle_to(Vector3(vc3Off.x, 0.0, vc3Off.z)))
	fltReaches = sees_as_far(nodYou, fltReaches)
	if vc3Off.length() > fltReaches or absf(vc3Off.y) > Fight.FLT_FLOOR or fltOff > resQuiet.fltAside or not nodFight.can_see(nodBody.eye(), nodYou, sees_heat()):
		return 0.0
	var fltTakes: float = lerpf(resQuiet.fltNear, resQuiet.fltFar, clampf((vc3Off.length() - FLT_IN_FRONT) / (resQuiet.fltSees - FLT_IN_FRONT), 0.0, 1.0))
	fltTakes *= resQuiet.fltLowTimes if bolLow else 1.0
	fltTakes *= lerpf(1.0, resQuiet.fltEdgeTimes, smoothstep(0.4, 1.0, fltOff / resQuiet.fltAside))
	return 1.0 / maxf(fltTakes * nodYou.fltHides, 0.05)


## Whether it hears you walk.
func is_heard() -> bool:
	var nodYou: WalkController = nodPlayer.nodWalker
	if nodPlayer.fltLow > 0.5 or nodPlayer.nodBody.bolUnseen or nodYou.fltSpeed < 1.0 or nodPlayer.bolSeated or absf(nodYou.global_position.y - global_position.y) > Fight.FLT_FLOOR:
		return false
	var fltHears: float = resQuiet.fltHearsRun if nodPlayer.is_running() else resQuiet.fltHearsWalk
	return nodFight.hears_steps(global_position, nodYou.global_position, fltHears)


func _look_for_bodies() -> void:
	for nodBot: Fighter in nodFight.arrBots:
		var nodOther: CorpGuard = nodBot as CorpGuard
		if nodOther == null or not nodOther.nodBody.bolDown or nodOther.bolFound or nodOther.bolRaised or nodOther.intLevel != intLevel:
			continue
		var vc3Lies: Vector3 = nodOther.global_position + Vector3.UP * 0.4
		var vc3Off: Vector3 = vc3Lies - nodBody.eye()
		if vc3Off.length() > sees_as_far(nodOther.nodBody, resQuiet.fltSeesBody) or (-global_basis.z).angle_to(Vector3(vc3Off.x, 0.0, vc3Off.z)) > deg_to_rad(resQuiet.fltAside) or not nodFight.is_clear(nodBody.eye(), vc3Lies):
			continue
		nodOther.bolFound = true
		alarm()
		bolFoundBody = true
		return


## Nobody there: its round. Something odd: it stands and looks that way, goes to see, looks about, and lets it be.
func _keep_round(fltDelta: float) -> void:
	if vc3Odd != Vector3.INF:
		_look_into(fltDelta)
		return
	if _is_mending(fltDelta) or _follows():
		return
	if bolGoing:
		return
	fltIdle -= fltDelta
	if fltIdle > 0.0:
		return
	fltIdle = randf_range(resQuiet.fltStandsLeast, resQuiet.fltStandsMost)
	if arrRound.size() > 1 and randf() < 0.75:
		intRound = (intRound + 1) % arrRound.size()
		go_to(arrRound[intRound])
	else:
		fltFace = fltHeading + randf_range(-1.6, 1.6)


func _look_into(fltDelta: float) -> void:
	var vc3Off: Vector3 = _flat(vc3Odd)
	fltOdd += fltDelta
	if fltOdd < FLT_STARES:
		bolHasGoal = false
		bolGoing = false
		fltFace = atan2(-vc3Off.x, -vc3Off.z)
		return
	if not bolThere:
		go_to(vc3Odd)
		bolThere = vc3Off.length() < 1.6 or fltOdd > 14.0
		if bolThere:
			fltOdd = FLT_STARES
			bolHasGoal = false
			bolGoing = false
		return
	fltFace += sin((fltOdd - FLT_STARES) * 1.6) * 1.3 * fltDelta
	if fltOdd > FLT_STARES + FLT_LOOKS_ABOUT:
		vc3Odd = Vector3.INF
		fltNotice = 0.0
		fltIdle = 0.0


## Whether you could take it down from behind without a sound: near enough, at its back, looking at it.
func is_open_to(vc3You: Vector3, vc3Look: Vector3) -> bool:
	if not is_unaware() or absf(vc3You.y - global_position.y) > 1.0:
		return false
	var vc3Off: Vector3 = _flat(vc3You)
	return vc3Off.length() < resQuiet.fltReach and (-global_basis.z).angle_to(vc3Off) > deg_to_rad(resQuiet.fltBehind) \
			and Vector3(vc3Look.x, 0.0, vc3Look.z).angle_to(-vc3Off) < 0.8
