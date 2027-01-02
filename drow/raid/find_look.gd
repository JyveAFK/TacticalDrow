class_name FindLook
extends Node3D
## What you see of something to find in the raid (TowerPlan.Find), and what it is called. What lies there turns slowly, with a light of its own. What stands there is a part
## of its floor (DungeonPlan._stand_find()); here are its screen and the button you hold, which say by themselves whether it has been used.

signal used

const DIC_NAMES: Dictionary[TowerPlan.FindKind, String] = {
	TowerPlan.FindKind.CARD: "card", TowerPlan.FindKind.ARMOUR: "armour", TowerPlan.FindKind.INTEL: "plans", TowerPlan.FindKind.RADIO: "radio",
	TowerPlan.FindKind.PANEL: "lights", TowerPlan.FindKind.ARMOURY: "armoury", TowerPlan.FindKind.FILES: "files", TowerPlan.FindKind.TRINKET: "trinket",
	TowerPlan.FindKind.LORE: "archive", TowerPlan.FindKind.DIARY: "diary", TowerPlan.FindKind.HALF: "old find",
}
const DIC_COLOURS: Dictionary[TowerPlan.FindKind, Color] = {
	TowerPlan.FindKind.CARD: RaidMap.COL_WAY, TowerPlan.FindKind.ARMOUR: RaidMap.COL_GOAL, TowerPlan.FindKind.INTEL: Ui.COL_ACCENT, TowerPlan.FindKind.RADIO: Color(1.0, 0.55, 0.15),
	TowerPlan.FindKind.PANEL: Color(0.4, 0.75, 1.0), TowerPlan.FindKind.ARMOURY: Color(1.0, 0.4, 0.3), TowerPlan.FindKind.FILES: Color(1.0, 0.72, 0.35),
	TowerPlan.FindKind.TRINKET: Color(0.45, 0.5, 1.0), TowerPlan.FindKind.LORE: Color(0.7, 0.5, 1.0), TowerPlan.FindKind.DIARY: Color(0.95, 0.85, 0.65),
	TowerPlan.FindKind.HALF: Color(1.0, 0.35, 0.8),
}
## For what stands there: what its button does, how long you hold it, seconds, and its screen.
const DIC_USES: Dictionary[TowerPlan.FindKind, Array] = {
	TowerPlan.FindKind.PANEL: ["cut the lights on the floor below", 1.5, TowerPlan.DisplayKind.POWER],
	TowerPlan.FindKind.ARMOURY: ["force the armoury open", 4.0, TowerPlan.DisplayKind.LOCKER],
	TowerPlan.FindKind.FILES: ["read their private files", 2.5, TowerPlan.DisplayKind.FILES],
	TowerPlan.FindKind.LORE: ["read their archive", 2.5, TowerPlan.DisplayKind.ARCHIVE],
}
const VC2_SCREEN: Vector2 = Vector2(0.66, 0.42)
const VC2_MIRROR: Vector2 = Vector2(0.62, 0.62)
## How high the button is, and the middle of the screen, metres.
const FLT_BUTTON: float = 0.92
const FLT_SCREEN: float = 1.38
const FLT_MIRROR: float = 1.45
const FLT_TURNS: float = 1.5

var objFind: TowerPlan.Find
var nodButton: HoldButton
var nodScreen: UseScreen


## bolShrine: the archive is a mirror to look into. bolDone: it has been used. intLayer: the render layer of its floor. Goes into the Tower.
func setup(objNewFind: TowerPlan.Find, bolShrine: bool, bolDone: bool, intLayer: int) -> void:
	objFind = objNewFind
	if not objFind.is_standing():
		position = objFind.vc3At + Vector3.UP
		_lie()
		return
	position = objFind.vc3Front
	rotation.y = objFind.fltYaw
	var arrUse: Array = DIC_USES[objFind.enmWhat]
	var bolMirror: bool = bolShrine and objFind.enmWhat == TowerPlan.FindKind.LORE
	var objDisplay: TowerPlan.Display = TowerPlan.Display.new()
	objDisplay.vc3At = Vector3(0.0, FLT_MIRROR if bolMirror else FLT_SCREEN, 0.02)
	objDisplay.vc2Size = VC2_MIRROR if bolMirror else VC2_SCREEN
	objDisplay.enmWhat = TowerPlan.DisplayKind.SHRINE if bolMirror else arrUse[2] as TowerPlan.DisplayKind
	nodScreen = UseScreen.new()
	add_child(nodScreen)
	nodScreen.setup(objDisplay, intLayer)
	nodButton = HoldButton.new()
	nodButton.strWhat = "look into the mirror" if bolMirror else arrUse[0] as String
	nodButton.fltSeconds = arrUse[1]
	nodButton.bolOn = not bolDone
	nodButton.bolSpent = bolDone
	nodButton.position.y = FLT_BUTTON
	nodButton.pressed.connect(_on_pressed)
	add_child(nodButton)
	if bolDone:
		nodScreen.spend()
	else:
		nodScreen.wake()


