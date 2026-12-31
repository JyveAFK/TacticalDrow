class_name CorpGuard
extends Fighter
## A corporate security guard: stands about its floor or strolls to another spot now and then, and once it knows of you, tells the others there.

## Seconds from knowing to telling.
const FLT_SHOUT: float = 0.8

var intLevel: int = 0
var nodTower: Tower
var fltIdle: float = 0.0
var fltShout: float = 0.0
## They come looking for you, wherever on the floor you are.
var bolHunts: bool = false


func setup_guard(nodNewTower: Tower, intNewLevel: int, nodNewFight: Fight, nodNewNav: NavTiles) -> void:
	nodTower = nodNewTower
	intLevel = intNewLevel
	var resGuard: FighterSettings = load("res://drow/guards/guard.tres") as FighterSettings
	setup_fighter(nodNewFight, nodNewNav, resGuard, HitBody.Party.GUARDS, PersonModel.guard() if resGuard.bolBoxes else PersonModel.animated(true))
	fltIdle = randf_range(1.0, 8.0)


func alarm() -> void:
	if not bolAlert:
		fltShout = FLT_SHOUT
	super()


func _physics_process(fltDelta: float) -> void:
	if fltShout > 0.0:
		fltShout -= fltDelta
		if fltShout <= 0.0 and not nodBody.bolDown:
			for nodBot: Fighter in nodFight.arrBots:
				if nodBot is CorpGuard and (nodBot as CorpGuard).intLevel == intLevel and not nodBot.bolAlert:
					nodBot.alarm()
	super(fltDelta)


func _idle(fltDelta: float) -> void:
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
		var vc3To: Vector3 = nodTower.random_spot(intLevel)
		if vc3To != Vector3.INF and (bolAlert or vc3To.distance_to(global_position) < 12.0):
			go_to(vc3To)


## Nearer to them once it has lost them for a while.
func _round() -> Vector3:
	if nodFoe == null or _seen_ago() < 4.0:
		return global_position
	return global_position.lerp(nodFight.last_seen(HitBody.Party.GUARDS, nodFoe), 0.5)
