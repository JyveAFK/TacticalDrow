class_name DrowLag
extends Node
## Tells the lag recorder (addons/lag_recorder, which knows nothing of this game) what goes on here: floor, guards, alarm, where you are and look, and who
## the pieces in view belong to. The clocks are started where the work is done: Fighter, Fight, PersonAnimator, DrowMusic. FrameLabel's fuller page shows the same numbers.
## The recorder is only there while GameSettings.records_lag(): switched off, it is taken away, with its memory.

## How often the pieces in view are counted, seconds.
const FLT_COUNTS: float = 1.0

## Guards and the team: all they do in a tick, walking and looking for cover with it. Cover: that part alone, whoever looks. People: moving everybody's bones.
static var intGuards: int = LagRecorder.clock("guards")
static var intTeam: int = LagRecorder.clock("team")
static var intCover: int = LagRecorder.clock("cover")
static var intPeople: int = LagRecorder.clock("people")
static var intMusic: int = LagRecorder.clock("music")

var nodWorld: DrowWorld
## Null: switched off.
var nodRecorder: LagRecorder
var objInView: LagInView = LagInView.new()
var fltCount: float = 0.0
# As it was in the last frame.
var nodMission: TowerMission
var enmStage: TowerMission.Stage = TowerMission.Stage.WAITING
var intHere: int = 0
var intKilled: int = 0
var bolAlarm: bool = false


func setup(nodNewWorld: DrowWorld) -> void:
	nodWorld = nodNewWorld
	_follow()


## Starts or ends the recorder, as the options say.
func _follow() -> void:
	if not GameSettings.records_lag():
		if nodRecorder != null:
			nodRecorder.bolAuto = false # What it was about to save isn't wanted.
			nodRecorder.queue_free()
			nodRecorder = null
			objInView = LagInView.new()
		return
	nodRecorder = LagRecorder.new()
	nodRecorder.name = "Recorder"
	nodRecorder.cbGame = game_now
	nodRecorder.cbFacts = facts
	nodRecorder.cbCounts = func() -> bool: return nodWorld.nodCover.bolIsCleared and not nodWorld.nodDark.visible
	nodRecorder.bolAuto = DisplayServer.get_name() != "headless" # The checks run slower or faster than real time.
	add_child(nodRecorder)


func _process(fltDelta: float) -> void:
	if GameSettings.records_lag() != (nodRecorder != null):
		_follow()
	if nodRecorder == null:
		return
	fltCount -= fltDelta / maxf(Engine.time_scale, 0.01)
	if fltCount <= 0.0:
		fltCount = FLT_COUNTS
		_start_count()
	objInView.step(nodWorld.nodCamera)
	var nodNow: TowerMission = nodWorld.nodMission
	if nodNow == null:
		return
	if nodMission != nodNow:
		nodMission = nodNow
		enmStage = TowerMission.Stage.WAITING
		intHere = 0
		intKilled = 0
		bolAlarm = false
		nodRecorder.note("a mission begins")
	if intHere != nodMission.intHere:
		intHere = nodMission.intHere
		objInView.forget() # Other guards are elsewhere now.
		nodRecorder.note("now on floor %d, number %d under the roof: %d guards up" % [nodWorld.nodTower.storey_of(intHere), intHere, nodMission.left_on(intHere)])
	if intKilled != nodMission.intKilled:
		intKilled = nodMission.intKilled
		var intLeft: int = nodMission.left_on(intHere)
		nodRecorder.note("a guard is down: %s" % ("that was the last on this floor" if intLeft == 0 else "%d left on this floor" % intLeft))
	if enmStage != nodMission.enmStage:
		enmStage = nodMission.enmStage
		nodRecorder.note("mission: %s" % _word(TowerMission.Stage.find_key(enmStage)))
	if bolAlarm != is_alarm():
		bolAlarm = is_alarm()
		nodRecorder.note("the alarm is %s" % ("on" if bolAlarm else "off"))


static func _word(varKey: Variant) -> String:
	return str(varKey).to_lower()


func is_alarm() -> bool:
	return nodMission.nodAlarm.playing or (nodMission.nodQuiet != null and nodMission.nodQuiet.bolAlarm)


