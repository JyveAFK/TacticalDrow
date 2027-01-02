class_name DrowWorld
extends Node3D
## The city with you in it.
##
## The start-up follows the city's own bubble_city/world/city_world.gd step by step, with this game's put in between, where that has no place for it
## (the streamer, the cover). When city_world.gd gains a new part of the city, add it to _make_city() too. For the desktop: the lighter picture for web
## and phones is not set up here.
##
## The city is built round a skyscraper near vc3Start (DrowStreamer finds it) with the Tower on top (and for the raid also inside it), and you come in on the gunship, in the middle
## of a night that never ends; what happens there is TowerMission's. Keys: W A S D, mouse, Shift to run while your stamina lasts, Space to jump, C or Ctrl to crouch,
## left mouse to fire, right to aim, R to reload, E for the computer or a manhole, 1 for weapons, 2 for the team, 4 for grenades, Tab for what is on the keys and how you move, Esc for the menu, F3 for the
## frame rate, again for a fuller page, F2 to save the last half minute for finding lag, F4 for where bots can walk, F to fly over the city and back (F4 and F only while testing, GameSettings.bolDebug).

const STR_TITLE_SCENE: String = "res://drow/title/drow_title.tscn"
## In a mission high up (TowerMissionSettings.bolStreets off) buildings are solid this far from you, metres.
const FLT_SOLID_HIGH_UP: float = 500.0

@export var resCitySettings: CitySettings
@export var nodSun: DirectionalLight3D
@export var nodEnvironment: WorldEnvironment
## Which of CityNight's times it is. One of the frozen ones: a full night has shifts, and ends.
@export var enmTime: CityNight.TimeOfNight = CityNight.TimeOfNight.MIDNIGHT
## The skyscraper is looked for from here outwards.
@export var vc3Start: Vector3 = LandSurvey.VC3_START
## The city is built this many districts (CitySettings.fltCellSize, 400 m) less far out than BubbleCity's, on every side, and the fog comes in as much
## to hide where it stops. 0: as far as BubbleCity's.
@export_range(0, 3) var intCellsCloser: int = 2

var objLayout: CityLayout
var resEnv: Environment
var resStreet: StreetSettings
var nodCamera: FlyCamera
var nodOrigin: CityOrigin
var nodStreamer: DrowStreamer
var nodClock: NightClock
var nodWeather: CityWeather
var nodRain: CityRain
var nodSound: CitySound
var nodTrains: CityTrains
var nodPlayer: DrowPlayer
var nodCombat: Combat
var nodFight: Fight
var nodGrenades: Grenades
var resMission: TowerMissionSettings
var nodTower: Tower
var nodMission: TowerMission
var nodView: MissionView
var nodUi: CanvasLayer
var nodNav: NavTiles
var nodSquad: Squad
var nodSpells: Spells
var nodSight: NightSight
var nodTraffic: CityTraffic
var nodAir: AirTraffic
var nodAirports: AirportTraffic
var nodThings: StreetThings
var nodLoading: CityLoading
var nodCover: DrowCover
var nodPause: PauseMenu
var nodKeys: KeysScreen
## Between two jobs of the campaign.
var nodBriefing: Briefing
var nodFrames: FrameLabel
var nodLag: DrowLag
var nodHeadlamp: OmniLight3D
var fltHaze: float = 1.0
var intShownReflections: int = -1
var intShownSheet: int = -1
var fltLampWait: float = 0.0
## The city is built and you have been sent to your street.
var bolDeployed: bool = false
var bolWantsMission: bool = false
## For the screen: why it isn't the building you asked for.
var strInstead: String = ""
## Black until you sit in the gunship.
var nodDark: ColorRect
var fltOver: float = 0.0


func _enter_tree() -> void:
	# As in BubbleCity: only what the player moves is interpolated, the rest is moved each frame or jumps with the floating origin.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_tree().physics_interpolation = true
	GameSettings.setup()
	BossFight.bolReached = false
	DrowControls.ensure()
	resCitySettings = LandSurvey.settings_now(resCitySettings) # A copy.
	resCitySettings.fltRingRadius -= _closer()
	if not TowerMissionSettings.chosen().bolStreets:
		resCitySettings.fltCollisionRadius = minf(resCitySettings.fltCollisionRadius, FLT_SOLID_HIGH_UP)
	CityChunk.fltRangeShare = 1.0


