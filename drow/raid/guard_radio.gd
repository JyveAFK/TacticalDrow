class_name GuardRadio
extends Node
## A guard's radio, a part of RaidExplore: once you have one you hear, until the mission is over, who on your floor is on the move and where to, a line now and then, and your
## map shows it (RaidOverlay). Who stands still says nothing.
##
## In between they talk, as long as nobody on your floor is fighting: gossip about their bosses (ClanLore.arrGossip), which goes into the journal once you have heard all of it. Whoever fell is called after a
## while and doesn't answer, and with each of those the others get more nervous. Only how they talk changes, not how they fight. The words: RadioTalk.

enum Nerves { CALM, UNEASY, NERVOUS, SCARED }

## Only ways longer than this are worth a word, metres.
const FLT_FAR: float = 5.0
## Between two lines, and how long one stays, seconds.
const FLT_EVERY: float = 9.0
const FLT_STAYS: float = 4.5
## Between two lines of one talk, and how often it is looked at who fell, seconds.
const FLT_BREATH: float = 0.4
const FLT_LOOKS: float = 0.5
## How much higher the voices get with each step of Nerves, and the two who speak.
const FLT_HIGHER: float = 0.06
const VC2_VOICES: Vector2 = Vector2(0.92, 1.08)

var nodMission: TowerMission
var objPlan: DungeonPlan
var bolOn: bool = false
var strSays: String = ""
var fltSays: float = 0.0
var fltWait: float = 0.0
## Whoever was spoken of last, so that it is somebody else's turn.
var nodLast: CorpGuard
var nodCrackle: AudioStreamPlayer
var resTalk: RadioTalk = load("res://drow/raid/radio_talk.tres") as RadioTalk
## Whether strSays is talk, and no news of who goes where.
var bolTalk: bool = false
## The lines still to come of what they are saying; which one is next, for the voices; and what of the clan's it is, for the journal, or null.
var arrLines: PackedStringArray = PackedStringArray()
var intLine: int = 0
var resTold: LoreText
var strTelling: String = ""
## Whether the clan's own is next, or what anybody would say.
var bolClans: bool = true
## What has been said in this mission.
var arrSaid: Array[String] = []
## Everybody who fell, by post, and how long until they are called, seconds. INF: they have been.
var dicFallen: Dictionary[String, float] = {}
## How many of them the others know don't answer.
var intSilent: int = 0
## How many guards the building had left when you took the radio.
var intLeft: int = 1
## Until the next talk, seconds.
var fltTalk: float = 6.0
var fltLook: float = 0.0


func setup(nodNewMission: TowerMission, objNewPlan: DungeonPlan) -> void:
	name = "GuardRadio"
	nodMission = nodNewMission
	objPlan = objNewPlan
	nodCrackle = nodMission._sound("res://drow/sound/radio.wav", -12.0)


## Everybody on your floor who is on the way somewhere, if you can hear them.
func movers() -> Array[CorpGuard]:
	var arrOut: Array[CorpGuard] = []
	if not bolOn:
		return arrOut
	for nodGuard: CorpGuard in nodMission.dicGuards.get(nodMission.intHere, []):
		if not nodGuard.nodBody.bolDown and nodGuard.bolGoing and nodGuard.global_position.distance_to(nodGuard.vc3Goal) > FLT_FAR:
			arrOut.append(nodGuard)
	return arrOut


func tick(fltDelta: float) -> void:
	fltSays = maxf(fltSays - fltDelta, 0.0)
	fltWait -= fltDelta
	fltTalk -= fltDelta
	_mind_fallen(fltDelta)
	if not bolOn:
		return
	var bolFight: bool = is_fight()
	if bolFight and not arrLines.is_empty(): # What they hadn't finished comes again another time.
		arrLines.clear()
		resTold = null
	if fltWait > 0.0:
		return
	if not arrLines.is_empty():
		_say_line()
	elif bolFight or not (_call() or (fltTalk <= 0.0 and _talk())):
		_report()


