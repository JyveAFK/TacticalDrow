class_name DrowControls
extends RefCounted
## The shooter's own keys and buttons, beside BubbleCity's (CityControls). Call ensure() after GameSettings.setup().
##   Left mouse / right trigger  fire        Right mouse / left trigger  aim        R / X on the pad  reload
##   T                           board or leave a subway train (R in BubbleCity)
##   C / B on the pad            crouch, until pressed again or you run      Ctrl   crouch while held
##   1, 2, 3 / D-pad left, right, up   the team: follow, stick close, attack; again: cover (by twos), hold where I look, fall back
##   Q / left shoulder           dreamwalk: into a team mate, and home again        4, 5, 6   into this one
##   H / D-pad down              call the gunship, or send it off again
##   The gunship's own keys are in HelicopterController (P seat, G door, L land, V view, and flying it)
##   F4                          show where bots can walk

static func ensure() -> void:
	CityControls.ensure()
	HelicopterController.ensure_actions()
	# The triggers drive the courier's vehicles; here they shoot. Each time: "Reset controls" in the options brings them back.
	for strAction: String in ["move_forward", "move_back"]:
		for evOld: InputEvent in InputMap.action_get_events(strAction):
			if evOld is InputEventJoypadMotion and (evOld as InputEventJoypadMotion).axis >= JOY_AXIS_TRIGGER_LEFT:
				InputMap.action_erase_event(strAction, evOld)
	if InputMap.has_action("drow_fire"):
		return
	_add("drow_fire", MOUSE_BUTTON_LEFT, JOY_AXIS_TRIGGER_RIGHT)
	_add("drow_aim", MOUSE_BUTTON_RIGHT, JOY_AXIS_TRIGGER_LEFT)
	_add_keys("drow_reload", KEY_R, JOY_BUTTON_X)
	_add_keys("drow_ride", KEY_T)
	_add_keys("drow_nav", KEY_F4)
	_add_keys("drow_crouch", KEY_C, JOY_BUTTON_B)
	_add_keys("drow_duck", KEY_CTRL)
	_add_keys("drow_follow", KEY_1, JOY_BUTTON_DPAD_LEFT)
	_add_keys("drow_close", KEY_2, JOY_BUTTON_DPAD_RIGHT)
	_add_keys("drow_attack", KEY_3, JOY_BUTTON_DPAD_UP)
	_add_keys("drow_dream", KEY_Q, JOY_BUTTON_LEFT_SHOULDER)
	_add_keys("drow_mate_1", KEY_4)
	_add_keys("drow_mate_2", KEY_5)
	_add_keys("drow_mate_3", KEY_6)
	_add_keys("drow_call", KEY_H, JOY_BUTTON_DPAD_DOWN)


static func _add_keys(strAction: String, intKey: Key, intButton: JoyButton = JOY_BUTTON_INVALID) -> void:
	InputMap.add_action(strAction)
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
