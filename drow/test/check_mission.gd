extends Node
## Plays a whole mission by itself and says whether everything on the way worked. One command, about two minutes:
##   godot --headless --path . --fixed-fps 60 res://drow/test/check_mission.tscn
## It must end in "ALL GOOD" (exit code 0). On a fresh copy of the project run godot --headless --path . --import once first.
## After "--": seed=5 for other rooms and guards; quick for storming the roof alone, without the parts after it; dream to
## play it jumping from body to body all the way; quiet for the quiet way in alone (check_quiet.gd); measure to see how easily you are noticed there.
## weapons tries the guns and grenades alone (check_weapons.gd); fans the big fans of the wide building (check_fans.gd); pace how you move (check_pace.gd).
## classes tries the team's classes, their guns and what each of them can do (check_classes.gd).
## magic tries the spells alone: yours and the healer's (check_spells.gd).
## suppress tries the two Suppressors alone (check_suppressors.gd).
## holds tries the guards' own Suppressors alone (check_holds.gd).
## necro tries the necromancer and their pets alone (check_necromancer.gd).
## dark tries the dark, night sight, the goggles and the senses (check_dark.gd).
## boss tries the fight with the Chairman step by step, and fight plays one from its start to its end (check_boss.gd).
## guards tries how gung-ho each kind of guard is (check_guards.gd).
## music tries the sound of the music alone, in real time, so without --fixed-fps (check_music.gd).
## wide plays the wide building instead (WidePlan): storming it and then the quiet way in, with its lift, long stairs, sliding doors and cameras (check_wide.gd).
## To watch it play, open the scene in the editor and press F6 (in real time then).
##
## raid plays the raid (DungeonPlan): with its floors coming and going, key cards, finds and map (check_raid.gd, check_finds.gd).
##
## campaign plays the campaign's jobs one after the other (check_campaign.gd): the first in full, the others straight to what you are sent for; with all, each in full.
##
## growth tries what the team gains between missions: stronger bodies, the screen, a side mission (check_growth.gd).
##
## The parts: whoever goes somewhere gets there without going back and forth (_check_ways()); the city is made gently once you play; the door gun's zoom and heat; the gunship turns softly all the way; the gunship lands; roof, every floor, the data, the lift, the gunship home; another go, with the floating origin
## moved in the air; the team's orders, from their dial, and the setup screen; whoever is down stays where they fell when you run over them; dreamwalking: into each mate and home, pushed out, whoever you are in going down, your own body going down; everybody down is lost; starting over in the air; nobody is put in the lift shaft; the quiet way in; the guns and grenades; the team's classes; magic; the dark and seeing in it; how you move; how gung-ho the guards are; the music of each moment; nothing of the streets is made high up (check_streets.gd). Any error Godot reports on the way counts too.
## You can't go down here, so a run says nothing about how hard the mission is; it does print what you would have lost. Street and air traffic,
## trains, rain and the city's sound stand still, to be quicker.

## The team must be behind you this long after "fall back", seconds.
const FLT_FALL_BACK: float = 15.0
const FLT_ROOM_BEHIND: float = 5.0
const STR_WORLD: String = "res://drow/world/drow_world.tscn"
const ARR_STILL: Array[String] = ["AirTraffic", "AirportTraffic", "Blimps", "Trains", "Sound", "SoundSpots", "SignLights", "Rain", "Traffic", "StreetThings"]
const ARR_KEYS: Array[String] = ["move_forward", "move_back", "move_left", "move_right", "move_use", "move_fast", "drow_fire", "drow_aim"]
## Longer than this for the whole check means something hangs: seconds on the clock.
const INT_MOST_SECONDS: int = 540
## The mission itself: seconds in the game. It takes about 200.
const FLT_MISSION: float = 600.0
## No nearer to where it wants to go for this long: it tries a step aside; for the second, it gives up, seconds.
const FLT_STUCK: float = 2.0
const FLT_GIVES_UP: float = 25.0
## How well it shoots: off by about this much, degrees, and this long to notice somebody, ticks.
const FLT_AIMS: float = 1.5
const INT_NOTICES: int = 18
## Told to dreamwalk (dream), it presses the key every so many ticks.
const INT_DREAMS_EVERY: int = 300
## The team has this long to get into the lift, ticks.
const INT_LIFT_PATIENCE: int = 60 * 30

## _check_ways(): so many on each floor, and how far somebody gets before they ask again, metres.
const INT_WAYS: int = 40
const FLT_WAY_STEP: float = 0.3


## Hears every error, also those from other threads.
class Ears:
	extends Logger
	var mtxHeard: Mutex = Mutex.new()
	var dicHeard: Dictionary[String, int] = {}
	## The check itself broke off: nothing more will come of it.
	var bolBroken: bool = false

	func _log_error(_strFunction: String, strFile: String, intLine: int, strCode: String, strWhy: String, _bolEditor: bool, intType: int,
			_arrTraces: Array[ScriptBacktrace]) -> void:
		if intType == ERROR_TYPE_WARNING:
			return
		var strHeard: String = "%s (%s:%d)" % [strWhy if strWhy != "" else strCode, strFile, intLine]
		mtxHeard.lock()
		dicHeard[strHeard] = int(dicHeard.get(strHeard, 0)) + 1
		bolBroken = bolBroken or strFile.ends_with("check_mission.gd") or strFile.ends_with("check_quiet.gd") or strFile.ends_with("check_wide.gd") or strFile.ends_with("check_raid.gd") or strFile.ends_with("check_lift.gd") or strFile.ends_with("check_weapons.gd") or strFile.ends_with("check_fans.gd") or strFile.ends_with("check_pace.gd") or strFile.ends_with("check_music.gd") or strFile.ends_with("check_streets.gd") or strFile.ends_with("check_guards.gd") or strFile.ends_with("check_classes.gd") or strFile.ends_with("check_spells.gd") or strFile.ends_with("check_suppressors.gd") or strFile.ends_with("check_holds.gd") or strFile.ends_with("check_necromancer.gd") or strFile.ends_with("check_finds.gd") or strFile.ends_with("check_dark.gd") or strFile.ends_with("check_campaign.gd") or strFile.ends_with("check_growth.gd") or strFile.ends_with("check_boss.gd")
		mtxHeard.unlock()


var objEars: Ears = Ears.new()
var nodWorld: DrowWorld
var arrWrong: Array[String] = []
var intSeed: int = 1
var bolQuick: bool = false
var bolDreams: bool = false
var bolQuietOnly: bool = false
var bolWeaponsOnly: bool = false
var bolClassesOnly: bool = false
var bolMagicOnly: bool = false
var bolSuppressOnly: bool = false
var bolHoldsOnly: bool = false
var bolNecroOnly: bool = false
var bolDarkOnly: bool = false
var bolFansOnly: bool = false
var bolPaceOnly: bool = false
var bolGuardsOnly: bool = false
var bolMusicOnly: bool = false
var nodMusicCheck: CheckMusic
var objStreets: CheckStreets
var bolWide: bool = false
var bolRaid: bool = false
var bolBoss: bool = false
var bolFight: bool = false
## The campaign, and every job of it played.
var bolCampaign: bool = false
var bolAll: bool = false
var bolGrowth: bool = false
var bolMeasures: bool = false
## _play() goes on from where the quiet way in has got to.
var bolQuietHome: bool = false
var intDreamt: int = 0
var intTicks: int = 0
## The rest of the city was made one district at a time.
var bolGentle: bool = false
var bolDone: bool = false
## You can't go down, unless a part of the check wants that.
var bolSafe: bool = true
var fltHurt: float = 0.0
var fltHealthWas: float = 100.0
## The gunship on autopilot: its heading a tick ago (NAN: not known), how fast it turned then, and the most that changed at once, radians a second, each second.
var fltHeadingWas: float = NAN
var fltTurnWas: float = NAN
var fltSharpest: float = 0.0
var intShip: int = 0
## Time is slowed or stopped for a part of the check: a tick is no sixtieth of a second then.
var bolSlowed: bool = false
# What the one who plays is at.
var nodFoe: HitBody
var intNotice: int = 0
var vc2Off: Vector2 = Vector2.ZERO
var pckWay: PackedVector3Array = []
var intWay: int = 0
var fltNearest: float = INF
var vc3Goes: Vector3 = Vector3.INF
var fltStuck: float = 0.0
## How long it has been in a lift, ticks.
var intInLift: int = 0