func _exit_tree() -> void:
	get_tree().physics_interpolation = false
	if CityClutter.resSettings == resStreet:
		CityClutter.resSettings = null
	if objLayout != null:
		objLayout.objAirports.finish()
		LandSurvey.save(objLayout.objAirports)
		if CityGen.objLayout == objLayout:
			CityGen.objLayout = null
			CityGen.objTerrain = null


func _ready() -> void:
	nodClock = NightClock.new()
	nodClock.setup(NightSettings.load_shared(), int(enmTime))
	_add(nodClock, "NightClock")
	nodWeather = CityWeather.new()
	nodWeather.setup(WeatherSettings.load_shared(), nodClock, GameSettings.intWeather)
	_add(nodWeather, "Weather")
	_set_look()
	_make_camera()
	_make_city()
	_make_life()
	_make_ui()
	print("[DrowWorld] City seed %d, region %s" % [resCitySettings.intMasterSeed, objLayout.objRegion.resPreset.strName])


## How much nearer than BubbleCity's the city's edge and the fog are, metres. The lighter picture's city is small as it is.
func _closer() -> float:
	return 0.0 if GameSettings.is_light() else float(intCellsCloser) * resCitySettings.fltCellSize


func _add(nodNew: Node, strName: String) -> void:
	nodNew.name = strName
	add_child(nodNew)


## The sky, sun and windows for the time of night.
func _set_look() -> void:
	# The drains are on render layer 2 (CityChunk): the Sun does not light them.
	nodSun.light_cull_mask = 0xFFFFF & ~2
	nodSun.shadow_caster_mask = 0xFFFFF & ~TowerDoors.INT_TORCH_LAYER
	# A copy, so the time of night never changes the saved resource.
	nodEnvironment.environment = nodEnvironment.environment.duplicate(true)
	resEnv = nodEnvironment.environment
	# Its end as much nearer as the city's edge is, and its start by the same share, before CityNight takes them for the edited ones.
	var fltFogShare: float = 1.0 - _closer() / resEnv.fog_depth_end
	resEnv.fog_depth_begin *= fltFogShare
	resEnv.fog_depth_end *= fltFogShare
	var dicTime: Dictionary = nodClock.values()
	CityNight.set_windows(dicTime)
	CityNight.apply_time(dicTime, nodSun, resEnv)
	fltHaze = float(dicTime["haze"])


func _make_camera() -> void:
	nodCamera = FlyCamera.new()
	_add(nodCamera, "FlyCamera")
	nodCamera.current = true
	nodCamera.position = vc3Start
	nodCamera.look_toward(Vector3.ZERO)
	nodHeadlamp = OmniLight3D.new()
	nodHeadlamp.name = "Headlamp"
	nodHeadlamp.omni_range = 32.0
	nodHeadlamp.light_energy = 1.5
	nodHeadlamp.light_color = Color(0.78, 0.7, 1.0)
	nodHeadlamp.visible = false
	nodCamera.add_child(nodHeadlamp)


