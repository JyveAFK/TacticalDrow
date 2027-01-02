class_name Spells
extends Node3D
## Magic: mana, and the spells that take it. A fire bolt, a healing pulse for all of you near, a blink to a spot you look at, and sensing who is alive, through walls (Senses shows them). They are on a dial
## on the key that also has the classes' skills (KeyDial, ClassAbilities): in your own body the spells; in a mate who casts (TeamClass.bolCasts) their skill and
## then the spells; in any other mate only their skill, which is ClassAbilities' own business.
##
## Each who casts has a pool of their own, which goes on filling while you are elsewhere. Casters of the team use the bolt and the pulse by themselves too. What it all
## costs and does: MagicSettings. Another spell: a name in Kind, a line in _choices(), its cost in MagicSettings, and what it does in _let_go().
##
## The two Suppressors hold guards up from here too, only with you in them. Magic: a snare (SnareField), a slow and a disease cloud (Grenades), for mana. Tech: sticky foam, which does
## as the snare, from a few cans, and the brain jammer, which does as the slow all round whoever switched it on, and then has to charge. Which of it a class has: TeamClass.arrTricks.
## The necromancer's spells are cast and paid for here; the rest is Necromancy's.

signal cast_done(enmKind: Kind)

enum Kind { BOLT, PULSE, BLINK, LIFE, SNARE, SLOW, DISEASE, FOAM, JAMMER, RAISE, LIFE_TAP, MAGIC_TAP, ABSORB }

## On a caster's dial: what their class can do.
const INT_SKILL: int = -1
const ARR_NAMES: Array[String] = ["Fire bolt", "Healing pulse", "Blink", "Sense life", "Snare", "Slow", "Disease cloud", "Sticky foam", "Brain jammer", "Raise one", "Life tap", "Magic tap", "Re-absorb"]
const ARR_COLOURS: Array[Color] = [Color(1.0, 0.5, 0.15), Color(0.2, 1.0, 0.45), Color(0.62, 0.35, 1.0), Color(1.0, 0.3, 0.5), Color(0.7, 0.3, 1.0), Color(0.5, 0.6, 1.0), Color(0.55, 0.85, 0.2), Color(1.0, 0.8, 0.4), Color(0.3, 0.7, 1.0), Necromancy.COL_DEATH, Necromancy.COL_LIFE, Necromancy.COL_MAGIC, Necromancy.COL_DEATH]
const COL_MANA: Color = Color(0.35, 0.55, 1.0)
const INT_BOLTS: int = 8
## Put down on the floor at a spot you look at.
const ARR_PUT_DOWN: Array[Kind] = [Kind.SNARE, Kind.SLOW, Kind.DISEASE, Kind.FOAM]
## The necromancer's: what they do, and to whom, is Necromancy's.
const ARR_DEATH: Array[Kind] = [Kind.RAISE, Kind.LIFE_TAP, Kind.MAGIC_TAP, Kind.ABSORB]
const INT_FIELDS: int = 6
const INT_LOBS: int = 4
## How far under what you look at the floor may be, and how far before a wall the spot is, metres.
const FLT_UNDER: float = 6.0
const FLT_OFF_WALL: float = 0.3
## The jammer's ring goes out this often, seconds.
const FLT_JAM_RING: float = 1.0
## Over the heads of those who are slowed: a ring, this far over their eyes, metres, turning this fast, radians a second.
const FLT_MARK_UP: float = 0.36
const FLT_MARK_TURNS: float = 2.5
const INT_MARKS: int = 24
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
## And when it goes off: raising somebody takes long.
var fltGoesOff: float = FLT_GOES_OFF
var vc3BlinksTo: Vector3 = Vector3.INF
## While you point: where you would get to, or INF.
var vc3Spot: Vector3 = Vector3.INF
var bolPoints: bool = false
var enmPointed: Kind = Kind.BLINK
var fltLookWait: float = 0.0
## Sensing life goes on for this much longer, seconds, for whoever cast it.
var fltLife: float = 0.0
var intLifeSlot: int = 0
var vc3FlownFrom: Vector3 = Vector3.ZERO
var fltFlight: float = 0.0
## Where what you are casting is put down.
var vc3PutsTo: Vector3 = Vector3.INF
## The tech Suppressor's, by pool as arrMana: cans left; how much longer the jammer goes on, and until it can again, seconds.
var arrCans: Array[int] = []
var arrJams: Array[float] = []
var arrJamWait: Array[float] = []
var arrJamRings: Array[PulseRing] = []
var arrFields: Array[SnareField] = []
var arrLobs: Array[Lob] = []
var nodReach: MeshInstance3D
var nodMarks: MultiMeshInstance3D
var fltClock: float = 0.0
var nodPutSound: AudioStreamPlayer3D
var nodJamSound: AudioStreamPlayer3D
var strNote: String = ""
## It says what worked, not why something didn't.
var bolGoodNote: bool = false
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
		for strKey: String in TeamClass.DIC_ALL: # All there are, for the setup screen.
			if not TeamClass.of(strKey).arrTricks.is_empty():
				caster_list(TeamClass.of(strKey))
		nodCasterDial.setup(caster_list(TeamClass.of("healer")), func() -> bool: return is_ready() and is_out())
		nodCasterDial.chosen.connect(_on_chosen)
		nodSquad.nodDream.walked.connect(_on_walked)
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
	nodPulseSound = _make_sound("pulse", 8.0)
	nodPutSound = _make_sound("snare", 7.0)
	nodPutSound.max_polyphony = 3
	nodJamSound = _make_sound("jammer", 5.0)
	refill()