## Who is on the move.
func _report() -> void:
	var vc3You: Vector3 = nodMission.nodPlayer.nodWalker.global_position
	var nodBest: CorpGuard = null
	var fltBest: float = INF
	for nodGuard: CorpGuard in movers():
		var fltFar: float = nodGuard.vc3Goal.distance_to(vc3You) + (100.0 if is_same(nodGuard, nodLast) else 0.0)
		if fltFar < fltBest:
			fltBest = fltFar
			nodBest = nodGuard
	if nodBest == null:
		return
	nodLast = nodBest
	fltWait = FLT_EVERY
	fltSays = FLT_STAYS
	bolTalk = false
	strSays = "one of them is heading for %s, %d m from you" % [place(nodBest.vc3Goal), roundi(nodBest.vc3Goal.distance_to(vc3You))]
	nodCrackle.pitch_scale = 1.0
	nodCrackle.play()


# ---------------------------------------------------------------- talk

## Yours from now on. Whoever fell before has been called already; you didn't hear it, so the worst of it is still to come.
func switch_on() -> void:
	if bolOn:
		return
	bolOn = true
	_look_for_fallen()
	for strPost: String in dicFallen:
		dicFallen[strPost] = INF
	intSilent = mini(dicFallen.size(), 1)
	intLeft = -dicFallen.size()
	for intLevel: int in range(objPlan.intFloors + 1):
		intLeft += nodMission.resSettings.guards_on(intLevel)
	intLeft = maxi(intLeft, 4)


func nerves() -> Nerves:
	if intSilent == 0:
		return Nerves.CALM
	var fltShare: float = float(intSilent) / intLeft
	return Nerves.SCARED if fltShare >= resTalk.fltScared else (Nerves.NERVOUS if fltShare >= resTalk.fltNervous else Nerves.UNEASY)


## Whether anybody on your floor knows of you.
func is_fight() -> bool:
	return nodMission.dicGuards.get(nodMission.intHere, []).any(func(nodGuard: CorpGuard) -> bool: return nodGuard.bolAlert and not nodGuard.nodBody.bolDown)


## How many there are to talk: two at least as long as there are floors that don't have their guards yet.
func _voices() -> int:
	var intOut: int = 0 if nodMission.intFilled >= objPlan.intFloors else 2
	for intLevel: int in nodMission.dicGuards:
		intOut += nodMission.left_on(intLevel)
	return intOut


## What somebody is called: their floor, and which of its guards they are.
func post(intLevel: int, intGuard: int) -> String:
	return "%s-%d" % ["Roof" if intLevel == 0 else str(objPlan.storey_of(intLevel)), intGuard + 1]


func _mind_fallen(fltDelta: float) -> void:
	for strPost: String in dicFallen:
		dicFallen[strPost] -= fltDelta
	fltLook -= fltDelta
	if fltLook <= 0.0:
		fltLook = FLT_LOOKS
		_look_for_fallen()


func _look_for_fallen() -> void:
	for intLevel: int in nodMission.dicGuards:
		for intGuard: int in range(nodMission.dicGuards[intLevel].size()):
			var nodGuard: CorpGuard = nodMission.dicGuards[intLevel][intGuard]
			if nodGuard.nodBody.bolDown and not dicFallen.has(post(intLevel, intGuard)):
				dicFallen[post(intLevel, intGuard)] = resTalk.fltMissed