## The city itself: ground, streets, buildings, rain and sound.
func _make_city() -> void:
	nodOrigin = CityOrigin.new()
	nodOrigin.nodTarget = nodCamera
	_add(nodOrigin, "CityOrigin")
	objLayout = LandSurvey.take(resCitySettings)
	resCitySettings = objLayout.resSettings
	objLayout.objAirports.bolNeverWait = true
	CityChunk.set_peoples(objLayout.objCommunities.arrPeoples)
	CityChunk.set_clock(nodClock.hour())
	resStreet = StreetSettings.load_shared()
	CityClutter.resSettings = resStreet
	resMission = TowerMissionSettings.chosen()
	nodStreamer = DrowStreamer.new()
	var arrPlans: Array[TowerPlan] = [resMission.plan()]
	if resMission.bolWide: # Where there is nowhere at all for it, the Tower.
		arrPlans.append(TowerPlan.make(1, resMission.intFloors))
	for objOne: TowerPlan in arrPlans:
		nodStreamer.arrStands.append(Vector3(objOne.fltLong, objOne.fltDeep, objOne.top()))
	nodStreamer.tower_found.connect(_on_tower_found)
	_add(nodStreamer, "City")
	CityTrees.setup(resCitySettings, get_tree().root)
	nodStreamer.setup(objLayout, nodOrigin, nodCamera)
	nodRain = CityRain.new()
	_add(nodRain, "Rain")
	nodRain.setup(nodCamera, nodOrigin, nodWeather)
	nodRain.set_look(nodClock.values())
	var nodSignLights: CitySignLights = CitySignLights.new()
	_add(nodSignLights, "SignLights")
	nodSignLights.setup(nodCamera, nodStreamer)
	var resSound: SoundSettings = SoundSettings.load_shared()
	nodSound = CitySound.new()
	_add(nodSound, "Sound")
	nodSound.setup(resSound, nodCamera, nodOrigin, nodStreamer, nodWeather, nodRain, nodClock)
	var nodSpots: CitySoundSpots = CitySoundSpots.new()
	_add(nodSpots, "SoundSpots")
	nodSpots.setup(resSound, nodCamera, nodStreamer, nodSound, nodOrigin)
	# The hills and water past the built ring.
	var nodFar: CityFarGround = CityFarGround.new()
	_add(nodFar, "CityFarGround")
	nodFar.setup(objLayout, nodOrigin, nodCamera, nodStreamer)


## You, and everything that moves.
func _make_life() -> void:
	nodTrains = CityTrains.new()
	_add(nodTrains, "Trains")
	nodTrains.setup(objLayout, nodOrigin, nodCamera)
	nodPlayer = DrowPlayer.new()
	_add(nodPlayer, "Player")
	nodPlayer.setup(objLayout, nodOrigin, nodCamera, nodStreamer, nodTrains)
	nodCombat = Combat.new()
	_add(nodCombat, "Combat")
	nodOrigin.origin_shifted.connect(nodCombat.shift)
	nodPlayer.arm(nodCombat)
	nodPlayer.lost_way.connect(_to_start)
	nodThings = StreetThings.new()
	_add(nodThings, "StreetThings")
	nodThings.setup(resStreet, nodCamera, nodOrigin, nodStreamer, nodPlayer)
	nodTraffic = CityTraffic.new()
	_add(nodTraffic, "Traffic")
	nodTraffic.setup(TrafficSettings.load_shared(), nodOrigin, nodCamera, nodStreamer, nodPlayer, nodClock)
	nodNav = NavTiles.new()
	_add(nodNav, "NavTiles")
	nodNav.setup(nodOrigin, nodStreamer, nodCamera)
	nodFight = Fight.new()
	_add(nodFight, "Fight")
	nodFight.setup(nodNav, nodTraffic, nodOrigin, nodCombat)
	nodFight.join(nodPlayer.nodBody)
	nodOrigin.origin_shifted.connect(nodFight.shift)
	nodSquad = Squad.new()
	_add(nodSquad, "Squad")
	nodSquad.setup(nodPlayer, nodNav, nodFight, nodOrigin)
	nodGrenades = Grenades.new()
	_add(nodGrenades, "Grenades")
	nodGrenades.setup(nodCamera, nodPlayer.nodRifle, nodFight, nodSun)
	nodOrigin.origin_shifted.connect(nodGrenades.shift)
	nodGrenades.went_off.connect(nodSquad.on_grenade)
	nodSpells = Spells.new()
	_add(nodSpells, "Spells")
	nodSpells.setup(nodCamera, nodPlayer.nodRifle, nodSquad, func(vc3Off: Vector3) -> void: nodPlayer.vc3EyeOff = vc3Off)
	nodOrigin.origin_shifted.connect(nodSpells.shift)
	nodSight = NightSight.new()
	_add(nodSight, "NightSight")
	nodSight.setup(nodPlayer, nodSquad, nodSpells, nodGrenades, resEnv)
	nodAir = AirTraffic.new()
	_add(nodAir, "AirTraffic")
	nodAir.setup(AirSettings.load_shared(), nodOrigin, nodCamera, nodStreamer, nodPlayer, nodTraffic, resCitySettings.intMasterSeed)
	nodAirports = AirportTraffic.new()
	_add(nodAirports, "AirportTraffic")
	nodAirports.setup(AirportSettings.load_shared(), nodAir, objLayout)
	var nodBlimps: Blimps = Blimps.new()
	_add(nodBlimps, "Blimps")
	nodBlimps.setup(BlimpSettings.load_shared(), nodAir, objLayout)
	nodBlimps.nodDeck.fell.connect(func() -> void: nodPlayer._respawn("You fell off the blimp"))
	nodNav.bolStreets = resMission.bolStreets
	if not resMission.bolStreets:
		# Stopped, not left out: what flies goes by the cars' clock and amount, and has their look.
		for strStill: String in ["Traffic", "SignLights"] as Array[String]:
			var nodStill: Node3D = get_node(strStill) as Node3D
			nodStill.process_mode = Node.PROCESS_MODE_DISABLED
			nodStill.hide()