func _ready() -> void:
	OS.add_logger(objEars)
	PaceSettings.strPath = "user://drow_pace_check.cfg" # Not with your own numbers, and not over them.
	PaceSettings.resShared = null
	TeamClass.strPath = "user://drow_team_check.cfg" # Nor with your team.
	DirAccess.remove_absolute(TeamClass.strPath)
	MagicSettings.strPath = "user://drow_magic_check.cfg"
	MagicSettings.resShared = null
	DirAccess.remove_absolute(MagicSettings.strPath)
	Journal.strPath = "user://drow_journal_check.cfg"
	DirAccess.remove_absolute(Journal.strPath)
	BossSpoils.strPath = "user://drow_spoils_check.cfg"
	DirAccess.remove_absolute(BossSpoils.strPath)
	Campaign.strPath = "user://drow_campaign_check.cfg"
	DirAccess.remove_absolute(Campaign.strPath)
	Growth.strPath = "user://drow_growth_check.cfg"
	DirAccess.remove_absolute(Growth.strPath)
	DarkSettings.strPath = "user://drow_sight_check.cfg"
	DarkSettings.resShared = null
	DirAccess.remove_absolute(DarkSettings.strPath)
	DirAccess.remove_absolute(PaceSettings.strPath)
	for strArg: String in OS.get_cmdline_user_args():
		if strArg.begins_with("seed="):
			intSeed = int(strArg.trim_prefix("seed="))
		elif strArg == "quick":
			bolQuick = true
		elif strArg == "dream":
			bolDreams = true
		elif strArg == "quiet":
			bolQuietOnly = true
		elif strArg == "weapons":
			bolWeaponsOnly = true
		elif strArg == "classes":
			bolClassesOnly = true
		elif strArg == "magic":
			bolMagicOnly = true
		elif strArg == "suppress":
			bolSuppressOnly = true
		elif strArg == "holds":
			bolHoldsOnly = true
		elif strArg == "necro":
			bolNecroOnly = true
		elif strArg == "dark":
			bolDarkOnly = true
		elif strArg == "fans":
			bolFansOnly = true
			bolWide = true
		elif strArg == "pace":
			bolPaceOnly = true
		elif strArg == "guards":
			bolGuardsOnly = true
		elif strArg == "music":
			bolMusicOnly = true
		elif strArg == "wide":
			bolWide = true
		elif strArg == "boss":
			bolBoss = true
			bolRaid = true
		elif strArg == "fight":
			bolFight = true
			bolBoss = true
			bolRaid = true
		elif strArg == "raid":
			bolRaid = true
		elif strArg == "campaign":
			bolCampaign = true
			bolRaid = true
		elif strArg == "growth":
			bolGrowth = true
			bolCampaign = true
			bolRaid = true
		elif strArg == "all":
			bolAll = true
		elif strArg == "measure":
			bolMeasures = true
	seed(intSeed)
	_run.call_deferred()


func _process(_fltDelta: float) -> void:
	if objEars.bolBroken and not bolDone:
		_wrong("The check broke off")
		_finish()
	elif not bolDone and Time.get_ticks_msec() > INT_MOST_SECONDS * 1000:
		_wrong("Not done after %d seconds" % INT_MOST_SECONDS)
		_finish()


func _physics_process(_fltDelta: float) -> void:
	intTicks += 1
	if nodWorld == null or nodWorld.nodPlayer == null or nodWorld.nodPlayer.nodBody == null:
		return
	var nodBody: HitBody = nodWorld.nodPlayer.nodBody
	if nodBody.fltHealth < fltHealthWas:
		fltHurt += fltHealthWas - nodBody.fltHealth
	if bolSafe and not nodBody.bolDown:
		nodBody.fltHealth = nodBody.fltMost
	fltHealthWas = nodBody.fltHealth
	# Not all the time: this check's small city ends close by, and a district missing close by is made fast.
	bolGentle = bolGentle or (nodWorld.nodStreamer.bolPlaying and nodWorld.nodStreamer.intMaxTasks == DrowStreamer.INT_PLAY_BUILDERS)
	_watch_turns()


## Not while a dial slows time.
func _watch_turns() -> void:
	var nodShip: HelicopterController = nodWorld.nodMission.nodRide.nodShip if nodWorld.nodMission != null else null
	if nodShip == null or nodShip.is_landed() or nodShip.is_down() or nodShip.is_by_hand() or nodShip.get_instance_id() != intShip or bolSlowed or Engine.time_scale < 1.0:
		intShip = nodShip.get_instance_id() if nodShip != null else 0
		fltHeadingWas = NAN
		fltTurnWas = NAN
		return
	var fltTurn: float = angle_difference(fltHeadingWas, nodShip.fltYaw) * 60.0
	if not is_nan(fltTurn) and not is_nan(fltTurnWas):
		fltSharpest = maxf(fltSharpest, absf(fltTurn - fltTurnWas) * 60.0)
	fltHeadingWas = nodShip.fltYaw
	fltTurnWas = fltTurn


# ---------------------------------------------------------------- saying so

func _say(strWhat: String) -> void:
	print("[Check] %5.1f s  %s" % [float(intTicks) / 60.0, strWhat])


func _wrong(strWhat: String) -> void:
	arrWrong.append(strWhat)
	_say("WRONG: " + strWhat)


func _expect(bolRight: bool, strWhat: String) -> bool:
	if bolRight:
		_say("ok     " + strWhat)
	else:
		_wrong(strWhat)
	return bolRight


func _finish() -> void:
	if bolDone:
		return
	bolDone = true
	_let_go()
	if objStreets != null:
		objStreets.judge()
	objEars.mtxHeard.lock()
	for strHeard: String in objEars.dicHeard:
		arrWrong.append("Error, %d times: %s" % [objEars.dicHeard[strHeard], strHeard])
	objEars.mtxHeard.unlock()
	print("")
	for strWrong: String in arrWrong:
		print("[Check] WRONG: ", strWrong)
	print("[Check] Seed %d, %d s on the clock. %s" % [intSeed, floori(float(Time.get_ticks_msec()) / 1000.0), "ALL GOOD" if arrWrong.is_empty() else "%d THINGS WRONG" % arrWrong.size()])
	OS.remove_logger(objEars)
	get_tree().quit(0 if arrWrong.is_empty() else 1)


# ---------------------------------------------------------------- the parts

