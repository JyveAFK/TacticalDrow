class_name DrowControls
extends RefCounted
## The shooter's own keys and buttons, beside BubbleCity's (CityControls). Call ensure() after GameSettings.setup().
##   Left mouse / right trigger  fire        Right mouse / left trigger  aim        R / X on the pad  reload
##   T                           board or leave a subway train (R in BubbleCity)
##   F4                          show where bots can walk

static func ensure() -> void:
	CityControls.ensure()
	# The triggers drive the courier's vehicles; here they shoot. Each time: "Reset controls" in the options brings them back.
	for strAction: String in ["move_forward", "move_back"]:
		for evOld: InputEvent in InputMap.action_get_events(strAction):
			if evOld is InputEventJoypadMotion and (evOld as InputEventJoypadMotion).axis >= JOY_AXIS_TRIGGER_LEFT:
				InputMap.action_erase_event(strAction, evOld)
	if InputMap.has_action("drow_fire"):
		return
	_add("drow_fire", MOUSE_BUTTON_LEFT, JOY_AXIS_TRIGGER_RIGHT)
	_add("drow_aim", MOUSE_BUTTON_RIGHT, JOY_AXIS_TRIGGER_LEFT)
	InputMap.add_action("drow_reload")
	var evKey: InputEventKey = InputEventKey.new()
	evKey.physical_keycode = KEY_R
	InputMap.action_add_event("drow_reload", evKey)
	var evPad: InputEventJoypadButton = InputEventJoypadButton.new()
	evPad.button_index = JOY_BUTTON_X
	InputMap.action_add_event("drow_reload", evPad)
	InputMap.add_action("drow_ride")
	var evRide: InputEventKey = InputEventKey.new()
	evRide.physical_keycode = KEY_T
	InputMap.action_add_event("drow_ride", evRide)
	InputMap.add_action("drow_nav")
	var evNav: InputEventKey = InputEventKey.new()
	evNav.physical_keycode = KEY_F4
	InputMap.action_add_event("drow_nav", evNav)


static func _add(strAction: String, intMouse: MouseButton, intTrigger: JoyAxis) -> void:
	InputMap.add_action(strAction, 0.4)
	var evMouse: InputEventMouseButton = InputEventMouseButton.new()
	evMouse.button_index = intMouse
	InputMap.action_add_event(strAction, evMouse)
	var evPad: InputEventJoypadMotion = InputEventJoypadMotion.new()
	evPad.axis = intTrigger
	evPad.axis_value = 1.0
	InputMap.action_add_event(strAction, evPad)