func _make_ui() -> void:
	var nodLayer: CanvasLayer = CanvasLayer.new()
	_add(nodLayer, "Ui")
	nodUi = nodLayer
	nodDark = ColorRect.new()
	nodDark.name = "Dark"
	nodDark.color = Color.BLACK
	nodDark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodDark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var nodSightView: SightView = SightView.new()
	nodSightView.name = "Sight"
	nodLayer.add_child(nodSightView)
	nodSightView.setup(nodSight)
	var nodCrosshair: Crosshair = Crosshair.new()
	nodCrosshair.name = "Crosshair"
	nodLayer.add_child(nodCrosshair)
	nodCrosshair.setup(nodPlayer.nodRifle)
	var nodAmmo: AmmoLabel = AmmoLabel.new()
	nodAmmo.name = "Ammo"
	nodLayer.add_child(nodAmmo)
	nodAmmo.setup(nodPlayer.nodRifle)
	var nodCompass: Compass = Compass.new()
	nodCompass.name = "Compass"
	nodCompass.setup(nodCamera, nodOrigin)
	nodLayer.add_child(nodCompass)
	nodPlayer.make_ui(nodLayer)
	nodLag = DrowLag.new()
	nodLag.setup(self)
	_add(nodLag, "Lag")
	nodFrames = FrameLabel.new()
	nodFrames.name = "Frames"
	nodFrames.setup(nodOrigin, nodStreamer, nodCamera, resCitySettings.intMasterSeed, nodLag)
	nodLayer.add_child(nodFrames)
	var nodGear: GearView = GearView.new()
	nodGear.name = "Gear"
	nodLayer.add_child(nodGear)
	nodGear.setup(nodPlayer.nodRifle, nodGrenades, nodSpells)
	var nodStamina: StaminaView = StaminaView.new()
	nodStamina.name = "Stamina"
	nodLayer.add_child(nodStamina)
	nodStamina.setup(nodPlayer.objPace, func() -> bool: return nodPlayer.can_shoot() and not nodPlayer.bolSeated)
	nodLayer.add_child(nodDark)
	nodPause = PauseMenu.new()
	nodPause.name = "PauseMenu"
	nodLayer.add_child(nodPause)
	nodPause.resume_pressed.connect(_resume)
	nodPause.restart_pressed.connect(func() -> void:
		BossFight.bolReached = false # From the very start.
		_to_start()
		_resume())
	nodPause.title_pressed.connect(_to_title)
	nodBriefing = Briefing.new()
	nodBriefing.process_mode = Node.PROCESS_MODE_ALWAYS
	nodBriefing.theme = Ui.theme()
	nodBriefing.hide()
	nodLayer.add_child(nodBriefing)
	nodBriefing.closed.connect(_to_title)
	nodBriefing.deploy.connect(func() -> void:
		nodBriefing.hide()
		_to_start()
		_resume())
	nodKeys = KeysScreen.new()
	nodKeys.name = "KeysScreen"
	nodLayer.add_child(nodKeys)
	nodKeys.closed.connect(func() -> void:
		nodKeys.hide()
		nodSquad.apply_classes()
		_resume())
	var nodCoverLayer: CanvasLayer = CanvasLayer.new()
	nodCoverLayer.layer = 10
	_add(nodCoverLayer, "CoverLayer")
	nodCover = DrowCover.new()
	nodCover.name = "Cover"
	nodLoading = CityLoading.new()
	nodLoading.setup(self, nodCover, nodStreamer, objLayout, nodOrigin.world_x(vc3Start.x), nodOrigin.world_z(vc3Start.z), nodSound, null, [], func() -> int: return 0)
	nodCover.cbIsReady = _is_ready
	# Then until the frames are steady: what the graphics card does for the first time is done behind the cover too.
	nodCover.fltSettle = 0.5
	nodCover.fltSettleMax = 3.0
	nodCover.cleared.connect(nodClock.start)
	nodCoverLayer.add_child(nodCover)
	_add(nodLoading, "Loading")