func _make_sound(strSound: String, fltLoud: float) -> AudioStreamPlayer3D:
	var nodOut: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	nodOut.stream = load("res://drow/sound/%s.wav" % strSound) as AudioStream
	nodOut.bus = &"Effects"
	nodOut.unit_size = fltLoud
	nodOut.max_distance = 60.0
	nodOut.top_level = true
	add_child(nodOut)
	return nodOut


## Into another body: what is on the key there.
func _on_walked(_intTo: int, _bolPushed: bool) -> void:
	_break_off()
	if KeyDial.nodHeld == nodCasterDial:
		nodCasterDial.call_off()
	if is_out() and has_key():
		nodCasterDial.objList = caster_list(_class_in(_slot()))


static func _choices() -> Array[DialList.Choice]:
	return [
		DialList.Choice.new(Kind.BOLT, "fire_bolt", ARR_NAMES[Kind.BOLT], "Flies where you look, and burns whoever it hits and those beside them. Your team is safe from it."),
		DialList.Choice.new(Kind.BLINK, "blink", ARR_NAMES[Kind.BLINK], "At once to the spot you look at. Guards go on staring at where you were, unless they hear you.", true),
		DialList.Choice.new(Kind.PULSE, "pulse", ARR_NAMES[Kind.PULSE], "Some health for all of you who are near. It gets nobody up."),
		DialList.Choice.new(Kind.LIFE, "life", ARR_NAMES[Kind.LIFE], "For a while you see everybody near who is alive, through walls and smoke."),
	]


## What is on the key in your own body, as the game comes.
static func spells_list() -> DialList:
	var objOut: DialList = DialList.shared("spells", "Your spells", "drow_ability", _choices())
	var arrNow: Array[DialList.Choice] = _choices() + learned()
	if arrNow.size() != objOut.arrUsual.size() or not arrNow.all(func(objNow: DialList.Choice) -> bool: return objOut.arrUsual.any(func(objWas: DialList.Choice) -> bool: return objWas.strKey == objNow.strKey)):
		var pckOrder: PackedStringArray = objOut.keys()
		objOut.arrUsual = arrNow
		objOut.arrange(pckOrder)
	return objOut


## What the campaign has taught you besides (Growth).
static func learned() -> Array[DialList.Choice]:
	var arrOut: Array[DialList.Choice] = []
	if Growth.is_on():
		Growth.waiting() # So that its file is read.
		arrOut.assign(_holding_up().filter(func(objChoice: DialList.Choice) -> bool: return Growth.arrSpells.has(objChoice.strKey)))
	return arrOut


## And in a mate with more than their skill: that first, unless arrTricks has a place for it ("skill"), and then what their class has (TeamClass.arrTricks).
static func caster_list(resClass: TeamClass) -> DialList:
	var arrSkill: Array[DialList.Choice] = [DialList.Choice.new(INT_SKILL, "skill", resClass.strAbility, "Their own skill: takes time to come back. %s" % resClass.strAbilityHint)]
	var arrAll: Array[DialList.Choice] = []
	if not resClass.arrTricks.has("skill"):
		arrAll.append_array(arrSkill)
	for strKey: String in resClass.arrTricks:
		arrAll.append_array((_choices() + _holding_up() + _with_the_dead() + arrSkill).filter(func(objChoice: DialList.Choice) -> bool: return objChoice.strKey == strKey))
	return DialList.shared(resClass.strDial, "In the %s" % resClass.strName.to_lower(), "drow_ability", arrAll)


