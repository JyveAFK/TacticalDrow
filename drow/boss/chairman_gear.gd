class_name ChairmanGear
extends Node3D
## What the Chairman is made of, over the animated person (GuardKit.hang): dark plates with gold, a pack on the back with the two vents, and the blade on the left arm that comes out last.
## With the steam, the smoke and the light of the vents. A child of the Chairman, who says when what opens, breaks or falls.

const COL_PLATES: Color = Color(0.055, 0.05, 0.06)
const COL_GOLD: Color = Color(1.0, 0.62, 0.16)
const COL_PACK: Color = Color(0.1, 0.1, 0.115)
## A plate in front, from under to over, as GuardKit's.
const ARR_CHEST: Array[Vector3] = [
	Vector3(0.17, 0.98, 0.16), Vector3(0.21, 1.02, 0.19), Vector3(0.245, 1.18, 0.215), Vector3(0.265, 1.34, 0.225), Vector3(0.24, 1.45, 0.19), Vector3(0.17, 1.5, 0.14)]
const ARR_COLLAR: Array[Vector3] = [Vector3(0.19, 1.45, 0.17), Vector3(0.21, 1.53, 0.2), Vector3(0.2, 1.68, 0.21)]
const FLT_BLADE: float = 0.72
## The lid of a vent slides down by this much, metres.
const FLT_LID: float = 0.17

var nodWho: Chairman
var nodPlates: Node3D
var arrLids: Array[MeshInstance3D] = []
## Where they are when shut, on their bone.
var arrShut: Array[Transform3D] = []
var arrHot: Array[StandardMaterial3D] = []
var arrSteam: Array[CPUParticles3D] = []
var arrSmoke: Array[CPUParticles3D] = []
var nodGlow: OmniLight3D
var nodBlade: Node3D
var bolOpen: bool = false
var arrBroken: Array[bool] = [false, false]
## 0 shut, 1 open.
var fltOpen: float = 0.0


func setup(nodNewWho: Chairman) -> void:
	name = "Gear"
	nodWho = nodNewWho
	var nodPerson: PersonAnimator = nodWho.nodPerson
	Mannequin.set_line(nodPerson, COL_GOLD)
	nodPlates = GuardKit.hang(_front(), "Front", nodPerson, null, false)
	GuardKit.hang(_pack(), "Pack", nodPerson, null, false)
	GuardKit.hang(_crown(), "Crown", nodPerson, null, true)
	for intI: int in range(2):
		var vc3At: Vector3 = Chairman.VC3_VENT * Vector3(-1.0 if intI == 0 else 1.0, 1.0, 1.0)
		var matHot: StandardMaterial3D = Tower._glow(Chairman.COL_HOT, 0.0)
		arrHot.append(matHot)
		GuardKit.hang(_box_mesh([[Vector3(0.17, 0.3, 0.02), vc3At + Vector3(0.0, 0.0, 0.07)]], matHot), "Vent", nodPerson, null, false)
		var arrBars: Array[Array] = []
		for intBar: int in range(5):
			arrBars.append([Vector3(0.18, 0.014, 0.03), vc3At + Vector3(0.0, -0.12 + float(intBar) * 0.06, 0.08)])
		GuardKit.hang(_box_mesh(arrBars, Tower._look(COL_PLATES, 0.5, 0.5)), "Bars", nodPerson, null, false)
		var nodOn: Node3D = GuardKit.hang(_box_mesh([[Vector3(0.19, 0.32, 0.025), vc3At + Vector3(0.0, 0.0, 0.105)], [Vector3(0.03, 0.2, 0.03), vc3At + Vector3(0.0, 0.0, 0.108)]], Tower._look(COL_PACK, 0.35, 0.7)), "Lid", nodPerson, null, false)
		arrLids.append(nodOn.get_child(0) as MeshInstance3D)
		arrShut.append(arrLids[intI].transform)
		for bolSmoke: bool in [false, true] as Array[bool]:
			var nodCloud: CPUParticles3D = Chairman.puff(26, 1.5, Color(0.12, 0.11, 0.12, 0.55), 0.5, Vector2(0.3, 0.9), 1.4) if bolSmoke else Chairman.puff(22, 0.8, Color(0.9, 0.93, 1.0, 0.16), 0.42, Vector2(1.6, 3.2), 2.5)
			nodCloud.position = nodWho.vent_at(intI) + Vector3(0.0, 0.0, 0.14)
			add_child(nodCloud)
			if bolSmoke:
				arrSmoke.append(nodCloud)
			else:
				arrSteam.append(nodCloud)
	nodGlow = OmniLight3D.new()
	nodGlow.light_color = Chairman.COL_HOT
	nodGlow.omni_range = 5.0
	nodGlow.light_energy = 0.0
	nodGlow.position = nodWho.vent_at(0) * Vector3(0.0, 1.0, 1.0) + Vector3(0.0, 0.0, 0.7)
	add_child(nodGlow)
	_make_blade(nodPerson.objBones)