func _run() -> void:
	# The same rooms each time for a seed.
	TowerMissionSettings.enmBuilding = TowerMissionSettings.Building.RAID if bolRaid else (TowerMissionSettings.Building.WIDE if bolWide else TowerMissionSettings.Building.TOWER)
	if bolBoss:
		TowerMissionSettings.enmBuilding = TowerMissionSettings.Building.BOSS
	if bolCampaign:
		Campaign.start_over(intSeed)
		Campaign.bolOn = true
		if bolGrowth:
			CheckGrowth.prepare()
	TowerMissionSettings.chosen().intSeed = intSeed
	TowerMissionSettings.enmAsked = TowerMissionSettings.Way.QUIET if bolGrowth else TowerMissionSettings.Way.LOUD
	nodMusicCheck = CheckMusic.new(self)
	add_child(nodMusicCheck)
	if bolMusicOnly:
		await nodMusicCheck.title()
	nodWorld = (load(STR_WORLD) as PackedScene).instantiate() as DrowWorld
	nodWorld.resCitySettings = nodWorld.resCitySettings.duplicate() as CitySettings
	nodWorld.resCitySettings.fltRingRadius = 420.0
	nodWorld.intCellsCloser = 0 # It is small enough.
	add_child(nodWorld)
	nodWorld.nodCover.fltMaxWait = INF # Its clock runs ahead with --fixed-fps; ours is on the wall.
	while not nodWorld.nodCover.bolIsCleared:
		await get_tree().process_frame
	seed(intSeed)
	for strStill: String in ARR_STILL:
		nodWorld.get_node(strStill).process_mode = Node.PROCESS_MODE_DISABLED
	_say("The city stands")
	if bolBoss:
		if _expect(await _wait_for(TowerMission.Stage.DOWN, 10.0), "You are in"):
			var objBoss: CheckBoss = CheckBoss.new(self, nodWorld)
			if bolFight:
				await objBoss.play()
			else:
				await objBoss.run()
		_finish()
		return
	if not _expect(await _wait_for(TowerMission.Stage.ARRIVING, 10.0), "You sit in the gunship"):
		_finish()
		return
	_expect(nodWorld.nodStreamer.bolAhead, "The districts near are there")
	if not (bolMeasures or bolMusicOnly):
		_check_ways()
	objStreets = CheckStreets.new(self, nodWorld)
	var objQuiet: CheckQuiet = CheckQuiet.new(self, nodWorld)
	if bolMeasures:
		await objQuiet.measure(2)
		_finish()
		return
	if bolMusicOnly:
		await nodMusicCheck.run(nodWorld)
		_finish()
		return
	if bolQuietOnly:
		await objQuiet.run()
		_finish()
		return
	if bolWeaponsOnly:
		await CheckWeapons.new(self, nodWorld).run()
		_finish()
		return
	if bolClassesOnly:
		await CheckClasses.new(self, nodWorld).run()
		_finish()
		return
	if bolSuppressOnly:
		await CheckSuppressors.new(self, nodWorld).run()
		_finish()
		return
	if bolHoldsOnly:
		await CheckHolds.new(self, nodWorld).run()
		_finish()
		return
	if bolNecroOnly:
		await CheckNecromancer.new(self, nodWorld).run()
		_finish()
		return
	if bolMagicOnly:
		await CheckSpells.new(self, nodWorld).run()
		_finish()
		return
	if bolDarkOnly:
		await CheckDark.new(self, nodWorld).run()
		_finish()
		return
	if bolFansOnly:
		await CheckFans.new(self, nodWorld).run()
		_finish()
		return
	if bolGuardsOnly:
		await CheckGuards.new(self, nodWorld).run()
		_finish()
		return
	if bolPaceOnly:
		await CheckPace.new(self, nodWorld).run()
		_finish()
		return
	if bolCampaign:
		await (CheckGrowth.new(self, nodWorld) if bolGrowth else CheckCampaign.new(self, nodWorld)).run(bolAll)
		_finish()
		return
	if bolRaid:
		await CheckRaid.new(self, nodWorld).run(bolQuick)
		_finish()
		return
	if bolWide:
		await CheckWide.new(self, nodWorld).run(bolQuick)
		_finish()
		return
	await _check_zoom()
	await _check_heat()
	await _play()
	if not bolQuick and nodWorld.nodMission.enmStage == TowerMission.Stage.WON:
		await _check_again()
		_check_spots()
		await objQuiet.run()
		await CheckWeapons.new(self, nodWorld).run()
		await CheckClasses.new(self, nodWorld).run()
		await CheckSpells.new(self, nodWorld).run()
		await CheckSuppressors.new(self, nodWorld).run()
		await CheckHolds.new(self, nodWorld).run()
		await CheckNecromancer.new(self, nodWorld).run()
		await CheckDark.new(self, nodWorld).run()
		await CheckPace.new(self, nodWorld).run()
		seed(intSeed) # The guards' part goes by chance: the same spots whatever came before it.
		await CheckGuards.new(self, nodWorld).run()
	nodMusicCheck.judge(not bolQuick)
	_expect(bolGentle, "The rest of the city is made gently")
	_expect(fltSharpest > 0.0 and fltSharpest < deg_to_rad(60.0), "The gunship turns softly: its turning changes by at most %.0f degrees a second, each second" % rad_to_deg(fltSharpest))
	_finish()


func _seconds(fltLong: float) -> void:
	for intI: int in range(ceili(fltLong * 60.0)):
		await get_tree().physics_frame


## False: not within fltMost seconds.
func _wait_for(enmStage: TowerMission.Stage, fltMost: float) -> bool:
	for intI: int in range(ceili(fltMost * 60.0)):
		if nodWorld.nodMission != null and nodWorld.nodMission.enmStage == enmStage:
			return true
		await get_tree().physics_frame
	return false


func _tap(strKey: String) -> void:
	_press(strKey, true)
	_press(strKey, false)


func _press(strKey: String, bolPressed: bool) -> void:
	var evKey: InputEventAction = InputEventAction.new()
	evKey.action = strKey
	evKey.pressed = bolPressed
	Input.parse_input_event(evKey)


## Picks the choice at this place on the orders' dial: the first with a tap, the others by holding the key and turning the mouse wheel.
func _dial(intTo: int) -> void:
	if intTo == 0:
		_tap("drow_orders")
		return
	_press("drow_orders", true)
	await _seconds(0.4)
	for intI: int in range(intTo - 1):
		for bolPressed: bool in [true, false] as Array[bool]:
			var evWheel: InputEventMouseButton = InputEventMouseButton.new()
			evWheel.button_index = MOUSE_BUTTON_WHEEL_UP
			evWheel.pressed = bolPressed
			Input.parse_input_event(evWheel)
	await _seconds(0.1)
	_press("drow_orders", false)


func _let_go() -> void:
	for strKey: String in ARR_KEYS:
		Input.action_release(strKey)


## Holds the door gun's trigger, at the sky, until it overheats, and waits until it is back.
func _check_heat() -> void:
	var nodShip: HelicopterController = nodWorld.nodMission.nodRide.nodShip
	var nodSteam: CPUParticles3D = nodShip._dicSteam.get(nodShip.strSide) as CPUParticles3D
	if not _expect(nodSteam != null, "The door gun has its steam"):
		return
	var fltCold: float = nodShip.spread_deg()
	var bolEarly: bool = false
	var bolSteamed: bool = false
	var fltWidest: float = 0.0
	var intFrom: int = intTicks
	Input.action_press("drow_fire")
	while not nodShip.bolOverheated and intTicks - intFrom < 60 * 20:
		nodWorld.nodPlayer.fltCamPitch = 0.4
		await get_tree().physics_frame
		if nodShip.fltHeat < nodShip.fltHotFrom - 0.05:
			bolEarly = bolEarly or nodSteam.emitting or nodShip.spread_deg() > fltCold
		if nodShip.fltHeat > 0.7:
			bolSteamed = bolSteamed or nodSteam.emitting
		fltWidest = maxf(fltWidest, nodWorld.nodPlayer.nodRifle.spread())
	_expect(nodShip.bolOverheated, "The door gun overheats, after %.1f s" % (float(intTicks - intFrom) / 60.0))
	_expect(bolSteamed and not bolEarly, "It steams when hot, and not before")
	_expect(fltWidest > fltCold + nodShip.fltHotSpreadDeg * 0.9, "Its shots and the crosshair go wider: %.1f degrees cold, %.1f hot" % [fltCold, fltWidest])
	await _seconds(0.5)
	_expect(not nodShip.bolFiring, "Overheated, it doesn't fire")
	intFrom = intTicks
	while not nodShip.bolFiring and intTicks - intFrom < 60 * 10:
		await get_tree().physics_frame
	_expect(nodShip.bolFiring and is_equal_approx(nodShip.spread_deg(), fltCold), "It fires again %.1f s later, straight" % (float(intTicks - intFrom) / 60.0 + 0.5))
	Input.action_release("drow_fire")
	await _seconds(6.0)
	_expect(not nodSteam.emitting and nodShip.fltHeat <= 0.0, "Left alone, it is cold again")


## Held, the aim button zooms at the door gun and slows your look down; let go, and in the pilot's seat, the view is as usual.
func _check_zoom() -> void:
	var nodRifle: Rifle = nodWorld.nodPlayer.nodRifle
	var nodShip: HelicopterController = nodWorld.nodMission.nodRide.nodShip
	Input.action_press("drow_aim")
	await _seconds(0.5)
	_expect(absf(nodRifle.nodCamera.fov - nodShip.fltZoomFov) < 0.1 and nodRifle.look_share() < 0.5,
		"The door gun zooms: %.0f degrees, looking round at %.2f of the usual" % [nodRifle.nodCamera.fov, nodRifle.look_share()])
	_tap("helicopter_seat")
	await _seconds(0.5)
	_expect(nodWorld.nodMission.nodRide.is_pilot() and absf(nodRifle.nodCamera.fov - nodRifle.fltUsualView) < 0.1, "No zoom in the pilot's seat")
	Input.action_release("drow_aim")
	_tap("helicopter_seat")
	await _seconds(0.5)
	_expect(nodWorld.nodMission.nodRide.is_gunner() and absf(nodRifle.nodCamera.fov - nodRifle.fltUsualView) < 0.1, "Let go, the view is as usual")