## What only the Suppressors have.
static func _holding_up() -> Array[DialList.Choice]:
	return [
		DialList.Choice.new(Kind.SNARE, "snare", ARR_NAMES[Kind.SNARE], "Thorns out of the floor where you look: guards move much slower in them. Your team doesn't.", true),
		DialList.Choice.new(Kind.SLOW, "slow", ARR_NAMES[Kind.SLOW], "Guards round where you look react, turn and shoot slower for a while. They don't know where it came from.", true),
		DialList.Choice.new(Kind.DISEASE, "disease", ARR_NAMES[Kind.DISEASE], "A cloud where you look. Guards in it lose health, and go on losing it for a while after.", true),
		DialList.Choice.new(Kind.FOAM, "foam", ARR_NAMES[Kind.FOAM], "On the floor where you look: guards move much slower in it. Your team doesn't. A few cans for a mission.", true),
		DialList.Choice.new(Kind.JAMMER, "jammer", ARR_NAMES[Kind.JAMMER], "For a while guards all round you, behind walls too, react, turn and shoot slower. Then it has to charge."),
	]


## What only the necromancer has.
static func _with_the_dead() -> Array[DialList.Choice]:
	return [
		DialList.Choice.new(Kind.RAISE, "raise", ARR_NAMES[Kind.RAISE], "A fallen guard near you fights for you, with their own gun. It takes a while, and keeping them costs mana, more and more."),
		DialList.Choice.new(Kind.LIFE_TAP, "life_tap", ARR_NAMES[Kind.LIFE_TAP], "Life out of whoever you look at, for you and your pets. With one pet it gets most of its health back, with more each gets much less."),
		DialList.Choice.new(Kind.MAGIC_TAP, "magic_tap", ARR_NAMES[Kind.MAGIC_TAP], "The magic in whoever you look at, once from each: mana for you, and your pet costs as little again as at first. It heals nobody."),
		DialList.Choice.new(Kind.ABSORB, "absorb", ARR_NAMES[Kind.ABSORB], "Your pets drop, and some of the mana in them comes back to you."),
	]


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


## The class of whoever has this pool, or null: you.
func _class_in(intSlot: int) -> TeamClass:
	return nodSquad.arrMates[intSlot - 1].resClass if intSlot > 0 and intSlot <= nodSquad.arrMates.size() else null


## On your feet, in somebody who has more on the key than a skill.
func is_ready() -> bool:
	return has_key() and nodRifle.bolReady and (nodSquad == null or nodSquad.is_ready())


## The key is ours now, not ClassAbilities' alone. The tech Suppressor's things are no magic: they work with that switched off too.
func has_key() -> bool:
	var resClass: TeamClass = _class_in(_slot())
	return is_caster(_slot()) or (resClass != null and not resClass.bolCasts and not resClass.arrTricks.is_empty())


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


## What whoever has this pool has gained between missions.
func _boosts(intSlot: int) -> Boosts:
	if nodSquad == null or nodSquad.arrMates.is_empty():
		return nodRifle.nodBody.objBoosts if nodRifle.nodBody != null and intSlot == 0 else Boosts.new()
	return (nodSquad.nodDream.home_body() if intSlot == 0 else nodSquad.nodDream.body_of(intSlot - 1)).objBoosts


## What a full one holds; yours, or whoever's you are in, without a number.
func pool(intSlot: int = -1) -> float:
	return MagicSettings.FLT_POOL * _boosts(intSlot if intSlot >= 0 else _slot()).more(&"mana") + fltTrinket


## Before a mission: full, with all that everybody has gained.
func take_boosts() -> void:
	spells_list()
	for intSlot: int in range(arrMana.size()):
		arrMana[intSlot] = pool(intSlot)
		arrCans[intSlot] = resMagic.intCans + roundi(_boosts(intSlot).of(&"cans"))


## Everybody's pool is so much bigger, and has that much more in it now.
func wear_trinket(fltMore: float) -> void:
	fltTrinket += fltMore
	for intSlot: int in range(arrMana.size()):
		arrMana[intSlot] += fltMore


func can_pay(enmKind: Kind) -> bool:
	match enmKind:
		Kind.FOAM:
			return arrCans[_slot()] > 0
		Kind.JAMMER:
			return arrJamWait[_slot()] <= 0.0
	return mana() >= resMagic.cost(enmKind)


## What it takes, in a word: mana, how many are left, or how long until it is ready.
func price(enmKind: Kind) -> String:
	match enmKind:
		Kind.FOAM:
			return "%d left" % arrCans[_slot()]
		Kind.JAMMER:
			if arrJams[_slot()] > 0.0:
				return "on"
			return "%d s" % ceili(arrJamWait[_slot()]) if arrJamWait[_slot()] > 0.0 else ""
	return str(roundi(resMagic.cost(enmKind))) if resMagic.cost(enmKind) > 0.0 else ""


## Why it can't be paid for.
func _lacks(enmKind: Kind) -> String:
	match enmKind:
		Kind.FOAM:
			return "No foam left"
		Kind.JAMMER:
			return "%s: %d s more" % [ARR_NAMES[enmKind], ceili(arrJamWait[_slot()])]
	return "Not enough mana for a %s: %d of %d" % [ARR_NAMES[enmKind].to_lower(), floori(mana()), ceili(resMagic.cost(enmKind))]


