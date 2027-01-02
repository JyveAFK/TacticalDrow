class_name KeysScreen
extends Control
## Tab: what is on your action keys. Each dial (DialList) is a block: which choice is the tap, which the press and hold, and in which order scrolling
## brings the rest. The second page, "Movement", has the sliders for how fast you go and how long you can run (PaceSettings); it opens on the page you left.
## The third, "Team", is which class each mate has (TeamClass); it counts once you close this. The fourth, "Magic", is what spells cost and do (MagicSettings). The fifth, "Sight", is the dark and seeing in it (DarkSettings). The sixth is the journal (JournalView). The title shows
## the team's and the journal's each alone (intOnly).
## The game is paused behind it. An inventory can become another page here later.

signal closed

## The heading, the switch and the buttons, with their margins.
const FLT_REST: float = 360.0
const STR_KEYS: String = "Tap a key for the first on its list. Press and hold for the second. Keep holding and scroll for the others, in this order. Press another of these keys meanwhile to go to its list."
const STR_PACE: String = "Try it: change something, close this, walk about, and open it again. It is kept."

const STR_TEAM: String = "Each has the guns of their class, which are yours while you are in them, and one skill that only you can set off, from inside."
const STR_MAGIC: String = "What spells cost and do, yours, the healer's, the magic Suppressor's and the necromancer's. Each of you has 100 mana. It is kept."
const STR_JOURNAL: String = "What you found in side rooms, over all your raids: diaries, archives and private files. Not all of it is true."

const STR_SIGHT: String = "The dark, for you and for the guards. N changes how you see. It is kept."

enum Page { KEYS, MOVEMENT, TEAM, MAGIC, SIGHT, JOURNAL }

## Also the next time the world is made.
static var enmPage: Page = Page.KEYS

## Only this page, or -1: all of them. Set it before this enters the tree.
var intOnly: int = -1
## The page that shows.
var enmNow: Page = Page.KEYS
var nodLists: VBoxContainer
var nodSlow: CheckBox
var nodClose: Button
var nodReset: Button
var nodScroll: ScrollContainer
var nodIntro: Label
var nodPages: GridContainer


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
	nodPages = Ui.picks(["Action keys", "Movement", "Team", "Magic", "Sight", "Journal"], enmPage, _turn_to)
	nodPages.visible = intOnly < 0
	nodColumn.add_child(nodPages)
	nodIntro = Ui.soft(STR_KEYS)
	nodColumn.add_child(nodIntro)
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
	nodReset = Ui.side_button("As it came", _reset)
	nodButtons.add_child(nodReset)
	nodClose = Ui.side_button("Done", func() -> void: closed.emit())
	nodButtons.add_child(nodClose)
	hide()


func open() -> void:
	nodSlow.set_pressed_no_signal(DialList.bolSlow)
	_turn_to(intOnly if intOnly >= 0 else enmPage as int)
	show()
	nodScroll.scroll_vertical = 0
	nodClose.grab_focus()


func _turn_to(intPage: int) -> void:
	enmNow = intPage as Page
	if intOnly < 0:
		enmPage = enmNow
	for nodPage: Node in nodPages.get_children(): # Without a signal the one before stays lit by itself.
		(nodPage as Button).set_pressed_no_signal(nodPage.get_index() == enmNow)
	nodIntro.text = ([STR_KEYS, STR_PACE, STR_TEAM, STR_MAGIC, STR_SIGHT, STR_JOURNAL] as Array[String])[enmNow]
	nodSlow.visible = enmNow == Page.KEYS
	nodReset.visible = enmNow != Page.JOURNAL
	nodScroll.scroll_vertical = 0
	_fill()


## The lists get what height the rest leaves, and scroll in it.
func _process(_fltDelta: float) -> void:
	if visible:
		nodScroll.custom_minimum_size.y = clampf(size.y - FLT_REST, 120.0, nodLists.get_combined_minimum_size().y)