## From the air to the end.
func _play() -> void:
	var nodMission: TowerMission = nodWorld.nodMission
	var nodSquad: Squad = nodWorld.nodSquad
	var strWas: String = ""
	var intFloor: int = -1
	var intFrom: int = intTicks
	var arrDown: Array[bool] = [false, false, false]
	var intDowns: int = 0
	fltHurt = 0.0
	if not bolQuietHome:
		_tap("helicopter_land")
	while not nodMission.is_over() and float(intTicks - intFrom) < FLT_MISSION * 60.0 and fltStuck < FLT_GIVES_UP:
		await get_tree().physics_frame
		for intI: int in range(nodSquad.arrMates.size()):
			var bolDown: bool = nodSquad.arrMates[intI].nodBody.bolDown
			intDowns += int(bolDown and not arrDown[intI])
			arrDown[intI] = bolDown
		var strNow: String = TowerMission.Stage.keys()[nodMission.enmStage]
		if strNow != strWas:
			_say(strNow.capitalize())
			strWas = strNow
		if nodMission.enmStage == TowerMission.Stage.DOWN and nodMission.intHere > intFloor:
			intFloor = nodMission.intHere
			_say("On %s" % nodWorld.nodTower.name_of(intFloor))
		if bolDreams and intTicks % INT_DREAMS_EVERY == 0 and nodSquad.nodDream.is_ready() and nodSquad.nodDream.next() != -2:
			intDreamt += 1
			_tap("drow_dream")
			pckWay.clear()
		_play_tick(nodMission)
	_let_go()
	var vc3Here: Vector3 = nodWorld.nodTower.to_local(nodWorld.nodPlayer.nodWalker.global_position)
	_expect(fltStuck < FLT_GIVES_UP, "Never stuck for long" if fltStuck < FLT_GIVES_UP else "Stuck at %s on floor %d, on the way to %s" % [vc3Here.snappedf(0.1), nodMission.intHere, nodWorld.nodTower.to_local(vc3Goes).snappedf(0.1)])
	_expect(bolQuietHome or intFloor == nodWorld.nodTower.objPlan.last(), "Got to the lowest floor")
	_expect(nodMission.enmStage == TowerMission.Stage.WON, "%s, in %.0f s; %d guards down, a mate down %d times, you lost %.0f health, %d jumps" % ["Won" if nodMission.enmStage == TowerMission.Stage.WON else "Not won", float(intTicks - intFrom) / 60.0, nodMission.intKilled, intDowns, fltHurt, intDreamt])
	if nodMission.enmStage == TowerMission.Stage.WON:
		await _check_way_home()


## Won: the gunship flies on and up, without a pause, until the picture is black.
func _check_way_home() -> void:
	var nodMission: TowerMission = nodWorld.nodMission
	var nodShip: HelicopterController = nodMission.nodRide.nodShip
	var fltSlowest: float = INF
	var fltRose: float = nodShip.global_position.y
	var fltLeast: float = INF
	var intBegan: int = intTicks
	while nodMission.dark() < 1.0 and intTicks - intBegan < 600:
		await get_tree().physics_frame
		fltSlowest = minf(fltSlowest, nodShip.vc3Velocity.length())
		fltLeast = minf(fltLeast, nodShip.vc3Velocity.y)
	fltRose = nodShip.global_position.y - fltRose
	_expect(fltSlowest > 15.0 and fltLeast > 2.0 and fltRose > 30.0, "The gunship flies on, never slower than %.0f m/s, and climbs %.0f m, never slower than %.1f m/s, while it gets dark" % [fltSlowest, fltRose, fltLeast])
	_expect(nodMission.dark() >= 1.0 and nodWorld.nodView.get_index() > nodWorld.nodUi.get_node("Gear").get_index() and nodWorld.nodView.get_index() < nodWorld.nodPause.get_index(),
			"All black after %.1f s, over the rest of the screen and under the menus" % (float(intTicks - intBegan) / 60.0))


## Another go: moved in the air, landed, all down, lost; and again, started over in the air.
func _check_again() -> void:
	await _seconds(2.0)
	_expect(nodWorld.nodMission.nodVault.is_done() and nodWorld.nodCombat.marks() > 0, "The vault's screen says the data is taken, and there are bullet holes: %d" % nodWorld.nodCombat.marks())
	await _fire_once()
	if not _expect(await _wait_for(TowerMission.Stage.ARRIVING, 15.0), "Fire starts another go"):
		return
	_expect(nodWorld.nodMission.nodVault.enmLook == UseScreen.Look.READY and nodWorld.nodCombat.marks() == 0, "All is as at the start: the vault is ready, and no bullet holes are left")
	await _seconds(4.0)
	var nodTower: Tower = nodWorld.nodTower
	var vc3Before: Vector3 = nodTower.to_local(nodWorld.nodMission.nodRide.nodShip.global_position)
	nodWorld.nodOrigin._shift(400, -400)
	await _seconds(0.05)
	var fltJump: float = nodTower.to_local(nodWorld.nodMission.nodRide.nodShip.global_position).distance_to(vc3Before)
	_expect(fltJump < 5.0, "The floating origin moves, and the gunship with it (%.1f m on)" % fltJump)
	_tap("helicopter_land")
	if not _expect(await _wait_for(TowerMission.Stage.DOWN, 60.0), "It lands"):
		return
	await _seconds(2.0)
	await _check_orders()
	await _check_fallen()
	await _check_dream()
	bolSafe = false
	for nodMate: TeamMate in nodWorld.nodSquad.arrMates:
		_put_down(nodMate.nodBody)
	_put_down(nodWorld.nodPlayer.nodBody)
	_expect(await _wait_for(TowerMission.Stage.LOST, 5.0), "Everybody down is lost")
	bolSafe = true
	await _seconds(2.0)
	await _fire_once()
	_expect(await _wait_for(TowerMission.Stage.ARRIVING, 15.0), "Another go after losing")
	await _seconds(3.0)
	nodWorld._to_start()
	_expect(await _wait_for(TowerMission.Stage.ARRIVING, 15.0), "Starting over in the air")
	await _seconds(1.0)
	var nodMission: TowerMission = nodWorld.nodMission
	_expect(nodMission.left_on(0) == nodMission.resSettings.arrGuards[0] and nodWorld.nodSquad.arrMates.size() == Squad.INT_MATES and not nodWorld.nodDark.visible,
			"All as at the start: %d guards, %d mates" % [nodMission.left_on(0), nodWorld.nodSquad.arrMates.size()])


