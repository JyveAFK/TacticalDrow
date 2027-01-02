class_name StreetWalker
extends Rider
## Somebody on foot in the city: walking, swimming, climbing through manholes, riding the subway, being put on a road or a floor, and being caught when
## they fall through the world. The city and its traffic know you as a Rider; DrowPlayer makes it first person and armed.
##
## It began as the part on foot of BubbleCity's CityPlayer, from when the pizza game was still in there; the vehicles are left out.
##
## - You only move where the city under you has its collision; until then you are held.
## - Positions that must last (where to be put, the last safe spot) are world metres; the rest are scene positions, moved with the floating origin.
## - The camera is the world's FlyCamera, which everything else follows (streaming, floating origin, trains, compass).

## This far below the ground counts as underground, metres.
const FLT_UNDERGROUND: float = 2.5
const FLT_MOUSE_TURN: float = 0.0025
## Radians a second with the pad's right stick.
const FLT_STICK_TURN: float = 2.6
## Seconds to wait for the city at a new spot before giving up.
const FLT_WAIT_MAX: float = 60.0
## Falling below the ground (or the water) with nothing solid this far down means you have gone through the world, metres; after this long you are put
## back, seconds.
const FLT_NOTHING_BELOW: float = 150.0
const FLT_FALL_MAX: float = 0.25
## In the water the camera stays this far over the surface, metres.
const FLT_CAM_OVER_WATER: float = 0.35
## Near the water's edge, water within this distance still counts: the walls stand up to a metre or two off the exact line, metres.
const FLT_WATER_EDGE: float = 3.0

var objLayout: CityLayout
var nodOrigin: CityOrigin
var nodCamera: FlyCamera
var nodStreamer: CityStreamer
var nodTrains: CityTrains
## The top of a massive blimp, or null.
var nodDeck: BlimpDeck = null
var nodWalker: WalkController
## You have been put somewhere in the world.
var bolPlaced: bool = false
## Off while something else has the keys.
var bolInputEnabled: bool = true

# --- being put somewhere (place_at, bolWaiting) ---
var fltPlaceX: float = 0.0
var fltPlaceZ: float = 0.0
## Look for a floor below this height; NAN: at the street.
var fltPlaceY: float = NAN
var fltPlaceHeading: float = 0.0
## A highway under the spot and below this height comes before the streets; NAN: streets only.
var fltPlaceOver: float = NAN
var bolPlaceRoad: bool = false
## Open water at the spot comes before the streets: start swimming there (F).
var bolPlaceWater: bool = false
var fltWaited: float = 0.0
var intSettle: int = 0

# --- held over a district with no collision yet ---
var bolHeld: bool = false
var vc3HeldVelocity: Vector3 = Vector3.ZERO

var fltFalling: float = 0.0
var fltSafeWait: float = 0.0
var bolHasSafe: bool = false
var fltSafeX: float = 0.0
var fltSafeY: float = 0.0
var fltSafeZ: float = 0.0

var fltCamYaw: float = 0.0
var fltCamPitch: float = 0.0
## The floating origin has just moved everything, the camera too (see _on_origin_shifted).
var bolShifted: bool = false

var nodPrompt: Label
var strMessage: String = ""
var fltMessage: float = 0.0
var fltUiWait: float = 0.0


func setup(objLayoutIn: CityLayout, nodOriginIn: CityOrigin, nodCameraIn: FlyCamera, nodStreamerIn: CityStreamer, nodTrainsIn: CityTrains) -> void:
	objLayout = objLayoutIn
	nodOrigin = nodOriginIn
	nodCamera = nodCameraIn
	nodStreamer = nodStreamerIn
	nodTrains = nodTrainsIn
	nodOrigin.origin_shifted.connect(_on_origin_shifted)


## The prompt line at the bottom of the screen.
func make_ui(nodLayer: CanvasLayer) -> void:
	nodPrompt = Ui.text("", 18)
	nodPrompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodPrompt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	nodPrompt.add_theme_constant_override("shadow_offset_x", 1)
	nodPrompt.add_theme_constant_override("shadow_offset_y", 1)
	nodPrompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodPrompt.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nodPrompt.offset_top = -44.0
	nodPrompt.offset_bottom = -8.0
	nodLayer.add_child(nodPrompt)


