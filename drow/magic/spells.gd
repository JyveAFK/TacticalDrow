class_name Spells
extends Node3D
## Magic: mana, and the spells that take it. A fire bolt, a healing pulse for all of you near, a blink to a spot you look at, and sensing who is alive, through walls (Senses shows them). They are on a dial
## on the key that also has the classes' skills (KeyDial, ClassAbilities): in your own body the spells; in a mate who casts (TeamClass.bolCasts) their skill and
## then the spells; in any other mate only their skill, which is ClassAbilities' own business.
##
## Each who casts has a pool of their own, which goes on filling while you are elsewhere. Casters of the team use the bolt and the pulse by themselves too. What it all
## costs and does: MagicSettings. Another spell: a name in Kind, a line in _choices(), its cost in MagicSettings, and what it does in _let_go().

signal cast_done(enmKind: Kind)

enum Kind { BOLT, PULSE, BLINK, LIFE }

## On a caster's dial: what their class can do.
const INT_SKILL: int = -1
const ARR_NAMES: Array[String] = ["Fire bolt", "Healing pulse", "Blink", "Sense life"]
const ARR_COLOURS: Array[Color] = [Color(1.0, 0.5, 0.15), Color(0.2, 1.0, 0.45), Color(0.62, 0.35, 1.0), Color(1.0, 0.3, 0.5)]
const COL_MANA: Color = Color(0.35, 0.55, 1.0)
const INT_BOLTS: int = 8
## Fire that would burst this far before what you look at has met something else, metres.
const FLT_SHORT: float = 0.5
## The hand comes up, and it goes off after this long; then it is held out until this long after, seconds.
const FLT_GOES_OFF: float = 0.13
const FLT_TAKES: float = 0.34
const FLT_NOTE: float = 1.8
## The bolt goes to what is in the middle of your view, this far at most, metres.
const FLT_AIMS: float = 150.0
## Blinking: how long your view takes to get there, seconds; spots are tried so much nearer each time, and no nearer than this; how far down the floor may be,
## how near to the walkable map it has to be, and how long the way there on foot may be, metres.
const FLT_FLIGHT: float = 0.11
const FLT_NEARER: float = 0.5
const FLT_LEAST: float = 1.5
const FLT_DOWN: float = 3.2
const FLT_OFF_MAP: float = 0.6
const FLT_ON_FOOT: float = 60.0
const FLT_LOOK_EVERY: float = 0.05
const FLT_STANDS: float = 0.42
## The team's casters think about it this often; nothing else for so long after one; a bolt is for guards between these, metres.
const FLT_THINKS: float = 0.3
const FLT_MATE_RESTS: float = 2.5
const FLT_MATE_GOES_OFF: float = 0.28
const VC2_MATE_BOLT: Vector2 = Vector2(4.0, 28.0)

var resMagic: MagicSettings = MagicSettings.shared()
var nodCamera: Camera3D
var nodRifle: Rifle
## Null on the test range: there is only you.
var nodSquad: Squad
## func(vc3Off: Vector3): your eyes are so far off where they would be.
var cbEyeOff: Callable
var nodDial: KeyDial = KeyDial.new()
var nodCasterDial: KeyDial = KeyDial.new()
## Yours first, and then each mate's: 0 to pool().
var arrMana: Array[float] = []
## A trinket found on the way makes every pool so much bigger, until the mission is over (RaidExplore).
var fltTrinket: float = 0.0
## The mission is over: it comes back fast.
var bolRush: bool = false
## What you are casting, or -1, and for how long you have been.
var intCasts: int = -1
var fltCastFor: float = 0.0
var vc3BlinksTo: Vector3 = Vector3.INF
## While you point: where you would get to, or INF.
var vc3Spot: Vector3 = Vector3.INF
var bolPoints: bool = false
var fltLookWait: float = 0.0
## Sensing life goes on for this much longer, seconds, for whoever cast it.
var fltLife: float = 0.0
var intLifeSlot: int = 0
var vc3FlownFrom: Vector3 = Vector3.ZERO
var fltFlight: float = 0.0
var strNote: String = ""
var fltNote: float = 0.0
var arrBolts: Array[FireBolt] = []
var nodRing: PulseRing = PulseRing.new()
var nodSpot: MeshInstance3D
var matSpot: StandardMaterial3D = StandardMaterial3D.new()
var arrPuffs: Array[GPUParticles3D] = []
var nodGlow: MeshInstance3D
var matGlow: StandardMaterial3D = StandardMaterial3D.new()
var nodSound: AudioStreamPlayer
var nodPulseSound: AudioStreamPlayer3D
# The team's own casting, by mate.
var fltThink: float = 0.0
var arrRests: Array[float] = []
var arrBoltWait: Array[float] = []
var arrCasting: Array[int] = []
var arrCastIn: Array[float] = []