## The orders on their dial, each tapped, held or scrolled to, with guards about: which order is on, and where the team goes.
func _check_orders() -> void:
	var nodSquad: Squad = nodWorld.nodSquad
	var objList: DialList = nodSquad.nodDial.objList
	objList.reset() # Not as you have put them yourself.
	for nodMate: TeamMate in nodSquad.arrMates:
		nodMate.nodBody.fltLeast = 1.0
	_expect(nodSquad.enmOrder == Squad.Order.COVER, "The team starts by twos")
	var vc3You: Vector3 = nodWorld.nodPlayer.nodWalker.global_position
	for intI: int in range(objList.arrChoices.size()):
		var enmWant: Squad.Order = objList.arrChoices[intI].intWhich as Squad.Order
		if enmWant == Squad.Order.MOVE:
			continue # _check_move()
		await _dial(intI)
		var bolSigned: bool = false # At any time: a shot, or a spell, breaks it off at once.
		for intTick: int in range(6):
			bolSigned = bolSigned or nodSquad.arrMates.any(func(nodMate: TeamMate) -> bool: return nodMate.nodPerson != null and nodMate.nodPerson.enmSign == Squad.DIC_SIGNS[enmWant])
			await get_tree().physics_frame
		var strOrder: String = objList.arrChoices[intI].strName
		if not _expect(nodSquad.enmOrder == enmWant, "%s: %s" % ["A tap" if intI == 0 else "Scrolled up by %d" % (intI - 1), strOrder]):
			continue
		_expect(bolSigned, "One of them gives the hand signal for it")
		_expect(nodWorld.nodPlayer.nodRifle.nodArms.enmSign == Squad.DIC_SIGNS[enmWant], "So does your own hand")
		if enmWant == Squad.Order.FALL_BACK:
			_find_room_behind()
		await _seconds(6.0 if enmWant in [Squad.Order.CLOSE, Squad.Order.FALL_BACK] else 1.0)
		vc3You = nodWorld.nodPlayer.nodWalker.global_position
		var fltFar: float = 0.0
		for nodMate: TeamMate in nodSquad.arrMates:
			fltFar = maxf(fltFar, nodMate.global_position.distance_to(vc3You))
		if enmWant == Squad.Order.CLOSE:
			_expect(fltFar < Squad.FLT_PULL_CLOSE + 1.0, "They are close: the furthest %.1f m off" % fltFar)
		elif enmWant == Squad.Order.FALL_BACK:
			# Under fire they walk backwards, shooting: from far ahead that takes a while.
			var fltTook: float = 6.0
			while _least_behind() <= 0.0 and fltTook < FLT_FALL_BACK:
				await _seconds(0.5)
				fltTook += 0.5
			_expect(_least_behind() > 0.0, "They are behind you, by %.1f m at least, after %.1f s" % [_least_behind(), fltTook])
	nodSquad.order(Squad.Order.COVER)
	bolSlowed = true
	await _check_move()
	await _check_dial()
	bolSlowed = false


## Sent to a spot by pressing and holding: time slows meanwhile, they go there and wait, and are with you again once you come.
func _check_move() -> void:
	var nodSquad: Squad = nodWorld.nodSquad
	var nodPlayer: DrowPlayer = nodWorld.nodPlayer
	var vc3You: Vector3 = nodPlayer.nodWalker.global_position
	var vc3There: Vector3 = Vector3.INF
	_press("drow_orders", true)
	for intI: int in range(16):
		nodPlayer.fltCamYaw = wrapf(float(intI) * TAU / 16.0, -PI, PI)
		nodPlayer.fltCamPitch = -0.17 # The floor some 9 m off.
		await _seconds(0.3)
		if nodSquad.vc3Aim != Vector3.INF and nodSquad.vc3Aim.distance_to(vc3You) > 7.0 and nodSquad.vc3Aim.distance_to(vc3You) < 14.0:
			vc3There = nodSquad.vc3Aim
			break
	if not _expect(vc3There != Vector3.INF, "Held, the orders' key points at a spot they can go to"):
		_press("drow_orders", false)
		return
	await _seconds(0.3)
	_expect(is_equal_approx(Engine.time_scale, KeyDial.FLT_SLOW) and nodSquad.nodMarker.visible, "Time is slowed while you point: %.2f" % Engine.time_scale)
	_press("drow_orders", false)
	await _seconds(0.3)
	_expect(nodSquad.enmOrder == Squad.Order.MOVE and nodSquad.vc3Point.distance_to(vc3There) < 1.0, "Let go, they are sent there")
	_expect(is_equal_approx(Engine.time_scale, 1.0), "Time goes on as before")
	var fltTook: float = 0.0
	while not nodSquad.bolThere and fltTook < 20.0:
		await _seconds(0.5)
		fltTook += 0.5
	_expect(nodSquad.bolThere, "They are there after %.1f s" % fltTook)
	await _seconds(3.0)
	_expect(nodSquad.enmOrder == Squad.Order.MOVE and nodSquad.bolThere and nodSquad.arrMates.all(func(nodMate: TeamMate) -> bool: return nodMate.global_position.distance_to(nodSquad.vc3Point) < Squad.FLT_PULL_MOVE + 1.5), "They keep near it: the furthest %.1f m off" % nodSquad.arrMates.reduce(func(fltMost: float, nodMate: TeamMate) -> float: return maxf(fltMost, nodMate.global_position.distance_to(nodSquad.vc3Point)), 0.0))
	nodPlayer.nodWalker.teleport(Transform3D(Basis.IDENTITY, nodSquad.vc3Point + Vector3.UP * 0.1))
	await _seconds(0.5)
	_expect(nodSquad.enmOrder == Squad.Order.COVER, "Once you come, they are with you as before")
	nodPlayer.nodWalker.teleport(Transform3D(Basis.IDENTITY, vc3You + Vector3.UP * 0.1))
	await _seconds(1.0)


## The dial itself: calling it off, another order of the list, and the setup screen.
func _check_dial() -> void:
	var nodSquad: Squad = nodWorld.nodSquad
	var objList: DialList = nodSquad.nodDial.objList
	_press("drow_orders", true)
	await _seconds(0.3)
	var bolWasOpen: bool = nodSquad.nodDial.bolOpen
	_tap("drow_aim")
	await _seconds(0.3)
	_expect(bolWasOpen and KeyDial.nodHeld == null, "Aiming calls it off")
	_press("drow_orders", false)
	await _seconds(0.3)
	_expect(nodSquad.enmOrder == Squad.Order.COVER and is_equal_approx(Engine.time_scale, 1.0), "And then nothing changes")
	_press("drow_orders", true)
	await _seconds(0.3)
	for bolPressed: bool in [true, false] as Array[bool]:
		var evPad: InputEventJoypadButton = InputEventJoypadButton.new()
		evPad.button_index = JOY_BUTTON_LEFT_SHOULDER
		evPad.pressed = bolPressed
		Input.parse_input_event(evPad)
	await _seconds(0.3)
	_expect(nodSquad.nodDial.intAt == 2 and not nodSquad.nodDream.is_out(), "The pad's left shoulder goes on to the next, and doesn't dreamwalk")
	_tap("drow_aim")
	_press("drow_orders", false)
	await _seconds(0.3)
	_press("drow_orders", true)
	await _seconds(0.3)
	_tap("drow_setup")
	for intI: int in range(5):
		await get_tree().process_frame
	_expect(get_tree().paused and nodWorld.nodKeys.visible and KeyDial.nodHeld == null and is_equal_approx(Engine.time_scale, 1.0), "Tab stops the game and shows the keys, and lets go of the dial")
	_press("drow_orders", false)
	_tap("drow_setup")
	for intI: int in range(5):
		await get_tree().process_frame
	_expect(not get_tree().paused and not nodWorld.nodKeys.visible, "Tab again, and it goes on")
	_expect(nodSquad.enmOrder == Squad.Order.COVER, "No order came of it")
	objList.arrange(PackedStringArray(["close", "gone_from_the_game", "follow"]))
	_expect(objList.arrChoices.size() == objList.arrUsual.size() and objList.arrChoices[2].strKey == "move", "A saved order with something unknown in it still holds every choice")
	await _dial(0)
	await _seconds(0.1)
	_expect(nodSquad.enmOrder == Squad.Order.CLOSE, "What you put first is the tap")
	await _dial(1)
	await _seconds(0.1)
	_expect(nodSquad.enmOrder == Squad.Order.FOLLOW, "And what you put second the press and hold")
	objList.reset()
	nodSquad.order(Squad.Order.COVER)