## Somebody is called who can't answer, if it is time; two together by their posts, more by their floor. Says whether.
func _call() -> bool:
	var arrPosts: Array[String] = []
	for strPost: String in dicFallen:
		if dicFallen[strPost] <= 0.0:
			arrPosts.append(strPost)
	if arrPosts.is_empty() or _voices() < 2:
		return false
	for strPost: String in arrPosts:
		dicFallen[strPost] = INF
	var strWho: String = arrPosts[0]
	if arrPosts.size() == 2:
		strWho = "%s and %s" % [arrPosts[0], arrPosts[1]]
	elif arrPosts.size() > 2: # Where the last of them fell.
		var strFloor: String = arrPosts[-1].get_slice("-", 0)
		strWho = strFloor if strFloor == "Roof" else "Floor %s" % strFloor
	var arrCalls: Array[String] = resTalk.calls(nerves())
	var arrNew: Array[String] = _unsaid(arrCalls)
	var strTalk: String = (arrCalls if arrNew.is_empty() else arrNew).pick_random()
	intSilent += arrPosts.size()
	_begin(strTalk, strWho)
	return true


## Gossip until they are nervous, then what they fear; in between, from uneasy on, what anybody would say. Nothing twice in a mission, and what you never heard first. Says whether there was anything.
func _talk() -> bool:
	var intVoices: int = _voices()
	if intVoices < 2:
		var arrLast: Array[String] = _unsaid(resTalk.arrAlone)
		if intVoices == 1 and not arrLast.is_empty():
			_begin(arrLast[0])
			return true
		return false
	var enmNerves: Nerves = nerves()
	var resNext: LoreText = _next_of(objPlan.resClan.arrGossip if enmNerves < Nerves.NERVOUS else objPlan.resClan.arrFears)
	var arrAny: Array[String] = _unsaid(resTalk.talks(enmNerves))
	if resNext != null and (arrAny.is_empty() or bolClans):
		bolClans = false
		_begin(resNext.strText, "", resNext)
		return true
	bolClans = true
	if arrAny.is_empty():
		return false
	_begin(arrAny.pick_random())
	return true


func _unsaid(arrFrom: Array[String]) -> Array[String]:
	return arrFrom.filter(func(strTalk: String) -> bool: return not arrSaid.has(strTalk))


func _next_of(arrFrom: Array[LoreText]) -> LoreText:
	var arrLeft: Array[LoreText] = arrFrom.filter(func(resText: LoreText) -> bool: return not arrSaid.has(resText.strText))
	for resText: LoreText in arrLeft:
		if not Journal.has(objPlan.resClan, resText):
			return resText
	return null if arrLeft.is_empty() else arrLeft.pick_random()


func _begin(strTalk: String, strWho: String = "", resNew: LoreText = null) -> void:
	arrLines = strTalk.replace("{post}", strWho).split("\n", false)
	strTelling = strTalk
	intLine = 0
	resTold = resNew
	_say_line()


func _say_line() -> void:
	strSays = "\"%s\"" % arrLines[0]
	arrLines.remove_at(0)
	bolTalk = true
	fltSays = resTalk.fltLine + resTalk.fltLetter * strSays.length()
	fltWait = fltSays + FLT_BREATH
	nodCrackle.pitch_scale = (VC2_VOICES.x if intLine % 2 == 0 else VC2_VOICES.y) + FLT_HIGHER * nerves()
	nodCrackle.play()
	intLine += 1
	if not arrLines.is_empty():
		return
	arrSaid.append(strTelling)
	if resTold != null:
		Journal.add(objPlan.resClan, resTold)
	fltTalk = fltWait + lerpf(resTalk.vc2Between.x, resTalk.vc2Between.y, float(nerves()) / Nerves.SCARED)


## What a spot on your floor is called.
func place(vc3At: Vector3) -> String:
	var intArea: int = objPlan.area_at(nodMission.intHere, nodMission.nodTower.to_local(vc3At))
	if intArea < 0:
		return "somewhere"
	var objArea: TowerPlan.Area = objPlan.arrLevels[nodMission.intHere].arrAreas[intArea]
	match objArea.enmWhat:
		TowerPlan.AreaKind.ROOM:
			return "the room \"%s\"" % objArea.strName
		TowerPlan.AreaKind.WAY:
			return "the stairs"
		TowerPlan.AreaKind.CORE:
			return "the lift"
	return "the corridor"
