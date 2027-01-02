class_name UseScreen
extends Node3D
## A screen on something you use once: the cameras' switch, the data vault. It says what it is for, shows how far you are while you hold the key, then that it is done,
## and a moment later it is dark. Its front is +z, its middle is at its origin. Where they are is in the plan (TowerPlan.Display); TowerMission puts them up and tells them what goes on.

## OFF: nothing to use here. SAYS: done, and still saying so. SPENT: done and dark.
enum Look { OFF, READY, BUSY, SAYS, SPENT }

const COL_READY: Color = Color(0.2, 0.65, 0.95)
const COL_BUSY: Color = Color(1.0, 0.7, 0.2)
const COL_OFF: Color = Color(0.012, 0.014, 0.02)
const COL_LAMP: Color = Color(1.0, 0.16, 0.1)
## Done, it flickers and then says so for this long, seconds.
const FLT_FLICKERS: float = 0.5
const FLT_SAYS: float = 3.0
## It need not be drawn from further off, metres.
const FLT_SEEN: float = 45.0

var enmLook: Look = Look.OFF
var strReady: String = ""
var strBusy: String = ""
var strDone: String = ""
var colDone: Color = Color.WHITE
var fltShare: float = 0.0
var fltClock: float = 0.0
var vc2Size: Vector2 = Vector2.ONE
var matScreen: StandardMaterial3D
## The strip of light over it, if it has one: on until it is done.
var matLamp: StandardMaterial3D
var nodWords: Label3D
var nodBar: MeshInstance3D
var nodWork: AudioStreamPlayer3D
var nodEnds: AudioStreamPlayer3D


## intLayer: the render layer of its floor.
func setup(objDisplay: TowerPlan.Display, intLayer: int) -> void:
	position = objDisplay.vc3At
	rotation.y = objDisplay.fltYaw
	vc2Size = objDisplay.vc2Size
	if objDisplay.enmWhat == TowerPlan.DisplayKind.CAMERAS:
		strReady = "CAMERAS ON"
		strBusy = "TURNING OFF"
		strDone = "CAMERAS OFF"
		colDone = Color(1.0, 0.08, 0.05)
	else:
		strReady = "DATA VAULT"
		strBusy = "COPYING"
		strDone = "DATA TAKEN"
		colDone = Color(0.1, 0.9, 0.35)
	matScreen = Tower._glow(COL_OFF, 1.0)
	_box(Vector3(vc2Size.x, vc2Size.y, 0.05), Vector3.ZERO, matScreen, intLayer)
	if objDisplay.vc3Lamp != Vector3.ZERO:
		matLamp = Tower._glow(COL_LAMP, 2.5)
		_box(objDisplay.vc3LampSize, objDisplay.vc3Lamp, matLamp, intLayer)
	var matBar: StandardMaterial3D = Tower._glow(Color.WHITE, 1.0)
	nodBar = _box(Vector3(1.0, vc2Size.y * 0.1, 0.01), Vector3(0.0, -vc2Size.y * 0.3, 0.03), matBar, intLayer)
	nodWords = Label3D.new()
	nodWords.font_size = 64
	nodWords.outline_size = 0
	nodWords.pixel_size = vc2Size.x * 0.0019
	nodWords.position = Vector3(0.0, vc2Size.y * 0.04, 0.032)
	nodWords.double_sided = false
	nodWords.layers = intLayer
	nodWords.visibility_range_end = FLT_SEEN * 0.5
	add_child(nodWords)
	nodWork = _sound("res://drow/sound/copying.wav", 4.0)
	nodEnds = _sound("res://drow/sound/power_down.wav", 6.0)
	_show()


func _box(vc3Size: Vector3, vc3At: Vector3, matLook: Material, intLayer: int) -> MeshInstance3D:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	mshBox.material = matLook
	var nodBox: MeshInstance3D = MeshInstance3D.new()
	nodBox.mesh = mshBox
	nodBox.position = vc3At
	nodBox.layers = intLayer
	nodBox.visibility_range_end = FLT_SEEN
	nodBox.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodBox)
	return nodBox


func _sound(strPath: String, fltLoud: float) -> AudioStreamPlayer3D:
	var nodOut: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	nodOut.stream = load(strPath) as AudioStream
	nodOut.bus = &"Effects"
	nodOut.unit_size = fltLoud
	nodOut.max_distance = 40.0
	add_child(nodOut)
	return nodOut


## Whether what it was for has been done.
func is_done() -> bool:
	return enmLook == Look.SAYS or enmLook == Look.SPENT


## It can be used: until then it is off.
func wake() -> void:
	if enmLook == Look.OFF:
		enmLook = Look.READY
		_show()


## How far you are, 0 to 1; 0 is not at all.
func work(fltNew: float) -> void:
	if enmLook == Look.OFF or is_done() or (enmLook == Look.READY and fltNew <= 0.0):
		return
	# Let go, it runs back without a sound.
	if fltNew > fltShare and not nodWork.playing:
		nodWork.play()
	elif fltNew < fltShare:
		nodWork.stop()
	fltShare = fltNew
	enmLook = Look.BUSY if fltShare > 0.0 else Look.READY
	_show()


func done() -> void:
	if is_done():
		return
	enmLook = Look.SAYS
	fltClock = 0.0
	nodWork.stop()
	nodEnds.play()
	_show()


func _process(fltDelta: float) -> void:
	if enmLook == Look.OFF or enmLook == Look.SPENT:
		return
	fltClock += fltDelta
	if enmLook == Look.SAYS and fltClock > FLT_FLICKERS + FLT_SAYS:
		enmLook = Look.SPENT
	_show()


func _show() -> void:
	var colNow: Color = COL_OFF
	var fltBright: float = 1.0
	var strWords: String = ""
	match enmLook:
		Look.READY:
			colNow = COL_READY
			fltBright = 0.85 + 0.15 * sin(fltClock * 2.5)
			strWords = strReady
		Look.BUSY:
			colNow = COL_BUSY
			strWords = "%s\n%d%%" % [strBusy, floori(fltShare * 100.0)]
		Look.SAYS:
			if fltClock > FLT_FLICKERS:
				colNow = colDone
				strWords = strDone
			elif fmod(fltClock, 0.14) < 0.07:
				colNow = colDone
	matScreen.albedo_color = colNow
	matScreen.emission = colNow
	matScreen.emission_energy_multiplier = fltBright
	if nodWords.text != strWords:
		nodWords.text = strWords
	nodWords.modulate = Color(0.01, 0.015, 0.03)
	nodBar.visible = enmLook == Look.BUSY
	if nodBar.visible:
		nodBar.scale.x = maxf(vc2Size.x * 0.8 * fltShare, 0.001)
		nodBar.position.x = -vc2Size.x * 0.4 * (1.0 - fltShare)
	if matLamp != null:
		var bolLit: bool = enmLook == Look.READY or enmLook == Look.BUSY
		matLamp.albedo_color = COL_LAMP if bolLit else COL_OFF
		matLamp.emission = matLamp.albedo_color