func setup(nodNewCamera: Camera3D, nodNewRifle: Rifle, nodNewSquad: Squad, cbNewEyeOff: Callable) -> void:
	nodCamera = nodNewCamera
	nodRifle = nodNewRifle
	nodSquad = nodNewSquad
	cbEyeOff = cbNewEyeOff
	nodDial.name = "SpellsDial"
	nodDial.setup(spells_list(), func() -> bool: return is_ready() and not is_out())
	nodDial.chosen.connect(_on_chosen)
	add_child(nodDial)
	if nodSquad != null:
		nodSquad.nodSpells = self
		nodCasterDial.name = "CasterDial"
		nodCasterDial.setup(caster_list(), func() -> bool: return is_ready() and is_out() and is_caster(_slot()))
		nodCasterDial.chosen.connect(_on_chosen)
		nodSquad.nodDream.walked.connect(func(_intTo: int, _bolPushed: bool) -> void: _break_off())
	add_child(nodCasterDial)
	for intI: int in range(INT_BOLTS):
		var nodBolt: FireBolt = FireBolt.new()
		nodBolt.nodFight = nodSquad.nodFight if nodSquad != null else null
		nodBolt.burst.connect(_on_burst)
		add_child(nodBolt)
		arrBolts.append(nodBolt)
	add_child(nodRing)
	_make_looks()
	nodSound = AudioStreamPlayer.new()
	nodSound.bus = &"Effects"
	nodSound.max_polyphony = 3
	add_child(nodSound)
	nodPulseSound = AudioStreamPlayer3D.new()
	nodPulseSound.stream = load("res://drow/sound/pulse.wav") as AudioStream
	nodPulseSound.bus = &"Effects"
	nodPulseSound.unit_size = 8.0
	nodPulseSound.max_distance = 60.0
	add_child(nodPulseSound)
	refill()


static func _choices() -> Array[DialList.Choice]:
	return [
		DialList.Choice.new(Kind.BOLT, "fire_bolt", ARR_NAMES[Kind.BOLT], "Flies where you look, and burns whoever it hits and those beside them. Your team is safe from it."),
		DialList.Choice.new(Kind.BLINK, "blink", ARR_NAMES[Kind.BLINK], "At once to the spot you look at. Guards go on staring at where you were, unless they hear you.", true),
		DialList.Choice.new(Kind.PULSE, "pulse", ARR_NAMES[Kind.PULSE], "Some health for all of you who are near. It gets nobody up."),
		DialList.Choice.new(Kind.LIFE, "life", ARR_NAMES[Kind.LIFE], "For a while you see everybody near who is alive, through walls and smoke."),
	]


## What is on the key in your own body, as the game comes.
static func spells_list() -> DialList:
	return DialList.shared("spells", "Your spells", "drow_ability", _choices())


## And in a mate who casts: their skill, the pulse, the bolt, the blink.
static func caster_list() -> DialList:
	var arrAll: Array[DialList.Choice] = _choices()
	arrAll.push_front(arrAll.pop_at(2) as DialList.Choice) # The pulse comes first there.
	arrAll.push_front(DialList.Choice.new(INT_SKILL, "skill", "Healing wave", "Their own skill: takes no mana, but time to come back. It gets everybody up."))
	return DialList.shared("caster_spells", "In the healer", "drow_ability", arrAll)


# ---------------------------------------------------------------- asking

## You are in a mate.
func is_out() -> bool:
	return nodSquad != null and nodSquad.nodDream.is_out()


## Whose pool it is now: 0 yours, then the mates'.
func _slot() -> int:
	return nodSquad.nodDream.intIn + 1 if nodSquad != null else 0


## Whether whoever has this pool casts at all.
func is_caster(intSlot: int) -> bool:
	return resMagic.bolOn and (intSlot == 0 or (intSlot <= nodSquad.arrMates.size() and nodSquad.arrMates[intSlot - 1].resClass.bolCasts))