## arrBoxes: a size and a middle each.
static func _box_mesh(arrBoxes: Array[Array], matLook: Material) -> ArrayMesh:
	var stlAll: SurfaceTool = SurfaceTool.new()
	for arrBox: Array in arrBoxes:
		GuardKit._box(stlAll, arrBox[0], arrBox[1])
	stlAll.set_material(matLook)
	return stlAll.commit()


static func _front() -> ArrayMesh:
	var stlPlate: SurfaceTool = SurfaceTool.new()
	stlPlate.begin(Mesh.PRIMITIVE_TRIANGLES)
	GuardKit._shell(stlPlate, ARR_CHEST, -1.0, GuardKit.FLT_ROUND)
	GuardKit._shell(stlPlate, ARR_COLLAR, 1.0, GuardKit.FLT_COLLAR_ROUND)
	stlPlate.generate_normals()
	stlPlate.set_material(Tower._look(COL_PLATES, 0.3, 0.6))
	var stlLine: SurfaceTool = SurfaceTool.new()
	GuardKit._box(stlLine, Vector3(0.012, 0.36, 0.012), Vector3(0.0, 1.24, -0.235))
	for fltSide: float in [-1.0, 1.0] as Array[float]:
		GuardKit._box(stlLine, Vector3(0.1, 0.012, 0.012), Vector3(fltSide * 0.07, 1.4, -0.235))
	stlLine.set_material(Tower._glow(COL_GOLD, 2.5))
	return stlLine.commit(stlPlate.commit())


static func _pack() -> ArrayMesh:
	var stlPack: SurfaceTool = SurfaceTool.new()
	GuardKit._box(stlPack, Vector3(0.5, 0.5, 0.15), Vector3(0.0, 1.29, 0.215))
	GuardKit._box(stlPack, Vector3(0.06, 0.56, 0.2), Vector3(0.0, 1.3, 0.24))
	for fltSide: float in [-1.0, 1.0] as Array[float]:
		GuardKit._box(stlPack, Vector3(0.05, 0.44, 0.2), Vector3(fltSide * 0.24, 1.29, 0.24))
		GuardKit._box(stlPack, Vector3(0.19, 0.09, 0.28), Vector3(fltSide * 0.25, 1.5, 0.02)) # Over the shoulders.
		GuardKit._box(stlPack, Vector3(0.07, 0.3, 0.07), Vector3(fltSide * 0.17, 1.66, 0.25)) # Pipes.
	stlPack.set_material(Tower._look(COL_PACK, 0.4, 0.6))
	var stlLine: SurfaceTool = SurfaceTool.new()
	for fltSide: float in [-1.0, 1.0] as Array[float]:
		GuardKit._box(stlLine, Vector3(0.2, 0.012, 0.012), Vector3(fltSide * 0.25, 1.548, -0.115))
	stlLine.set_material(Tower._glow(COL_GOLD, 2.5))
	return stlLine.commit(stlPack.commit())


## Round the helmet, higher behind.
static func _crown() -> ArrayMesh:
	var arrBoxes: Array[Array] = []
	for fltSide: float in [-1.0, 1.0] as Array[float]:
		arrBoxes.append([Vector3(0.02, 0.1, 0.22), Vector3(fltSide * 0.13, 1.76, 0.03)])
		arrBoxes.append([Vector3(0.02, 0.16, 0.05), Vector3(fltSide * 0.13, 1.85, 0.1)])
	return _box_mesh(arrBoxes, Tower._look(COL_GOLD.darkened(0.35), 0.25, 0.9))