## A line at the bottom of the screen for a few seconds.
func say(strText: String, fltSeconds: float = 3.0) -> void:
	strMessage = strText
	fltMessage = fltSeconds
	fltUiWait = 0.0


# ---------------------------------------------------------------- on the ground, or flying

## F: down to the street, or off with the fly camera again.
func toggle_play() -> void:
	if bolRiding:
		return
	if bolPlaying:
		stop_playing()
		return
	_take_over()
	var vc3Cam: Vector3 = nodCamera.global_position
	var fltX: float = nodOrigin.world_x(vc3Cam.x)
	var fltZ: float = nodOrigin.world_z(vc3Cam.z)
	# Over water, being put in it comes before going back to somebody further off on land.
	var fltNear: float = 30.0 if in_water() or is_nan(CityGen.water_height(fltX, fltZ)) else 12.0
	if bolPlaced and nodWalker.global_position.distance_to(vc3Cam) < fltNear:
		var arrDeck: Array[float] = _highway_below(fltX, fltZ, vc3Cam.y)
		if arrDeck.is_empty() or nodWalker.global_position.y > arrDeck[2] - 2.5:
			_set_live(true) # Still right here (not under the highway the camera is over): carry on.
			return
	_use_feet()
	if vc3Cam.y < CityGen.ground_height(fltX, fltZ) - FLT_UNDERGROUND:
		place_at(fltX, fltZ, vc3Cam.y, false)
	else:
		place_at(fltX, fltZ, NAN, true, vc3Cam.y, true)


## From the fly camera to being someone on the ground.
func _take_over() -> void:
	make_bodies()
	bolPlaying = true
	fltMessage = 0.0
	nodCamera.bolFrozen = true
	nodCamera.vc3Velocity = Vector3.ZERO
	nodCamera.bolLooking = false
	nodCamera.set_process_unhandled_input(false)
	capture_mouse()
	_set_view(nodCamera.fltYaw)