## On your feet, in somebody who casts or not.
func is_ready() -> bool:
	return resMagic.bolOn and nodRifle.bolReady and (nodSquad == null or nodSquad.is_ready())


## The key is ours now, not ClassAbilities' alone.
func has_key() -> bool:
	return is_caster(_slot())


## The dial on the key now, or null: only a skill is.
func dial() -> KeyDial:
	if not has_key():
		return null
	return nodCasterDial if is_out() else nodDial


## Whoever you are in senses life now.
func is_sensing() -> bool:
	return fltLife > 0.0 and _slot() == intLifeSlot


## Of whoever you are in.
func mana() -> float:
	return arrMana[_slot()]


## What a full one holds.
func pool() -> float:
	return MagicSettings.FLT_POOL + fltTrinket


## Everybody's pool is so much bigger, and has that much more in it now.
func wear_trinket(fltMore: float) -> void:
	fltTrinket += fltMore
	for intSlot: int in range(arrMana.size()):
		arrMana[intSlot] += fltMore


func can_pay(enmKind: Kind) -> bool:
	return mana() >= resMagic.cost(enmKind)


func _note(strNew: String) -> void:
	strNote = strNew
	fltNote = FLT_NOTE


# ---------------------------------------------------------------- before and after a mission

func refill() -> void:
	arrMana.resize(1 + Squad.INT_MATES)
	fltTrinket = 0.0
	arrMana.fill(pool())
	arrRests.resize(Squad.INT_MATES)
	arrRests.fill(0.0)
	arrBoltWait.resize(Squad.INT_MATES)
	arrBoltWait.fill(0.0)
	arrCasting.resize(Squad.INT_MATES)
	arrCasting.fill(-1)
	arrCastIn.resize(Squad.INT_MATES)
	arrCastIn.fill(0.0)
	bolRush = false
	fltLife = 0.0
	fltNote = 0.0
	_end_flight()
	_break_off()
	nodRing.hide()
	for nodBolt: FireBolt in arrBolts:
		nodBolt.clear()
	for nodPuff: GPUParticles3D in arrPuffs:
		nodPuff.restart()
		nodPuff.emitting = false


## The floating origin moved everything by -vc3Offset.
func shift(vc3Offset: Vector3) -> void:
	for nodThing: Node3D in [nodRing, nodSpot, nodPulseSound] as Array[Node3D]:
		nodThing.global_position -= vc3Offset
	for nodBolt: FireBolt in arrBolts:
		nodBolt.global_position -= vc3Offset
	for nodPuff: GPUParticles3D in arrPuffs:
		nodPuff.global_position -= vc3Offset
	vc3BlinksTo -= vc3Offset
	vc3Spot -= vc3Offset


# ---------------------------------------------------------------- casting

func _on_chosen(objChoice: DialList.Choice) -> void:
	if objChoice.intWhich == INT_SKILL:
		nodSquad.nodAbilities.use()
	else:
		cast(objChoice.intWhich as Kind)


## You cast it, if a hand is free and there is the mana; or it says why not.
func cast(enmKind: Kind) -> void:
	if not is_ready() or not has_key() or intCasts >= 0 or nodRifle.bolThrowing:
		return
	if not can_pay(enmKind):
		_note("Not enough mana for a %s: %d of %d" % [ARR_NAMES[enmKind].to_lower(), floori(mana()), ceili(resMagic.cost(enmKind))])
		_play("fizzle")
		return
	if enmKind == Kind.BLINK:
		vc3BlinksTo = find_spot()
		if vc3BlinksTo == Vector3.INF:
			_note("Nowhere to blink to there")
			_play("fizzle")
			return
	intCasts = enmKind
	fltCastFor = 0.0
	nodRifle.bolCasts = true
	nodRifle.nodArms.stop_signal()
	matGlow.albedo_color = Color(ARR_COLOURS[enmKind] * 1.5, 0.8)


func _break_off() -> void:
	intCasts = -1
	fltFlight = 0.0
	nodRifle.bolCasts = false


func _play(strSound: String) -> void:
	nodSound.stream = load("res://drow/sound/%s.wav" % strSound) as AudioStream
	nodSound.play()