func _note(strNew: String, bolGood: bool = false) -> void:
	strNote = strNew
	bolGoodNote = bolGood
	fltNote = FLT_NOTE


# ---------------------------------------------------------------- before and after a mission

func refill() -> void:
	arrMana.resize(1 + Squad.INT_MATES)
	fltTrinket = 0.0
	arrMana.fill(MagicSettings.FLT_POOL)
	arrRests.resize(Squad.INT_MATES)
	arrRests.fill(0.0)
	arrBoltWait.resize(Squad.INT_MATES)
	arrBoltWait.fill(0.0)
	arrCasting.resize(Squad.INT_MATES)
	arrCasting.fill(-1)
	arrCastIn.resize(Squad.INT_MATES)
	arrCastIn.fill(0.0)
	arrCans.resize(1 + Squad.INT_MATES)
	arrCans.fill(resMagic.intCans)
	arrJams.resize(1 + Squad.INT_MATES)
	arrJams.fill(0.0)
	arrJamWait.resize(1 + Squad.INT_MATES)
	arrJamWait.fill(0.0)
	for nodField: SnareField in arrFields:
		nodField.clear()
	for nodLob: Lob in arrLobs:
		nodLob.clear()
	for nodOut: PulseRing in arrJamRings:
		nodOut.hide()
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
	for nodThing: Node3D in [nodRing, nodSpot, nodPulseSound, nodPutSound, nodJamSound, nodReach] as Array[Node3D]:
		nodThing.global_position -= vc3Offset
	for nodField: SnareField in arrFields:
		nodField.global_position -= vc3Offset
	for nodOut: PulseRing in arrJamRings:
		nodOut.global_position -= vc3Offset
	for nodLob: Lob in arrLobs:
		nodLob.shift(vc3Offset)
	vc3PutsTo -= vc3Offset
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
	if not is_ready() or intCasts >= 0 or nodRifle.bolThrowing:
		return
	if not can_pay(enmKind):
		_note(_lacks(enmKind))
		_play("fizzle")
		return
	if enmKind == Kind.BLINK:
		vc3BlinksTo = find_spot()
		if vc3BlinksTo == Vector3.INF:
			_note("Nowhere to blink to there")
			_play("fizzle")
			return
	if enmKind in ARR_PUT_DOWN:
		vc3PutsTo = find_floor()
		if vc3PutsTo == Vector3.INF:
			_note("No floor there")
			_play("fizzle")
			return
	if enmKind in ARR_DEATH:
		var strWhy: String = nodSquad.nodNecromancy.aim(_slot() - 1, enmKind)
		if strWhy != "":
			_note(strWhy)
			_play("fizzle")
			return
	intCasts = enmKind
	fltCastFor = 0.0
	fltGoesOff = nodSquad.nodNecromancy.rite_seconds(_slot() - 1) if enmKind == Kind.RAISE else FLT_GOES_OFF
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
		arrMana[intSlot] = minf(arrMana[intSlot] + fltDelta * pool(intSlot) * _boosts(intSlot).more(&"refill") / maxf(resMagic.fltRefill, 0.1) * (resMagic.fltRush if bolRush else 1.0), pool(intSlot))
	fltLife = maxf(fltLife - fltDelta, 0.0)
	if nodSquad != null and resMagic.bolOn:
		_mind_team(fltDelta)
	if nodSquad != null:
		_mind_jammers(fltDelta)
	if intCasts < 0:
		return
	if not is_ready(): # You went down, or left.
		_break_off()
		return
	var bolWent: bool = fltCastFor >= fltGoesOff
	if intCasts == Kind.RAISE and not bolWent and not nodSquad.nodNecromancy.can_go_on(_slot() - 1):
		_note("Too far from the body")
		_play("fizzle")
		_break_off()
		return
	fltCastFor += fltDelta * (nodRifle.nodBody.objHinders.wits() if nodRifle.nodBody != null else 1.0) # Slowed, you cast slower.
	if not bolWent and fltCastFor >= fltGoesOff:
		_let_go(intCasts as Kind)
	if fltCastFor >= fltGoesOff + FLT_TAKES - FLT_GOES_OFF:
		intCasts = -1
		nodRifle.bolCasts = false


## Somebody is being raised by this mate, you in them or not; and how far that is, 0 to 1.
func is_raising(intMate: int) -> bool:
	return intCasts == Kind.RAISE and fltCastFor < fltGoesOff if intMate == nodSquad.nodDream.intIn else arrCasting[intMate] == Kind.RAISE


