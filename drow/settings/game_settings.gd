class_name GameSettings
extends CityOptions
## The options that last between sessions (volumes, picture, mouse, keys), on top of the city's and the vehicles' own, kept in user://settings.cfg.
## All static, so scripts and headless tools reach it without an autoload; setup() runs once, from the title or the world, whichever loads first
## ("game/start_up" in the project settings makes the city's and the vehicles' own scenes do it too). It also joins the city and the vehicles to this
## game (DrowLinks). The shooter's other settings have files of their own: DialList, PaceSettings, TeamClass.

const STR_QUALITY_NAMES: Array[String] = ["Automatic", "Full: the desktop's", "Light: for web and phones"]
const STR_DETAIL_NAMES: Array[String] = ["Low: nearer view, fewer details", "Medium", "High: far view, full detail"]
## By CityOptions.Sheet.
const STR_SHEET_NAMES: Array[String] = ["Off: plain", "Your sheet, your own maps", "Your sheet, the clean maps", "The city's own sheet"]
const STR_TRAFFIC_NAMES: Array[String] = ["Off", "Fewer cars", "Normal"]
const STR_REFLECTION_NAMES: Array[String] = ["Off: fastest", "Low", "High: sharper, more signs"]
## Actions the player can rebind, with their names on the options screen.
const DIC_ACTIONS: Dictionary[String, String] = {
	"move_forward": "Walk forward", "move_back": "Back", "move_left": "Left", "move_right": "Right", "move_fast": "Run", "move_jump": "Jump",
	"move_use": "Use (buttons, manholes)", "city_map": "Map", "city_pause": "Menu", "city_unstick": "Back to the start", "city_play": "Fly / back down",
	"fly_forward": "Fly forward", "fly_back": "Fly back", "fly_left": "Fly left", "fly_right": "Fly right",
	"fly_up": "Fly up", "fly_down": "Fly down", "fly_fast": "Fly fast", "city_hud": "Show / hide the frame rate",
}
## Of those, starting over at a touch and flying over the city: only while testing (bolDebug).
const ARR_TESTING: Array[String] = ["city_unstick", "city_play", "fly_forward", "fly_back", "fly_left", "fly_right", "fly_up", "fly_down", "fly_fast"]
const STR_BUSES: Array[String] = ["Music", "Effects"]
const STR_GUARDS_NAMES: Array[String] = ["As the mission says", "Half of them veterans", "Half of them in armour", "Both", "Suppressors, mages and tech"]
const STR_PATH: String = "user://settings.cfg"
## As it was when this game still had the pizza game's settings, so nothing that was saved then is lost.
const INT_SETTINGS_VERSION: int = 4
const INT_MAX_SEED: int = 99999999

static var dicVolume: Dictionary[String, float] = {"Master": 0.9, "Music": 0.6, "Effects": 0.8}
static var bolFullscreen: bool = false
## How much the rooms shine (SheetParts.fltShine).
static var fltIndoorShine: float = SheetParts.FLT_SHINE
static var dicDefaultEvents: Dictionary[String, Array] = {}
static var bolSetUp: bool = false
## Your gun and arms the other way round (Rifle). The team stays right-handed.
static var bolLeftHanded: bool = false
## What is only for testing shows. The title says (bolDebug on drow_title.tscn, in the Inspector); not saved. A scene opened by itself in the editor (F6) has it on.
static var bolDebug: bool = OS.has_feature("editor")
## The lag recorder runs, if bolDebug is on too: records_lag().
static var bolLagRecorder: bool = true
## Tougher guards than the mission says, to try them, by STR_GUARDS_NAMES; only if bolDebug is on (TowerMissionSettings).
static var intTryGuards: int = 0


## Loads what was saved and sets up input actions and audio buses, the first time only.
static func setup() -> void:
	if bolSetUp:
		return
	bolSetUp = true
	DrowLinks.join()
	CityControls.ensure()
	cbSave = save_settings
	intSheet = Sheet.OFF # Plain unless picked (Jyve, 2027-01-01).
	for strAction: String in DIC_ACTIONS:
		dicDefaultEvents[strAction] = InputMap.action_get_events(strAction).duplicate()
	_make_buses()
	load_settings()
	apply()


