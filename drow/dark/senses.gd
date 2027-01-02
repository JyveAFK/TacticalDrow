class_name Senses
extends Node
## Lays a glow over what a sense shows: who is warm (heat goggles), who is alive (the spell Sense life, Spells), what runs on power (a class with TeamClass.bolSensesTech).
## Part of NightSight. The dead show to none of them. It goes by what is on your floor, not by what is drawn: walls don't matter, but for the goggles.
##
## Whoever is no longer alive but walks, or looks alive and isn't, later: leave them out in _alive(), or put them in _running().

const COL_GUARD_WARM: Color = Color(1.0, 0.36, 0.04)
const COL_YOURS: Color = Color(0.1, 0.55, 0.75)
const COL_LIFE: Color = Color(1.0, 0.2, 0.42)
const COL_TECH: Color = Color(0.1, 0.9, 1.0)
const FLT_EVERY: float = 0.15
const FLT_FLOOR: float = 3.0
const INT_PRIORITY: int = 127


## Something that runs on power, with a name for the screen.
class Thing:
	extends RefCounted
	var nodAt: Node3D
	var strName: String = ""

	func _init(nodNewAt: Node3D, strNewName: String) -> void:
		nodAt = nodNewAt
		strName = strNewName


var nodMission: TowerMission
## What is lit up now, and with which look.
var dicLit: Dictionary[GeometryInstance3D, Material] = {}
var arrThings: Array[Thing] = []
var bolHeat: bool = false
var bolLife: bool = false
var bolTech: bool = false
var fltWait: float = 0.0
var matWarm: ShaderMaterial
var matWarmYours: ShaderMaterial
var matLife: ShaderMaterial
var matLifeYours: ShaderMaterial
var matTech: ShaderMaterial


func _ready() -> void:
	name = "Senses"
	var resDark: DarkSettings = DarkSettings.shared()
	matWarm = _glow("sense_seen", COL_GUARD_WARM, 0.9, resDark.fltHeatFar)
	matWarmYours = _glow("sense_seen", COL_YOURS, 0.3, resDark.fltHeatFar)
	matLife = _glow("sense_through", COL_LIFE, 0.16, MagicSettings.shared().fltLifeReach, 1.1)
	matLifeYours = _glow("sense_through", COL_YOURS * 0.6, 0.08, MagicSettings.shared().fltLifeReach, 1.1)
	matTech = _glow("sense_through", COL_TECH, 0.3, resDark.fltTechFar)


static func _glow(strShader: String, colGlow: Color, fltFill: float, fltReach: float, fltBeat: float = 0.0) -> ShaderMaterial:
	var matOut: ShaderMaterial = ShaderMaterial.new()
	matOut.shader = load("res://drow/dark/%s.gdshader" % strShader) as Shader
	matOut.render_priority = INT_PRIORITY
	matOut.set_shader_parameter("glow", colGlow)
	matOut.set_shader_parameter("fill", fltFill)
	matOut.set_shader_parameter("reach", fltReach)
	matOut.set_shader_parameter("beat", fltBeat)
	return matOut


func _process(fltDelta: float) -> void:
	fltWait -= fltDelta
	if fltWait > 0.0:
		return
	fltWait = FLT_EVERY
	refresh()


## What is to be seen now, and nothing else.
func refresh() -> void:
	var dicWant: Dictionary[GeometryInstance3D, Material] = {}
	arrThings.clear()
	if nodMission != null and is_instance_valid(nodMission):
		if bolHeat:
			_take_people(dicWant, matWarm, matWarmYours, DarkSettings.shared().fltHeatFar)
		if bolLife:
			matLife.set_shader_parameter("reach", MagicSettings.shared().fltLifeReach)
			matLifeYours.set_shader_parameter("reach", MagicSettings.shared().fltLifeReach)
			_take_people(dicWant, matLife, matLifeYours, MagicSettings.shared().fltLifeReach)
		if bolTech:
			_running()
			for objThing: Thing in arrThings:
				_take(dicWant, objThing.nodAt, matTech)
	var dicStill: Dictionary[GeometryInstance3D, Material] = {} # Anew: one that is gone can't be taken out of a typed dictionary.
	for nodWas: Variant in dicLit.keys():
		if not is_instance_valid(nodWas):
			continue
		if dicWant.has(nodWas):
			dicStill[nodWas as GeometryInstance3D] = dicLit[nodWas]
		else:
			(nodWas as GeometryInstance3D).material_overlay = null
	dicLit = dicStill
	for nodNew: GeometryInstance3D in dicWant:
		if dicLit.get(nodNew) != dicWant[nodNew]:
			nodNew.material_overlay = dicWant[nodNew]
			dicLit[nodNew] = dicWant[nodNew]