## This page alone.
func _reset() -> void:
	if enmNow == Page.TEAM:
		TeamClass.reset()
		_fill()
		return
	if enmNow == Page.MOVEMENT:
		PaceSettings.shared().reset()
		PaceSettings.shared().save_own()
		_fill()
		return
	if enmNow == Page.MAGIC:
		MagicSettings.shared().reset()
		MagicSettings.shared().save_own()
		_fill()
		return
	if enmNow == Page.SIGHT:
		DarkSettings.shared().reset()
		DarkSettings.shared().save_own()
		_fill()
		return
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
	if enmNow == Page.MOVEMENT:
		nodLists.add_child(_sliders(PaceSettings.shared(), PaceSettings.dials(), PaceSettings.FLT_STEP))
		return
	if enmNow == Page.MAGIC:
		nodLists.add_child(_switches())
		nodLists.add_child(_sliders(MagicSettings.shared(), MagicSettings.dials(), 1.0))
		return
	if enmNow == Page.SIGHT:
		nodLists.add_child(_sliders(DarkSettings.shared(), DarkSettings.dials(), PaceSettings.FLT_STEP))
		return
	if enmNow == Page.TEAM:
		for intI: int in range(Squad.INT_MATES):
			nodLists.add_child(_mate(intI))
		return
	if enmNow == Page.JOURNAL:
		nodLists.add_child(JournalView.new())
		return
	var arrAll: Array[DialList] = DialList.dicAll.values()
	arrAll.sort_custom(func(objA: DialList, objB: DialList) -> bool: return GameSettings.prompt_text(objA.strAction) < GameSettings.prompt_text(objB.strAction)) # By key.
	for objList: DialList in arrAll:
		nodLists.add_child(_block(objList))


## One mate: the classes to pick from, and what the one picked brings.
func _mate(intMate: int) -> PanelContainer:
	var resClass: TeamClass = TeamClass.picked(intMate)
	var nodRows: VBoxContainer = VBoxContainer.new()
	nodRows.add_theme_constant_override("separation", 6)
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 12)
	nodRows.add_child(nodRow)
	var nodName: Label = Ui.text(Squad.ARR_NAMES[intMate], 24)
	nodName.custom_minimum_size.x = 150.0
	nodName.add_theme_color_override("font_color", Squad.ARR_LINES[intMate].lightened(0.2))
	nodRow.add_child(nodName)
	var arrNames: Array[String] = []
	for strKey: String in TeamClass.DIC_ALL:
		arrNames.append(TeamClass.of(strKey).strName)
	nodRow.add_child(Ui.picks(arrNames, TeamClass.DIC_ALL.keys().find(TeamClass.key_of(intMate)), _pick_class.bind(intMate), 0, 40.0))
	for strLine: String in ["%s  Guns: %s." % [resClass.strHint, resClass.guns_text()], "%s: %s" % [resClass.strAbility, resClass.strAbilityHint]] as Array[String]:
		nodRows.add_child(Ui.soft(strLine, 17))
	return Ui.block(nodRows)


## The name last, as the button brings which class by itself.
func _pick_class(intClass: int, intMate: int) -> void:
	TeamClass.pick(intMate, TeamClass.DIC_ALL.keys()[intClass])
	_refill.call_deferred(get_viewport().gui_get_focus_owner())


## Whether there is magic, and whether the team casts without you.
func _switches() -> PanelContainer:
	var resMagic: MagicSettings = MagicSettings.shared()
	var nodRows: VBoxContainer = VBoxContainer.new()
	var dicAll: Dictionary[String, String] = MagicSettings.switches()
	for strKey: String in dicAll:
		nodRows.add_child(Ui.check(dicAll[strKey], bool(resMagic.get(strKey)), func(bolNow: bool) -> void:
			resMagic.set(strKey, bolNow)
			resMagic.save_own()))
	return Ui.block(nodRows)


## For each of arrDials the number of that name in resOf, which has save_own().
func _sliders(resOf: Resource, arrDials: Array[PaceSettings.Dial], fltStep: float) -> PanelContainer:
	var nodRows: VBoxContainer = VBoxContainer.new()
	nodRows.add_theme_constant_override("separation", 10)
	for objDial: PaceSettings.Dial in arrDials:
		var nodRow: HBoxContainer = HBoxContainer.new()
		nodRow.add_theme_constant_override("separation", 12)
		var nodName: Label = Ui.text(objDial.strName, 20)
		nodName.custom_minimum_size.x = 170.0
		nodRow.add_child(nodName)
		var nodWhat: Label = Ui.soft(objDial.strHint, 16)
		nodWhat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nodWhat.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nodRow.add_child(nodWhat)
		var nodValue: Label = Ui.text("", 20)
		nodValue.custom_minimum_size.x = 100.0
		nodValue.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var cbShow: Callable = func(fltNew: float) -> void: nodValue.text = ("%.2f %s" if fltStep < 1.0 else "%.0f %s") % [fltNew, objDial.strUnit]
		var nodSlider: HSlider = Ui.slider(float(resOf.get(objDial.strKey)), objDial.fltLeast, objDial.fltMost, fltStep, func(fltNew: float) -> void:
			resOf.set(objDial.strKey, fltNew)
			resOf.call("save_own")
			cbShow.call(fltNew))
		nodSlider.custom_minimum_size.x = 320.0
		nodSlider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cbShow.call(nodSlider.value)
		nodRow.add_child(nodSlider)
		nodRow.add_child(nodValue)
		nodRows.add_child(nodRow)
	return Ui.block(nodRows)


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