## Makes the next model of what flies or stands about the streets, behind the cover; in play the first seconds would stutter. False once all are made.
## CityLoading could do the craft, but makes several at once after a long frame, and the music would be silent for longer.
func _make_next() -> bool:
	if nodAir.nodDraw.make_next():
		return true
	if not nodAirports.nodDraw.arrTodo.is_empty():
		nodAirports.nodDraw.make_next(true)
		return true
	nodThings.make_ready()
	return false


## The skyscraper is known: the city is built round it.
func _on_tower_found() -> void:
	var objSite: DrowStreamer.Site = nodStreamer.objSite
	if objSite == null:
		return
	if nodStreamer.intWanted > 0:
		push_warning("[DrowWorld] Nowhere wide enough for the building near the start: it is the Tower instead")
		strInstead = "No building near here is big enough for this one: it is the first tower instead"
		resMission = load(TowerMissionSettings.STR_TOWER) as TowerMissionSettings
	vc3Start = Vector3(objSite.fltX, 0.0, objSite.fltZ)
	nodOrigin.teleport(objSite.fltX, objSite.fltZ)
	nodCamera.global_position.y = CityGen.ground_height(objSite.fltX, objSite.fltZ) + objSite.fltHeight + 30.0
	print("[DrowWorld] The tower: %s, x %.0f z %.0f, %.0f m high" % [objSite.strAddress, objSite.fltX, objSite.fltZ, objSite.fltHeight] + (" (made that high)" if objSite.bolMade else ""))


## Stands the Tower on the building's roof, once that is solid. False until then.
func _make_tower() -> bool:
	var objSite: DrowStreamer.Site = nodStreamer.objSite
	if objSite == null or not nodPlayer._ground_ready(objSite.fltX, objSite.fltZ):
		return false
	var vc3High: Vector3 = Vector3(nodOrigin.scene_x(objSite.fltX), CityGen.ground_height(objSite.fltX, objSite.fltZ) + 500.0, nodOrigin.scene_z(objSite.fltZ))
	var dicRoof: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3High, vc3High + Vector3.DOWN * 600.0, 1))
	if dicRoof.is_empty():
		return false
	nodTower = Tower.new()
	nodTower.name = "Tower"
	add_child(nodTower)
	nodTower.transform = Transform3D(Basis(Vector3.UP, objSite.fltTurn), dicRoof["position"] as Vector3)
	nodTower.setup(resMission.plan(), nodNav, nodCamera)
	nodOrigin.origin_shifted.connect(nodTower.shift)
	nodMission = TowerMission.new()
	_add(nodMission, "Mission")
	nodMission.setup(resMission, nodTower, nodPlayer, nodSquad, nodFight, nodNav)
	nodOrigin.origin_shifted.connect(nodMission.shift)
	nodMission.ended.connect(_on_ended)
	nodSight.follow(nodMission)
	DrowMusic.shared(self).follow(nodMission)
	nodView = MissionView.new()
	nodView.name = "Mission"
	nodUi.add_child(nodView)
	nodUi.move_child(nodView, 1) # Over SightView.
	nodView.setup(nodMission)
	return true


