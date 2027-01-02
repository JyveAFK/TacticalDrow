extends Control
## The title: the quiet way in, storming the roof, which building, who is in the team and the journal (KeysScreen), Options, Quit. Either way in shows the raid's briefing first (Briefing), then the loading cover, and opens the city (drow/world/drow_world.tscn).

const STR_WORLD_SCENE: String = "res://drow/world/drow_world.tscn"
const COL_BACK: Color = Color(0.025, 0.012, 0.045)

## For testing: the Debug tab in Options, with the lag recorder, F3's fuller page, F4 (where bots can walk), F (flying over the city) and Backspace (starting over at a touch). Untick it for a release build, and none of that is there.
@export var bolDebug: bool = false

var nodMenu: PanelContainer
var nodOptions: OptionsMenu
var nodDeploy: Button
var nodBuilding: Button
var nodBriefing: Briefing
var nodTeam: KeysScreen
var nodJournal: KeysScreen


func _ready() -> void:
	GameSettings.setup()
	GameSettings.bolDebug = bolDebug
	CityControls.ensure()
	DrowMusic.shared(self).at_title()
	theme = Ui.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var nodBack: ColorRect = ColorRect.new()
	nodBack.color = COL_BACK
	add_child(nodBack)
	nodBack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nodMenu = Ui.card(self, 0.85)
	nodMenu.custom_minimum_size = Vector2(420, 0)
	var nodColumn: VBoxContainer = nodMenu.get_child(0) as VBoxContainer
	nodColumn.add_child(Ui.title("Tactical Drow", 48))
	nodDeploy = Ui.main_button("Quiet way in", _choose.bind(TowerMissionSettings.Way.QUIET))
	nodColumn.add_child(nodDeploy)
	nodColumn.add_child(Ui.button("Storm the roof", _choose.bind(TowerMissionSettings.Way.LOUD), 46.0))
	nodBuilding = Ui.button("", _switch_building, 46.0)
	nodColumn.add_child(nodBuilding)
	_name_building()
	nodColumn.add_child(Ui.button("Team", func() -> void:
		nodMenu.hide()
		nodTeam.open(), 46.0))
	nodColumn.add_child(Ui.button("Journal", func() -> void:
		nodMenu.hide()
		nodJournal.open(), 46.0))
	nodColumn.add_child(Ui.button("Options", func() -> void:
		nodMenu.hide()
		nodOptions.show(), 46.0))
	if not OS.has_feature("web"):
		nodColumn.add_child(Ui.button("Quit", func() -> void: get_tree().quit(), 46.0))
	nodOptions = OptionsMenu.new()
	nodOptions.hide()
	add_child(nodOptions)
	nodOptions.closed.connect(func() -> void:
		nodOptions.hide()
		nodMenu.show()
		nodDeploy.grab_focus())
	nodTeam = _page(KeysScreen.Page.TEAM)
	nodJournal = _page(KeysScreen.Page.JOURNAL)
	nodBriefing = Briefing.new()
	nodBriefing.hide()
	add_child(nodBriefing)
	nodBriefing.deploy.connect(_deploy)
	nodBriefing.closed.connect(func() -> void:
		nodBriefing.hide()
		nodMenu.show()
		nodDeploy.grab_focus())
	nodDeploy.grab_focus.call_deferred()


## One page of the setup screen by itself.
func _page(enmPage: KeysScreen.Page) -> KeysScreen:
	var nodPage: KeysScreen = KeysScreen.new()
	nodPage.intOnly = enmPage
	add_child(nodPage)
	nodPage.closed.connect(func() -> void:
		nodPage.hide()
		nodMenu.show()
		nodDeploy.grab_focus())
	return nodPage


func _switch_building() -> void:
	TowerMissionSettings.enmBuilding = ((TowerMissionSettings.enmBuilding + 1) % TowerMissionSettings.Building.size()) as TowerMissionSettings.Building
	_name_building()


func _name_building() -> void:
	nodBuilding.text = "Building: %s" % (["raid, a dungeon to explore", "wide, with rooms", "the first tower", "the Chairman"] as Array[String])[TowerMissionSettings.enmBuilding]


func _choose(enmWay: TowerMissionSettings.Way) -> void:
	TowerMissionSettings.enmAsked = enmWay
	nodMenu.hide()
	if TowerMissionSettings.chosen().bolRaid and not TowerMissionSettings.chosen().bolNearBoss:
		nodBriefing.show()
		nodBriefing.open()
	else:
		_deploy()


func _deploy() -> void:
	nodBriefing.hide()
	GameSettings.save_settings()
	var nodCover: DrowCover = DrowCover.new()
	nodCover.bolHold = true
	add_child(nodCover)
	# Two frames, so the cover is drawn before the world is loaded.
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(STR_WORLD_SCENE)
