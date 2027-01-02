class_name KeyDial
extends Node
## A dial on a key: tap it for the first of its list, press and hold for the second, and scroll while you hold for any other; letting go picks it, aiming
## calls it off. Pressing another dial's key meanwhile goes to that one, and letting go of the first does nothing then. On a pad the left shoulder goes on to the next and the right one back, so the right stick stays free for pointing. While what is picked is about a spot you look at,
## time slows a little. DialView shows it. For another one (spells): make a DialList, add a KeyDial with it, and listen to chosen.

signal chosen(objChoice: DialList.Choice)

const STR_GROUP: StringName = &"key_dials"
## Held for longer than this it is no tap, seconds.
const FLT_HOLD: float = 0.22
## How fast time goes while you point, and how long it takes to get there and back, seconds.
const FLT_SLOW: float = 0.35
const FLT_SLOW_SECONDS: float = 0.12

## The one whose key was pressed last, while it is down: one at a time.
static var nodHeld: KeyDial
## The one that slows time.
static var nodSlows: KeyDial

var objList: DialList
## Whether it can be used now: () -> bool.
var cbReady: Callable
## The menu is up: the key has been held for long enough, or another dial's menu was up when it was pressed.
var bolOpen: bool = false
## It is still on the tap, and goes on to the press and hold by itself once the key has been held for long enough.
var bolTap: bool = false
var intAt: int = 0
var fltHeld: float = 0.0


func setup(objNewList: DialList, cbNewReady: Callable) -> void:
	objList = objNewList
	cbReady = cbNewReady
	process_mode = Node.PROCESS_MODE_ALWAYS # To let go of the key when the game pauses.
	add_to_group(STR_GROUP)


func _exit_tree() -> void:
	call_off()
	if nodSlows == self:
		nodSlows = null
		Engine.time_scale = 1.0


func picked() -> DialList.Choice:
	return objList.on_key()[intAt]


## You are looking for a spot for what is picked.
func is_pointing() -> bool:
	return bolOpen and picked().bolPoints


func call_off() -> void:
	bolOpen = false
	if nodHeld == self:
		nodHeld = null


func _unhandled_input(evInput: InputEvent) -> void:
	if nodHeld == self or get_tree().paused or not evInput.is_action_pressed(objList.strAction) or not cbReady.call():
		return
	if nodHeld != null:
		if evInput.is_action("drow_dial_up") or evInput.is_action("drow_dial_down"): # The pad's shoulder turns the dial that is held.
			return
		bolOpen = nodHeld.bolOpen
		nodHeld.call_off()
	nodHeld = self
	fltHeld = 0.0
	intAt = 0
	bolTap = true
	get_viewport().set_input_as_handled()


## Before anybody else, while the key is down: the wheel and the shoulder mean something else then.
func _input(evInput: InputEvent) -> void:
	if nodHeld != self:
		return
	if evInput.is_action_released(objList.strAction):
		var objChoice: DialList.Choice = picked()
		call_off()
		if not get_tree().paused and cbReady.call():
			chosen.emit(objChoice)
	elif not bolOpen:
		return
	elif evInput.is_action_pressed("drow_aim"):
		call_off()
	elif evInput.is_action_pressed("drow_dial_up"):
		_turn(1)
	elif evInput.is_action_pressed("drow_dial_down"):
		_turn(-1)
	elif not (evInput.is_action("drow_dial_up") or evInput.is_action("drow_dial_down")):
		return
	get_viewport().set_input_as_handled()


func _turn(intBy: int) -> void:
	bolTap = false
	intAt = posmod(intAt + intBy, objList.on_key().size())


func _process(fltDelta: float) -> void:
	var fltReal: float = fltDelta / maxf(Engine.time_scale, 0.01)
	if nodHeld == self:
		if get_tree().paused or not cbReady.call() or not Input.is_action_pressed(objList.strAction):
			call_off()
		fltHeld += fltReal
		if nodHeld == self and bolTap and fltHeld >= FLT_HOLD:
			bolTap = false
			bolOpen = true
			intAt = mini(1, objList.on_key().size() - 1)
	_slow(fltReal)


func _slow(fltReal: float) -> void:
	var fltWant: float = FLT_SLOW if is_pointing() and DialList.bolSlow else 1.0
	if fltWant < 1.0:
		nodSlows = self
	if nodSlows != self:
		return
	Engine.time_scale = 1.0 if get_tree().paused else move_toward(Engine.time_scale, fltWant, fltReal * (1.0 - FLT_SLOW) / FLT_SLOW_SECONDS)
	if fltWant >= 1.0 and Engine.time_scale >= 1.0:
		nodSlows = null
