class_name CorpGuard
extends Fighter
## A corporate security guard: stands about its floor or strolls to another spot now and then, and once it knows of you, tells the others there.
##
## With QuietSettings (the quiet way in) it walks a round, and takes its time to notice you: fltNotice fills while it sees or hears you. Part of the way
## it wonders, and goes to look; when it is full it knows. Before that it doesn't mind your team, only whoever you are in. Losing you, it calms down again.

## It has begun to wonder about something; it knows somebody is there.
signal wondered
signal learned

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
var nodTower: Tower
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
var bolThere: bool = false
## How long it has known of you, or found one of its own, and how long since it lost you.
var fltKnown: float = 0.0
var fltLost: float = 0.0
var bolFoundBody: bool = false
## One of its own lies here, and somebody has seen it.
var bolFound: bool = false


func setup_guard(nodNewTower: Tower, intNewLevel: int, nodNewFight: Fight, nodNewNav: NavTiles) -> void:
	nodTower = nodNewTower
	intLevel = intNewLevel
	var resGuard: FighterSettings = load("res://drow/guards/guard.tres") as FighterSettings
	setup_fighter(nodNewFight, nodNewNav, resGuard, HitBody.Party.GUARDS, PersonModel.guard() if resGuard.bolBoxes else PersonModel.animated(true))
	fltIdle = randf_range(1.0, 8.0)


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


func shift(vc3Offset: Vector3) -> void:
	super(vc3Offset)
	vc3Odd -= vc3Offset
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
		fltWalkSpeed = resFighter.fltWalk
		vc3Odd = Vector3.INF
		if resQuiet != null and not nodBody.bolDown:
			learned.emit()
	super()


func _physics_process(fltDelta: float) -> void:
	if fltShout > 0.0:
		fltShout -= fltDelta
		if fltShout <= 0.0 and not nodBody.bolDown:
			for nodBot: Fighter in nodFight.arrBots:
				if nodBot is CorpGuard and (nodBot as CorpGuard).intLevel == intLevel and not nodBot.bolAlert:
					nodBot.alarm()
	if resQuiet != null and bolAlert and not nodBody.bolDown:
		_mind_calm(fltDelta)
	super(fltDelta)


func _idle(fltDelta: float) -> void:
	if is_unaware():
		_keep_round(fltDelta)
		return
	bolHurry = bolAlert
	fltIdle -= fltDelta
	if fltIdle > 0.0:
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
		var vc3To: Vector3 = nodTower.random_spot(intLevel) if bolAlert else nodTower.random_spot(intLevel, global_position, 12.0)
		if vc3To != Vector3.INF and (bolAlert or vc3To.distance_to(global_position) < 12.0):
			go_to(vc3To)


## Nearer to them once it has lost them for a while.
func _round() -> Vector3:
	if nodFoe == null or _seen_ago() < 4.0:
		return global_position
	return global_position.lerp(nodFight.last_seen(HitBody.Party.GUARDS, nodFoe), 0.5)


# ---------------------------------------------------------------- the quiet way in

func _be_calm() -> void:
	bolAlert = false
	bolHunts = false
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
		fltNotice = minf(fltNotice + fltSince * fltGain, 1.0)
	elif is_heard():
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
	if nodYou.bolDown or nodYou.bolAbsent:
		return 0.0
	var vc3Off: Vector3 = nodYou.chest() - nodBody.eye()
	var bolLow: bool = nodPlayer.fltLow > 0.5
	var fltReaches: float = resQuiet.fltSeesLow if bolLow else resQuiet.fltSees
	var fltOff: float = rad_to_deg((-global_basis.z).angle_to(Vector3(vc3Off.x, 0.0, vc3Off.z)))
	if vc3Off.length() > fltReaches or absf(vc3Off.y) > Fight.FLT_FLOOR or fltOff > resQuiet.fltAside or not nodFight.can_see(nodBody.eye(), nodYou):
		return 0.0
	var fltTakes: float = lerpf(resQuiet.fltNear, resQuiet.fltFar, clampf((vc3Off.length() - FLT_IN_FRONT) / (resQuiet.fltSees - FLT_IN_FRONT), 0.0, 1.0))
	fltTakes *= resQuiet.fltLowTimes if bolLow else 1.0
	fltTakes *= lerpf(1.0, resQuiet.fltEdgeTimes, smoothstep(0.4, 1.0, fltOff / resQuiet.fltAside))
	return 1.0 / maxf(fltTakes, 0.05)


## Whether it hears you walk.
func is_heard() -> bool:
	var nodYou: WalkController = nodPlayer.nodWalker
	if nodPlayer.fltLow > 0.5 or nodYou.fltSpeed < 1.0 or nodPlayer.bolSeated or absf(nodYou.global_position.y - global_position.y) > Fight.FLT_FLOOR:
		return false
	var fltHears: float = resQuiet.fltHearsRun if nodYou.fltSpeed > nodPlayer.fltWalk + 0.5 else resQuiet.fltHearsWalk
	return nodYou.global_position.distance_to(global_position) < fltHears


func _look_for_bodies() -> void:
	for nodBot: Fighter in nodFight.arrBots:
		var nodOther: CorpGuard = nodBot as CorpGuard
		if nodOther == null or not nodOther.nodBody.bolDown or nodOther.bolFound or nodOther.intLevel != intLevel:
			continue
		var vc3Lies: Vector3 = nodOther.global_position + Vector3.UP * 0.4
		var vc3Off: Vector3 = vc3Lies - nodBody.eye()
		if vc3Off.length() > resQuiet.fltSeesBody or (-global_basis.z).angle_to(Vector3(vc3Off.x, 0.0, vc3Off.z)) > deg_to_rad(resQuiet.fltAside) or not nodFight.is_clear(nodBody.eye(), vc3Lies):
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