func stop_playing() -> void:
	if not bolPlaying:
		return
	bolPlaying = false
	bolWaiting = false
	bolHeld = false
	_set_live(false)
	var vc3Cam: Vector3 = nodCamera.global_position
	if not in_water() and vc3Cam.y < CityGen.ground_height(nodOrigin.world_x(vc3Cam.x), nodOrigin.world_z(vc3Cam.z)) + nodCamera.fltMinClearance:
		nodCamera.bolUnderground = true
	nodCamera.bolFrozen = false
	nodCamera.set_process_unhandled_input(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Takes the mouse for looking round (after a menu, too).
func capture_mouse() -> void:
	if bolPlaying:
		GameSettings.capture_mouse()


## Puts you at world x, z as soon as the city there is solid. fltY NAN: on the street; otherwise on the first floor below that height. bolRoad: on the
## nearest road to it. fltOver (with bolRoad): on a highway instead, if there is one there below this height. bolWater (with bolRoad): in the water
## instead, if it is open there.
func place_at(fltX: float, fltZ: float, fltY: float, bolRoad: bool, fltOver: float = NAN, bolWater: bool = false) -> void:
	_set_live(false)
	fltPlaceX = fltX
	fltPlaceZ = fltZ
	fltPlaceY = fltY
	fltPlaceOver = fltOver
	fltPlaceHeading = fltCamYaw
	bolPlaceRoad = bolRoad
	bolPlaceWater = bolWater
	bolWaiting = true
	bolHeld = false
	fltWaited = 0.0
	intSettle = 0
	fltFalling = 0.0


# ---------------------------------------------------------------- your body

## Makes it, out of sight, if it is not there yet.
func make_bodies() -> void:
	if nodWalker != null:
		return
	nodWalker = WalkController.new()
	nodWalker.name = "Walker"
	nodWalker.cbWaterHeight = _water_near
	nodWalker.add_child(OwnModels.player(Rides.Mode.FOOT, null))
	# The world leaves physics interpolation off; this moves in physics ticks, so it wants it.
	nodWalker.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	add_child(nodWalker)
	# The traffic is on a layer of its own.
	nodWalker.collision_mask |= CarLook.INT_LAYER
	_set_live(false)
	nodWalker.visible = false
	_solid(false)


## Lets you move, or stops you where you are.
func _set_live(bolLive: bool) -> void:
	if nodWalker == null:
		return
	if not bolLive:
		nodWalker.velocity = Vector3.ZERO
	nodWalker.set_physics_process(bolLive)


## Whether other things bump into you (not while you aren't anywhere).
func _solid(bolSolid: bool) -> void:
	nodWalker.collision_layer = 1 if bolSolid else 0


## You are there to be seen and bumped into.
func _use_feet() -> void:
	nodWalker.visible = true
	_solid(true)
	fltFalling = 0.0


func _put(vc3Ground: Vector3, fltHeading: float) -> void:
	nodWalker.teleport(Transform3D(Basis(Vector3.UP, fltHeading), vc3Ground))
	bolPlaced = true
	nodWalker.visible = true
	_solid(true)


# --- what the city asks of a Rider ---

func body() -> Node3D:
	return nodWalker


func body_of(intWhich: int) -> Node3D:
	return nodWalker if intWhich == Rides.Mode.FOOT else null


func walker() -> CharacterBody3D:
	return nodWalker


func all_of() -> Array[int]:
	var arrOut: Array[int] = []
	if nodWalker != null:
		arrOut.append(int(Rides.Mode.FOOT))
	return arrOut


func is_out(_intWhich: int) -> bool:
	return bolPlaced


func own_rids() -> Array[RID]:
	var arrOut: Array[RID] = []
	if nodWalker != null:
		arrOut.append(nodWalker.get_rid())
	return arrOut


func velocity() -> Vector3:
	return nodWalker.velocity if nodWalker != null else Vector3.ZERO


func half() -> Vector2:
	return Rides.half_of(Rides.Mode.FOOT)


func bumper() -> Vector2:
	return Rides.bumper_of(Rides.Mode.FOOT)


func shapes() -> Array[Array]:
	return Rides.shapes_of(Rides.Mode.FOOT, 0.0)


func weight() -> float:
	return Rides.weight_of(Rides.Mode.FOOT)


func stand_on(nodOn: Node3D) -> void:
	nodDeck = nodOn as BlimpDeck


## The view goes round with what carries you (BlimpDeck), radians.
func turn_view(fltTurn: float) -> void:
	fltCamYaw = wrapf(fltCamYaw + fltTurn, -PI, PI)


## The world moved the camera to world x, z.
func on_teleport(fltX: float, fltZ: float) -> void:
	bolHasSafe = false
	if nodWalker != null and bolPlaying and not bolRiding:
		place_at(fltX, fltZ, NAN, true, NAN, true)


## On top of a massive blimp, or right over it.
func is_on_blimp() -> bool:
	return nodDeck != null and nodDeck.is_aboard(nodWalker.global_position)


func _on_origin_shifted(vc3Offset: Vector3) -> void:
	if nodWalker == null:
		return
	# Until the next frame Godot still gives the body's interpolated position from before the shift. Following that would carry the camera back out,
	# and set off shift after shift.
	bolShifted = true
	nodWalker.shift(vc3Offset)
	nodWalker.global_position -= vc3Offset
	nodWalker.reset_physics_interpolation()


# ---------------------------------------------------------------- each physics tick

func _physics_process(fltDelta: float) -> void:
	if not bolPlaying or bolRiding:
		return
	if bolWaiting:
		_try_place(fltDelta)
		return
	var vc3At: Vector3 = nodWalker.global_position
	var fltX: float = nodOrigin.world_x(vc3At.x)
	var fltZ: float = nodOrigin.world_z(vc3At.z)
	if not _hold_for_ground(is_on_blimp() or _ground_ready(fltX, fltZ)):
		_drive()
		_watch(fltDelta, vc3At, fltX, fltZ)


## Passes the keys and pad on.
func _drive() -> void:
	var fltAhead: float = 0.0
	var fltAside: float = 0.0
	nodWalker.bolRun = false
	nodWalker.bolJump = false
	if bolInputEnabled:
		fltAhead = Input.get_axis("move_back", "move_forward")
		fltAside = Input.get_axis("move_left", "move_right")
		nodWalker.bolRun = Input.is_action_pressed("move_fast")
		nodWalker.bolJump = Input.is_action_pressed("move_jump")
	nodWalker.vc3Move = (Basis(Vector3.UP, fltCamYaw) * Vector3(fltAside, 0.0, -fltAhead)).limit_length(1.0)


## True if the city at world x, z is built and solid.
func _ground_ready(fltX: float, fltZ: float) -> bool:
	var nodChunk: CityChunk = _chunk(objLayout.cell_at(fltX, fltZ))
	return nodChunk != null and nodChunk.has_collision()


func _chunk(vc2iCell: Vector2i) -> CityChunk:
	return nodStreamer.dicChunks[vc2iCell] if nodStreamer.dicChunks.has(vc2iCell) else null


## Stops you, keeping your speed, while there is nothing solid below you yet. True if held.
func _hold_for_ground(bolReady: bool) -> bool:
	if bolReady != bolHeld: # Nothing has changed.
		return bolHeld
	bolHeld = not bolReady
	if bolHeld:
		vc3HeldVelocity = nodWalker.velocity
		_set_live(false)
		return true
	_set_live(true)
	nodWalker.velocity = vc3HeldVelocity
	return false


## Falling out of the world; and the last safe spot.
func _watch(fltDelta: float, vc3At: Vector3, fltX: float, fltZ: float) -> void:
	var bolGrounded: bool = nodWalker.is_on_floor() or nodWalker.bolSwimming or nodWalker.bolClimbing
	fltFalling = fltFalling + fltDelta if not bolGrounded and _is_under_the_world(vc3At, fltX, fltZ) else 0.0
	if fltFalling > FLT_FALL_MAX:
		fltFalling = 0.0
		_respawn("You fell out of the city, back on the road")
		return
	fltSafeWait -= fltDelta
	if bolGrounded and fltSafeWait <= 0.0 and not is_on_blimp() and is_nan(_water_under(vc3At)) and not nodWalker.bolSwimming and not nodWalker.bolClimbing:
		fltSafeWait = 0.5
		bolHasSafe = true
		fltSafeX = fltX
		fltSafeY = vc3At.y + 1.0
		fltSafeZ = fltZ


## True below the ground or the water's surface with nothing solid underneath. (In the drains and the subway there is always a floor.)
func _is_under_the_world(vc3At: Vector3, fltX: float, fltZ: float) -> bool:
	var fltWater: float = CityGen.water_height(fltX, fltZ)
	var fltTop: float = CityGen.ground_height(fltX, fltZ) if is_nan(fltWater) else fltWater
	return vc3At.y < fltTop - FLT_UNDERGROUND and _floor(vc3At, vc3At.y - FLT_NOTHING_BELOW) == null


func _respawn(strWhy: String) -> void:
	say(strWhy)
	var vc3At: Vector3 = nodWalker.global_position
	place_at(nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z), NAN, true, vc3At.y + 1.0)


