class_name SightView
extends Control
## How you see, on your screen (NightSight): the tint and the dazzle under everything else, which way of seeing is on and what the key gives next (right, under the map's key),
## names beside what a sense for electronics shows, and, where no lamp is lit, whether the dark hides you.

const ARR_TINTS: Array[Color] = [Color(0.2, 0.3, 0.6), Color(0.16, 0.26, 0.6), Color(0.1, 0.4, 0.2), Color(0.05, 0.35, 0.45)]
const ARR_SEEN: Array[String] = ["", "Hidden in the dark", "In a torch's light", "Your shot lit you up"]
const FLT_EVERY: float = 0.15

var nodSight: NightSight
var nodTint: ColorRect
var matTint: ShaderMaterial = ShaderMaterial.new()
var enmSeen: NightSight.Seen = NightSight.Seen.LIT
var fltWait: float = 0.0
var resFont: Font


func setup(nodNewSight: NightSight) -> void:
	nodSight = nodNewSight
	resFont = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nodTint = ColorRect.new()
	nodTint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodTint.show_behind_parent = true
	matTint.shader = load("res://drow/dark/sight_screen.gdshader") as Shader
	nodTint.material = matTint
	add_child(nodTint)
	nodTint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(fltDelta: float) -> void:
	var nodMission: TowerMission = nodSight.nodMission
	visible = nodMission != null and nodSight.nodPlayer.is_afoot() and not nodMission.is_over()
	if not visible:
		return
	var fltIn: float = 1.0 - nodSight.arrIn[NightSight.Mode.EYES]
	nodTint.visible = fltIn > 0.0 or nodSight.fltDazzle > 0.0
	if nodTint.visible:
		if nodSight.enmMode != NightSight.Mode.EYES:
			matTint.set_shader_parameter("tint", ARR_TINTS[nodSight.enmMode])
		matTint.set_shader_parameter("amount", fltIn)
		matTint.set_shader_parameter("lines", nodSight.arrIn[NightSight.Mode.HEAT])
		matTint.set_shader_parameter("dazzle", nodSight.fltDazzle)
	fltWait -= fltDelta
	if fltWait <= 0.0:
		fltWait = FLT_EVERY
		enmSeen = nodSight.seen() if nodMission.intHere > 0 else NightSight.Seen.LIT
	queue_redraw()


func _draw() -> void:
	if nodSight.nodMission == null:
		return
	if nodSight.nodMission.intHere > 0 or nodSight.enmMode != NightSight.Mode.EYES:
		var bolOn: bool = nodSight.enmMode != NightSight.Mode.EYES
		_right("%s  %s" % [GameSettings.prompt_text("drow_sight"), NightSight.ARR_NAMES[nodSight.next()].to_lower()], 196.0, Ui.COL_SOFT)
		if bolOn:
			_right(NightSight.ARR_NAMES[nodSight.enmMode], 222.0, ARR_TINTS[nodSight.enmMode].lightened(0.55))
	if nodSight.nodSpells.is_sensing():
		_right("Sensing life  %d s" % ceili(nodSight.nodSpells.fltLife), 248.0, Senses.COL_LIFE.lightened(0.4))
	if enmSeen != NightSight.Seen.LIT:
		var bolHid: bool = enmSeen == NightSight.Seen.DARK
		_words(ARR_SEEN[enmSeen], Vector2(size.x * 0.5, size.y * 0.5 + 84.0), 15, MissionView.COL_GOOD if bolHid else MissionView.COL_HOT)
	if nodSight.enmMode == NightSight.Mode.TECH:
		_draw_things()


func _draw_things() -> void:
	var nodCamera: Camera3D = nodSight.nodPlayer.nodCamera
	var arrTaken: Array[Vector2] = []
	for objThing: Senses.Thing in nodSight.nodSenses.arrThings:
		if not is_instance_valid(objThing.nodAt):
			continue
		var vc3At: Vector3 = objThing.nodAt.global_position + Vector3.UP * (1.3 if objThing.strName.ends_with("door") or objThing.strName == "Lift" else 0.0)
		if nodCamera.is_position_behind(vc3At):
			continue
		var vc2At: Vector2 = nodCamera.unproject_position(vc3At) + Vector2(0.0, -26.0)
		for vc2Taken: Vector2 in arrTaken: # Not over another name.
			if absf(vc2Taken.x - vc2At.x) < 130.0 and absf(vc2Taken.y - vc2At.y) < 22.0:
				vc2At.y = vc2Taken.y - 22.0
		arrTaken.append(vc2At)
		_words("%s  %d m" % [objThing.strName, roundi(nodCamera.global_position.distance_to(vc3At))], vc2At, 13, Senses.COL_TECH)


func _right(strText: String, fltY: float, colText: Color) -> void:
	var fltWide: float = resFont.get_string_size(strText, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15).x
	_words(strText, Vector2(size.x - 24.0 - fltWide * 0.5 - 14.0, fltY), 15, colText)


func _words(strText: String, vc2Middle: Vector2, intSize: int, colText: Color) -> void:
	var fltWide: float = resFont.get_string_size(strText, HORIZONTAL_ALIGNMENT_LEFT, -1.0, intSize).x
	draw_rect(Rect2(vc2Middle.x - fltWide * 0.5 - 14.0, vc2Middle.y - float(intSize) * 0.95, fltWide + 28.0, float(intSize) * 1.65), MissionView.COL_BACK)
	draw_string(resFont, vc2Middle + Vector2(-fltWide * 0.5, float(intSize) * 0.25), strText, HORIZONTAL_ALIGNMENT_LEFT, -1.0, intSize, colText)