## For another go: other rooms, other guards.
func _drop_tower() -> void:
	nodSight.follow(null)
	for nodOld: Node in [nodView, nodMission, nodTower] as Array[Node]:
		nodOld.queue_free()
	nodTower.get_parent().remove_child(nodTower) # Its walls are gone at once.
	nodTower = null
	nodMission = null
	nodView = null


## For the cover: the city is built, and you stand in it.
func _is_ready() -> bool:
	if not bolDeployed:
		# One a call, while the districts are being built on other threads.
		if _make_next() or not nodLoading.is_ready():
			return false
		if nodTower == null:
			_make_tower()
			return false
		if not nodTower.bolNavReady:
			return false
		bolDeployed = true
		_deploy()
	return nodMission.enmStage != TowerMission.Stage.WAITING


func _process(fltDelta: float) -> void:
	if nodMission != null:
		nodMission.nodRide.bolHolds = not nodCover.bolIsCleared
	nodStreamer.bolPlaying = nodCover.bolIsCleared and not nodDark.visible
	_go_again(fltDelta)
	_update_look()
	_update_headlamp(fltDelta)
	LandSurvey.save(objLayout.objAirports) # Those found on the way, if any.


## The fog, with what the rain adds, reaching as far as the city is built, and the reflections and building textures picked in the options.
func _update_look() -> void:
	var fltReach: float = nodStreamer.fltRing / resCitySettings.fltRingRadius if nodStreamer.fltRing > 0.0 else 1.0
	CityNight.set_fog(resEnv, fltHaze * nodWeather.haze(), fltReach)
	FarLook.follow(resEnv.fog_light_color, fltHaze * nodWeather.haze())
	# Puddles are out of doors. Off behind the cover until you are put there, so that both ways have been drawn once before you play.
	var intReflections: int = GameSettings.intReflections if bolDeployed and not _is_indoors() else int(GameSettings.Reflections.OFF)
	if intShownReflections != intReflections:
		intShownReflections = intReflections
		CityNight.set_reflections(resEnv, intShownReflections)
	if intShownSheet != GameSettings.intSheet:
		intShownSheet = GameSettings.intSheet
		SharedSheet.follow()
		SheetParts.follow()


## The camera is on a floor under the roof.
func _is_indoors() -> bool:
	return nodTower != null and nodTower.level_of(nodCamera.global_position) > 0


## A lamp while you are underground, where the city's own light does not reach.
func _update_headlamp(fltDelta: float) -> void:
	fltLampWait -= fltDelta
	if fltLampWait > 0.0:
		return
	fltLampWait = 0.15
	var vc3At: Vector3 = nodCamera.global_position
	nodHeadlamp.visible = vc3At.y < CityGen.ground_height(nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z)) - 2.5


func _unhandled_input(evInput: InputEvent) -> void:
	if get_tree().paused or not nodCover.bolIsCleared:
		return
	if evInput.is_action_pressed("city_pause"):
		get_viewport().set_input_as_handled()
		_pause()
	elif evInput.is_action_pressed("drow_setup"):
		get_viewport().set_input_as_handled()
		_stop()
		nodKeys.open()
	elif evInput.is_action_pressed("city_hud"):
		nodFrames.next_page()
	elif evInput.is_action_pressed("drow_nav") and GameSettings.bolDebug:
		nodNav.set_debug(not nodNav.bolDebug)
	elif evInput.is_action_pressed("city_play") and GameSettings.bolDebug and not nodPlayer.bolSeated:
		nodPlayer.toggle_play()
	elif evInput.is_action_pressed("drow_ride") and nodPlayer.bolPlaying:
		nodPlayer.toggle_ride()


func _pause() -> void:
	_stop()
	nodPause.show()


func _stop() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	nodCamera.bolLooking = false
	get_tree().paused = true