## The water's height at a scene position, or NAN: none, or far overhead (the subway).
func _water_under(vc3At: Vector3) -> float:
	var fltWater: float = CityGen.water_height(nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z))
	return NAN if is_nan(fltWater) or vc3At.y < fltWater - 8.0 else fltWater


## The same, or if the spot is below the banks with no water at it, that of the water close by: right against a quay's wall the exact line of the water
## can be a little way off.
func _water_near(vc3At: Vector3) -> float:
	var fltWater: float = _water_under(vc3At)
	if not is_nan(fltWater) or vc3At.y > objLayout.objRegion.resPreset.fltWaterLevel + 0.4:
		return fltWater
	for intI: int in range(8):
		var vc2Off: Vector2 = Vector2.from_angle(TAU * float(intI) / 8.0) * FLT_WATER_EDGE
		fltWater = _water_under(vc3At + Vector3(vc2Off.x, 0.0, vc2Off.y))
		if not is_nan(fltWater):
			return fltWater
	return NAN


func in_water() -> bool:
	return nodWalker != null and nodWalker.bolSwimming


# ---------------------------------------------------------------- being put somewhere

func _try_place(fltDelta: float) -> void:
	fltWaited += fltDelta
	if fltWaited > FLT_WAIT_MAX:
		say("The city there isn't ready", 5.0)
		stop_playing()
		return
	if not _ground_ready(fltPlaceX, fltPlaceZ):
		intSettle = 0
		return
	if bolPlaceRoad:
		_find_road()
		return # The road may be in the next district: that has to be ready too.
	# A few ticks for the physics server to take in the collision.
	intSettle += 1
	if intSettle < 4:
		return
	var fltGround: float = CityGen.ground_height(fltPlaceX, fltPlaceZ)
	var fltFrom: float = fltGround + 4.0 if is_nan(fltPlaceY) else fltPlaceY
	var fltTo: float = fltGround - 6.0 if is_nan(fltPlaceY) else fltPlaceY - 60.0
	var vc3Spot: Vector3 = Vector3(nodOrigin.scene_x(fltPlaceX), fltFrom, nodOrigin.scene_z(fltPlaceZ))
	var varFloor: Variant = _floor(vc3Spot, fltTo)
	if varFloor == null:
		if not is_nan(fltPlaceY):
			# No floor down there after all: the street instead.
			fltPlaceY = NAN
			bolPlaceRoad = true
			return
		varFloor = Vector3(vc3Spot.x, maxf(fltGround, 0.0), vc3Spot.z)
	bolWaiting = false
	_put(varFloor, fltPlaceHeading)
	_set_live(true)
	_set_view(fltPlaceHeading)