func _physics_process(fltDelta: float) -> void:
	for intSlot: int in range(arrMana.size()):
		arrMana[intSlot] = minf(arrMana[intSlot] + fltDelta * pool() / maxf(resMagic.fltRefill, 0.1) * (resMagic.fltRush if bolRush else 1.0), pool())
	fltLife = maxf(fltLife - fltDelta, 0.0)
	if nodSquad != null and resMagic.bolOn:
		_mind_team(fltDelta)
	if intCasts < 0:
		return
	if not is_ready(): # You went down, or left.
		_break_off()
		return
	var bolWent: bool = fltCastFor >= FLT_GOES_OFF
	fltCastFor += fltDelta
	if not bolWent and fltCastFor >= FLT_GOES_OFF:
		_let_go(intCasts as Kind)
	if fltCastFor >= FLT_TAKES:
		intCasts = -1
		nodRifle.bolCasts = false


func _let_go(enmKind: Kind) -> void:
	arrMana[_slot()] -= resMagic.cost(enmKind)
	match enmKind:
		Kind.BOLT:
			var vc3To: Vector3 = _looked_at()
			_throw_fire(_hand_to(vc3To), vc3To, nodRifle.nodBody)
			nodRifle.vc2Kick += Vector2(randf_range(-0.3, 0.3), 1.0) * 0.012
		Kind.PULSE:
			_heal_round(nodRifle.nodWalker.global_position)
		Kind.BLINK:
			_blink(vc3BlinksTo)
		Kind.LIFE:
			fltLife = resMagic.fltLifeLasts
			intLifeSlot = _slot()
			nodRing.send(nodRifle.nodWalker.global_position, resMagic.fltLifeReach, ARR_COLOURS[Kind.LIFE])
			_play("sense_life")
	cast_done.emit(enmKind)


## Where it leaves from: your free hand, or your eyes if that is in a wall.
func _hand() -> Vector3:
	var vc3Eye: Vector3 = nodCamera.global_position
	var vc3Hand: Vector3 = vc3Eye + nodCamera.global_basis.orthonormalized() * Vector3(0.15 if GameSettings.bolLeftHanded else -0.15, -0.07, -0.7)
	var vc3Past: Vector3 = vc3Hand + vc3Eye.direction_to(vc3Hand) * 0.15
	return vc3Hand if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3Eye, vc3Past, Combat.INT_SHOT_MASK)).is_empty() else vc3Eye


## The same for fire that is to get to vc3To: your eyes too if a corner stands between that and your hand, or it would burst there with the crosshair on a guard.
func _hand_to(vc3To: Vector3) -> Vector3:
	var vc3Hand: Vector3 = _hand()
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3Hand, vc3To, Combat.INT_SHOT_MASK))
	return vc3Hand if dicHit.is_empty() or (dicHit["position"] as Vector3).distance_to(vc3To) < FLT_SHORT else nodCamera.global_position


## What is in the middle of your view.
func _looked_at() -> Vector3:
	var vc3Eye: Vector3 = nodCamera.global_position
	var vc3Far: Vector3 = vc3Eye - nodCamera.global_basis.z.normalized() * FLT_AIMS
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3Eye, vc3Far, Combat.INT_SHOT_MASK))
	# Right before you the way from the hand would go off to the side.
	return dicHit["position"] as Vector3 if not dicHit.is_empty() and vc3Eye.distance_to(dicHit["position"] as Vector3) > 1.2 else vc3Far


func _throw_fire(vc3From: Vector3, vc3To: Vector3, nodBy: HitBody) -> void:
	var nodOut: FireBolt = arrBolts[0]
	for nodBolt: FireBolt in arrBolts: # One that is done; or else whichever burst longest ago.
		if nodBolt.fltSince > nodOut.fltSince and not nodBolt.bolFlies or nodOut.bolFlies:
			nodOut = nodBolt
	nodOut.go(vc3From, vc3To, nodBy)
	if nodBy != null:
		nodRifle.nodCombat.flew.emit(vc3From, vc3From, nodBy, resMagic.fltBoltLoud) # It is heard as a shot is.


func _on_burst(objBest: ShotHit, nodBy: HitBody) -> void:
	if objBest != null and nodBy == nodRifle.nodBody:
		nodRifle.landed.emit(objBest)


