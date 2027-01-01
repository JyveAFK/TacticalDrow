class_name DrowMusic
extends Node
## The music: NoiseTunes (addons/noise_tunes) makes it while you play, and this tells it what to play by what happens in the mission. Which music, and how much of
## it when, is in drow/music/music.tres. One for the whole game, beside the scenes, so that it plays on while the city loads.
##
## A change of parts is heard at once; another style takes half a second to two to be made, in which the one before fades out.

enum Moment { NONE, TITLE, FLIGHT, FIGHT, SNEAK, EVAC, LOST }

const STR_SETTINGS: String = "res://drow/music/music.tres"
## How often it looks at the mission, seconds.
const FLT_EVERY: float = 0.1
## How fast it gets louder or softer, dB a second.
const FLT_DB_SPEED: float = 10.0
## Out of a hint of something wrong it comes back slowly, in so many seconds; into it, in a quarter of one.
const FLT_EASES: float = 3.0
const FLT_TENSES: float = 0.25

static var nodShared: DrowMusic

var resSettings: MusicSettings = load(STR_SETTINGS) as MusicSettings
var nodTunes: NoiseTunes = NoiseTunes.new()
var nodMission: TowerMission
var enmMoment: Moment = Moment.NONE
var resTrack: MusicTrack
## What it goes to: see NoiseTunes.
var fltWantsIntensity: float = 0.0
var fltWantsTension: float = 0.0
var fltWantsMuffled: float = 0.0
## Since the flight began, and since the guards last knew where one of you is, seconds.
var fltFlown: float = 0.0
var fltSinceFight: float = INF
var fltWait: float = 0.0


## The one there is, or a new one.
static func shared(nodAny: Node) -> DrowMusic:
	if not is_instance_valid(nodShared):
		nodShared = DrowMusic.new()
		nodShared.name = "Music"
		nodAny.get_tree().root.add_child.call_deferred(nodShared)
	return nodShared


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	nodTunes.name = "Tunes"
	# Loading the world holds up the game for a moment.
	nodTunes.fltBuffer = 2.0
	# It rests only where the styles have an ambience, and the city has its own sound.
	nodTunes.bolBreaks = false
	nodTunes.arrStyles = [resSettings.resTitle.resStyle]
	add_child(nodTunes)


func at_title() -> void:
	nodMission = null
	_go_to(Moment.TITLE)


## Each new go has a new mission.
func follow(nodNewMission: TowerMission) -> void:
	nodMission = nodNewMission
	fltFlown = 0.0
	fltSinceFight = INF


func _process(fltDelta: float) -> void:
	# The dials slow the game, and not the music.
	var fltReal: float = fltDelta / maxf(Engine.time_scale, 0.01)
	fltWait -= fltReal
	if fltWait <= 0.0:
		_look(FLT_EVERY - fltWait)
		fltWait = FLT_EVERY
	_mix(fltReal)


# ---------------------------------------------------------------- what happens

func _look(fltSince: float) -> void:
	if not is_instance_valid(nodMission) or nodMission.is_queued_for_deletion() or nodMission.enmStage == TowerMission.Stage.WAITING:
		return
	if get_tree().paused:
		return
	fltSinceFight = 0.0 if is_fight() else fltSinceFight + fltSince
	var enmNew: Moment = moment_now()
	if enmNew == Moment.FLIGHT:
		fltFlown = fltFlown + fltSince if enmMoment == Moment.FLIGHT else 0.0
	_go_to(enmNew)
	fltWantsIntensity = intensity_now()
	fltWantsTension = 1.0 if enmNew == Moment.SNEAK and nodMission.nodQuiet.mood() != QuietWay.Mood.CALM else 0.0
	fltWantsMuffled = 0.0
	if nodMission.nodPlayer.nodBody.bolDown:
		fltWantsMuffled = resSettings.fltDownMuffled
	elif nodMission.enmStage == TowerMission.Stage.RIDING:
		fltWantsMuffled = resSettings.fltLiftMuffled