## A highway below, else open water, else the nearest road, for where you are to be put.
func _find_road() -> void:
	bolPlaceRoad = false
	var arrDeck: Array[float] = _highway_below(fltPlaceX, fltPlaceZ, fltPlaceOver)
	var fltOver: float = fltPlaceOver
	bolPlaceWater = bolPlaceWater and not is_nan(CityGen.water_height(fltPlaceX, fltPlaceZ))
	if not bolPlaceWater:
		fltPlaceOver = NAN # Once only: if there is no floor there after all, the street.
	if not arrDeck.is_empty():
		fltPlaceX = arrDeck[0]
		fltPlaceZ = arrDeck[1]
		fltPlaceY = arrDeck[2] + 2.0
		fltPlaceHeading = arrDeck[3]
		intSettle = 0
		return
	if bolPlaceWater:
		bolPlaceRoad = true
		intSettle += 1
		if intSettle < 4:
			return # The physics server needs a few ticks to take in the piers and bridges.
		bolPlaceWater = false
		intSettle = 0
		if _open_water(fltPlaceX, fltPlaceZ, fltOver):
			_place_in_water()
		return
	var arrRoad: Array[float] = _nearest_road(fltPlaceX, fltPlaceZ)
	if not arrRoad.is_empty():
		fltPlaceX = arrRoad[0]
		fltPlaceZ = arrRoad[1]
		fltPlaceHeading = arrRoad[2]
	elif bolHasSafe and _ground_ready(fltSafeX, fltSafeZ):
		# Only if it is near: a district far from the camera is never built, so waiting for it would hold the camera here until the wait runs out.
		# Once only, like the highway.
		bolHasSafe = false
		fltPlaceX = fltSafeX
		fltPlaceY = fltSafeY
		fltPlaceZ = fltSafeZ
	elif _open_water(fltPlaceX, fltPlaceZ, NAN):
		_place_in_water() # Far out: no road to go back to, so swim.
		say("No road near here")
	intSettle = 0


## True if world x, z is water with nothing solid over it (up to height fltOver, or NAN: high up).
func _open_water(fltX: float, fltZ: float, fltOver: float) -> bool:
	var fltWater: float = CityGen.water_height(fltX, fltZ)
	if is_nan(fltWater):
		return false
	var vc3Low: Vector3 = Vector3(nodOrigin.scene_x(fltX), fltWater - 0.5, nodOrigin.scene_z(fltZ))
	var fltTop: float = fltWater + 300.0 if is_nan(fltOver) else maxf(fltOver, fltWater + 1.0)
	return _ray(Vector3(vc3Low.x, fltTop, vc3Low.z), vc3Low).is_empty()


## Into the water at the spot, swimming: hanging down, or on the bed if it is shallow.
func _place_in_water() -> void:
	bolPlaceRoad = false
	bolWaiting = false
	var vc3Surface: Vector3 = Vector3(nodOrigin.scene_x(fltPlaceX), CityGen.water_height(fltPlaceX, fltPlaceZ), nodOrigin.scene_z(fltPlaceZ))
	var varBed: Variant = _floor(vc3Surface, vc3Surface.y - nodWalker.fltSwimDepth)
	_put(varBed if varBed != null else vc3Surface + Vector3.DOWN * nodWalker.fltSwimDepth, fltPlaceHeading)
	_set_live(true)
	_set_view(fltPlaceHeading)


## Where the first solid thing below vc3From is (down to height fltTo), or null.
func _floor(vc3From: Vector3, fltTo: float) -> Variant:
	var dicHit: Dictionary = _ray(vc3From, Vector3(vc3From.x, fltTo, vc3From.z))
	return dicHit["position"] if not dicHit.is_empty() else null