func raised_share(intMate: int) -> float:
	var fltDone: float = fltCastFor if intMate == nodSquad.nodDream.intIn else nodSquad.nodNecromancy.rite_seconds(intMate) - arrCastIn[intMate]
	return clampf(fltDone / maxf(nodSquad.nodNecromancy.rite_seconds(intMate), 0.1), 0.0, 1.0)


func _let_go(enmKind: Kind) -> void:
	arrMana[_slot()] = maxf(arrMana[_slot()] - resMagic.cost(enmKind), 0.0) # Pets may have taken some meanwhile.
	var objBoosts: Boosts = _boosts(_slot())
	match enmKind:
		Kind.BOLT:
			var vc3To: Vector3 = _looked_at()
			_throw_fire(_hand_to(vc3To), vc3To, nodRifle.nodBody)
			nodRifle.vc2Kick += Vector2(randf_range(-0.3, 0.3), 1.0) * 0.012
		Kind.PULSE:
			_heal_round(nodRifle.nodWalker.global_position, objBoosts)
		Kind.BLINK:
			_blink(vc3BlinksTo)
		Kind.LIFE:
			fltLife = resMagic.fltLifeLasts * objBoosts.more(&"spell_lasts")
			intLifeSlot = _slot()
			nodRing.send(nodRifle.nodWalker.global_position, resMagic.fltLifeReach, ARR_COLOURS[Kind.LIFE])
			_play("sense_life")
		Kind.SNARE, Kind.FOAM:
			_throw_lob(enmKind, func(vc3At: Vector3) -> bool: return _lay(vc3At, enmKind == Kind.FOAM, objBoosts))
		Kind.DISEASE:
			var nodGrenades: Grenades = nodSquad.nodFight.nodGrenades
			var nodCloud: GasCloud = nodGrenades.brew(vc3PutsTo)
			_throw_lob(enmKind, func(vc3At: Vector3) -> bool: return _let_disease_out(nodGrenades, nodCloud, vc3At))
		Kind.SLOW:
			_slow_round(vc3PutsTo, objBoosts)
		Kind.JAMMER:
			arrJams[_slot()] = resMagic.fltJamLasts * objBoosts.more(&"spell_lasts")
			arrJamWait[_slot()] = resMagic.fltJamCools
		Kind.RAISE, Kind.LIFE_TAP, Kind.MAGIC_TAP, Kind.ABSORB:
			nodSquad.nodNecromancy.let_go(_slot() - 1, enmKind)
	if enmKind == Kind.FOAM:
		arrCans[_slot()] -= 1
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


func _heal_round(vc3At: Vector3, objBoosts: Boosts) -> void:
	nodRing.send(vc3At, resMagic.fltPulseReach, ARR_COLOURS[Kind.PULSE])
	nodPulseSound.global_position = vc3At + Vector3.UP
	nodPulseSound.play()
	if nodSquad != null:
		for nodBody: HitBody in _near(vc3At):
			nodBody.heal(resMagic.fltPulseHeals * objBoosts.more(&"spells"))


## Those of you on their feet whom a pulse from there reaches.
func _near(vc3At: Vector3) -> Array[HitBody]:
	return nodSquad.nodAbilities.bodies().filter(func(nodBody: HitBody) -> bool:
		return not nodBody.bolDown and nodBody.global_position.distance_to(vc3At) <= resMagic.fltPulseReach and absf(nodBody.global_position.y - vc3At.y) < ClassAbilities.FLT_FLOOR)


# ---------------------------------------------------------------- holding guards up

## The floor at what you look at: at somebody's feet, or before a wall; no further than you can put something down. INF: there is none.
func find_floor() -> Vector3:
	var vc3Eye: Vector3 = nodCamera.global_position
	var vc3At: Vector3 = vc3Eye - nodCamera.global_basis.z.normalized() * resMagic.fltPutsFar
	var phyHere: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var dicHit: Dictionary = phyHere.intersect_ray(PhysicsRayQueryParameters3D.create(vc3Eye, vc3At, Combat.INT_SHOT_MASK | Tower.INT_GLASS_LAYER))
	if not dicHit.is_empty():
		var nodWho: HitBody = dicHit["collider"] as HitBody
		vc3At = nodWho.chest() if nodWho != null else (dicHit["position"] as Vector3) + (dicHit["normal"] as Vector3) * FLT_OFF_WALL
	var dicFloor: Dictionary = phyHere.intersect_ray(PhysicsRayQueryParameters3D.create(vc3At, vc3At + Vector3.DOWN * FLT_UNDER, SnareField.INT_MASK))
	return dicFloor["position"] as Vector3 if not dicFloor.is_empty() and (dicFloor["normal"] as Vector3).y > 0.7 else Vector3.INF