static func apply() -> void:
	CityChunk.set_puddles(bolPuddles)
	SheetParts.set_shine(fltIndoorShine)
	for strBus: String in dicVolume:
		var intIndex: int = AudioServer.get_bus_index(strBus)
		if intIndex >= 0:
			var fltVolume: float = dicVolume[strBus]
			AudioServer.set_bus_volume_db(intIndex, linear_to_db(maxf(fltVolume, 0.0001)))
			AudioServer.set_bus_mute(intIndex, fltVolume <= 0.001)
	if DisplayServer.get_name() != "headless":
		var enmWant: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if bolFullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != enmWant:
			DisplayServer.window_set_mode(enmWant)


static func records_lag() -> bool:
	return bolDebug and bolLagRecorder


static func save_settings() -> void:
	var objConfig: ConfigFile = ConfigFile.new()
	objConfig.set_value("meta", "version", INT_SETTINGS_VERSION)
	for strBus: String in dicVolume:
		objConfig.set_value("volume", strBus, dicVolume[strBus])
	objConfig.set_value("view", "quality", intQuality)
	objConfig.set_value("view", "detail", intDetail)
	objConfig.set_value("view", "fullscreen", bolFullscreen)
	objConfig.set_value("view", "puddles", bolPuddles)
	objConfig.set_value("view", "search_shadows", bolSearchShadows)
	objConfig.set_value("view", "reflections", intReflections)
	objConfig.set_value("view", "indoor_shine", fltIndoorShine)
	objConfig.set_value("view", "sheet_picked", intSheet)
	objConfig.set_value("view", "traffic", intTraffic)
	objConfig.set_value("view", "vehicle_era", VehicleOptions.intVehicleEra)
	objConfig.set_value("view", "traffic_picked", bolTrafficPicked)
	objConfig.set_value("view", "detail_picked", bolDetailPicked)
	objConfig.set_value("fly", "mouse_sensitivity", fltMouseSensitivity)
	objConfig.set_value("fly", "invert_y", bolInvertY)
	objConfig.set_value("fly", "speed", fltFlySpeed)
	objConfig.set_value("play", "left_handed", bolLeftHanded)
	objConfig.set_value("debug", "lag_recorder", bolLagRecorder)
	objConfig.set_value("debug", "try_guards", intTryGuards)
	objConfig.set_value("city", "seed", intCitySeed)
	objConfig.set_value("city", "weather", intWeather)
	objConfig.set_value("city", "region_preset", intRegionPreset)
	objConfig.set_value("city", "highways", bolHighways)
	objConfig.set_value("city", "walls", bolWalls)
	objConfig.set_value("city", "subway", bolSubway)
	objConfig.set_value("city", "sewers", bolSewers)
	for strAction: String in DIC_ACTIONS:
		objConfig.set_value("controls", strAction, InputMap.action_get_events(strAction))
	objConfig.save(STR_PATH)