## Along the left forearm, past the hand.
func _make_blade(objBones: HumanBones) -> void:
	var intFore: int = objBones.pckAt[HumanBones.Bone.L_FOREARM]
	var trnFore: Transform3D = objBones.nodBones.get_bone_global_rest(intFore)
	var vc3Elbow: Vector3 = objBones.trnTo.affine_inverse() * trnFore.origin
	var vc3Hand: Vector3 = objBones.trnTo.affine_inverse() * objBones.nodBones.get_bone_global_rest(objBones.pckAt[HumanBones.Bone.L_HAND]).origin
	var vc3Along: Vector3 = (vc3Hand - vc3Elbow).normalized()
	var trnBlade: Transform3D = Transform3D(Basis.looking_at(vc3Along, Vector3.BACK), vc3Hand)
	var nodOn: BoneAttachment3D = BoneAttachment3D.new()
	nodOn.name = "BladeOn"
	nodOn.bone_name = objBones.nodBones.get_bone_name(intFore)
	objBones.nodBones.add_child(nodOn)
	nodBlade = Node3D.new()
	nodBlade.transform = trnFore.affine_inverse() * objBones.trnTo * trnBlade
	nodBlade.hide()
	nodOn.add_child(nodBlade)
	for arrPart: Array in [[_box_mesh([[Vector3(0.11, 0.09, 0.26), Vector3(0.0, 0.0, 0.1)]], Tower._look(COL_PACK, 0.4, 0.6))],
		[_box_mesh([[Vector3(0.012, 0.085, FLT_BLADE), Vector3(0.05, 0.0, -FLT_BLADE * 0.5)]], Tower._look(Color(0.5, 0.5, 0.55), 0.15, 0.95))],
		[_box_mesh([[Vector3(0.016, 0.012, FLT_BLADE), Vector3(0.05, -0.045, -FLT_BLADE * 0.5)]], Tower._glow(Chairman.COL_HOT, 5.0))]] as Array[Array]:
		var nodPart: MeshInstance3D = MeshInstance3D.new()
		nodPart.mesh = arrPart[0]
		nodBlade.add_child(nodPart)


func draw_blade() -> void:
	nodBlade.show()


func open_vents(bolNew: bool) -> void:
	bolOpen = bolNew
	for intI: int in range(2):
		arrSteam[intI].emitting = bolOpen and not arrBroken[intI]


func break_vent(intI: int) -> void:
	arrBroken[intI] = true
	arrSteam[intI].emitting = false
	arrSmoke[intI].emitting = true
	nodWho.nodCombat.shed(arrLids[intI].mesh, arrLids[intI].global_transform, nodWho.global_basis.z * 2.0 + Vector3.UP * 1.5, nodWho.global_position.y)
	arrLids[intI].hide()


## The front comes off as well.
func shed_plates(nodCombat: Combat, fltFloor: float) -> void:
	var nodFront: MeshInstance3D = nodPlates.get_child(0) as MeshInstance3D
	nodCombat.shed(nodFront.mesh, nodFront.global_transform, -nodWho.global_basis.z * 1.8 + Vector3.UP, fltFloor)
	nodPlates.queue_free()


func die() -> void:
	open_vents(false)
	for nodCloud: CPUParticles3D in arrSmoke:
		nodCloud.emitting = false
	Mannequin.set_line(nodWho.nodPerson, Color(0.02, 0.02, 0.02))


func _process(fltDelta: float) -> void:
	fltOpen = move_toward(fltOpen, 1.0 if bolOpen else 0.0, fltDelta * 3.5)
	var fltShows: float = 0.0
	for intI: int in range(2):
		arrLids[intI].transform = arrShut[intI].translated_local(Vector3.DOWN * FLT_LID * smoothstep(0.0, 1.0, fltOpen))
		var fltHot: float = 0.25 if arrBroken[intI] else fltOpen * 6.0
		arrHot[intI].emission_energy_multiplier = fltHot
		arrHot[intI].albedo_color = Chairman.COL_HOT * minf(fltHot, 1.0)
		fltShows += fltHot
	nodGlow.light_energy = fltShows * 0.25
	nodGlow.visible = fltShows > 0.6 and is_visible_in_tree()