## A ray through the city that ignores you.
func _ray(vc3From: Vector3, vc3To: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, vc3To, 1 | BlimpDeck.INT_LAYER, own_rids()))


## The highway road (or the top of a giant wall) under world x, z and below height fltY (NAN: none wanted), if its district is built:
## [world x, world z, surface height, heading] in a lane there; empty if there is none.
func _highway_below(fltX: float, fltZ: float, fltY: float) -> Array[float]:
	var nodChunk: CityChunk = _chunk(objLayout.cell_at(fltX, fltZ))
	if nodChunk == null or is_nan(fltY):
		return []
	var objData: CityCellData = nodChunk.objData
	var vc2At: Vector2 = Vector2(fltX - objData.fltOriginX, fltZ - objData.fltOriginZ)
	var arrOut: Array[float] = CityHighways.road_below(objData, vc2At, fltY)
	if arrOut.is_empty():
		arrOut = CityWallGates.top_below(objLayout.objWalls, objData, vc2At, fltY)
	if not arrOut.is_empty():
		arrOut[0] += objData.fltOriginX
		arrOut[1] += objData.fltOriginZ
	return arrOut


## The nearest spot on a road to world x, z, in the lane you would drive in, from the districts round it: [world x, world z, heading]; empty if there is
## none.
func _nearest_road(fltX: float, fltZ: float) -> Array[float]:
	var arrOut: Array[float] = []
	var fltBest: float = INF
	var vc2iHere: Vector2i = objLayout.cell_at(fltX, fltZ)
	for intDz: int in range(-1, 2):
		for intDx: int in range(-1, 2):
			var nodChunk: CityChunk = _chunk(vc2iHere + Vector2i(intDx, intDz))
			if nodChunk == null:
				continue
			var objData: CityCellData = nodChunk.objData
			var vc2At: Vector2 = Vector2(fltX - objData.fltOriginX, fltZ - objData.fltOriginZ)
			for objRoad: CityCellData.Road in objData.arrRoads + objData.arrVillageRoads:
				var fltLength: float = objRoad.length()
				if objRoad.intDeck != CityCellData.Deck.GROUND or objRoad.intClass == CityCellData.RoadClass.ALLEY or fltLength < 8.0:
					continue
				var vc2Way: Vector2 = objRoad.direction()
				var fltAlong: float = clampf((vc2At - objRoad.vc2A).dot(vc2Way), 4.0, fltLength - 4.0)
				# The right-hand side of the road going A to B (x east, z south), or the left.
				var vc2Lane: Vector2 = Vector2(-vc2Way.y, vc2Way.x) * objRoad.fltWidth * (-0.25 if objData.bolDriveOnLeft else 0.25)
				if objRoad.bolOneWay:
					vc2Lane = Vector2.ZERO
				var vc2Spot: Vector2 = objRoad.vc2A + vc2Way * fltAlong + vc2Lane
				var fltFar: float = vc2Spot.distance_squared_to(vc2At)
				if fltFar < fltBest:
					fltBest = fltFar
					arrOut = [objData.fltOriginX + vc2Spot.x, objData.fltOriginZ + vc2Spot.y, atan2(-vc2Way.x, -vc2Way.y)]
	return arrOut


# ---------------------------------------------------------------- manholes

## E: through the manhole you stand at.
func use() -> void:
	if not bolPlaying or bolWaiting or bolHeld or bolRiding or nodWalker.bolClimbing:
		return
	var pckWay: PackedVector3Array = manhole_way()
	if pckWay.is_empty():
		return
	if not _fits(pckWay[1]):
		say("Something is in the way at the other end")
		return
	nodWalker.climb_way(pckWay)


## The way through the manhole you stand at, or empty (CityManholes).
func manhole_way() -> PackedVector3Array:
	if nodWalker.bolClimbing or nodWalker.bolSwimming:
		return PackedVector3Array()
	var vc3Feet: Vector3 = nodWalker.global_position
	return CityManholes.way_from(vc3Feet, nodStreamer, nodOrigin, objLayout.cell_at(nodOrigin.world_x(vc3Feet.x), nodOrigin.world_z(vc3Feet.z)))


