class_name CheckMusic
extends Node
## The music, for check_mission.gd. It listens in on the whole check, and says at the end whether each moment had its own music and the parts came and went.
## "music" tries the sound itself, alone and in real time, so without --fixed-fps:
##   godot --headless --path . res://drow/test/check_mission.tscn -- music
## Then the title's music has to last through the loading of the world without a gap, and each change of style may leave only a short silence.

const FLT_SILENT_DB: float = -50.0
## The longest silence a change may leave, seconds: the cloud machine is slow.
const FLT_GAP: float = 4.0

var nodCheck: Node
var nodMusic: DrowMusic
var dicSeen: Dictionary[DrowMusic.Moment, bool] = {}
## The most and the least of the parts while storming the building, and the most tension on the quiet way in.
var vc2Parts: Vector2 = Vector2(1.0, 0.0)
var fltTensest: float = 0.0
var bolWrongStyle: bool = false
## The silence now and the longest, seconds, the loudest peak, dB, and the longest frame, seconds.
var fltSilence: float = 0.0
var fltLongest: float = 0.0
var fltPeak: float = -100.0
var fltFrame: float = 0.0
var intLast: int = 0


func _init(nodNewCheck: Node) -> void:
	nodCheck = nodNewCheck
	name = "CheckMusic"


func _process(_fltDelta: float) -> void:
	nodMusic = DrowMusic.shared(self)
	var enmNow: DrowMusic.Moment = nodMusic.enmMoment
	dicSeen[enmNow] = true
	if enmNow == DrowMusic.Moment.FIGHT:
		vc2Parts = Vector2(minf(vc2Parts.x, nodMusic.fltIntensity), maxf(vc2Parts.y, nodMusic.fltIntensity))
	if enmNow == DrowMusic.Moment.SNEAK:
		fltTensest = maxf(fltTensest, nodMusic.fltTension)
	var nodTunes: NoiseTunes = nodMusic.nodTunes
	bolWrongStyle = bolWrongStyle or (nodTunes.bolPlaying and not nodTunes.bolWaiting and nodMusic.resTrack != null and nodTunes.objSong.resStyle != nodMusic.resTrack.resStyle)
	_listen()


func _listen() -> void:
	var intNow: int = Time.get_ticks_usec()
	var fltSince: float = float(intNow - intLast) / 1000000.0 if intLast > 0 else 0.0
	intLast = intNow
	fltFrame = maxf(fltFrame, fltSince)
	var intBus: int = AudioServer.get_bus_index(NoiseTunes.STR_BUS)
	if intBus < 0:
		return
	var fltNow: float = maxf(AudioServer.get_bus_peak_volume_left_db(intBus, 0), AudioServer.get_bus_peak_volume_right_db(intBus, 0))
	fltPeak = maxf(fltPeak, fltNow)
	fltSilence = fltSilence + fltSince if fltNow < FLT_SILENT_DB else 0.0
	fltLongest = maxf(fltLongest, fltSilence)


func _expect(bolRight: bool, strWhat: String) -> bool:
	return nodCheck.call("_expect", bolRight, strWhat)


## After the whole check: bolQuiet, with the quiet way in.
func judge(bolQuiet: bool) -> void:
	for enmOne: DrowMusic.Moment in [DrowMusic.Moment.FLIGHT, DrowMusic.Moment.FIGHT, DrowMusic.Moment.EVAC] as Array[DrowMusic.Moment]:
		_expect(dicSeen.has(enmOne), "Music: %s has its own" % DrowMusic.Moment.keys()[enmOne].to_lower())
	_expect(vc2Parts.x < 0.7 and vc2Parts.y >= 1.0, "Music: parts come and go with the fighting, %.2f to %.2f" % [vc2Parts.x, vc2Parts.y])
	_expect(not bolWrongStyle, "Music: always the style of the moment")
	if bolQuiet:
		_expect(dicSeen.has(DrowMusic.Moment.SNEAK) and fltTensest >= 1.0, "Music: sneaking has its own, and drops to the bass when a guard wonders")
		_expect(dicSeen.has(DrowMusic.Moment.LOST), "Music: it stops when all is lost")