static func _take(dicInto: Dictionary[GeometryInstance3D, Material], nodOf: Node, matGlow: Material) -> void:
	if nodOf is MeshInstance3D:
		dicInto[nodOf as MeshInstance3D] = matGlow
	for nodPart: Node in nodOf.find_children("*", "MeshInstance3D", true, false):
		dicInto[nodPart as MeshInstance3D] = matGlow


func _eye() -> Vector3:
	return nodMission.nodPlayer.nodCamera.global_position


## Everybody who is alive, on your floor.
func _alive(fltFar: float) -> Array[Fighter]:
	var arrOut: Array[Fighter] = []
	for nodBot: Fighter in nodMission.nodFight.arrBots:
		var vc3Off: Vector3 = nodBot.nodBody.chest() - _eye()
		if nodBot is Pet and not (nodBot as Pet).bolAlive:
			continue
		if nodBot.nodBody.bolAbsent or nodBot.nodBody.bolDown and nodBot is CorpGuard or vc3Off.length() > fltFar or absf(vc3Off.y) > FLT_FLOOR:
			continue
		arrOut.append(nodBot)
	return arrOut


func _take_people(dicInto: Dictionary[GeometryInstance3D, Material], matTheirs: Material, matYours: Material, fltFar: float) -> void:
	for nodBot: Fighter in _alive(fltFar):
		_take(dicInto, nodBot.nodPerson if nodBot.nodPerson != null else nodBot.nodPose, matTheirs if nodBot is CorpGuard else matYours)


## Everything on your floor that runs on power, near enough: cameras, locked doors, screens, buttons, the fuse box, the goggles guards wear, and the brain jammer on a back.
func _running() -> void:
	var intLevel: int = nodMission.intHere
	var nodTower: Tower = nodMission.nodTower
	if nodMission.nodQuiet != null:
		for nodCamera: SecurityCamera in nodMission.nodQuiet.arrCameras:
			if nodCamera.bolOn and nodCamera.intLevel == intLevel:
				_add(nodCamera, "Camera")
	for objPair: TowerDoors.Pair in nodTower.nodDoors.dicFloors.get(intLevel, []):
		if objPair.objDoor.enmLock != TowerPlan.Lock.NONE:
			_add(objPair.nodAt, "Locked door" if objPair.objDoor.enmLock == TowerPlan.Lock.CARD else "Barred door")
	var nodSwitch: UseScreen = nodMission.dicSwitches.get(intLevel)
	if nodSwitch != null and nodSwitch.enmLook == UseScreen.Look.READY:
		_add(nodSwitch, "Camera switch")
	if intLevel == nodMission.nodTower.objPlan.last() and nodMission.nodVault != null and nodMission.nodVault.enmLook == UseScreen.Look.READY:
		_add(nodMission.nodVault, nodMission.resSettings.goal_name())
	if nodTower.nodLights.dicBoxes.has(intLevel):
		_add(nodTower.nodLights.dicBoxes[intLevel].nodAll, "Lights")
	for intFrom: int in nodTower.dicLifts:
		if intFrom == intLevel:
			_add(nodTower.dicLifts[intFrom], "Lift")
	for nodGuard: CorpGuard in nodMission.dicGuards.get(intLevel, []):
		if nodGuard.bolGoggles and not nodGuard.nodBody.bolDown:
			_add(nodGuard.nodGoggles, "Goggles")
		if nodGuard.enmKind == CorpGuard.Kind.TECH and not nodGuard.nodBody.bolDown:
			_add((nodGuard as GuardSuppressor).nodGear, "Brain jammer")


func _add(nodAt: Node3D, strName: String) -> void:
	if nodAt.global_position.distance_to(_eye()) < DarkSettings.shared().fltTechFar:
		arrThings.append(Thing.new(nodAt, strName))
