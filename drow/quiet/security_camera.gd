class_name SecurityCamera
extends StaticBody3D
## A camera on a wall in the Tower, turning from side to side. Its light is what it sees: amber, and red while it has you in it. After a while of that it gives the
## alarm; as long as that is on it tells the guards where you are. The switch on the same floor turns it off; so does a bullet, but everybody hears that.

signal spotted

const COL_SEES: Color = Color(1.0, 0.65, 0.2)
const COL_HAS_YOU: Color = Color(1.0, 0.1, 0.05)
const FLT_EVERY: float = 0.1
## It looks down this much, radians, and turns after you this quickly, radians a second.
const FLT_DOWN: float = 0.45
const FLT_FOLLOWS: float = 0.9
## Off, its head drops this far, radians, this quickly.
const FLT_DROOPS: float = 1.15
const FLT_DROOP_SPEED: float = 2.2

var resQuiet: QuietSettings
var nodFight: Fight
var nodPlayer: DrowPlayer
var intLevel: int = 0
## How far it turns to either side, radians, and where it is now.
var fltSweeps: float = 0.8
var fltTurn: float = 0.0
var fltClock: float = 0.0
## 0 to 1: at 1 it gives the alarm.
var fltNotice: float = 0.0
var bolOn: bool = true
var bolSees: bool = false
## You are on its floor.
var bolWatched: bool = false
var fltWait: float = 0.0
var nodHead: Node3D
var nodLight: SpotLight3D
var matLens: StandardMaterial3D


## objEye: where it hangs, as TowerPlan has it. intLayer: the render layer of its floor.
func setup(objEye: TowerPlan.Eye, intNewLevel: int, intLayer: int, resNewQuiet: QuietSettings, nodNewFight: Fight, nodNewPlayer: DrowPlayer) -> void:
	resQuiet = resNewQuiet
	nodFight = nodNewFight
	nodPlayer = nodNewPlayer
	intLevel = intNewLevel
	fltSweeps = objEye.fltSweep
	fltClock = randf() * resQuiet.fltCameraSweep
	position = objEye.vc3At
	rotation.y = objEye.fltYaw
	collision_layer = Combat.INT_LAYER
	collision_mask = 0
	var shpBox: BoxShape3D = BoxShape3D.new()
	shpBox.size = Vector3(0.36, 0.36, 0.6)
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = shpBox
	add_child(nodShape)
	var matBody: StandardMaterial3D = StandardMaterial3D.new()
	matBody.albedo_color = Color(0.7, 0.72, 0.76)
	matBody.roughness = 0.4
	matLens = StandardMaterial3D.new()
	matLens.emission_enabled = true
	matLens.emission_energy_multiplier = 4.0
	_box(self, Vector3(0.1, 0.1, 0.28), Vector3(0.0, 0.1, 0.14), matBody, intLayer)
	nodHead = Node3D.new()
	add_child(nodHead)
	_box(nodHead, Vector3(0.2, 0.18, 0.42), Vector3(0.0, 0.0, -0.1), matBody, intLayer)
	_box(nodHead, Vector3(0.12, 0.12, 0.04), Vector3(0.0, 0.0, -0.32), matLens, intLayer)
	nodLight = SpotLight3D.new()
	nodLight.position = Vector3(0.0, 0.0, -0.36)
	nodLight.spot_range = resQuiet.fltCameraSees
	nodLight.spot_angle = resQuiet.fltCameraHalf
	nodLight.spot_angle_attenuation = 0.3
	nodLight.spot_attenuation = 0.5
	nodLight.light_energy = 6.0
	nodLight.light_cull_mask = 1 | RifleModel.INT_RENDER_LAYER | intLayer
	nodHead.add_child(nodLight)
	_show_state()


func _box(nodTo: Node3D, vc3Size: Vector3, vc3At: Vector3, matLook: Material, intLayer: int) -> void:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	mshBox.material = matLook
	var nodBox: MeshInstance3D = MeshInstance3D.new()
	nodBox.mesh = mshBox
	nodBox.position = vc3At
	nodBox.layers = intLayer
	nodBox.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodTo.add_child(nodBox)


func turn_off() -> void:
	bolOn = false
	bolSees = false
	fltNotice = 0.0
	_show_state()


## A bullet (Combat).
func take_hit(_objHit: ShotHit) -> void:
	turn_off()


func _show_state() -> void:
	nodLight.visible = bolOn and bolWatched
	var colNow: Color = COL_SEES.lerp(COL_HAS_YOU, 1.0 if bolSees else 0.0)
	nodLight.light_color = colNow
	matLens.albedo_color = colNow if bolOn else Color(0.03, 0.03, 0.03)
	matLens.emission = colNow if bolOn else Color.BLACK


func _physics_process(fltDelta: float) -> void:
	if not bolOn:
		nodHead.rotation.x = move_toward(nodHead.rotation.x, -FLT_DROOPS, FLT_DROOP_SPEED * fltDelta)
		return
	fltWait -= fltDelta
	if fltWait <= 0.0:
		_look(FLT_EVERY - fltWait)
		fltWait = FLT_EVERY
	if bolSees:
		var vc3To: Vector3 = to_local(nodPlayer.nodBody.chest())
		fltTurn = move_toward(fltTurn, clampf(atan2(-vc3To.x, -vc3To.z), -fltSweeps, fltSweeps), FLT_FOLLOWS * fltDelta)
	else:
		fltClock += fltDelta
		fltTurn = move_toward(fltTurn, sin(fltClock * TAU / resQuiet.fltCameraSweep) * fltSweeps, FLT_FOLLOWS * fltDelta)
	nodHead.rotation = Vector3(-FLT_DOWN, fltTurn, 0.0)


func _look(fltSince: float) -> void:
	bolSees = bolWatched and has_in_view(nodPlayer.nodBody)
	if bolSees:
		var bolWas: bool = fltNotice >= 1.0
		fltNotice = minf(fltNotice + fltSince / (resQuiet.fltCameraNotices * nodPlayer.nodBody.fltHides), 1.0)
		if fltNotice >= 1.0:
			nodFight.report(HitBody.Party.GUARDS, nodPlayer.nodBody, nodPlayer.nodBody.global_position)
			if not bolWas:
				spotted.emit()
	else:
		fltNotice = maxf(fltNotice - fltSince * resQuiet.fltForgets, 0.0)
	_show_state()


## Whether somebody is in its light with nothing in between.
func has_in_view(nodWho: HitBody) -> bool:
	if nodWho.bolDown or nodWho.bolAbsent:
		return false
	var vc3Eye: Vector3 = nodLight.global_position
	var vc3Off: Vector3 = nodWho.chest() - vc3Eye
	return vc3Off.length() < resQuiet.fltCameraSees and (-nodHead.global_basis.z).angle_to(vc3Off) < deg_to_rad(resQuiet.fltCameraHalf) \
			and nodFight.can_see(vc3Eye, nodWho)