## Runs over every guard lying on the roof: they stay where they fell, and as they lie.
func _check_fallen() -> void:
	var nodPlayer: DrowPlayer = nodWorld.nodPlayer
	var arrFallen: Array[CorpGuard] = []
	arrFallen.assign(nodWorld.nodMission.dicGuards[0])
	for nodGuard: CorpGuard in arrFallen:
		_put_down(nodGuard.nodBody)
	await _seconds(3.0)
	var intOver: int = 0
	var fltMoved: float = 0.0
	var fltTurned: float = 0.0
	for nodGuard: CorpGuard in arrFallen:
		var vc3Lay: Vector3 = nodGuard.global_position
		var fltLay: float = nodGuard.rotation.y
		for intI: int in range(8):
			var vc3From: Vector3 = vc3Lay + Vector3.BACK.rotated(Vector3.UP, TAU * float(intI) / 8.0) * 2.5
			if nodWorld.nodNav.nearest(vc3From).distance_to(vc3From) > 0.5 or not nodWorld.nodFight.is_clear(vc3From + Vector3.UP * 0.5, vc3Lay + Vector3.UP * 0.5):
				continue
			nodPlayer.nodWalker.teleport(Transform3D(Basis.IDENTITY, vc3From))
			nodPlayer.fltCamYaw = TAU * float(intI) / 8.0
			Input.action_press("move_forward")
			Input.action_press("move_fast")
			var fltNear: float = INF
			for intTick: int in range(60):
				await get_tree().physics_frame
				fltNear = minf(fltNear, nodPlayer.nodWalker.global_position.distance_to(nodGuard.global_position))
			_let_go()
			intOver += int(fltNear < 0.5)
			fltMoved = maxf(fltMoved, nodGuard.global_position.distance_to(vc3Lay))
			fltTurned = maxf(fltTurned, absf(angle_difference(fltLay, nodGuard.rotation.y)))
			break
	_expect(intOver > 0, "Ran over %d of %d fallen guards" % [intOver, arrFallen.size()])
	_expect(fltMoved < 0.02 and fltTurned < 0.02, "They stay as they fell: moved %.2f m, turned %.0f degrees at most" % [fltMoved, rad_to_deg(fltTurned)])


## Into each mate and home again, by the keys: you are where the mate was, with their health, and your body is where you were and fights on. Then being
## pushed out, whoever you are in going down, and your own body going down, until somebody gets it up.
func _check_dream() -> void:
	var nodSquad: Squad = nodWorld.nodSquad
	var nodDream: DreamWalk = nodSquad.nodDream
	var nodPlayer: DrowPlayer = nodWorld.nodPlayer
	bolSafe = false
	for nodGuard: CorpGuard in nodWorld.nodMission.dicGuards[0]:
		_put_down(nodGuard.nodBody)
	nodPlayer.nodBody.fltHealth = 100.0
	MagicSettings.shared().bolTeamCasts = false # A healer who sees somebody at 41 health heals them, and you too.
	for intI: int in range(Squad.INT_MATES):
		var nodMate: TeamMate = nodSquad.arrMates[intI]
		nodMate.nodBody.get_up(1.0)
		await _seconds(1.5)
		nodMate.nodBody.fltHealth = 41.0 + float(intI)
		nodMate.nodBody.fltSinceHurt = 0.0
		nodPlayer.nodBody.fltHealth = 77.0
		nodPlayer.nodBody.fltSinceHurt = 0.0
		var vc3Mate: Vector3 = nodMate.global_position
		var vc3You: Vector3 = nodPlayer.nodWalker.global_position
		nodDream._pick(intI)
		await _seconds(0.1)
		var bolThere: bool = nodPlayer.nodWalker.global_position.distance_to(vc3Mate) < 0.6 and nodMate.global_position.distance_to(vc3You) < 0.6
		_expect(nodDream.intIn == intI and bolThere and is_equal_approx(nodPlayer.nodBody.fltHealth, 41.0 + float(intI)) and is_equal_approx(nodDream.home_body().fltHealth, 77.0),
			"In %s: where they were, with their health, and your body where you were" % nodMate.name)
		_expect(nodPlayer.bolBetween and not nodPlayer.nodRifle.bolReady, "The view is on its way, the rifle down")
		await _seconds(0.5)
		_expect(not nodPlayer.bolBetween and nodPlayer.nodRifle.bolReady and nodPlayer.nodCamera.global_position.distance_to(nodPlayer.nodBody.eye()) < 0.3, "It has arrived, and you can shoot")
		_expect(nodMate.nodPerson.nodMask.visible, "Your body wears its mask")
		_tap("drow_dream")
		await _seconds(0.5)
		_expect(not nodDream.is_out() and is_equal_approx(nodPlayer.nodBody.fltHealth, 77.0) and not nodMate.nodPerson.nodMask.visible, "Home again, all as it was: %.0f health" % nodPlayer.nodBody.fltHealth)
	MagicSettings.shared().bolTeamCasts = true
	# Too soon again; pushed out in the end; your body shoots meanwhile.
	nodDream.arrRest[0] = nodDream.resSettings.fltLeast * 0.5
	nodDream._pick(0)
	await _seconds(0.1)
	_expect(not nodDream.is_out(), "Nobody lets you in who hasn't rested")
	nodDream.arrRest[1] = 1.0
	nodDream._pick(1)
	await _seconds(0.5)
	var arrFoes: Array[CorpGuard] = nodWorld.nodMission._put(0, 1, nodDream.home_body().global_position, 6.0, 20.0)
	var arrShots: Array[int] = [0]
	var cbCount: Callable = func(_vc3From: Vector3, _vc3To: Vector3, nodBy: HitBody, _fltLoud: float) -> void:
		arrShots[0] += int(nodBy == nodDream.home_body())
	nodWorld.nodCombat.flew.connect(cbCount)
	nodSquad.order(Squad.Order.ATTACK, nodDream.home_body().global_position)
	var fltTook: float = 0.5
	var fltAgain: float = 4.0
	while nodDream.is_out() and fltTook < nodDream.resSettings.fltStay + 5.0:
		if arrShots[0] == 0: # Alive until your body has shot.
			for nodFoe2: CorpGuard in arrFoes:
				nodFoe2.nodBody.fltHealth = nodFoe2.nodBody.fltMost
				if fltTook >= fltAgain: # Hidden all this time: out where your body sees it.
					_put_in_sight(nodFoe2, nodDream.home_body())
			fltAgain = fltTook + 4.0 if fltTook >= fltAgain else fltAgain
		nodPlayer.nodBody.fltHealth = 100.0
		nodDream.home_body().fltHealth = 100.0
		await get_tree().physics_frame
		fltTook += 1.0 / 60.0
	nodWorld.nodCombat.flew.disconnect(cbCount)
	_expect(arrShots[0] > 0, "Your body fights on without you: %d shots" % arrShots[0])
	_expect(absf(fltTook - nodDream.resSettings.fltStay) < 1.0, "Pushed out after %.1f s" % fltTook)
	for nodGuard: CorpGuard in nodWorld.nodMission.dicGuards[0]:
		_put_down(nodGuard.nodBody)
	nodSquad.order(Squad.Order.CLOSE)
	await _seconds(5.0)
	# Whoever you are in goes down.
	nodDream.arrRest.fill(1.0)
	nodDream._pick(2)
	await _seconds(0.5)
	_put_down(nodPlayer.nodBody)
	await _seconds(0.1)
	_expect(not nodDream.is_out() and not nodPlayer.nodBody.bolDown and nodDream.body_of(2).bolDown, "Whoever you are in goes down: you are home, and they lie there")
	nodDream.body_of(2).get_up(1.0)
	# Your own body goes down: you stay out, are handed on, and can go home once it is up.
	await _seconds(1.5)
	nodDream.arrRest.fill(1.0)
	nodDream._pick(0)
	await _seconds(0.5)
	for nodMate: TeamMate in nodSquad.arrMates:
		nodMate.process_mode = Node.PROCESS_MODE_DISABLED # Nobody helps yet.
	nodPlayer.nodWalker.teleport(Transform3D(Basis.IDENTITY, nodWorld.nodNav.nearest(nodDream.home_body().global_position + Vector3(4.0, 0.0, 0.0))))
	_put_down(nodDream.home_body())
	nodDream._pick(0)
	await _seconds(0.1)
	_expect(nodDream.intIn == 0, "Your body is down: no way home")
	nodDream.arrRest[0] = 0.0
	await _seconds(0.1)
	_expect(nodDream.is_out() and nodDream.intIn != 0 and nodWorld.nodMission.enmStage == TowerMission.Stage.DOWN, "Pushed out, you are handed on to %s" % nodSquad.arrMates[nodDream.intIn].name)
	for nodMate: TeamMate in nodSquad.arrMates:
		nodMate.process_mode = Node.PROCESS_MODE_INHERIT
	fltTook = 0.0
	while nodDream.home_body().bolDown and fltTook < 20.0:
		nodDream.arrRest[nodDream.intIn] = 1.0
		await get_tree().physics_frame
		fltTook += 1.0 / 60.0
	_expect(not nodDream.home_body().bolDown, "The others get your body up, after %.1f s" % fltTook)
	_tap("drow_dream")
	await _seconds(0.5)
	_expect(not nodDream.is_out() and not nodPlayer.nodBody.bolDown, "And you can go home")
	# Out of your own body when it is down already.
	_put_down(nodPlayer.nodBody)
	nodDream._pick(1)
	await _seconds(0.1)
	_expect(nodDream.intIn == 1 and not nodPlayer.nodBody.bolDown and nodDream.home_body().bolDown, "Down, you can still leave your body")
	nodSquad.order(Squad.Order.COVER)
	# The rest of the check goes on from here, out of your body: everybody down is lost all the same.


