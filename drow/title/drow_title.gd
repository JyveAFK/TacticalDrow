extends Control
## The title: Deploy, Options, Quit. Deploy shows the loading cover, then opens the city (drow/world/drow_world.tscn).

const STR_WORLD_SCENE: String = "res://drow/world/drow_world.tscn"
const COL_BACK: Color = Color(0.025, 0.012, 0.045)

var nodMenu: PanelContainer
var nodOptions: OptionsMenu
var nodDeploy: Button


func _ready() -> void:
	GameSettings.setup()
	CityControls.ensure()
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
	nodDeploy = Ui.main_button("Deploy", _deploy)
	nodColumn.add_child(nodDeploy)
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
	nodDeploy.grab_focus.call_deferred()


func _deploy() -> void:
	nodMenu.hide()
	GameSettings.save_settings()
	var nodCover: DrowCover = DrowCover.new()
	nodCover.bolHold = true
	add_child(nodCover)
	# Two frames, so the cover is drawn before the world is loaded.
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(STR_WORLD_SCENE)
