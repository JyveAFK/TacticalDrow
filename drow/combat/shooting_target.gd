class_name ShootingTarget
extends AnimatableBody3D
## A target the shape of a person: falls over when it has had enough, and stands up again. Its feet are at the origin and it faces +z.

signal downed(nodTarget: ShootingTarget)

const FLT_HEALTH: float = 100.0
const FLT_DOWN_SECONDS: float = 4.0
const COL_BOARD: Color = Color(0.42, 0.34, 0.5)
const COL_EDGE: Color = Color(1.0, 0.25, 0.3)

var fltHealth: float = FLT_HEALTH
## Seconds until it stands up again; 0 while it stands.
var fltDown: float = 0.0
## Standing (0) to flat on its back (1).
var fltFallen: float = 0.0
var fltFlinch: float = 0.0
var intHead: int = 1
var nodBoard: Node3D
var matEdge: StandardMaterial3D


func _ready() -> void:
	collision_layer = Combat.INT_LAYER
	collision_mask = 0
	sync_to_physics = false
	matEdge = StandardMaterial3D.new()
	matEdge.albedo_color = COL_EDGE
	matEdge.emission_enabled = true
	matEdge.emission = COL_EDGE
	matEdge.emission_energy_multiplier = 1.5
	var matBoard: StandardMaterial3D = StandardMaterial3D.new()
	matBoard.albedo_color = COL_BOARD
	matBoard.emission_enabled = true # A little, to be seen in the dark.
	matBoard.emission = COL_BOARD
	matBoard.emission_energy_multiplier = 0.12
	nodBoard = Node3D.new()
	add_child(nodBoard)
	_part(Vector3(0.5, 0.75, 0.06), 1.1, matBoard)
	_part(Vector3(0.24, 0.27, 0.06), 1.64, matBoard) # The second shape: the head (intHead).
	_box(Vector3(0.07, 0.75, 0.05), Vector3(0.0, 0.37, 0.0), matBoard)
	_box(Vector3(0.52, 0.025, 0.07), Vector3(0.0, 1.48, 0.0), matEdge)
	_box(Vector3(0.52, 0.025, 0.07), Vector3(0.0, 0.73, 0.0), matEdge)
	_box(Vector3(0.12, 0.12, 0.07), Vector3(0.0, 1.2, 0.0), matEdge)


func _part(vc3Size: Vector3, fltUp: float, matLook: Material) -> void:
	_box(vc3Size, Vector3(0.0, fltUp, 0.0), matLook)
	var shpBox: BoxShape3D = BoxShape3D.new()
	shpBox.size = vc3Size
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = shpBox
	nodShape.position.y = fltUp
	add_child(nodShape)


func _box(vc3Size: Vector3, vc3At: Vector3, matLook: Material) -> void:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	mshBox.material = matLook
	var nodBox: MeshInstance3D = MeshInstance3D.new()
	nodBox.mesh = mshBox
	nodBox.position = vc3At
	nodBoard.add_child(nodBox)


func take_hit(objHit: ShotHit) -> void:
	if fltDown > 0.0:
		return
	fltHealth -= objHit.fltDamage * (objHit.fltHeadTimes if objHit.intShape == intHead else 1.0)
	fltFlinch = 1.0
	objHit.enmResult = ShotHit.Result.HURT
	if fltHealth <= 0.0:
		objHit.enmResult = ShotHit.Result.DOWN
		fltDown = FLT_DOWN_SECONDS
		collision_layer = 0
		downed.emit(self)


func _process(fltDelta: float) -> void:
	if fltDown > 0.0:
		fltDown -= fltDelta
		if fltDown <= 0.0:
			fltDown = 0.0
			fltHealth = FLT_HEALTH
			collision_layer = Combat.INT_LAYER
	fltFallen = move_toward(fltFallen, 1.0 if fltDown > 0.0 else 0.0, fltDelta * (5.0 if fltDown > 0.0 else 2.0))
	fltFlinch = move_toward(fltFlinch, 0.0, fltDelta * 8.0)
	nodBoard.rotation.x = -(fltFallen * fltFallen * 1.5 + fltFlinch * 0.1 * (1.0 - fltFallen))
	matEdge.emission_energy_multiplier = lerpf(1.5, 0.1, fltFallen) + fltFlinch * 3.0