## How far behind you the one furthest forward is, metres.
## With your back to a wall they gather round you, for want of room behind you: then to another spot on the roof.
func _find_room_behind() -> void:
	var nodSquad: Squad = nodWorld.nodSquad
	for intI: int in range(40):
		var vc3You: Vector3 = nodWorld.nodPlayer.nodWalker.global_position
		if nodSquad.vc3Back.distance_to(vc3You) > FLT_ROOM_BEHIND:
			return
		var vc3At: Vector3 = nodWorld.nodTower.random_spot(0)
		if vc3At != Vector3.INF:
			nodWorld.nodPlayer.nodWalker.teleport(Transform3D(Basis.IDENTITY, vc3At))
			nodSquad._pick_back(vc3At)


func _least_behind() -> float:
	var vc3You: Vector3 = nodWorld.nodPlayer.nodWalker.global_position
	var vc3Back: Vector3 = Vector3.BACK.rotated(Vector3.UP, nodWorld.nodSquad.objPairs.front(vc3You))
	var fltOut: float = INF
	for nodMate: TeamMate in nodWorld.nodSquad.arrMates:
		fltOut = minf(fltOut, (nodMate.global_position - vc3You).dot(vc3Back))
	return fltOut


func _put_down(nodBody: HitBody) -> void:
	nodBody.fltLeast = 0.0
	var objHit: ShotHit = ShotHit.new()
	objHit.fltDamage = 1000.0
	nodBody.take_hit(objHit)


func _fire_once() -> void:
	Input.action_press("drow_fire")
	await get_tree().physics_frame
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("drow_fire")


## Somewhere on your floor with nothing between it and somebody, standing or crouched.
func _put_in_sight(nodGuard: CorpGuard, nodOf: HitBody) -> void:
	for intI: int in range(200):
		var vc3At: Vector3 = nodWorld.nodTower.random_spot(nodGuard.intLevel)
		if vc3At == Vector3.INF or vc3At.distance_to(nodOf.global_position) < 5.0 or vc3At.distance_to(nodOf.global_position) > 20.0:
			continue
		if nodWorld.nodFight.is_clear(nodOf.eye(), vc3At + Vector3.UP * 0.8) and nodWorld.nodFight.is_clear(nodOf.eye(), vc3At + Vector3.UP * 1.6):
			nodGuard.drop_cover()
			nodGuard.put_at(vc3At, 0.0)
			return


## Nobody is put where the lift goes.
func _check_spots() -> void:
	var nodTower: Tower = nodWorld.nodTower
	var intBad: int = 0
	var intGood: int = 0
	for intLevel: int in range(nodWorld.nodTower.objPlan.last() + 1):
		for intI: int in range(500):
			var vc3Spot: Vector3 = nodTower.random_spot(intLevel)
			if vc3Spot == Vector3.INF:
				continue
			var vc3Here: Vector3 = nodTower.to_local(vc3Spot)
			var bolInLift: bool = absf(vc3Here.x - nodTower.objPlan.shaft_of(intLevel).x) < TowerPlan.FLT_LIFT_HALF and absf(vc3Here.z - nodTower.objPlan.shaft_of(intLevel).y) < TowerPlan.FLT_LIFT_HALF
			intBad += int(bolInLift)
			intGood += int(not bolInLift)
	_expect(intBad == 0 and intGood > 1000, "Places for guards: %d good, %d in the lift shaft" % [intGood, intBad])


## Whoever asks the way again and again as they go gets there, and not by way of back and forth: from all over each floor that is there to its way down.
func _check_ways() -> void:
	var nodTower: Tower = nodWorld.nodTower
	var intLost: int = 0
	var intAll: int = 0
	var fltMost: float = 0.0
	for intLevel: int in range(1, nodWorld.nodTower.objPlan.last()):
		if nodTower.nodFloors != null and not nodTower.nodFloors.is_ready(intLevel):
			continue
		var vc3To: Vector3 = nodTower.stairs_top(intLevel) if not nodTower.dicLifts.has(intLevel) else nodTower.way_down(intLevel)
		for intI: int in range(INT_WAYS):
			var vc3At: Vector3 = nodTower.random_spot(intLevel)
			if vc3At == Vector3.INF or nodWorld.nodNav.walk(vc3At, vc3To, 300.0) == INF:
				continue
			var fltExtra: float = _walk_over(vc3At, vc3To)
			intAll += 1
			intLost += int(fltExtra == INF)
			fltMost = maxf(fltMost, fltExtra if fltExtra < INF else 0.0)
	_expect(intLost == 0 and intAll >= 20, "%d ways over the floors, asked for again at every step: %d never got there, the others walked at most %.1f m more than it said at first" % [intAll, intLost, fltMost])
	seed(intSeed)


## How much further than it said at first, metres; INF: never got there.
func _walk_over(vc3At: Vector3, vc3To: Vector3) -> float:
	var pckOn: PackedVector3Array = PackedVector3Array()
	var intCorner: int = 0
	var fltFirst: float = -1.0
	var fltWalked: float = 0.0
	while vc3At.distance_to(vc3To) > 1.0:
		pckOn = nodWorld.nodNav.path_on(vc3At, vc3To, pckOn, intCorner)
		intCorner = 1
		if fltFirst < 0.0:
			fltFirst = NavTiles.length_of(pckOn)
		if pckOn.size() < 2 or fltWalked > fltFirst * 2.0 + 5.0:
			return INF
		while intCorner < pckOn.size() - 1 and vc3At.distance_to(pckOn[intCorner]) < 0.4:
			intCorner += 1
		vc3At = vc3At.move_toward(pckOn[intCorner], FLT_WAY_STEP)
		fltWalked += FLT_WAY_STEP
	return fltWalked - fltFirst


# ---------------------------------------------------------------- the one who plays

func _play_tick(nodMission: TowerMission) -> void:
	var nodPlayer: DrowPlayer = nodWorld.nodPlayer
	if nodPlayer.nodBody.bolDown or nodPlayer.bolSeated or nodMission.enmStage not in [TowerMission.Stage.DOWN, TowerMission.Stage.LIFT, TowerMission.Stage.TOP]:
		_let_go()
		fltStuck = 0.0
		return
	if _shoot(nodPlayer):
		return
	for strKey: String in ["drow_fire", "drow_aim"]:
		Input.action_release(strKey)
	if _use_lift(nodMission):
		return
	var vc3To: Vector3 = _wants(nodMission)
	var vc3Here: Vector3 = nodPlayer.nodWalker.global_position
	if nodMission.is_at_goal() and (bolWide or bolRaid or nodMission.left_on(nodMission.intHere) == 0) and vc3Here.distance_to(vc3To) < 1.2:
		_let_go()
		Input.action_press("move_use")
		fltStuck = 0.0
		return
	Input.action_release("move_use")
	_walk(nodPlayer, vc3To, nodMission.enmStage == TowerMission.Stage.LIFT)


## In a lift: holds its button, once, and waits for the team; after a while it goes without them. False: in none.
func _use_lift(nodMission: TowerMission) -> bool:
	var nodLift: TowerLift = nodMission.lift_here()
	if nodLift == null or not nodLift.bolYouIn:
		intInLift = 0
		return false
	_let_go_of_walking_but_use()
	intInLift += 1
	fltStuck = 0.0
	look_at(nodLift.objFrom.nodButton.global_position)
	if nodLift.enmPhase == TowerLift.Phase.OPEN or intInLift > INT_LIFT_PATIENCE:
		if intInLift == INT_LIFT_PATIENCE + 1:
			_wrong("The team didn't get into the lift: %s" % nodMission.lift_text())
		if nodMission.nodButton != null:
			Input.action_press("move_use")
	else:
		Input.action_release("move_use")
	return true


