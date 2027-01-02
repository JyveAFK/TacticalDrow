class_name TeamMate
extends Fighter
## One of your team, there to support you. The Squad says where to be, and what its orders are; it fights from cover near there, holds its fire until
## somebody opens it, and gets others up who are down.
##
## With any order but to hold or attack, you lead: it takes cover behind or beside you as seen from whoever it fights, never in your line of fire, and gives up a
## spot that you have left behind. One at a time goes round the side when there is a group to pin down (Squad.nodFlanker).

## How your own body fights while you are out of it.
const STR_PLAIN: String = "res://drow/squad/mate.tres"
## So far past you towards the foe is still beside you, metres; further is never cover while following.
const FLT_BESIDE: float = 0.5
const FLT_TOO_FAR: float = 1.5
## A spot is given up once it is this far ahead of you.
const FLT_GIVE_UP: float = 2.5
## Falling back, cover is at least this far behind you.
const FLT_BEHIND: float = 1.5
## Your line of fire is this wide to either side, metres.
const FLT_LINE: float = 1.3

var nodSquad: Squad
## What it is trained for, its two guns for when you are in it, and whether it is your body now, which fights with a rifle like any other.
var resClass: TeamClass
var arrGuns: Array[Rifle.Gun] = []
var bolYours: bool = false
## Where you were when the Squad last gave it a place.
var vc3PlacedBy: Vector3 = Vector3.INF
## It has to come along now, fight or not.
var bolPulled: bool = false
## Whom it is getting up, or null.
var nodHelps: HitBody
## The lift went without it: it is on its way, and turns up behind you (Squad).
var bolLeftBehind: bool = false
## It goes down on a knee where it covers from (SquadPairs).
var bolKneels: bool = false


func setup_mate(nodNewSquad: Squad, nodNewFight: Fight, nodNewNav: NavTiles, colLine: Color, resNewClass: TeamClass) -> void:
	nodSquad = nodNewSquad
	resClass = resNewClass
	var bolBoxes: bool = (load(STR_PLAIN) as FighterSettings).bolBoxes
	setup_fighter(nodNewFight, nodNewNav, resClass.resFighter, HitBody.Party.TEAM, PersonModel.drow(colLine) if bolBoxes else PersonModel.animated(false, colLine, name, resClass.strBody))
	_load_guns()
	outfit(false)


func _load_guns() -> void:
	arrGuns.clear()
	for strKey: String in resClass.arrGuns:
		arrGuns.append(Rifle.Gun.new(strKey, Rifle.settings_of(strKey)))


## Another class from now on, with everything loaded. You are not in it.
func take_class(resNewClass: TeamClass) -> void:
	var fltShare: float = nodBody.share()
	nodBody.fltMost += resNewClass.resFighter.fltHealth - resClass.resFighter.fltHealth # What armour they found stays.
	nodBody.fltHealth = nodBody.fltMost * fltShare
	resClass = resNewClass
	wear_boosts()
	_load_guns()
	outfit(false)
	if nodPerson != null:
		PersonModel.change_class(nodPerson, name, resClass.strBody)


## What they have gained in this class counts.
func wear_boosts() -> void:
	nodBody.wear_boosts(Growth.boosts_of(nodSquad.arrMates.find(self) + 1), resClass.resFighter.fltHealth)


## It fights as its class does, or as your body (bolNowYours): with that gun in its hands, loaded.
func outfit(bolNowYours: bool) -> void:
	bolYours = bolNowYours
	resFighter = load(STR_PLAIN) as FighterSettings if bolYours else resClass.resFighter
	intRounds = resFighter.resRifle.intMagazine
	fltReload = 0.0
	intBurst = 0
	if nodPerson != null:
		nodPerson.take_gun(resFighter.resRifle.enmLook)


## Somebody else is here from now on: you, who left your body with the mask on (bolMasked), or the mate again (DreamWalk).
func take_body(trnAt: Transform3D, vc3Speed: Vector3, bolLow: bool, bolMasked: bool) -> void:
	drop_cover()
	put_at(trnAt.origin, trnAt.basis.get_euler().y)
	velocity = vc3Speed
	nodHelps = null
	bolHasGoal = false
	bolPulled = false
	bolKneels = false
	vc3PlacedBy = Vector3.INF
	bolSees = false
	fltSeen = 0.0
	fltLookWait = 0.0
	fltPressed = 0.0
	fltStay = 0.0
	fltCoverWait = 0.0
	intBurst = 0
	bolCrouch = bolLow
	fltCrouch = 1.0 if bolLow else 0.0
	fltFallen = 1.0 if nodBody.bolDown else 0.0
	if nodPerson != null:
		nodPerson.appear(nodBody.bolDown)
		nodPerson.wear_mask(bolMasked)


func _show() -> void:
	super()
	nodPerson.bolHelps = nodHelps != null and global_position.distance_to(nodHelps.global_position) < Squad.FLT_HELP_NEAR
	if nodPerson.bolHelps:
		nodPerson.vc3Helps = nodHelps.global_position


