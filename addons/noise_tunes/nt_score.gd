class_name NtScore
extends Node
## Music that follows the action, for any game: tell it which NtTrack is for now, how much is going on, and whether there is a fight, as often as you like.
## It changes songs only when it has to, brings parts in at once and lets them go slowly, and with a track that has a drop, has it hit on the next beat.
##
##   var nodScore: NtScore = NtScore.new()
##   add_child(nodScore)
##   nodScore.go_to(load("res://music/castle.tres"))      # an NtTrack
##   nodScore.fltIntensity = 0.4                          # every frame if you like
##   nodScore.bolAction = true                            # a fight: to the drop
##   nodScore.go_to(resAlarm, 0.3)                        # cuts to another song

## How much is going on, how much something is wrong, and how muffled it is: what NoiseTunes has under the same names, and what the mix goes to.
@export_range(0.0, 1.0) var fltIntensity: float = 1.0
@export_range(0.0, 1.0) var fltTension: float = 0.0
@export_range(0.0, 1.0) var fltMuffled: float = 0.0
## There is a fight: to the track's strAction, and back to its strCalm after it.
@export var bolAction: bool = false
## Parts come in at once. They leave one by one: from all to none in so many seconds.
@export var fltCoolsIn: float = 12.0
## Seconds to get tense, and to get over it.
@export var fltTenses: float = 0.25
@export var fltEases: float = 3.0
## How fast it gets louder or softer from one track to the next, dB a second.
@export var fltDbSpeed: float = 10.0
## The drop comes on a row of the pattern that so many rows divide: 4 is the next beat.
@export_range(1, 64) var intOnRows: int = 4

var nodTunes: NoiseTunes = NoiseTunes.new()
var resTrack: NtTrack
## The song it last looked at, and the row it heard.
var objSong: NtSong
var intRow: int = 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	nodTunes.name = "Tunes"
	add_child(nodTunes)


## Plays this track from now on: the one before fades out in fltFade seconds. A track of the same style and song number goes on in the song that is playing.
## null: fades to silence.
func go_to(resNew: NtTrack, fltFade: float = 1.5) -> void:
	var resOld: NtTrack = resTrack
	resTrack = resNew
	if resNew == null:
		nodTunes.stop(fltFade)
		return
	if resOld != null and resOld.resStyle == resNew.resStyle and resOld.intSong == resNew.intSong:
		return
	# The songs after it are of the same style.
	nodTunes.enter_area(resNew.resStyle)
	nodTunes.play(resNew.resStyle, resNew.intSong, fltFade)


func _process(fltDelta: float) -> void:
	# A game that slows time does not slow the music.
	var fltReal: float = fltDelta / maxf(Engine.time_scale, 0.01)
	_mix(fltReal)
	_follow_action()


func _mix(fltDelta: float) -> void:
	if nodTunes.bolStarting or not nodTunes.bolPlaying:
		# A new song starts with what it is to have.
		nodTunes.fltIntensity = fltIntensity
		nodTunes.fltTension = fltTension
	else:
		nodTunes.fltIntensity = maxf(fltIntensity, nodTunes.fltIntensity - fltDelta / maxf(fltCoolsIn, 0.1))
		nodTunes.fltTension = move_toward(nodTunes.fltTension, fltTension, fltDelta / maxf(fltTenses if fltTension > nodTunes.fltTension else fltEases, 0.01))
	nodTunes.fltMuffled = move_toward(nodTunes.fltMuffled, fltMuffled, fltDelta * 1.5)
	if resTrack != null and not nodTunes.bolWaiting: # Not while the one before fades.
		nodTunes.fltVolumeDb = move_toward(nodTunes.fltVolumeDb, resTrack.fltDb, fltDelta * fltDbSpeed) if nodTunes.bolPlaying else resTrack.fltDb


# ---------------------------------------------------------------- the drop

func _follow_action() -> void:
	if resTrack == null or resTrack.strAction.is_empty() or not nodTunes.bolPlaying or nodTunes.bolWaiting or nodTunes.objSong.resStyle != resTrack.resStyle:
		return
	objSong = nodTunes.objSong
	var intAction: int = objSong.section(resTrack.strAction)
	if intAction < 0:
		return
	if nodTunes.intPrepared != intAction:
		nodTunes.prepare(intAction)
	var intWas: int = intRow
	var vc2Heard: Vector2i = nodTunes.heard()
	intRow = vc2Heard.y
	var intNow: int = nodTunes.intEntry
	var bolThere: bool = objSong.arrSections[intNow] == resTrack.strAction
	if bolAction:
		if nodTunes.intJump >= 0 and nodTunes.intJump != intAction:
			# It was on its way to the calm when this began.
			nodTunes.intJump = -1
		if not bolThere:
			# It is made already, so the cut is as short as a frame. Just over the line between two beats is where it is not heard.
			if nodTunes.is_prepared() and floori(float(intWas) / float(intOnRows)) != floori(float(intRow) / float(intOnRows)):
				nodTunes.jump_to(intAction, true)
		elif _is_last(intNow) and nodTunes.intJump < 0:
			# The fight goes on: round again, and not on into the next section.
			nodTunes.jump_to(intAction)
		return
	# Nothing going on, so no build-up either: on to the next of the calm sections.
	if nodTunes.intJump < 0 and (bolThere or (_is_calm(intNow) and _is_last(intNow))):
		var intCalm: int = _next_calm(objSong.arrSections[intNow])
		if intCalm >= 0:
			nodTunes.jump_to(intCalm)


func _is_calm(intEntry: int) -> bool:
	return resTrack.strCalm.split(",", false).has(objSong.arrSections[intEntry])


## The first entry of the calm section after this one, round and round, or -1.
func _next_calm(strAfter: String) -> int:
	var strNames: PackedStringArray = resTrack.strCalm.split(",", false)
	var intFrom: int = strNames.find(strAfter)
	for intOf: int in strNames.size():
		var intFound: int = objSong.section(strNames[(intFrom + 1 + intOf) % strNames.size()])
		if intFound >= 0:
			return intFound
	return -1


## The last entry of its section.
func _is_last(intEntry: int) -> bool:
	return intEntry + 1 >= objSong.arrSections.size() or objSong.arrSections[intEntry + 1] != objSong.arrSections[intEntry]