func look_at(vc3At: Vector3) -> void:
	var nodPlayer: DrowPlayer = nodWorld.nodPlayer
	var vc3Way: Vector3 = vc3At - nodPlayer.nodBody.eye()
	nodPlayer.fltCamYaw = atan2(-vc3Way.x, -vc3Way.z)
	nodPlayer.fltCamPitch = atan2(vc3Way.y, Vector2(vc3Way.x, vc3Way.z).length())


func _let_go_of_walking_but_use() -> void:
	for strKey: String in ["move_forward", "move_left", "move_right"]:
		Input.action_release(strKey)


## Turns to whoever it sees first and fires in bursts. False: nobody.
func _shoot(nodPlayer: DrowPlayer) -> bool:
	var vc3Eye: Vector3 = nodPlayer.nodCamera.global_position
	if intTicks % 6 == 0:
		var nodBest: HitBody = null
		var fltBest: float = 45.0
		for nodBody: HitBody in nodWorld.nodFight.foes_of(HitBody.Party.TEAM):
			var fltFar: float = nodBody.global_position.distance_to(vc3Eye)
			if fltFar < fltBest and absf(nodBody.global_position.y - nodPlayer.nodWalker.global_position.y) < 3.0 and nodWorld.nodFight.can_see(vc3Eye, nodBody):
				nodBest = nodBody
				fltBest = fltFar
		if nodBest != nodFoe:
			intNotice = INT_NOTICES
		nodFoe = nodBest
		vc2Off = Vector2(randfn(0.0, FLT_AIMS), randfn(0.0, FLT_AIMS))
	if not is_instance_valid(nodFoe) or nodFoe.bolDown:
		nodFoe = null
		return false
	_let_go_of_walking()
	var vc3Way: Vector3 = (nodFoe.chest() if nodWorld.nodFight.is_clear(vc3Eye, nodFoe.chest()) else nodFoe.eye()) - vc3Eye
	nodPlayer.fltCamYaw = lerp_angle(nodPlayer.fltCamYaw, atan2(-vc3Way.x, -vc3Way.z) + deg_to_rad(vc2Off.x), 0.25)
	nodPlayer.fltCamPitch = lerpf(nodPlayer.fltCamPitch, atan2(vc3Way.y, Vector2(vc3Way.x, vc3Way.z).length()) + deg_to_rad(vc2Off.y), 0.25)
	intNotice -= 1
	Input.action_press("drow_aim")
	if intNotice < 0 and intTicks % 40 < 20:
		Input.action_press("drow_fire")
	else:
		Input.action_release("drow_fire")
	return true


func _let_go_of_walking() -> void:
	for strKey: String in ["move_forward", "move_left", "move_right", "move_use"]:
		Input.action_release(strKey)


## Where to: the nearest guard left on this floor, then the stairs, the computer, the lift, the gunship.
func _wants(nodMission: TowerMission) -> Vector3:
	var nodTower: Tower = nodWorld.nodTower
	var vc3Here: Vector3 = nodWorld.nodPlayer.nodWalker.global_position
	match nodMission.enmStage:
		TowerMission.Stage.LIFT:
			return nodTower.nodLift.entrance()
		TowerMission.Stage.TOP:
			var nodRide: GunshipRide = nodMission.nodRide
			return nodRide.nodShip.to_global(Vector3(3.0, 0.0, 0.0)) if nodRide.is_landed() else nodTower.pad().origin
	if nodMission.left_on(nodMission.intHere) > 0 and not ((bolWide or bolRaid) and nodMission.intHere > 0):
		var vc3Best: Vector3 = vc3Here
		var fltBest: float = INF
		for nodGuard: CorpGuard in nodMission.dicGuards[nodMission.intHere]:
			var fltFar: float = nodGuard.global_position.distance_to(vc3Here)
			if not nodGuard.nodBody.bolDown and fltFar < fltBest:
				fltBest = fltFar
				vc3Best = nodGuard.global_position
		return vc3Best
	if nodMission.nodExplore != null: # What you want is behind a locked door: the card first, and now and then what else there is to find.
		for objFind: TowerPlan.Find in nodMission.nodExplore.dicLying:
			var bolHere: bool = nodTower.objPlan.arrLevels[nodMission.intHere].arrFinds.has(objFind)
			var bolReached: bool = objFind.enmWhat == TowerPlan.FindKind.CARD or nodMission.nodExplore.objKnown.shut_door(nodMission.intHere) == null
			if bolHere and bolReached and (objFind.enmWhat == TowerPlan.FindKind.CARD or nodMission.intHere % 2 == 0):
				return nodTower.to_global(objFind.vc3At)
	if nodMission.intHere >= nodTower.objPlan.last():
		return nodTower.goal()
	return nodTower.way_down(nodMission.intHere) if nodTower.dicLifts.has(nodMission.intHere) else nodTower.stairs_foot(nodMission.intHere)


## Along the walkable map. bolStraight: the last steps go into the lift, where the map ends.
func _walk(nodPlayer: DrowPlayer, vc3To: Vector3, bolStraight: bool) -> void:
	var vc3Here: Vector3 = nodPlayer.nodWalker.global_position
	if intTicks % 15 == 0 or pckWay.is_empty():
		pckWay = nodWorld.nodNav.path_on(vc3Here, vc3To, pckWay, intWay)
		if bolStraight and vc3Here.distance_to(vc3To) < 5.0:
			pckWay = PackedVector3Array([vc3Here, vc3To])
		intWay = 1
		_watch_way(vc3Here, vc3To)
	while intWay < pckWay.size() - 1 and Vector2(pckWay[intWay].x - vc3Here.x, pckWay[intWay].z - vc3Here.z).length() < 0.4:
		intWay += 1
	if intWay >= pckWay.size() or vc3Here.distance_to(vc3To) < 0.6:
		_let_go_of_walking()
		return
	var vc3Way: Vector3 = pckWay[intWay] - vc3Here
	nodPlayer.fltCamYaw = lerp_angle(nodPlayer.fltCamYaw, atan2(-vc3Way.x, -vc3Way.z), 0.3)
	nodPlayer.fltCamPitch *= 0.8
	Input.action_press("move_forward")
	# Held up: a step aside, one way and then the other, as anybody would.
	Input.action_release("move_left")
	Input.action_release("move_right")
	if fltStuck > FLT_STUCK:
		Input.action_press("move_left" if fposmod(fltStuck, 2.0) < 1.0 else "move_right")


## Counts how long it has got no nearer; four times a second.
func _watch_way(vc3Here: Vector3, vc3To: Vector3) -> void:
	var fltLeft: float = NavTiles.length_of(pckWay)
	if vc3To.distance_to(vc3Goes) > 1.0:
		fltNearest = INF
		vc3Goes = vc3To
	if nodWorld.nodTower.is_in_lift(vc3Here) and nodWorld.nodMission.lift_here() != null: # It takes its time. Once there, you can still be held up by its doorpost.
		fltNearest = INF
		fltStuck = 0.0
		return
	var bolWaits: bool = nodWorld.nodMission.enmStage == TowerMission.Stage.TOP and not nodWorld.nodMission.nodRide.is_landed()
	var bolWhole: bool = not pckWay.is_empty() and pckWay[-1].distance_to(vc3To) < 2.0 # Cut short while the map is being joined up: no measure.
	if (bolWhole and fltLeft < fltNearest - 0.2) or vc3Here.distance_to(vc3To) < 1.5 or bolWaits:
		if bolWhole:
			fltNearest = minf(fltLeft, fltNearest)
		fltStuck = 0.0
	else:
		fltStuck += 0.25
		if is_equal_approx(fltStuck, FLT_STUCK):
			_say("Held up at %s" % nodWorld.nodTower.to_local(vc3Here).snappedf(0.1))
