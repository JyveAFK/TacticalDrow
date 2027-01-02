class_name RangePlayer
extends Node3D
## You on the test range: the same walker, view and rifle as DrowPlayer, without the city.

const FLT_MOUSE_TURN: float = 0.0025
const FLT_STICK_TURN: float = 2.6

var nodWalker: WalkController
var nodCamera: Camera3D
var nodRifle: Rifle
var objPace: PlayerPace = PlayerPace.new()
var fltYaw: float = 0.0
var fltPitch: float = 0.0
## Blinking, your eyes are on their way still (Spells).
var vc3EyeOff: Vector3 = Vector3.ZERO


func setup(nodCombat: Combat) -> void:
	nodWalker = WalkController.new()
	nodWalker.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	add_child(nodWalker)
	nodCamera = Camera3D.new()
	add_child(nodCamera)
	nodCamera.current = true
	nodRifle = Rifle.new()
	nodRifle.bolCarriesAll = true
	nodCamera.add_child(nodRifle)
	nodRifle.setup(nodCamera, nodCombat)
	nodRifle.nodWalker = nodWalker
	nodRifle.bolReady = true
	nodRifle.kicked.connect(func(vc2Turn: Vector2) -> void: _turn(vc2Turn.x, vc2Turn.y))


func _unhandled_input(evInput: InputEvent) -> void:
	if evInput is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var vc2Moved: Vector2 = (evInput as InputEventMouseMotion).relative * FLT_MOUSE_TURN * GameSettings.fltMouseSensitivity * nodRifle.look_share()
		_turn(-vc2Moved.x, vc2Moved.y if GameSettings.bolInvertY else -vc2Moved.y)


func _turn(fltLeft: float, fltUp: float) -> void:
	fltYaw = wrapf(fltYaw + fltLeft, -PI, PI)
	fltPitch = clampf(fltPitch + fltUp, -DrowPlayer.FLT_LOOK_LIMIT, DrowPlayer.FLT_LOOK_LIMIT)


func _physics_process(fltDelta: float) -> void:
	var vc3Want: Vector3 = Vector3(Input.get_axis("move_left", "move_right"), 0.0, Input.get_axis("move_forward", "move_back"))
	nodWalker.vc3Move = (Basis(Vector3.UP, fltYaw) * vc3Want).limit_length(1.0)
	nodWalker.bolRun = Input.is_action_pressed("move_fast")
	nodWalker.bolJump = Input.is_action_pressed("move_jump")
	objPace.drive(nodWalker, nodRifle, 0.0, not nodRifle.is_busy(), fltDelta)


func _process(fltDelta: float) -> void:
	var vc2Stick: Vector2 = Input.get_vector("look_left", "look_right", "look_up", "look_down") * FLT_STICK_TURN * fltDelta * nodRifle.look_share()
	_turn(-vc2Stick.x, (vc2Stick.y if GameSettings.bolInvertY else -vc2Stick.y) * 0.7)
	nodCamera.global_position = nodWalker.feet_drawn() + Vector3.UP * DrowPlayer.FLT_EYE + vc3EyeOff
	var vc2Off: Vector2 = nodRifle.vc2Kick + objPace.shake(fltDelta)
	nodCamera.rotation = Vector3(clampf(fltPitch + vc2Off.y, -DrowPlayer.FLT_LOOK_LIMIT, DrowPlayer.FLT_LOOK_LIMIT), fltYaw + vc2Off.x, 0.0)