## How far it goes from the spot it is put down at, metres; a cloud goes where there is room.
func reach_of(enmKind: Kind) -> float:
	match enmKind:
		Kind.SNARE, Kind.FOAM:
			return resMagic.fltSnareReach
		Kind.SLOW:
			return resMagic.fltSlowReach
	return 1.0


## cbLands: func(vc3At: Vector3) -> bool, as Lob's.
func _throw_lob(enmKind: Kind, cbLands: Callable) -> void:
	var nodOut: Lob = arrLobs[0]
	for nodLob: Lob in arrLobs:
		if nodLob.is_idle():
			nodOut = nodLob
	nodOut.go(_hand(), vc3PutsTo, ARR_COLOURS[enmKind], func() -> bool: return bool(cbLands.call(nodOut.vc3To))) # The floating origin may have moved it.
	_play("lob")


func _sound_at(nodSoundHere: AudioStreamPlayer3D, strSound: String, vc3At: Vector3) -> void:
	nodSoundHere.global_position = vc3At + Vector3.UP
	nodSoundHere.stream = load("res://drow/sound/%s.wav" % strSound) as AudioStream
	nodSoundHere.pitch_scale = randf_range(0.95, 1.05)
	nodSoundHere.play()


func _lay(vc3At: Vector3, bolFoam: bool, objBoosts: Boosts) -> bool:
	var nodField: SnareField = arrFields[0]
	for nodOther: SnareField in arrFields: # One that is free, or else the oldest.
		if (nodOther.is_idle() and not nodField.is_idle()) or (nodOther.is_idle() == nodField.is_idle() and nodOther.fltAge > nodField.fltAge):
			nodField = nodOther
	nodField.lay(vc3At, resMagic.fltSnareReach, resMagic.fltSnareLasts * objBoosts.more(&"spell_lasts"), _holds(resMagic.fltSnareBy, objBoosts), HitBody.Party.TEAM, bolFoam)
	_sound_at(nodPutSound, "foam" if bolFoam else "snare", vc3At)
	nodSquad.nodFight.noise(nodRifle.nodBody, vc3At, resMagic.fltSnareHeard)
	return true


func _let_disease_out(nodGrenades: Grenades, nodCloud: GasCloud, vc3At: Vector3) -> bool:
	if not nodGrenades.let_disease_out(nodCloud, vc3At):
		return false
	_sound_at(nodPutSound, "disease", vc3At)
	return true


## The share of their speed it takes, never all of it. fltBy: per cent.
static func _holds(fltBy: float, objBoosts: Boosts) -> float:
	return minf(fltBy * 0.01 * objBoosts.more(&"spells"), maxf(0.95, fltBy * 0.01))


## At once, and it stays on them wherever they go.
func _slow_round(vc3At: Vector3, objBoosts: Boosts) -> void:
	nodRing.send(vc3At, resMagic.fltSlowReach, ARR_COLOURS[Kind.SLOW])
	_sound_at(nodPutSound, "slow", vc3At)
	for nodBody: HitBody in nodSquad.nodFight.foes_of(HitBody.Party.TEAM):
		if _is_round(nodBody, vc3At, resMagic.fltSlowReach) and nodSquad.nodFight.is_clear(vc3At + Vector3.UP * 1.3, nodBody.chest()):
			nodBody.objHinders.put(Hindrance.Kind.SLOW, _holds(resMagic.fltSlowBy, objBoosts), resMagic.fltSlowLasts * objBoosts.more(&"spell_lasts"))


## On the same floor, and that near.
static func _is_round(nodBody: HitBody, vc3At: Vector3, fltReach: float) -> bool:
	return nodBody.global_position.distance_to(vc3At) < fltReach and absf(nodBody.global_position.y - vc3At.y) < ClassAbilities.FLT_FLOOR