func _heal_round(vc3At: Vector3) -> void:
	nodRing.send(vc3At, resMagic.fltPulseReach, ARR_COLOURS[Kind.PULSE])
	nodPulseSound.global_position = vc3At + Vector3.UP
	nodPulseSound.play()
	if nodSquad != null:
		for nodBody: HitBody in _near(vc3At):
			nodBody.heal(resMagic.fltPulseHeals)


## Those of you on their feet whom a pulse from there reaches.
func _near(vc3At: Vector3) -> Array[HitBody]:
	return nodSquad.nodAbilities.bodies().filter(func(nodBody: HitBody) -> bool:
		return not nodBody.bolDown and nodBody.global_position.distance_to(vc3At) <= resMagic.fltPulseReach and absf(nodBody.global_position.y - vc3At.y) < ClassAbilities.FLT_FLOOR)


# ---------------------------------------------------------------- blinking

## Where a blink takes you: the spot you look at, or as near to it as there is room to stand, with nothing in between, not even glass. Only where you could
## walk to as well, so never past a locked door or off the building. INF: nowhere.
func find_spot() -> Vector3:
	var nodWalker: WalkController = nodRifle.nodWalker
	var vc3Eye: Vector3 = nodCamera.global_position
	var vc3Way: Vector3 = -nodCamera.global_basis.z.normalized()
	var dicHit: Dictionary = _ray(vc3Eye, vc3Eye + vc3Way * resMagic.fltBlinkFar)
	var fltFar: float = resMagic.fltBlinkFar
	if not dicHit.is_empty():
		fltFar = vc3Eye.distance_to(dicHit["position"] as Vector3) - 0.05
	while fltFar >= FLT_LEAST:
		var vc3Over: Vector3 = vc3Eye + vc3Way * fltFar
		fltFar -= FLT_NEARER
		var dicFloor: Dictionary = _ray(vc3Over, vc3Over + Vector3.DOWN * FLT_DOWN)
		if dicFloor.is_empty() or (dicFloor["normal"] as Vector3).y < 0.7:
			continue
		var vc3At: Vector3 = dicFloor["position"]
		if Vector2(vc3At.x - nodWalker.global_position.x, vc3At.z - nodWalker.global_position.z).length() < FLT_LEAST * 0.7 or not _has_room(vc3At):
			continue
		if nodSquad != null:
			if nodSquad.nodNav.nearest(vc3At).distance_to(vc3At) > FLT_OFF_MAP or nodSquad.nodNav.walk(nodWalker.global_position, vc3At, FLT_ON_FOOT) == INF:
				continue
		return vc3At
	return Vector3.INF


func _ray(vc3From: Vector3, vc3To: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, vc3To, nodRifle.nodWalker.collision_mask, [nodRifle.nodWalker.get_rid()]))


