class_name KeysScreen
extends Control
## Tab: what is on your action keys. Each dial (DialList) is a block: which choice is the tap, which the press and hold, and in which order scrolling
## brings the rest. The game is paused behind it. An inventory can become a second page here later.

signal closed

## The heading, the switch and the buttons, with their margins.
const FLT_REST: float = 300.0

var nodLists: VBoxContainer
var nodSlow: CheckBox
var nodClose: Button
var nodScroll: ScrollContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Ui.theme()
	var nodShade: ColorRect = ColorRect.new()
	nodShade.color = Color(0.02, 0.0, 0.05, 0.5)
	add_child(nodShade)
	nodShade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var nodCard: PanelContainer = Ui.card(self, 0.92)
	nodCard.custom_minimum_size = Vector2(980, 0)
	var nodColumn: VBoxContainer = nodCard.get_child(0) as VBoxContainer
	nodColumn.add_child(Ui.title("Action keys", 36))
	nodColumn.add_child(Ui.soft("Tap a key for the first on its list. Press and hold for the second. Keep holding and scroll for the others, in this order."))
	nodLists = VBoxContainer.new()
	nodLists.add_theme_constant_override("separation", 12)
	nodLists.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodScroll = ScrollContainer.new()
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nodScroll.follow_focus = true
	nodScroll.add_child(nodLists)
	nodColumn.add_child(nodScroll)
	nodSlow = Ui.check("Slow time a little while I point at a spot", DialList.bolSlow, func(bolOn: bool) -> void:
		DialList.bolSlow = bolOn
		DialList.save_all())
	nodColumn.add_child(nodSlow)
	var nodButtons: HBoxContainer = HBoxContainer.new()
	nodButtons.add_theme_constant_override("separation", 12)
	nodColumn.add_child(nodButtons)
	nodButtons.add_child(Ui.side_button("As it came", _reset))
	nodClose = Ui.side_button("Done", func() -> void: closed.emit())
	nodButtons.add_child(nodClose)
	hide()


func open() -> void:
	nodSlow.set_pressed_no_signal(DialList.bolSlow)
	_fill()
	show()
	nodScroll.scroll_vertical = 0
	nodClose.grab_focus()


## The lists get what height the rest leaves, and scroll in it.
func _process(_fltDelta: float) -> void:
	if visible:
		nodScroll.custom_minimum_size.y = clampf(size.y - FLT_REST, 120.0, nodLists.get_combined_minimum_size().y)


func _reset() -> void:
	for strId: String in DialList.dicAll:
		DialList.dicAll[strId].reset()
	DialList.bolSlow = true
	nodSlow.set_pressed_no_signal(true)
	DialList.save_all()
	_fill()


func _fill() -> void:
	for nodOld: Node in nodLists.get_children():
		nodLists.remove_child(nodOld)
		nodOld.queue_free()
	var arrAll: Array[DialList] = DialList.dicAll.values()
	arrAll.sort_custom(func(objA: DialList, objB: DialList) -> bool: return GameSettings.prompt_text(objA.strAction) < GameSettings.prompt_text(objB.strAction)) # By key.
	for objList: DialList in arrAll:
		nodLists.add_child(_block(objList))


func _block(objList: DialList) -> PanelContainer:
	var nodRows: VBoxContainer = VBoxContainer.new()
	nodRows.add_theme_constant_override("separation", 6)
	var strCarry: String = "   (you carry the first %s)" % ("two" if objList.intOnKey == 2 else str(objList.intOnKey)) if objList.intOnKey > 0 else ""
	nodRows.add_child(Ui.text("%s   %s%s" % [GameSettings.prompt_text(objList.strAction), objList.strTitle, strCarry], 24))
	for intI: int in range(objList.arrChoices.size()):
		nodRows.add_child(_row(objList, intI))
	return Ui.block(nodRows)


func _row(objList: DialList, intI: int) -> HBoxContainer:
	var objChoice: DialList.Choice = objList.arrChoices[intI]
	var bolLeft: bool = objList.intOnKey > 0 and intI >= objList.intOnKey
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 8)
	var nodName: Label = Ui.text(objChoice.strName, 20)
	nodName.custom_minimum_size.x = 150.0
	nodName.modulate.a = 0.55 if bolLeft else 1.0
	nodRow.add_child(nodName)
	var nodHint: Label = Ui.soft(objChoice.strHint, 16)
	nodHint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodHint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nodRow.add_child(nodHint)
	for intTo: int in range(2):
		# Two of a kind, so that the one in use shows; whatever was there takes this one's place.
		var nodPick: Button = Ui.pick_button("Tap" if intTo == 0 else "Hold", null, _move.bind(objList, intI, intTo), 36.0)
		nodPick.set_pressed_no_signal(intI == intTo)
		_small(nodPick, 76.0)
		nodRow.add_child(nodPick)
	if objList.intOnKey > 0: # What stays behind is in no order.
		return nodRow
	for intBy: int in [-1, 1] as Array[int]:
		var nodMove: Button = Ui.side_button("Up" if intBy < 0 else "Down", _move.bind(objList, intI, intI + intBy), 36.0, 6.0)
		nodMove.disabled = intI + intBy < 0 or intI + intBy >= objList.arrChoices.size()
		_small(nodMove, 72.0)
		nodRow.add_child(nodMove)
	return nodRow


func _small(nodButton: Button, fltWide: float) -> void:
	nodButton.size_flags_horizontal = Control.SIZE_SHRINK_END
	nodButton.custom_minimum_size.x = fltWide
	nodButton.add_theme_font_size_override("font_size", 17)


func _move(objList: DialList, intFrom: int, intTo: int) -> void:
	objList.swap(intFrom, intTo)
	DialList.save_all()
	# Once the button that was pressed is done with. The focus stays on the same place.
	_refill.call_deferred(get_viewport().gui_get_focus_owner())


func _refill(nodWas: Control) -> void:
	var arrWay: Array[int] = [] # By the numbers of the children: the nodes themselves are made anew.
	if nodWas != null and nodLists.is_ancestor_of(nodWas):
		var nodUp: Node = nodWas
		while nodUp != nodLists:
			arrWay.push_front(nodUp.get_index())
			nodUp = nodUp.get_parent()
	_fill()
	var nodNow: Node = nodLists
	for intI: int in arrWay:
		nodNow = nodNow.get_child(intI)
	if nodNow is Button and not (nodNow as Button).disabled:
		(nodNow as Button).grab_focus()
	else:
		nodClose.grab_focus()


func _input(evInput: InputEvent) -> void:
	if visible and (evInput.is_action_pressed("drow_setup") or evInput.is_action_pressed("city_pause")):
		get_viewport().set_input_as_handled()
		closed.emit()