func _resume() -> void:
	nodPause.hide()
	get_tree().paused = false
	nodPlayer.capture_mouse()


## After the end: fire to start over, but not with the shot that ended it.
func _go_again(fltDelta: float) -> void:
	fltOver = fltOver + fltDelta if nodMission != null and nodMission.is_over() else 0.0
	nodPlayer.bolArmed = fltOver <= 0.0
	if fltOver > 1.5 and Input.is_action_just_pressed("drow_fire") and not get_tree().paused:
		_go_on()


## What the mission's end leads to.
func _on_ended(bolWon: bool) -> void:
	nodSpells.bolRush = true
	if not Campaign.bolOn:
		return
	nodMission.strAgain = "Fire to try again"
	if not bolWon:
		return
	if resMission.resJob != null:
		Campaign.win(nodMission)
	nodMission.strGains = Growth.win(resMission)
	if resMission.resSide != null:
		nodMission.strAfter = resMission.resSide.strDone
		nodMission.strAgain = "Fire to go on"
		return
	nodMission.strAfter = Campaign.shared().strEnd if Campaign.is_finished() else resMission.resJob.strDone
	nodMission.strAgain = "Fire to go back to the title" if Campaign.is_finished() else "Fire for the next job"


## After the end: the same again, or in a campaign the next job, once its briefing has been read. From there you can gear up first, or go on a side mission (Growth).
func _go_on() -> void:
	if not Campaign.bolOn or nodMission.enmStage != TowerMission.Stage.WON:
		_to_start()
	elif Campaign.is_finished() and resMission.resJob != null:
		_to_title()
	else:
		_stop()
		nodBriefing.show()
		nodBriefing.open()


func _to_title() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameSettings.save_settings()
	get_tree().change_scene_to_file(STR_TITLE_SCENE)


## Back to the roof, with everything as at the start.
func _to_start() -> void:
	if nodPlayer.bolRiding:
		nodPlayer.toggle_ride()
	if not bolDeployed:
		return
	bolDeployed = false
	if Campaign.bolOn: # The one that is next now.
		resMission = TowerMissionSettings.chosen()
	nodDark.show()
	nodMission.clear()
	nodSquad.recall()
	nodPlayer.nodBody.get_up(1.0)
	nodPlayer.nodRifle.refill()
	nodGrenades.refill()
	nodSpells.refill()
	nodCombat.clear()
	nodPlayer.bolRooted = true
	var bolFar: bool = nodCamera.global_position.distance_to(nodTower.global_position) > 400.0
	_drop_tower()
	if bolFar:
		nodOrigin.teleport(vc3Start.x, vc3Start.z)
		nodCamera.global_position.y = CityGen.ground_height(vc3Start.x, vc3Start.z) + 300.0
		nodStreamer.clear_all()


## On the pad first (or on the floor above a boss): the squad comes out where you stand, and then all are put in the gunship (TowerMission).
func _deploy() -> void:
	var vc3Pad: Vector3 = nodMission.start_spot()
	var vc3To: Vector3 = nodTower.stairs_top(maxi(nodTower.level_of(vc3Pad), 0)) - vc3Pad
	nodPlayer.fltCamYaw = atan2(-vc3To.x, -vc3To.z)
	nodPlayer.deploy(nodOrigin.world_x(vc3Pad.x), nodOrigin.world_z(vc3Pad.z), vc3Pad.y + 1.5)
	nodPlayer.bolRooted = false
	nodSquad.recall()
	bolWantsMission = true


func _physics_process(_fltDelta: float) -> void:
	# Starting over, the cover is gone; the same steps again without it.
	if not bolDeployed and nodCover.bolIsCleared:
		if nodTower == null:
			_make_tower()
		elif nodTower.bolNavReady:
			bolDeployed = true
			_deploy()
	if bolWantsMission and nodSquad.bolOut:
		bolWantsMission = false
		Growth.dress(nodSquad, nodGrenades)
		nodMission.begin()
		if strInstead != "":
			nodMission.nodRide.note(strInstead, 10.0)
		nodDark.hide()
