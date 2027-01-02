class_name DrowControls
extends RefCounted
## The shooter's own keys and buttons, beside BubbleCity's (CityControls). Call ensure() after GameSettings.setup().
##   Left mouse / right trigger  fire        Right mouse / left trigger  aim        R / X on the pad  reload
##   T                           board or leave a subway train (R in BubbleCity)
##   C / B on the pad            crouch, until pressed again or you run      Ctrl   crouch while held
##   1, 2, 4 / D-pad left, up, down   weapons, the team's orders, grenades. Each is a dial (KeyDial): tap, press and hold, or hold and scroll (the pad's shoulders). 3, D-pad right: a dial too, with your spells (Spells); in a team mate what their class can do (ClassAbilities)
##   Tab / right stick pressed   what is on those keys, and the sliders for how you move (KeysScreen)
##   Q / left shoulder           dreamwalk: a dial too: a tap goes into a team mate, or home again; hold and scroll for which
##   N                           how you see, in turn: your eyes, night sight, heat goggles once you have them, electronics in who senses those (NightSight)
##   H / left stick pressed            call the gunship, or send it off again
##   The gunship's own keys are in HelicopterController (P seat, G door, L land, V view, and flying it)
##   F4                          show where bots can walk
##   F2                          save the last half minute for finding lag (LagRecorder makes this one)

static func ensure() -> void:
	CityControls.ensure()
	HelicopterController.ensure_actions()
	# The triggers drive vehicles in the city's own keys; here they shoot. Each time: "Reset controls" in the options brings them back.
	for strAction: String in ["move_forward", "move_back"]:
		for evOld: InputEvent in InputMap.action_get_events(strAction):
			if evOld is InputEventJoypadMotion and (evOld as InputEventJoypadMotion).axis >= JOY_AXIS_TRIGGER_LEFT:
				InputMap.action_erase_event(strAction, evOld)
	# The pad's button for it is grenades here: it would fly you off.
	for evOld: InputEvent in InputMap.action_get_events("city_play"):
		if evOld is InputEventJoypadButton:
			InputMap.action_erase_event("city_play", evOld)
	if InputMap.has_action("drow_fire"):
		return
	_add("drow_fire", MOUSE_BUTTON_LEFT, JOY_AXIS_TRIGGER_RIGHT)
	_add("drow_aim", MOUSE_BUTTON_RIGHT, JOY_AXIS_TRIGGER_LEFT)
	_add_keys("drow_reload", KEY_R, JOY_BUTTON_X)
	_add_keys("drow_ride", KEY_T)
	_add_keys("drow_nav", KEY_F4)
	_add_keys("drow_crouch", KEY_C, JOY_BUTTON_B)
	_add_keys("drow_duck", KEY_CTRL)
	_add_keys("drow_weapons", KEY_1, JOY_BUTTON_DPAD_LEFT)
	_add_keys("drow_orders", KEY_2, JOY_BUTTON_DPAD_UP)
	_add_keys("drow_ability", KEY_3, JOY_BUTTON_DPAD_RIGHT)
	_add_keys("drow_grenades", KEY_4, JOY_BUTTON_DPAD_DOWN)
	_add_keys("drow_setup", KEY_TAB, JOY_BUTTON_RIGHT_STICK)
	_add_wheel("drow_dial_up", MOUSE_BUTTON_WHEEL_UP, JOY_BUTTON_LEFT_SHOULDER)
	_add_wheel("drow_dial_down", MOUSE_BUTTON_WHEEL_DOWN, JOY_BUTTON_RIGHT_SHOULDER)
	_add_keys("drow_dream", KEY_Q, JOY_BUTTON_LEFT_SHOULDER)
	_add_keys("drow_sight", KEY_N)
	_add_keys("drow_call", KEY_H, JOY_BUTTON_LEFT_STICK)


static func _add_wheel(strAction: String, intWheel: MouseButton, intButton: JoyButton = JOY_BUTTON_INVALID) -> void:
	_add_keys(strAction, KEY_NONE, intButton)
	var evWheel: InputEventMouseButton = InputEventMouseButton.new()
	evWheel.button_index = intWheel
	InputMap.action_add_event(strAction, evWheel)


static func _add_keys(strAction: String, intKey: Key, intButton: JoyButton = JOY_BUTTON_INVALID) -> void:
	InputMap.add_action(strAction)
	if intKey != KEY_NONE:
		var evKey: InputEventKey = InputEventKey.new()
		evKey.physical_keycode = intKey
		InputMap.action_add_event(strAction, evKey)
	if intButton != JOY_BUTTON_INVALID:
		var evPad: InputEventJoypadButton = InputEventJoypadButton.new()
		evPad.button_index = intButton
		InputMap.action_add_event(strAction, evPad)


static func _add(strAction: String, intMouse: MouseButton, intTrigger: JoyAxis) -> void:
	InputMap.add_action(strAction, 0.4)
	var evMouse: InputEventMouseButton = InputEventMouseButton.new()
	evMouse.button_index = intMouse
	InputMap.action_add_event(strAction, evMouse)
	var evPad: InputEventJoypadMotion = InputEventJoypadMotion.new()
	evPad.axis = intTrigger
	evPad.axis_value = 1.0
	InputMap.action_add_event(strAction, evPad)
