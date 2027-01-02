class_name GasCloud
extends WebGasField
## A box of the building that smoke or tear gas can fill: WebSDFCloud's WebGasField (addons/web_gas), which spreads round walls and through doors. It goes to
## wherever a grenade is about to land and looks where the walls are there while that is still in the air. Two of each kind, made by Grenades.
##
## Different from the addon: finding the walls never takes more than a small part of a frame, because you are playing meanwhile; it moves with the floating
## origin; seen_through() is quick enough to be asked by everybody all the time; and there is wind: the gunship's blades blow it away at once, and in front of a
## big fan (TowerFan) it spreads down the wind and hardly against it, and doesn't last as long.

## The box, metres: room to spread to all sides, and some way down a stairwell.
const VC3_BOX: Vector3 = Vector3(32.0, 8.0, 32.0)
const FLT_UNDER: float = 3.0
## Half a metre: the Tower's walls are 0.25 m, and no thinner than half a cell is right.
const FLT_CELL: float = 0.5
## A landing spot this near to the edge of the box is no good, metres.
const FLT_EDGE: float = 8.0
## In a fan's wind: how hard it is to spread with it, across it and against it (no less than 0.8, or it would be drawn cut off), how far down the wind the box
## is put, metres, and how many times as fast it is over.
const FLT_WITH_WIND: float = 0.8
const FLT_ACROSS_WIND: float = 1.25
const FLT_AGAINST_WIND: float = 1.9
const FLT_DOWN_WIND: float = 5.0
const FLT_FAN_HURRY: float = 2.0
## Under the gunship's blades it is over this many times as fast.
const FLT_WASH_HURRY: float = 9.0
const FLT_WIND_EVERY: float = 0.1

## How many grenades are on their way to it.
var intAwaited: int = 0
var nodGrenades: Grenades
var _intFinding: int = -1
var _fltWindWait: float = 0.0
## By release: how many times as fast it is over.
var _dicHurry: Dictionary[int, float] = {}


func set_up(enmGas: GasType, fltSight: float, nodNewSun: DirectionalLight3D) -> void:
	vc3Size = VC3_BOX
	fltCellSize = FLT_CELL
	intType = enmGas
	fltVisibility = fltSight
	nodSun = nodNewSun
	fltSpreadSeconds = 2.2
	fltClearSeconds = 4.0
	fltPuffSize = 1.5
	fltPuffHeight = 0.7
	fltNightBrightness = 0.5
	fltBudgetMsec = 1.5
	intMaxSteps = 72


## The disease cloud's colours, and it hides less. Before it enters the tree.
func be_disease() -> void:
	intType = GasType.CUSTOM
	fltVisibility = MagicSettings.shared().fltDiseaseSight
	colLit = Color(0.55, 0.72, 0.22)
	colMid = Color(0.34, 0.5, 0.14)
	colShade = Color(0.2, 0.32, 0.1)
	colLine = Color(0.08, 0.15, 0.04)


func _build_mesh() -> void:
	super()
	_resMaterial.render_priority = Material.RENDER_PRIORITY_MAX - 1 # What a sense shows is drawn over it (Senses).


## Heat goggles see through it: not drawn, but it is there as before (NightSight).
func see_through(bolThrough: bool) -> void:
	_nodMesh.layers = 0 if bolThrough else 1


func _exit_tree() -> void:
	_intScanId += 1
	_wait_for_finding()
	super()


func _wait_for_finding() -> void:
	if _intFinding >= 0:
		WorkerThreadPool.wait_for_task_completion(_intFinding)
		_intFinding = -1


## Whether a grenade landing here can use it as it is.
func covers(vc3At: Vector3) -> bool:
	var vc3In: Vector3 = vc3At - get_origin()
	return vc3In.x > FLT_EDGE and vc3In.z > FLT_EDGE and vc3In.x < VC3_BOX.x - FLT_EDGE and vc3In.z < VC3_BOX.z - FLT_EDGE and vc3In.y > 1.0 and vc3In.y < VC3_BOX.y - 2.0


func is_idle() -> bool:
	return intAwaited == 0 and _objReleaseArray.is_empty()


## To where one is about to land.
func go_round(vc3At: Vector3) -> void:
	global_position = vc3At - Vector3.UP * FLT_UNDER + TowerFan.wind_at(self, vc3At) * FLT_DOWN_WIND
	rescan()


## Looks now and then how the wind is where each lot came out.
func _physics_process(fltDelta: float) -> void:
	_fltWindWait -= fltDelta
	if _fltWindWait > 0.0:
		return
	_fltWindWait = FLT_WIND_EVERY
	_dicHurry.clear()
	for objRelease: Release in _objReleaseArray:
		var vc3At: Vector3 = get_origin() + objRelease.vc3Source
		var fltWash: float = nodGrenades.wash_at(vc3At)
		if fltWash > Grenades.FLT_CALM:
			stop_release(objRelease.intId)
			_dicHurry[objRelease.intId] = lerpf(1.0, FLT_WASH_HURRY, fltWash)
		elif TowerFan.wind_at(self, vc3At) != Vector3.ZERO:
			_dicHurry[objRelease.intId] = FLT_FAN_HURRY