static func load_settings() -> void:
	var objConfig: ConfigFile = ConfigFile.new()
	if objConfig.load(STR_PATH) != OK:
		return
	for strBus: String in dicVolume:
		dicVolume[strBus] = float(objConfig.get_value("volume", strBus, dicVolume[strBus]))
	intQuality = clampi(int(objConfig.get_value("view", "quality", intQuality)), 0, STR_QUALITY_NAMES.size() - 1)
	intDetail = clampi(int(objConfig.get_value("view", "detail", intDetail)), 0, STR_DETAIL_NAMES.size() - 1)
	bolFullscreen = bool(objConfig.get_value("view", "fullscreen", bolFullscreen))
	bolPuddles = bool(objConfig.get_value("view", "puddles", bolPuddles))
	bolSearchShadows = bool(objConfig.get_value("view", "search_shadows", bolSearchShadows))
	intReflections = clampi(int(objConfig.get_value("view", "reflections", intReflections)), 0, STR_REFLECTION_NAMES.size() - 1)
	fltIndoorShine = clampf(float(objConfig.get_value("view", "indoor_shine", fltIndoorShine)), 0.0, 1.0)
	# Not "sheet": older versions saved that without anyone picking it.
	intSheet = clampi(int(objConfig.get_value("view", "sheet_picked", intSheet)), 0, STR_SHEET_NAMES.size() - 1)
	intTraffic = clampi(int(objConfig.get_value("view", "traffic", intTraffic)), 0, STR_TRAFFIC_NAMES.size() - 1)
	VehicleOptions.intVehicleEra = clampi(int(objConfig.get_value("view", "vehicle_era", VehicleOptions.intVehicleEra)), 0, VehicleOptions.STR_VEHICLE_ERA_NAMES.size() - 1)
	bolTrafficPicked = bool(objConfig.get_value("view", "traffic_picked", bolTrafficPicked))
	bolDetailPicked = bool(objConfig.get_value("view", "detail_picked", bolDetailPicked))
	fltMouseSensitivity = clampf(float(objConfig.get_value("fly", "mouse_sensitivity", fltMouseSensitivity)), 0.2, 3.0)
	bolInvertY = bool(objConfig.get_value("fly", "invert_y", bolInvertY))
	bolLeftHanded = bool(objConfig.get_value("play", "left_handed", bolLeftHanded))
	bolLagRecorder = bool(objConfig.get_value("debug", "lag_recorder", bolLagRecorder))
	intTryGuards = clampi(int(objConfig.get_value("debug", "try_guards", intTryGuards)), 0, STR_GUARDS_NAMES.size() - 1)
	fltFlySpeed = float(objConfig.get_value("fly", "speed", fltFlySpeed))
	intCitySeed = clampi(int(objConfig.get_value("city", "seed", intCitySeed)), 0, INT_MAX_SEED)
	intWeather = clampi(int(objConfig.get_value("city", "weather", intWeather)), 0, CityWeather.STR_CHOICE_NAMES.size() - 1)
	intRegionPreset = OwnMaps.known(int(objConfig.get_value("city", "region_preset", intRegionPreset)))
	bolHighways = bool(objConfig.get_value("city", "highways", bolHighways))
	bolWalls = bool(objConfig.get_value("city", "walls", bolWalls))
	bolSubway = bool(objConfig.get_value("city", "subway", bolSubway))
	bolSewers = bool(objConfig.get_value("city", "sewers", bolSewers))
	for strAction: String in DIC_ACTIONS:
		var varEvents: Variant = objConfig.get_value("controls", strAction, [])
		if varEvents is Array and not (varEvents as Array).is_empty():
			InputMap.action_erase_events(strAction)
			for varEvent: Variant in varEvents:
				if varEvent is InputEvent:
					InputMap.action_add_event(strAction, varEvent as InputEvent)


## Replace the keyboard (or pad) binding of an action with `evNew`, keeping the other kind.
static func rebind(strAction: String, evNew: InputEvent) -> void:
	var bolPad: bool = evNew is InputEventJoypadButton or evNew is InputEventJoypadMotion
	for evOld: InputEvent in InputMap.action_get_events(strAction):
		var bolOldPad: bool = evOld is InputEventJoypadButton or evOld is InputEventJoypadMotion
		if bolOldPad == bolPad:
			InputMap.action_erase_event(strAction, evOld)
	InputMap.action_add_event(strAction, evNew)


static func reset_controls() -> void:
	for strAction: String in DIC_ACTIONS:
		InputMap.action_erase_events(strAction)
		for evDefault: InputEvent in dicDefaultEvents[strAction]:
			InputMap.action_add_event(strAction, evDefault)


static func _make_buses() -> void:
	for strBus: String in STR_BUSES:
		if AudioServer.get_bus_index(strBus) >= 0:
			continue
		AudioServer.add_bus()
		var intIndex: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(intIndex, strBus)
		AudioServer.set_bus_send(intIndex, "Master")
