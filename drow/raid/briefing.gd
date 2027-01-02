class_name Briefing
extends Control
## Before the raid: the building from the side with the way down, its wide floors from above, and the route in words, as far as anybody knows them
## (TowerMissionSettings.fltIntel; with none of it, only the building to land on). Then in, or another building. For a job of the campaign also what it is for and what the ones
## before it changed, both ways in, and starting the campaign over.

signal deploy
signal closed

const VC2_SIDE: Vector2 = Vector2(330.0, 560.0)
const VC2_FLOOR: Vector2 = Vector2(400.0, 290.0)

var objPlan: DungeonPlan
var nodDeploy: Button
var nodCard: PanelContainer
## Starting the campaign over, and that it has been pressed once.
var nodOver: Button
var bolSure: bool = false


func _ready() -> void:
	name = "Briefing"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## A new look at the building the settings ask for now.
func open() -> void:
	if nodCard != null:
		nodCard.queue_free()
	var resMission: TowerMissionSettings = TowerMissionSettings.chosen()
	objPlan = resMission.plan() as DungeonPlan
	var objKnown: RaidKnown = resMission.known(objPlan)
	nodCard = Ui.card(self, 0.85)
	var nodColumn: VBoxContainer = nodCard.get_child(0) as VBoxContainer
	var strTitle: String = "the quiet way in" if resMission.is_quiet() else "storm the roof"
	if resMission.resJob != null:
		strTitle = "%s, %s" % [Campaign.progress(), resMission.resJob.strTitle]
	nodColumn.add_child(Ui.title("Briefing: %s" % strTitle, 34))
	var nodWhose: Label = Ui.soft("The building belongs to %s. %s" % [objPlan.resClan.strName, objPlan.resClan.strHint], 17)
	nodWhose.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodColumn.add_child(nodWhose)
	if resMission.resJob != null:
		_add_job(nodColumn, resMission.resJob)
		nodWhose.visible = Campaign.results().is_empty() # You know whose it is by then, and there is more to say.
	var nodPictures: HBoxContainer = HBoxContainer.new()
	nodPictures.add_theme_constant_override("separation", 24)
	nodColumn.add_child(nodPictures)
	nodPictures.add_child(_picture(objKnown, -1, VC2_SIDE))
	if resMission.fltIntel > 0.0:
		var nodFloors: GridContainer = GridContainer.new()
		nodFloors.columns = 2
		nodFloors.add_theme_constant_override("h_separation", 16)
		nodFloors.add_theme_constant_override("v_separation", 8)
		nodPictures.add_child(nodFloors)
		for intLevel: int in range(objPlan.intTop + 1, objPlan.last() + 1):
			nodFloors.add_child(_picture(objKnown, intLevel, VC2_FLOOR))
	var nodWords: VBoxContainer = VBoxContainer.new()
	nodWords.custom_minimum_size = Vector2(320.0, 0.0)
	nodWords.add_theme_constant_override("separation", 10)
	nodPictures.add_child(nodWords)
	for strLine: String in objKnown.route(Campaign.results().is_empty() or resMission.resJob == null):
		nodWords.add_child(Ui.soft(strLine, 17))
	if resMission.fltIntel > 0.0:
		for arrMark: Array in [["Red: a locked door", RaidMap.COL_LOCK], ["Orange: barred, opens from one side", RaidMap.COL_BAR], ["Crossed out: nobody gets in there", RaidMap.COL_EDGE.lightened(0.3)],
				["Black: nobody knows", Ui.COL_SOFT]] as Array[Array]:
			var nodMark: Label = Ui.text(arrMark[0] as String, 15)
			nodMark.add_theme_color_override("font_color", arrMark[1] as Color)
			nodWords.add_child(nodMark)
	var nodButtons: HBoxContainer = HBoxContainer.new()
	nodButtons.alignment = BoxContainer.ALIGNMENT_CENTER
	nodButtons.add_theme_constant_override("separation", 16)
	nodColumn.add_child(nodButtons)
	if resMission.resJob != null:
		_add_ways(nodButtons)
		return
	nodDeploy = Ui.main_button("Deploy", func() -> void: deploy.emit())
	nodDeploy.custom_minimum_size.x = 260.0
	nodButtons.add_child(nodDeploy)
	var nodOther: Button = Ui.button("Another building", _another, 46.0)
	nodOther.disabled = resMission.intSeed != 0 # The settings say which.
	nodOther.custom_minimum_size.x = 240.0
	nodButtons.add_child(nodOther)
	_add_back(nodButtons)


## What the job is for, and what the ones before it changed.
func _add_job(nodColumn: VBoxContainer, resJob: CampaignJob) -> void:
	var nodJob: Label = Ui.soft(resJob.strWords, 18)
	nodJob.add_theme_color_override("font_color", Ui.COL_TEXT)
	nodJob.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodColumn.add_child(nodJob)
	if Campaign.results().is_empty():
		return
	var nodDone: Label = Ui.soft(" ".join(Campaign.results()), 17)
	nodDone.add_theme_color_override("font_color", RaidMap.COL_GOAL)
	nodDone.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodColumn.add_child(nodDone)


func _add_back(nodButtons: HBoxContainer) -> void:
	var nodBack: Button = Ui.button("Back", func() -> void: closed.emit(), 46.0)
	nodBack.custom_minimum_size.x = 140.0
	nodButtons.add_child(nodBack)
	nodDeploy.grab_focus.call_deferred()


## The campaign's: the building is the same whichever way you go in.
func _add_ways(nodButtons: HBoxContainer) -> void:
	nodDeploy = Ui.main_button("Quiet way in", _go_in.bind(TowerMissionSettings.Way.QUIET))
	nodDeploy.custom_minimum_size.x = 260.0
	nodButtons.add_child(nodDeploy)
	var nodStorm: Button = Ui.main_button("Storm the roof", _go_in.bind(TowerMissionSettings.Way.LOUD))
	nodStorm.custom_minimum_size.x = 260.0
	nodButtons.add_child(nodStorm)
	nodOver = Ui.button("Start over", _start_over, 46.0)
	nodOver.custom_minimum_size.x = 240.0
	nodButtons.add_child(nodOver)
	bolSure = false
	_add_back(nodButtons)


func _go_in(enmWay: TowerMissionSettings.Way) -> void:
	TowerMissionSettings.enmAsked = enmWay
	deploy.emit()


## Asks once more: what you have done so far is gone then.
func _start_over() -> void:
	if not bolSure and Campaign.intDone > 0:
		bolSure = true
		nodOver.text = "Lose all progress?"
		return
	Campaign.start_over()
	open()


func _another() -> void:
	TowerMissionSettings.another_raid()
	open()


func _picture(objKnown: RaidKnown, intLevel: int, vc2Least: Vector2) -> RaidMap:
	var nodMap: RaidMap = RaidMap.new()
	nodMap.setup(objKnown, intLevel, vc2Least)
	return nodMap


func _unhandled_input(evInput: InputEvent) -> void:
	if visible and evInput.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