## Whether it has a hand free for a signal.
func can_sign() -> bool:
	return nodPerson != null and not nodBody.bolDown and not nodPerson.is_rising() and nodHelps == null and fltReload <= 0.0


func shift(vc3Offset: Vector3) -> void:
	super(vc3Offset)
	vc3PlacedBy -= vc3Offset


## Not before the shooting has started: you may want to look first.
func alarm() -> void:
	if nodSquad.bolLoose:
		super()


func is_fighting() -> bool:
	return bolAlert and nodFoe != null and not _is_busy()


func _idle(_fltDelta: float) -> void:
	bolCrouch = nodHelps == null and (nodSquad.is_sneaking() or (bolKneels and not bolGoing and nodSquad.objPairs.is_second(self)))


func _is_busy() -> bool:
	return bolPulled or nodHelps != null


func _round() -> Vector3:
	return nodSquad.round_for(self)


func _roam() -> float:
	return nodSquad.roam_for(self)


func _supports() -> bool:
	return nodSquad.is_with_you() and nodSquad.nodFlanker != self


## How far a spot is past you on your way to the foe (x; less than 0: behind you), and how far to the side of that line (y), metres.
func _past_you(vc3At: Vector3, vc3Foe: Vector3) -> Vector2:
	var vc3You: Vector3 = nodSquad.nodPlayer.nodWalker.global_position
	var vc3Way: Vector3 = Vector3(vc3Foe.x - vc3You.x, 0.0, vc3Foe.z - vc3You.z).normalized()
	var vc3Off: Vector3 = Vector3(vc3At.x - vc3You.x, 0.0, vc3At.z - vc3You.z)
	return Vector2(vc3Off.dot(vc3Way), absf(vc3Off.cross(vc3Way).y))


## Between you and the foe, or in the middle of your view, whoever you are shooting at.
func _is_in_line(vc3At: Vector3, vc3Foe: Vector3) -> bool:
	var vc3Look: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, nodSquad.nodPlayer.fltCamYaw) * 20.0
	for vc3To: Vector3 in [vc3Foe, nodSquad.nodPlayer.nodWalker.global_position + vc3Look] as Array[Vector3]:
		var vc2Past: Vector2 = _past_you(vc3At, vc3To)
		if vc2Past.x > 0.3 and vc2Past.x < 25.0 and vc2Past.y < FLT_LINE:
			return true
	return false


## Not into thorns or foam the guards' Suppressors have put down.
func _is_sticky(vc3At: Vector3) -> bool:
	return nodFight.nodHolds != null and nodFight.nodHolds.is_held(vc3At)


func spot_cost(vc3At: Vector3, vc3Foe: Vector3) -> float:
	if _is_sticky(vc3At):
		return INF
	if nodSquad.enmOrder == Squad.Order.ATTACK:
		return 0.0
	if _is_in_line(vc3At, vc3Foe):
		return INF
	if not _supports():
		return 0.0
	var vc2Past: Vector2 = _past_you(vc3At, vc3Foe)
	if nodSquad.enmOrder == Squad.Order.FALL_BACK and vc2Past.x > -FLT_BEHIND:
		return INF
	return INF if vc2Past.x > FLT_TOO_FAR else maxf(vc2Past.x - FLT_BESIDE, 0.0) * 3.0


## Following: a little further off than you are, or as far as the spot it covers from.
func likes_from(vc3Foe: Vector3) -> float:
	if not _supports():
		return super(vc3Foe)
	return maxf(nodSquad.round_for(self).distance_to(vc3Foe) + (0.0 if nodSquad.objPairs.is_second(self) else 1.5), 5.0)


## No cover: with you, rather than in front of you.
func _stand(vc3Foe: Vector3) -> Vector3:
	if nodSquad.enmOrder in [Squad.Order.CLOSE, Squad.Order.FALL_BACK]:
		return nodSquad.place_for(self)
	if _supports() and (_past_you(global_position, vc3Foe).x > FLT_BESIDE or _is_in_line(global_position, vc3Foe)):
		return nodSquad.place_for(self)
	return global_position


func _fight(fltDelta: float) -> void:
	if objCover != null and fltLookWait == FLT_LOOK_EVERY and _is_sticky(objCover.vc3Out): # Out of it, to other cover.
		drop_cover()
		fltCoverWait = 0.0
	if _supports() and objCover != null and fltLookWait == FLT_LOOK_EVERY:
		var vc3Foe: Vector3 = nodFoe.global_position if bolSees else nodFight.last_seen(HitBody.Party.TEAM, nodFoe)
		if _past_you(objCover.vc3Out, vc3Foe).x > FLT_GIVE_UP or _is_in_line(objCover.vc3Out, vc3Foe):
			drop_cover()
			fltCoverWait = 0.0
	super(fltDelta)
	if nodSquad.enmOrder == Squad.Order.FALL_BACK and bolSees and nodHelps == null:
		bolHurry = false # It can't shoot while it runs.


## With orders to stay or follow it doesn't run after them.
func _search(vc3Foe: Vector3) -> void:
	if nodSquad.enmOrder == Squad.Order.ATTACK:
		super(vc3Foe)
	else:
		go_to(nodSquad.place_for(self))