## They go along with whoever switched them on, whether you are still in them or not.
func _mind_jammers(fltDelta: float) -> void:
	for intSlot: int in range(1, mini(arrJams.size(), nodSquad.arrMates.size() + 1)):
		arrJamWait[intSlot] = maxf(arrJamWait[intSlot] - fltDelta, 0.0)
		if arrJams[intSlot] <= 0.0:
			continue
		var nodBy: HitBody = nodSquad.nodDream.body_of(intSlot - 1)
		var fltWas: float = arrJams[intSlot]
		arrJams[intSlot] = maxf(fltWas - fltDelta, 0.0) if not nodBy.bolDown else 0.0
		if arrJams[intSlot] <= 0.0:
			continue
		if ceili(fltWas / FLT_JAM_RING) != ceili(arrJams[intSlot] / FLT_JAM_RING) or fltWas >= resMagic.fltJamLasts * _boosts(intSlot).more(&"spell_lasts"):
			arrJamRings[intSlot - 1].send(nodBy.global_position, resMagic.fltJamReach, ARR_COLOURS[Kind.JAMMER] * 0.6)
			_sound_at(nodJamSound, "jammer", nodBy.global_position)
		for nodBody: HitBody in nodSquad.nodFight.foes_of(HitBody.Party.TEAM):
			if _is_round(nodBody, nodBy.global_position, resMagic.fltJamReach):
				nodBody.objHinders.jam(_holds(resMagic.fltSlowBy, _boosts(intSlot)), 0.5)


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
		arrCastIn[intI] -= fltDelta * nodSquad.arrMates[intI].nodBody.objHinders.wits()
		if not _can_cast(intI) or (arrCasting[intI] == Kind.RAISE and not nodSquad.nodNecromancy.can_go_on(intI)):
			arrCasting[intI] = -1
		elif arrCastIn[intI] <= 0.0:
			_let_go_by(intI, arrCasting[intI] as Kind)
			arrCasting[intI] = -1
		elif arrCasting[intI] == Kind.RAISE and nodSquad.arrMates[intI].can_sign() and not nodSquad.arrMates[intI].nodPerson.is_signing(): # The hand goes on.
			nodSquad.arrMates[intI].nodPerson.signal_with(PersonAnimator.Sign.CAST, nodSquad.nodNecromancy.aimed_at(intI, Kind.RAISE))
	fltThink -= fltDelta
	if fltThink > 0.0 or not resMagic.bolTeamCasts or not nodSquad.bolOut or nodSquad.bolSeated or bolRush:
		return
	fltThink = FLT_THINKS
	for intI: int in range(nodSquad.arrMates.size()):
		if arrCasting[intI] < 0 and arrRests[intI] <= 0.0 and _can_cast(intI):
			_consider(intI)


func _can_cast(intI: int) -> bool:
	var nodMate: TeamMate = nodSquad.arrMates[intI]
	return is_caster(intI + 1) and (nodMate.resClass.arrTricks.has("pulse") or nodSquad.nodNecromancy.is_one(intI)) and intI != nodSquad.nodDream.intIn and not nodMate.nodBody.bolDown and not nodMate.bolLeftBehind and nodMate.nodHelps == null


## A pulse if somebody near needs it, or else fire at whoever they fight, if that leaves enough for a pulse.
func _consider(intI: int) -> void:
	var nodMate: TeamMate = nodSquad.arrMates[intI]
	if nodSquad.nodNecromancy.is_one(intI):
		var intKind: int = nodSquad.nodNecromancy.consider(intI)
		if intKind >= 0:
			_begin_by(intI, intKind as Kind, nodSquad.nodNecromancy.aimed_at(intI, intKind as Kind))
			if intKind == Kind.RAISE:
				arrCastIn[intI] = nodSquad.nodNecromancy.rite_seconds(intI)
		return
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
	arrMana[intI + 1] = maxf(arrMana[intI + 1] - resMagic.cost(enmKind), 0.0)
	if enmKind in ARR_DEATH:
		nodSquad.nodNecromancy.let_go(intI, enmKind)
		return
	if enmKind == Kind.PULSE:
		_heal_round(nodMate.global_position, nodMate.nodBody.objBoosts)
		return
	var vc3Eye: Vector3 = nodMate.nodBody.eye()
	var vc3To: Vector3 = nodMate.nodFoe.chest() + Vector3(randf_range(-0.25, 0.25), randf_range(-0.25, 0.25), randf_range(-0.25, 0.25))
	_throw_fire(vc3Eye + vc3Eye.direction_to(vc3To) * 0.6 + Vector3.DOWN * 0.15, vc3To, nodMate.nodBody)


# ---------------------------------------------------------------- what you see of it

func _process(fltDelta: float) -> void:
	fltNote = maxf(fltNote - fltDelta, 0.0)
	_point(fltDelta)
	_mark_slowed(fltDelta)
	if fltFlight > 0.0:
		fltFlight = maxf(fltFlight - fltDelta / FLT_FLIGHT, 0.0)
		cbEyeOff.call(vc3FlownFrom * smoothstep(0.0, 1.0, fltFlight))
	var nodArms: OwnArms = nodRifle.nodArms
	nodArms.cast(intCasts, fltDelta)
	var fltShine: float = sin(PI * clampf(fltCastFor / (fltGoesOff + FLT_TAKES - FLT_GOES_OFF), 0.0, 1.0)) if intCasts >= 0 else 0.0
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
			objChoice.strNote = price(objChoice.intWhich as Kind)
			continue
		var fltLeft: float = nodSquad.nodAbilities.arrWait[nodSquad.nodDream.intIn]
		objChoice.strNote = "%d s" % ceili(fltLeft) if fltLeft > 0.0 else ""