# ---------------------------------------------------------------- the sound itself, in real time

func _wait(fltLong: float) -> void:
	await nodCheck.get_tree().create_timer(fltLong, true, false, true).timeout


## Before the world is there.
func title() -> void:
	GameSettings.setup() # As the title does: the Music slider's bus comes first.
	DrowMusic.shared(self).at_title()
	var intFrom: int = Time.get_ticks_msec()
	while fltPeak < FLT_SILENT_DB and Time.get_ticks_msec() - intFrom < 20000:
		await nodCheck.get_tree().process_frame
	_expect(fltPeak > FLT_SILENT_DB, "The title's music is heard after %.1f s" % (float(Time.get_ticks_msec() - intFrom) / 1000.0))
	await _wait(3.0)
	_forget()


func _forget() -> void:
	fltLongest = 0.0
	fltSilence = 0.0
	fltPeak = -100.0
	fltFrame = 0.0


## Everything in turn, while the mission stands still.
func run(nodWorld: DrowWorld) -> void:
	_expect(nodMusic.nodTunes.arrBacks.size() > 0 and nodMusic.nodTunes.arrBacks[0].get_skips() == 0, "Loading the world: the sound never ran out")
	_expect(fltLongest < FLT_GAP, "Loading the world: the longest silence is %.2f s, the longest frame %.2f s" % [fltLongest, fltFrame])
	nodMusic.nodMission = null # From here on we say what happens.
	for enmTo: DrowMusic.Moment in [DrowMusic.Moment.SNEAK, DrowMusic.Moment.FIGHT, DrowMusic.Moment.EVAC, DrowMusic.Moment.TITLE] as Array[DrowMusic.Moment]:
		_forget()
		nodMusic.fltIntensity = 1.0
		nodMusic.bolAction = false
		nodMusic._go_to(enmTo)
		await _wait(6.0)
		_expect(fltLongest < FLT_GAP and nodMusic.nodTunes.objSong.resStyle == nodMusic.resTrack.resStyle, "To %s (%s): %.2f s of silence, longest frame %.0f ms, peak %.1f dB" % [DrowMusic.Moment.keys()[enmTo].to_lower(),
				nodMusic.resTrack.resStyle.strName, fltLongest, fltFrame * 1000.0, fltPeak])
	await _check_drop()
	_expect(AudioServer.get_bus_send(AudioServer.get_bus_index(NoiseTunes.STR_BUS)) == &"Music", "It goes through the Music slider")
	var fltWas: float = GameSettings.dicVolume["Music"]
	GameSettings.dicVolume["Music"] = 0.0
	GameSettings.apply()
	_expect(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "At nothing, the slider silences it")
	GameSettings.dicVolume["Music"] = fltWas
	GameSettings.apply()
	nodWorld.get_tree().paused = true
	_forget()
	await _wait(4.0)
	_expect(fltLongest < 1.5, "It plays on behind the menu")
	nodWorld.get_tree().paused = false


## A fight starts: the drop, quickly and without a silence to speak of.
func _check_drop() -> void:
	nodMusic._go_to(DrowMusic.Moment.FIGHT)
	while nodMusic.nodTunes.bolWaiting or not nodMusic.nodTunes.is_prepared():
		await nodCheck.get_tree().process_frame
	await _wait(3.0)
	_forget()
	nodMusic.bolAction = true
	var intFrom: int = Time.get_ticks_msec()
	while nodMusic.nodTunes.objSong.arrSections[nodMusic.nodTunes.intEntry] != "Drop" and Time.get_ticks_msec() - intFrom < 5000:
		await nodCheck.get_tree().process_frame
	var fltTook: float = float(Time.get_ticks_msec() - intFrom) / 1000.0
	await _wait(2.0)
	_expect(fltTook < 1.2 and fltLongest < 0.5, "A fight: the drop after %.2f s, with %.2f s of silence" % [fltTook, fltLongest])
	nodMusic.bolAction = false