func _has_room(vc3At: Vector3) -> bool:
	var shpBody: CapsuleShape3D = CapsuleShape3D.new()
	shpBody.radius = FLT_STANDS
	shpBody.height = HitBody.FLT_TALL - 0.1
	var prmBody: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	prmBody.shape = shpBody
	prmBody.transform.origin = vc3At + Vector3.UP * (HitBody.FLT_TALL * 0.5 + 0.1)
	prmBody.collision_mask = nodRifle.nodWalker.collision_mask
	prmBody.exclude = [nodRifle.nodWalker.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(prmBody, 1).is_empty()


func _blink(vc3To: Vector3) -> void:
	var nodWalker: WalkController = nodRifle.nodWalker
	var vc3From: Vector3 = nodWalker.global_position
	nodWalker.teleport(Transform3D(nodWalker.global_basis, vc3To))
	vc3FlownFrom = vc3From - vc3To
	fltFlight = 1.0
	cbEyeOff.call(vc3FlownFrom)
	arrPuffs[0].global_position = vc3From + Vector3.UP
	arrPuffs[1].global_position = vc3To + Vector3.UP
	for nodPuff: GPUParticles3D in arrPuffs:
		nodPuff.restart()
	_play("blink")
	if nodSquad == null:
		return
	# Whoever knew of you, or had begun to notice you, stares at where you were and has to find you again.
	for nodBot: Fighter in nodSquad.nodFight.arrBots:
		if nodBot.bolAlert or nodBot.fltNotice > 0.0:
			nodBot.fool(nodRifle.nodBody)


func _end_flight() -> void:
	if fltFlight > 0.0:
		fltFlight = 0.0
		cbEyeOff.call(Vector3.ZERO)


# ---------------------------------------------------------------- the team by themselves

func _mind_team(fltDelta: float) -> void:
	for intI: int in range(nodSquad.arrMates.size()):
		arrRests[intI] = maxf(arrRests[intI] - fltDelta, 0.0)
		arrBoltWait[intI] = maxf(arrBoltWait[intI] - fltDelta, 0.0)
		if arrCasting[intI] < 0:
			continue
		arrCastIn[intI] -= fltDelta
		if not _can_cast(intI):
			arrCasting[intI] = -1
		elif arrCastIn[intI] <= 0.0:
			_let_go_by(intI, arrCasting[intI] as Kind)
			arrCasting[intI] = -1
	fltThink -= fltDelta
	if fltThink > 0.0 or not resMagic.bolTeamCasts or not nodSquad.bolOut or nodSquad.bolSeated or bolRush:
		return
	fltThink = FLT_THINKS
	for intI: int in range(nodSquad.arrMates.size()):
		if arrCasting[intI] < 0 and arrRests[intI] <= 0.0 and _can_cast(intI):
			_consider(intI)


func _can_cast(intI: int) -> bool:
	var nodMate: TeamMate = nodSquad.arrMates[intI]
	return is_caster(intI + 1) and intI != nodSquad.nodDream.intIn and not nodMate.nodBody.bolDown and not nodMate.bolLeftBehind and nodMate.nodHelps == null


## A pulse if somebody near needs it, or else fire at whoever they fight, if that leaves enough for a pulse.
func _consider(intI: int) -> void:
	var nodMate: TeamMate = nodSquad.arrMates[intI]
	if arrMana[intI + 1] >= resMagic.fltPulseCost and _near(nodMate.global_position).any(func(nodBody: HitBody) -> bool: return nodBody.share() < resMagic.fltPulseUnder):
		_begin_by(intI, Kind.PULSE, nodMate.nodBody.eye() - nodMate.global_basis.z * 5.0)
		return
	if arrBoltWait[intI] > 0.0 or arrMana[intI + 1] < resMagic.fltBoltCost + resMagic.fltPulseCost or not _has_target(nodMate) or nodMate.fltSeen < nodMate.resFighter.fltReacts:
		return
	arrBoltWait[intI] = randf_range(resMagic.vc2BoltEvery.x, resMagic.vc2BoltEvery.y)
	_begin_by(intI, Kind.BOLT, nodMate.nodFoe.eye())


func _has_target(nodMate: TeamMate) -> bool:
	if not nodSquad.bolLoose or not nodMate.bolAlert or not nodMate.bolSees or nodMate.nodFoe == null or nodMate.nodFoe.bolDown:
		return false
	var fltFar: float = nodMate.nodFoe.chest().distance_to(nodMate.nodBody.eye())
	return fltFar > VC2_MATE_BOLT.x and fltFar < VC2_MATE_BOLT.y and nodSquad.nodFight.is_clear(nodMate.nodBody.eye(), nodMate.nodFoe.chest())


func _begin_by(intI: int, enmKind: Kind, vc3Toward: Vector3) -> void:
	arrCasting[intI] = enmKind
	arrCastIn[intI] = FLT_MATE_GOES_OFF
	arrRests[intI] = FLT_MATE_RESTS
	var nodPerson: PersonAnimator = nodSquad.arrMates[intI].nodPerson
	if nodPerson != null:
		nodPerson.signal_with(PersonAnimator.Sign.CAST, vc3Toward)


func _let_go_by(intI: int, enmKind: Kind) -> void:
	var nodMate: TeamMate = nodSquad.arrMates[intI]
	if enmKind == Kind.BOLT and not _has_target(nodMate): # Gone behind something meanwhile.
		return
	arrMana[intI + 1] -= resMagic.cost(enmKind)
	if enmKind == Kind.PULSE:
		_heal_round(nodMate.global_position)
		return
	var vc3Eye: Vector3 = nodMate.nodBody.eye()
	var vc3To: Vector3 = nodMate.nodFoe.chest() + Vector3(randf_range(-0.25, 0.25), randf_range(-0.25, 0.25), randf_range(-0.25, 0.25))
	_throw_fire(vc3Eye + vc3Eye.direction_to(vc3To) * 0.6 + Vector3.DOWN * 0.15, vc3To, nodMate.nodBody)


# ---------------------------------------------------------------- what you see of it

func _process(fltDelta: float) -> void:
	fltNote = maxf(fltNote - fltDelta, 0.0)
	_point(fltDelta)
	if fltFlight > 0.0:
		fltFlight = maxf(fltFlight - fltDelta / FLT_FLIGHT, 0.0)
		cbEyeOff.call(vc3FlownFrom * smoothstep(0.0, 1.0, fltFlight))
	var nodArms: OwnArms = nodRifle.nodArms
	nodArms.cast(intCasts, fltDelta)
	var fltShine: float = sin(PI * clampf(fltCastFor / FLT_TAKES, 0.0, 1.0)) if intCasts >= 0 else 0.0
	nodGlow.visible = fltShine > 0.02 and nodRifle.bolReady
	nodGlow.position = nodArms.palm() + Vector3(0.0, 0.02, -0.05)
	nodGlow.scale = Vector3.ONE * maxf(fltShine, 0.01)
	for nodOne: KeyDial in [nodDial, nodCasterDial] as Array[KeyDial]:
		if KeyDial.nodHeld == nodOne:
			_price(nodOne.objList)


## Beside each on the menu: what it costs, or how long until it is ready.
func _price(objList: DialList) -> void:
	for objChoice: DialList.Choice in objList.arrUsual:
		if objChoice.intWhich != INT_SKILL:
			objChoice.strNote = str(roundi(resMagic.cost(objChoice.intWhich as Kind)))
			continue
		var fltLeft: float = nodSquad.nodAbilities.arrWait[nodSquad.nodDream.intIn]
		objChoice.strNote = "%d s" % ceili(fltLeft) if fltLeft > 0.0 else ""


## While you hold the key with the blink on it: a ring where you would get to.
func _point(fltDelta: float) -> void:
	var nodNow: KeyDial = dial()
	bolPoints = nodNow != null and nodNow.is_pointing()
	if not bolPoints:
		nodSpot.hide()
		fltLookWait = 0.0
		return
	fltLookWait -= fltDelta / maxf(Engine.time_scale, 0.01)
	if fltLookWait <= 0.0:
		fltLookWait = FLT_LOOK_EVERY
		vc3Spot = find_spot()
	nodSpot.visible = vc3Spot != Vector3.INF
	if nodSpot.visible:
		nodSpot.global_position = vc3Spot + Vector3.UP * 0.05
		matSpot.albedo_color = ARR_COLOURS[Kind.BLINK] * 2.2 if can_pay(Kind.BLINK) else Squad.COL_RING_BAD


func _make_looks() -> void:
	matSpot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mshSpot: TorusMesh = TorusMesh.new()
	mshSpot.inner_radius = 0.38
	mshSpot.outer_radius = 0.46
	mshSpot.material = matSpot
	nodSpot = MeshInstance3D.new()
	nodSpot.mesh = mshSpot
	nodSpot.top_level = true
	nodSpot.visible = false
	nodSpot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodSpot)
	for intI: int in range(2):
		var nodPuff: GPUParticles3D = Blast._bits(18, 0.55, Vector2(0.4, 2.2), Vector2(0.5, 1.1), [Color(0.16, 0.05, 0.3, 0.8), Color(0.3, 0.1, 0.55, 0.0)], false, 0.3)
		nodPuff.top_level = true
		add_child(nodPuff)
		arrPuffs.append(nodPuff)
	matGlow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matGlow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matGlow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	matGlow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	matGlow.billboard_keep_scale = true
	matGlow.albedo_texture = _round_glow()
	var mshGlow: QuadMesh = QuadMesh.new()
	mshGlow.size = Vector2(0.17, 0.17)
	mshGlow.material = matGlow
	nodGlow = MeshInstance3D.new()
	nodGlow.mesh = mshGlow
	nodGlow.layers = RifleModel.INT_RENDER_LAYER
	nodGlow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodGlow.visible = false
	nodCamera.add_child(nodGlow)


static func _round_glow() -> GradientTexture2D:
	var resFade: Gradient = Gradient.new()
	resFade.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	var texOut: GradientTexture2D = GradientTexture2D.new()
	texOut.gradient = resFade
	texOut.fill = GradientTexture2D.FILL_RADIAL
	texOut.fill_from = Vector2(0.5, 0.5)
	texOut.fill_to = Vector2(1.0, 0.5)
	return texOut