func _process(fltDelta: float) -> void:
	for objRelease: Release in _objReleaseArray:
		if objRelease.bolSpreadDone:
			objRelease.fltAge += minf(fltDelta, 0.05) * (float(_dicHurry.get(objRelease.intId, 1.0)) - 1.0)
	super(fltDelta)


## The next lot spreads by the wind there is where it came out. One is worked out at a time, and only before it starts is this changed.
func _run_jobs() -> void:
	if _objJob == null:
		for objRelease: Release in _objReleaseArray:
			if objRelease.intStage != Stage.DONE:
				_weigh_steps(TowerFan.wind_at(self, get_origin() + objRelease.vc3Source))
				break
	super()


func _weigh_steps(vc3Wind: Vector3) -> void:
	for intI: int in range(_vc3iStepArray.size()):
		var vc3Step: Vector3 = Vector3(_vc3iStepArray[intI])
		var fltCost: float = Vector3(vc3Step.x, vc3Step.y * (fltRiseCost if vc3Step.y > 0.0 else 0.8), vc3Step.z).length() * fltCellSize
		if vc3Wind != Vector3.ZERO:
			var fltWith: float = vc3Step.normalized().dot(vc3Wind)
			fltCost *= lerpf(FLT_ACROSS_WIND, FLT_WITH_WIND if fltWith > 0.0 else FLT_AGAINST_WIND, absf(fltWith))
		_fltStepArray[intI] = fltCost


func shift(vc3Offset: Vector3) -> void:
	position -= vc3Offset
	_nodMesh.global_position -= vc3Offset


## As the addon's, in smaller bites, and the long sums on another thread.
func rescan() -> void:
	bolReady = false
	_intScanId += 1
	var intScan: int = _intScanId
	clear_all()
	_stop_job()
	_wait_for_finding()
	vc3iCells = Vector3i((vc3Size / fltCellSize).ceil())
	_intSolidArray = PackedByteArray()
	_intSolidArray.resize(vc3iCells.x * vc3iCells.y * vc3iCells.z)
	const INT_BLOCK: int = 4
	var vc3iBlocks: Vector3i = Vector3i((Vector3(vc3iCells) / float(INT_BLOCK)).ceil())
	await get_tree().physics_frame
	if intScan != _intScanId:
		return
	var intFrom: int = Time.get_ticks_usec()
	for intI: int in range(vc3iBlocks.x * vc3iBlocks.y * vc3iBlocks.z):
		@warning_ignore("integer_division") # Which row and layer the block is in.
		_scan_box(Vector3i(intI % vc3iBlocks.x, (intI / vc3iBlocks.x) % vc3iBlocks.y, intI / (vc3iBlocks.x * vc3iBlocks.y)) * INT_BLOCK, INT_BLOCK)
		if Time.get_ticks_usec() - intFrom > fltBudgetMsec * 1000.0:
			await get_tree().physics_frame
			if intScan != _intScanId:
				return
			intFrom = Time.get_ticks_usec()
	_intFinding = WorkerThreadPool.add_task(_find_free_cells, false, "GasCloud walls")
	while not WorkerThreadPool.is_task_completed(_intFinding):
		await get_tree().process_frame
		if intScan != _intScanId:
			return
	_wait_for_finding()
	if _resTextureArray.is_empty(): # The first time, behind the cover. Later on each release wipes what the last one wrote.
		_make_textures()
		await _warm_up()
		if intScan != _intScanId:
			return
	bolReady = true
	field_ready.emit()


## How much of what is at vc3To comes through to vc3From: 1 all, 0 nothing. As get_visibility(), but it only looks where there can be gas.
func seen_through(vc3From: Vector3, vc3To: Vector3) -> float:
	if _objReleaseArray.is_empty():
		return 1.0
	var fltLong: float = vc3From.distance_to(vc3To)
	var vc3Way: Vector3 = vc3From.direction_to(vc3To)
	var fltIn: float = INF
	var fltOut: float = -INF
	for objRelease: Release in _objReleaseArray:
		if not objRelease.bolSpreadDone or objRelease.fltBroken >= 0.6:
			continue
		var vc3Off: Vector3 = get_origin() + objRelease.vc3Source - vc3From
		var fltAlong: float = vc3Off.dot(vc3Way)
		var fltReach: float = objRelease.fltSpread * 1.25 + fltPuffHeight # Going down counts for less than it is.
		var fltHalf: float = fltReach * fltReach - (vc3Off.length_squared() - fltAlong * fltAlong)
		if fltHalf > 0.0:
			fltIn = minf(fltIn, fltAlong - sqrt(fltHalf))
			fltOut = maxf(fltOut, fltAlong + sqrt(fltHalf))
	fltIn = maxf(fltIn, 0.0)
	fltOut = minf(fltOut, fltLong)
	if fltIn >= fltOut:
		return 1.0
	var intSteps: int = ceili((fltOut - fltIn) / fltCellSize)
	var fltStep: float = (fltOut - fltIn) / float(intSteps)
	var fltThick: float = 0.0
	for intI: int in range(intSteps):
		if is_in_gas(vc3From + vc3Way * (fltIn + (float(intI) + 0.5) * fltStep)):
			fltThick += fltStep
			if fltThick > fltVisibility * 3.0:
				return 0.0
	return exp(-fltThick / fltVisibility * 1.4)