func _start_count() -> void:
	objInView.dicRoots.clear()
	objInView.dicRoots[nodWorld.nodStreamer] = "city"
	objInView.dicRoots[nodWorld.nodSquad] = "team"
	objInView.dicRoots[nodWorld.nodCamera] = "your gun"
	for nodFlies: Node in [nodWorld.nodAir, nodWorld.nodAirports, nodWorld.nodTraffic] as Array[Node]:
		objInView.dicRoots[nodFlies] = "traffic"
	if nodWorld.nodTower != null and nodWorld.nodMission != null:
		objInView.dicRoots[nodWorld.nodTower] = "rooms"
		objInView.dicRoots[nodWorld.nodMission.nodRide] = "gunship"
		for intLevel: int in nodWorld.nodMission.dicGuards:
			for nodGuard: CorpGuard in nodWorld.nodMission.dicGuards[intLevel]:
				objInView.dicRoots[nodGuard] = "guards" if intLevel == nodWorld.nodMission.intHere else "guards elsewhere"
	objInView.start(nodWorld.nodCamera)


## Four times a second.
func game_now() -> Dictionary:
	var vc3At: Vector3 = nodWorld.nodCamera.global_position
	var dicOut: Dictionary = {
		"x": roundi(nodWorld.nodOrigin.world_x(vc3At.x)), "y": roundi(vc3At.y), "z": roundi(nodWorld.nodOrigin.world_z(vc3At.z)),
		"look": roundi(rad_to_deg(nodWorld.nodCamera.global_rotation.y)), "look_up": roundi(rad_to_deg(nodWorld.nodCamera.global_rotation.x)),
		"districts": nodWorld.nodStreamer.loaded_count(), "districts_coming": nodWorld.nodStreamer.pending_count(),
	}
	for strWhose: String in objInView.dicSeen:
		dicOut["see_" + strWhose.replace(" ", "_")] = objInView.dicSeen[strWhose]
	var nodNow: TowerMission = nodWorld.nodMission
	if nodNow == null:
		return dicOut
	var vc4Guards: Vector4i = count_guards()
	dicOut.merge({
		"stage": _word(TowerMission.Stage.find_key(nodNow.enmStage)), "floor": nodWorld.nodTower.storey_of(nodNow.intHere), "way_down": nodNow.intHere,
		"alarm": int(nodMission == nodNow and is_alarm()), "guards_here": vc4Guards.x, "guards_here_alert": vc4Guards.y, "guards_elsewhere": vc4Guards.z, "guards_resting": vc4Guards.w,
		"team_up": nodWorld.nodSquad.standing(), "in_mate": int(nodWorld.nodSquad.nodDream.is_out()), "clouds": _clouds(),
		"music": _word(DrowMusic.Moment.find_key(DrowMusic.shared(self).enmMoment)), "music_full": snappedf(DrowMusic.shared(self).fltIntensity, 0.01),
	})
	return dicOut


## Up on your floor, those of them who know of you, up on other floors, and asleep because their floor isn't there.
func count_guards() -> Vector4i:
	var vc4Out: Vector4i = Vector4i.ZERO
	for intLevel: int in nodWorld.nodMission.dicGuards:
		for nodGuard: CorpGuard in nodWorld.nodMission.dicGuards[intLevel]:
			if nodGuard.nodBody.bolDown:
				continue
			if nodGuard.process_mode == Node.PROCESS_MODE_DISABLED:
				vc4Out.w += 1
			elif intLevel == nodWorld.nodMission.intHere:
				vc4Out.x += 1
				vc4Out.y += int(nodGuard.bolAlert)
			else:
				vc4Out.z += 1
	return vc4Out


func _clouds() -> int:
	var intOut: int = 0
	for enmKind: Grenades.Kind in nodWorld.nodGrenades.dicClouds:
		for nodCloud: GasCloud in nodWorld.nodGrenades.dicClouds[enmKind]:
			intOut += int(not nodCloud.is_idle())
	return intOut


## For the top of the file. Nothing private: it is sent to others.
func facts() -> Dictionary:
	var resMission: TowerMissionSettings = nodWorld.resMission
	return {
		"game": str(ProjectSettings.get_setting("application/config/name")),
		"city seed": nodWorld.resCitySettings.intMasterSeed,
		"building": "%s, number %d, %s" % ["raid" if resMission.bolRaid else ("wide" if resMission.bolWide else "tower"),
			nodWorld.nodTower.objPlan.objRandom.seed if nodWorld.nodTower != null else 0, "quiet way in" if resMission.is_quiet() else "storming it"],
		"options": "quality %d, detail %d, reflections %d, puddles %s, traffic %d, building textures %d, indoor shine %.2f" % [GameSettings.intQuality, GameSettings.intDetail,
			GameSettings.intReflections, "on" if GameSettings.bolPuddles else "off", GameSettings.intTraffic, GameSettings.intSheet, GameSettings.fltIndoorShine],
	}