## Who is slowed has a ring turning over their head.
func _mark_slowed(fltDelta: float) -> void:
	if nodSquad == null:
		return
	fltClock = fmod(fltClock + fltDelta * FLT_MARK_TURNS, TAU)
	var basTilt: Basis = Basis(Vector3.UP, fltClock) * Basis(Vector3.RIGHT, 0.35)
	var intMany: int = 0
	for nodBody: HitBody in nodSquad.nodFight.arrBodies:
		if intMany < INT_MARKS and nodBody != nodRifle.nodBody and not nodBody.bolDown and nodBody.objHinders.is_on(Hindrance.Kind.SLOW):
			nodMarks.multimesh.set_instance_transform(intMany, Transform3D(basTilt, nodBody.eye() + Vector3.UP * FLT_MARK_UP))
			intMany += 1
	nodMarks.multimesh.visible_instance_count = intMany
	nodMarks.visible = intMany > 0


## While you hold the key with something on it that goes to a spot: a ring where you would blink to, or round what you would put down.
func _point(fltDelta: float) -> void:
	var nodNow: KeyDial = dial()
	bolPoints = nodNow != null and nodNow.is_pointing()
	if not bolPoints:
		nodSpot.hide()
		nodReach.hide()
		fltLookWait = 0.0
		return
	var enmPicked: Kind = nodNow.picked().intWhich as Kind
	if enmPicked != enmPointed: # Another one: its spot at once.
		enmPointed = enmPicked
		fltLookWait = 0.0
	fltLookWait -= fltDelta / maxf(Engine.time_scale, 0.01)
	if fltLookWait <= 0.0:
		fltLookWait = FLT_LOOK_EVERY
		vc3Spot = find_spot() if enmPicked == Kind.BLINK else find_floor()
	nodSpot.visible = vc3Spot != Vector3.INF and enmPicked == Kind.BLINK
	nodReach.visible = vc3Spot != Vector3.INF and enmPicked != Kind.BLINK
	if vc3Spot != Vector3.INF:
		nodSpot.global_position = vc3Spot + Vector3.UP * 0.05
		nodReach.global_position = nodSpot.global_position
		nodReach.scale = Vector3(reach_of(enmPicked), 1.0, reach_of(enmPicked))
		matSpot.albedo_color = ARR_COLOURS[enmPicked] * 2.2 if can_pay(enmPicked) else Squad.COL_RING_BAD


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
	var mshReach: TorusMesh = TorusMesh.new()
	mshReach.inner_radius = 0.985
	mshReach.outer_radius = 1.0
	mshReach.rings = 48
	mshReach.ring_segments = 6
	mshReach.material = matSpot
	nodReach = MeshInstance3D.new()
	nodReach.mesh = mshReach
	nodReach.top_level = true
	nodReach.visible = false
	nodReach.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodReach)
	if nodSquad != null:
		_make_holding_up()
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


func _make_holding_up() -> void:
	for intI: int in range(INT_FIELDS):
		var nodField: SnareField = SnareField.new()
		nodField.nodFight = nodSquad.nodFight
		add_child(nodField)
		arrFields.append(nodField)
	for intI: int in range(INT_LOBS):
		arrLobs.append(Lob.new())
		add_child(arrLobs[-1])
	for intI: int in range(Squad.INT_MATES):
		arrJamRings.append(PulseRing.new())
		add_child(arrJamRings[-1])
	var matMark: StandardMaterial3D = StandardMaterial3D.new()
	matMark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matMark.albedo_color = ARR_COLOURS[Kind.SLOW] * 2.0
	var mshMark: TorusMesh = TorusMesh.new()
	mshMark.inner_radius = 0.15
	mshMark.outer_radius = 0.175
	mshMark.rings = 20
	mshMark.ring_segments = 5
	mshMark.material = matMark
	nodMarks = MultiMeshInstance3D.new()
	nodMarks.multimesh = MultiMesh.new()
	nodMarks.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	nodMarks.multimesh.mesh = mshMark
	nodMarks.multimesh.instance_count = INT_MARKS
	nodMarks.top_level = true
	nodMarks.custom_aabb = AABB(Vector3.ONE * -1e4, Vector3.ONE * 2e4)
	nodMarks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodMarks.visible = false
	add_child(nodMarks)


static func _round_glow() -> GradientTexture2D:
	var resFade: Gradient = Gradient.new()
	resFade.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	var texOut: GradientTexture2D = GradientTexture2D.new()
	texOut.gradient = resFade
	texOut.fill = GradientTexture2D.FILL_RADIAL
	texOut.fill_from = Vector2(0.5, 0.5)
	texOut.fill_to = Vector2(1.0, 0.5)
	return texOut