func _on_pressed() -> void:
	nodButton.bolOn = false
	nodButton.bolSpent = true
	nodScreen.done()
	used.emit()


func _process(fltDelta: float) -> void:
	if nodButton == null:
		rotation.y += fltDelta * FLT_TURNS
	elif not nodButton.bolSpent:
		nodScreen.work(nodButton.fltShare)


func _lie() -> void:
	var colLook: Color = DIC_COLOURS[objFind.enmWhat]
	match objFind.enmWhat:
		TowerPlan.FindKind.CARD:
			_box(Vector3(0.34, 0.22, 0.02), Vector3.ZERO, colLook)
		TowerPlan.FindKind.ARMOUR:
			_box(Vector3(0.42, 0.5, 0.16), Vector3.ZERO, colLook)
		TowerPlan.FindKind.INTEL:
			_box(Vector3(0.3, 0.4, 0.03), Vector3.ZERO, colLook)
		TowerPlan.FindKind.RADIO:
			_box(Vector3(0.15, 0.27, 0.07), Vector3.ZERO, Color(0.07, 0.07, 0.08), false)
			_box(Vector3(0.025, 0.2, 0.025), Vector3(0.05, 0.23, 0.0), Color(0.07, 0.07, 0.08), false)
			_box(Vector3(0.11, 0.07, 0.08), Vector3(0.0, 0.06, 0.0), colLook)
		TowerPlan.FindKind.TRINKET:
			var mshGem: SphereMesh = SphereMesh.new() # Few sides, so it is cut like a stone.
			mshGem.radius = 0.09
			mshGem.height = 0.28
			mshGem.radial_segments = 5
			mshGem.rings = 1
			_show_mesh(mshGem, Vector3.ZERO, Tower._glow(colLook, 2.2))
			var mshRing: TorusMesh = TorusMesh.new()
			mshRing.inner_radius = 0.13
			mshRing.outer_radius = 0.155
			mshRing.rings = 20
			mshRing.ring_segments = 6
			_show_mesh(mshRing, Vector3.ZERO, Tower._look(Color(0.75, 0.62, 0.3), 0.35, 0.9)).rotation.x = PI * 0.5
		TowerPlan.FindKind.DIARY:
			_box(Vector3(0.24, 0.32, 0.06), Vector3.ZERO, Color(0.26, 0.09, 0.07), false)
			_box(Vector3(0.22, 0.3, 0.045), Vector3(0.015, 0.0, 0.0), colLook)
			_box(Vector3(0.05, 0.325, 0.065), Vector3(0.06, 0.0, 0.0), colLook)
		TowerPlan.FindKind.HALF: # Half a ring, broken off, round something that glows.
			for intI: int in range(5):
				var fltTurn: float = PI * (0.1 + 0.2 * float(intI))
				_box(Vector3(0.05, 0.11, 0.05), Vector3(cos(fltTurn), sin(fltTurn), 0.0) * 0.17, Color(0.75, 0.62, 0.3), false).rotation.z = fltTurn
			_box(Vector3(0.1, 0.1, 0.1), Vector3.ZERO, colLook).rotation = Vector3(0.6, 0.0, 0.8)
	var nodLamp: OmniLight3D = OmniLight3D.new()
	nodLamp.omni_range = 3.0
	nodLamp.light_color = colLook
	nodLamp.light_energy = 1.2
	add_child(nodLamp)


func _box(vc3Size: Vector3, vc3At: Vector3, colLook: Color, bolGlows: bool = true) -> MeshInstance3D:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	return _show_mesh(mshBox, vc3At, Tower._glow(colLook, 1.4) if bolGlows else Tower._look(colLook, 0.6, 0.1))


func _show_mesh(mshPart: Mesh, vc3At: Vector3, matLook: Material) -> MeshInstance3D:
	var nodPart: MeshInstance3D = MeshInstance3D.new()
	nodPart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodPart.mesh = mshPart
	nodPart.material_override = matLook
	nodPart.position = vc3At
	add_child(nodPart)
	return nodPart
