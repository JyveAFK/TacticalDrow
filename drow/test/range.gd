class_name ShootingRange
extends Node3D
## The test range: open drow/test/range.tscn and press F6. Loads at once, so the rifle's numbers (drow/combat/rifle.tres) can be tried without
## waiting for the city, and so can the other guns (drow/combat/weapons) and the grenades (drow/grenades): all guns are on 1 here, and grenades never
## run out. Targets at 5 to 100 metres; a line on the ground every 5. Esc frees the mouse, a click takes it back.

const ARR_FAR: Array[float] = [5.0, 10.0, 15.0, 25.0, 35.0, 50.0, 75.0, 100.0]

var nodCombat: Combat
var nodPlayer: RangePlayer
var nodGrenades: Grenades


func _enter_tree() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_tree().physics_interpolation = true
	GameSettings.setup()
	DrowControls.ensure()


func _exit_tree() -> void:
	get_tree().physics_interpolation = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	_block(Vector3(60.0, 1.0, 140.0), Vector3(0.0, -0.5, -50.0))
	_block(Vector3(60.0, 12.0, 1.0), Vector3(0.0, 6.0, -112.0))
	for fltSide: float in [-1.0, 1.0]:
		_block(Vector3(1.0, 6.0, 140.0), Vector3(fltSide * 18.0, 3.0, -50.0))
		_block(Vector3(3.0, 1.1, 0.5), Vector3(fltSide * 5.0, 0.55, -8.0)) # Something to shoot over.
	nodCombat = Combat.new()
	add_child(nodCombat)
	nodPlayer = RangePlayer.new()
	add_child(nodPlayer)
	nodPlayer.setup(nodCombat)
	for intI: int in range(ARR_FAR.size()):
		var nodTarget: ShootingTarget = ShootingTarget.new()
		nodTarget.position = Vector3(float(intI % 4) * 2.4 - 3.6, 0.0, -ARR_FAR[intI])
		add_child(nodTarget)
	var nodLayer: CanvasLayer = CanvasLayer.new()
	add_child(nodLayer)
	var nodCrosshair: Crosshair = Crosshair.new()
	nodLayer.add_child(nodCrosshair)
	nodCrosshair.setup(nodPlayer.nodRifle)
	var nodAmmo: AmmoLabel = AmmoLabel.new()
	nodLayer.add_child(nodAmmo)
	nodAmmo.setup(nodPlayer.nodRifle)
	nodGrenades = Grenades.new()
	nodGrenades.bolEndless = true
	add_child(nodGrenades)
	nodGrenades.setup(nodPlayer.nodCamera, nodPlayer.nodRifle, null, $Lamp as DirectionalLight3D)
	nodLayer.add_child(DialView.new())
	var nodGear: GearView = GearView.new()
	nodLayer.add_child(nodGear)
	nodGear.setup(nodPlayer.nodRifle, nodGrenades)
	GameSettings.capture_mouse()


func _unhandled_input(evInput: InputEvent) -> void:
	if evInput.is_action_pressed("city_pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif evInput is InputEventMouseButton and evInput.is_pressed():
		GameSettings.capture_mouse()


func _block(vc3Size: Vector3, vc3At: Vector3) -> void:
	var nodBody: StaticBody3D = StaticBody3D.new()
	nodBody.position = vc3At
	var shpBox: BoxShape3D = BoxShape3D.new()
	shpBox.size = vc3Size
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = shpBox
	nodBody.add_child(nodShape)
	var matGrid: ShaderMaterial = ShaderMaterial.new()
	matGrid.shader = load("res://game/player/test/test_grid.gdshader") as Shader
	matGrid.set_shader_parameter("base_colour", Color(0.1, 0.09, 0.13))
	matGrid.set_shader_parameter("line_colour", Color(0.3, 0.16, 0.45))
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	mshBox.material = matGrid
	var nodMesh: MeshInstance3D = MeshInstance3D.new()
	nodMesh.mesh = mshBox
	nodBody.add_child(nodMesh)
	add_child(nodBody)
