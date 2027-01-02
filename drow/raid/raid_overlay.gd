class_name RaidOverlay
extends Control
## The raid's map over the game, on and off with the map key (M): the floor you are on, big, and beside it the building from the side. The game goes on behind it.

const VC2_FLOOR: Vector2 = Vector2(900.0, 624.0)
const VC2_SIDE: Vector2 = Vector2(300.0, 624.0)

var nodExplore: RaidExplore
var nodFloor: RaidMap
var nodSide: RaidMap
var nodCard: PanelContainer


func setup(nodNewExplore: RaidExplore) -> void:
	name = "Map"
	nodExplore = nodNewExplore
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nodCard = Ui.card(self, 0.72)
	nodCard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 24)
	nodCard.get_child(0).add_child(nodRow)
	nodSide = RaidMap.new()
	nodSide.setup(nodExplore.objKnown, -1, VC2_SIDE)
	nodFloor = RaidMap.new()
	nodFloor.setup(nodExplore.objKnown, 0, VC2_FLOOR)
	nodRow.add_child(nodSide)
	nodRow.add_child(nodFloor)
	hide()


func _unhandled_input(evInput: InputEvent) -> void:
	if evInput.is_action_pressed("city_map") and not nodExplore.nodMission.is_over():
		visible = not visible


func _process(_fltDelta: float) -> void:
	if not visible:
		return
	if nodExplore.nodMission.is_over():
		hide()
		return
	var nodTower: Tower = nodExplore.nodMission.nodTower
	var nodPlayer: DrowPlayer = nodExplore.nodMission.nodPlayer
	nodFloor.intLevel = nodExplore.nodMission.intHere
	nodSide.intHere = nodFloor.intLevel
	nodFloor.vc3You = nodTower.to_local(nodPlayer.nodWalker.global_position)
	nodFloor.fltYaw = nodPlayer.fltCamYaw - nodTower.rotation.y
	nodFloor.pckTeam.clear()
	for nodMate: TeamMate in nodExplore.nodMission.nodSquad.arrMates:
		if nodTower.level_of(nodMate.global_position) == nodFloor.intLevel:
			nodFloor.pckTeam.append(nodTower.to_local(nodMate.global_position))
	nodFloor.pckMoves.clear()
	for nodGuard: CorpGuard in nodExplore.nodRadio.movers():
		nodFloor.pckMoves.append(nodTower.to_local(nodGuard.global_position))
		nodFloor.pckMoves.append(nodTower.to_local(nodGuard.vc3Goal))
	nodFloor.queue_redraw()
	nodSide.queue_redraw()
