class_name DrowMusic
extends NtScore
## The music: NoiseTunes (addons/noise_tunes) makes it while you play, and this tells it what to play by what happens in the mission. Which music, and how much of
## it when, is in drow/music/music.tres. How that is done smoothly, and the drop when a fight starts, is NtScore's. One for the whole game, beside the scenes, so that it plays on
## while the city loads.

enum Moment { NONE, TITLE, FLIGHT, FIGHT, SNEAK, EVAC, LOST }

const STR_SETTINGS: String = "res://drow/music/music.tres"
## How often it looks at the mission, seconds.
const FLT_EVERY: float = 0.1

static var nodShared: DrowMusic

var resSettings: MusicSettings = load(STR_SETTINGS) as MusicSettings
var nodMission: TowerMission
var enmMoment: Moment = Moment.NONE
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
	super()
	# Loading the world holds up the game for a moment.
	nodTunes.fltBuffer = 2.0
	# It rests only where the styles have an ambience, and the city has its own sound.
	nodTunes.bolBreaks = false
	nodTunes.arrStyles = [resSettings.resTitle.resStyle]


func at_title() -> void:
	nodMission = null
	_go_to(Moment.TITLE)


## Each new go has a new mission.
func follow(nodNewMission: TowerMission) -> void:
	nodMission = nodNewMission
	fltFlown = 0.0
	fltSinceFight = INF


func _process(fltDelta: float) -> void:
	var intFrom: int = Time.get_ticks_usec()
	fltWait -= fltDelta / maxf(Engine.time_scale, 0.01)
	if fltWait <= 0.0:
		_look(FLT_EVERY - fltWait)
		fltWait = FLT_EVERY
	super(fltDelta)
	LagRecorder.add(DrowLag.intMusic, Time.get_ticks_usec() - intFrom)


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
	bolAction = fltSinceFight < resSettings.fltFightLasts
	_go_to(enmNew)
	fltIntensity = intensity_now()
	fltTension = 1.0 if enmNew == Moment.SNEAK and nodMission.nodQuiet.mood() != QuietWay.Mood.CALM else 0.0
	fltMuffled = 0.0
	if nodMission.nodPlayer.nodBody.bolDown:
		fltMuffled = resSettings.fltDownMuffled
	elif nodMission.enmStage == TowerMission.Stage.RIDING:
		fltMuffled = resSettings.fltLiftMuffled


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
	match enmMoment:
		Moment.FLIGHT:
			return resSettings.fltFight if bolAction else lerpf(resSettings.vc2Flight.x, resSettings.vc2Flight.y, clampf(fltFlown / resSettings.fltFlightBuilds, 0.0, 1.0))
		Moment.FIGHT:
			return resSettings.fltFight if bolAction else resSettings.fltExplore
		Moment.SNEAK:
			return resSettings.fltSneak
		Moment.EVAC:
			return resSettings.fltEvac if nodMission.is_expected() else resSettings.fltEvacQuiet
	return fltIntensity


# ---------------------------------------------------------------- the music for it

func track_of(enmOf: Moment) -> NtTrack:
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
	if enmNew == Moment.TITLE:
		fltIntensity = 1.0
		fltTension = 0.0
		fltMuffled = 0.0
		bolAction = false
	if enmNew == Moment.LOST:
		go_to(null, 4.0)
	else:
		go_to(track_of(enmNew), resSettings.fltFadeAlarm if enmOld == Moment.SNEAK and enmNew == Moment.FIGHT else resSettings.fltFade)