## True if a person fits standing at vc3Feet.
func _fits(vc3Feet: Vector3) -> bool:
	var resCapsule: CapsuleShape3D = CapsuleShape3D.new()
	resCapsule.radius = nodWalker.fltRadius
	resCapsule.height = nodWalker.fltHeight
	var prmRoom: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	prmRoom.shape = resCapsule
	prmRoom.collision_mask = 1 | CarLook.INT_LAYER | BlimpDeck.INT_LAYER
	prmRoom.exclude = own_rids()
	# A little off the floor, so a slope or kerb isn't in the way.
	prmRoom.transform = Transform3D(Basis.IDENTITY, vc3Feet + Vector3.UP * (nodWalker.fltHeight * 0.5 + 0.2))
	return get_world_3d().direct_space_state.intersect_shape(prmRoom, 1).is_empty()


## Backspace: back on the nearest road, if stuck.
func back_to_road() -> void:
	if bolPlaying and not bolWaiting and not bolRiding:
		_respawn("Back on the road")


# ---------------------------------------------------------------- the subway

## On to the nearest train, or off it.
func toggle_ride() -> void:
	if bolRiding:
		nodTrains.toggle_ride() # _process sees the ride has ended.
		return
	if bolWaiting or bolHeld:
		return
	nodTrains.toggle_ride()
	if not nodTrains.riding():
		return
	bolRiding = true
	_set_live(false)
	nodWalker.visible = false
	_solid(false)
	nodCamera.set_process_unhandled_input(true) # Looking round is the fly camera's own.


func _end_ride() -> void:
	bolRiding = false
	nodCamera.bolFrozen = true
	nodCamera.set_process_unhandled_input(false)
	var vc3Cam: Vector3 = nodCamera.global_position
	_set_view(nodCamera.fltYaw)
	place_at(nodOrigin.world_x(vc3Cam.x), nodOrigin.world_z(vc3Cam.z), vc3Cam.y, false)


# ---------------------------------------------------------------- looking and prompts

func _unhandled_input(evInput: InputEvent) -> void:
	if not bolPlaying or bolRiding or not bolInputEnabled:
		return
	if evInput is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var vc2Moved: Vector2 = (evInput as InputEventMouseMotion).relative * FLT_MOUSE_TURN * GameSettings.fltMouseSensitivity
		_look(-vc2Moved.x, -vc2Moved.y)
	elif evInput is InputEventMouseButton and evInput.is_pressed() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		capture_mouse()
	elif evInput.is_action_pressed("move_use"):
		use()
	elif evInput.is_action_pressed("city_unstick") and GameSettings.bolDebug:
		back_to_road()


## Turns the view, radians. DrowPlayer does it.
func _look(_fltYaw: float, _fltPitch: float) -> void:
	pass


func _set_view(fltHeading: float) -> void:
	fltCamYaw = fltHeading
	fltCamPitch = 0.0


func _process(fltDelta: float) -> void:
	if bolRiding and not nodTrains.riding():
		_end_ride()
	if bolPlaying and not bolRiding and not bolWaiting and not bolShifted:
		_follow(fltDelta)
	bolShifted = false
	_update_ui(fltDelta)


## Puts the camera where you see from. DrowPlayer does it.
func _follow(_fltDelta: float) -> void:
	pass


func _update_ui(fltDelta: float) -> void:
	fltMessage = maxf(fltMessage - fltDelta, 0.0)
	fltUiWait -= fltDelta
	if nodPrompt == null or fltUiWait > 0.0:
		return
	fltUiWait = 0.1
	nodPrompt.text = _prompt()


func _prompt() -> String:
	if fltMessage > 0.0:
		return strMessage
	if not bolPlaying:
		return ""
	if bolRiding:
		return nodTrains.ride_text()
	if bolWaiting or bolHeld:
		return "Building the city here..."
	if nodWalker.bolClimbing:
		return ""
	if nodWalker.bolSwimming and nodWalker.bolBankTooHigh:
		return "Too high to climb: find steps, a boat ramp, a beach or a pier"
	if nodTrains.can_board():
		return "%s: board the train" % GameSettings.prompt_text("drow_ride")
	var pckWay: PackedVector3Array = manhole_way()
	if not pckWay.is_empty():
		return "%s: climb %s" % [GameSettings.prompt_text("move_use"), "down into the storm drain" if CityManholes.goes_down(pckWay) else "up to the street"]
	return ""