## Whether the guards know where one of you is, or did a moment ago.
func is_fight() -> bool:
	var dicKnown: Dictionary = nodMission.nodFight.arrKnown[HitBody.Party.GUARDS]
	for nodWho: HitBody in dicKnown:
		if (dicKnown[nodWho] as Fight.Seen).fltAgo < 1.0:
			return true
	return false


func moment_now() -> Moment:
	match nodMission.enmStage:
		TowerMission.Stage.ARRIVING:
			return Moment.FLIGHT
		TowerMission.Stage.DOWN:
			return Moment.SNEAK if nodMission.nodQuiet != null and not nodMission.nodQuiet.bolAlarm else Moment.FIGHT
		TowerMission.Stage.LOST:
			return Moment.LOST
	return Moment.EVAC


func intensity_now() -> float:
	var bolFight: bool = fltSinceFight < resSettings.fltFightLasts
	match enmMoment:
		Moment.FLIGHT:
			return resSettings.fltFight if bolFight else lerpf(resSettings.vc2Flight.x, resSettings.vc2Flight.y, clampf(fltFlown / resSettings.fltFlightBuilds, 0.0, 1.0))
		Moment.FIGHT:
			return resSettings.fltFight if bolFight else resSettings.fltExplore
		Moment.SNEAK:
			return resSettings.fltSneak
		Moment.EVAC:
			return resSettings.fltEvac if nodMission.is_expected() else resSettings.fltEvacQuiet
	return fltWantsIntensity


# ---------------------------------------------------------------- the music for it

func track_of(enmOf: Moment) -> MusicTrack:
	match enmOf:
		Moment.TITLE:
			return resSettings.resTitle
		Moment.FLIGHT:
			return resSettings.resFlight
		Moment.FIGHT:
			return resSettings.resFight
		Moment.SNEAK:
			return resSettings.resSneak
		Moment.EVAC:
			return resSettings.resEvac
	return null


func _go_to(enmNew: Moment) -> void:
	if enmNew == enmMoment:
		return
	var enmOld: Moment = enmMoment
	enmMoment = enmNew
	var resOld: MusicTrack = resTrack
	resTrack = track_of(enmNew)
	if enmNew == Moment.TITLE:
		fltWantsIntensity = 1.0
		fltWantsTension = 0.0
		fltWantsMuffled = 0.0
	if resTrack == null:
		nodTunes.stop(4.0)
		return
	if resOld != null and resOld.resStyle == resTrack.resStyle and resOld.intSong == resTrack.intSong:
		return
	# The songs after it are of the same style.
	nodTunes.enter_area(resTrack.resStyle)
	nodTunes.play(resTrack.resStyle, resTrack.intSong, resSettings.fltFadeAlarm if enmOld == Moment.SNEAK and enmNew == Moment.FIGHT else resSettings.fltFade)


func _mix(fltDelta: float) -> void:
	# A new song starts with what it is to have.
	if nodTunes.bolStarting or not nodTunes.bolPlaying:
		nodTunes.fltIntensity = fltWantsIntensity
		nodTunes.fltTension = fltWantsTension
	else:
		var fltCools: float = fltDelta / maxf(resSettings.fltCoolsIn, 0.1)
		nodTunes.fltIntensity = maxf(fltWantsIntensity, nodTunes.fltIntensity - fltCools)
		nodTunes.fltTension = move_toward(nodTunes.fltTension, fltWantsTension, fltDelta / (FLT_TENSES if fltWantsTension > nodTunes.fltTension else FLT_EASES))
	nodTunes.fltMuffled = move_toward(nodTunes.fltMuffled, fltWantsMuffled, fltDelta * 1.5)
	if resTrack != null and not nodTunes.bolWaiting: # Not while the one before fades.
		nodTunes.fltVolumeDb = move_toward(nodTunes.fltVolumeDb, resTrack.fltDb, fltDelta * FLT_DB_SPEED) if nodTunes.bolPlaying else resTrack.fltDb
