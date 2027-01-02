class_name Crosshair
extends Control
## The middle of the screen: the crosshair, as wide as the shots spread and gone while you aim down the sights, and the mark when one hits
## somebody: red when they go down, yellow and wider apart when their body armour took most of it.

const COL_MARK: Color = Color(0.85, 0.75, 1.0, 0.85)
const COL_EDGE: Color = Color(0.0, 0.0, 0.0, 0.85)
const COL_HURT: Color = Color(1.0, 1.0, 1.0)
const COL_DOWN: Color = Color(1.0, 0.2, 0.25)
const COL_PLATES: Color = Color(1.0, 0.75, 0.15)
const FLT_LONG: float = 7.0
const FLT_HIT_SECONDS: float = 0.22

var nodRifle: Rifle
var fltHit: float = 0.0
var bolDown: bool = false
var bolPlates: bool = false


func setup(nodNewRifle: Rifle) -> void:
	nodRifle = nodNewRifle
	nodRifle.landed.connect(_on_landed)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _on_landed(objHit: ShotHit) -> void:
	if objHit.enmResult == ShotHit.Result.NOTHING:
		return
	bolDown = objHit.enmResult == ShotHit.Result.DOWN
	bolPlates = objHit.enmResult == ShotHit.Result.PLATES
	fltHit = FLT_HIT_SECONDS * (1.6 if bolDown else 1.0)


func _process(fltDelta: float) -> void:
	fltHit = maxf(fltHit - fltDelta, 0.0)
	visible = nodRifle.bolReady or nodRifle.bolMounted
	queue_redraw()


func _draw() -> void:
	var vc2Middle: Vector2 = size * 0.5
	if nodRifle.fltAim < 0.5 and not nodRifle.is_reloading():
		var fltGap: float = maxf(tan(deg_to_rad(nodRifle.spread())) / tan(deg_to_rad(nodRifle.nodCamera.fov * 0.5)) * size.y * 0.5, 3.0)
		for vc2Way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_line(vc2Middle + vc2Way * fltGap, vc2Middle + vc2Way * (fltGap + FLT_LONG), COL_MARK)
	if fltHit > 0.0:
		for vc2Way: Vector2 in [Vector2(1.0, 1.0), Vector2(-1.0, 1.0), Vector2(1.0, -1.0), Vector2(-1.0, -1.0)]:
			var vc2From: Vector2 = vc2Middle + vc2Way * (11.0 if bolPlates else 7.0)
			_line(vc2From, vc2From + vc2Way * (4.0 if bolPlates else 7.0), COL_DOWN if bolDown else (COL_PLATES if bolPlates else COL_HURT))


func _line(vc2From: Vector2, vc2To: Vector2, colLine: Color) -> void:
	var vc2Over: Vector2 = vc2From.direction_to(vc2To)
	draw_line(vc2From - vc2Over, vc2To + vc2Over, COL_EDGE, 4.0)
	draw_line(vc2From, vc2To, colLine, 2.0)
