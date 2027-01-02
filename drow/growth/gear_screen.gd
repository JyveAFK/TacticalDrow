class_name GearScreen
extends Control
## "Gear up", from the campaign's briefing: a page for each of you with their skills and what they have on, one for what there is to choose, and one for the side missions you know of. All of it is Growth's:
## this only shows it, and says what was pressed. closed once you are done, also when you chose a side mission: the briefing then shows that.

signal closed

## The heading and the buttons, with their margins.
const FLT_REST: float = 330.0
const FLT_WIDE: float = 1120.0
const STR_TEAM: String = "Every mission brings each of you a skill point. Move them about as you like: nothing is lost by trying."
const STR_CHOICES: String = "One of each. The others are gone once you have chosen."
const STR_SIDES: String = "Halves of old things lie about in side rooms. Each helps a little, and tells where the rest is. No side mission has to be done, and each makes the campaign a bit easier."

var intPage: int = 0
var nodLists: VBoxContainer
var nodScroll: ScrollContainer
var nodIntro: Label
var nodPages: GridContainer
var nodPower: Label
var nodClose: Button
var nodAfresh: Button
## Starting afresh has been pressed once.
var bolSure: bool = false


func _ready() -> void:
	name = "GearScreen"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Ui.theme()
	var nodShade: ColorRect = ColorRect.new()
	nodShade.color = Color(0.02, 0.0, 0.05, 0.85)
	add_child(nodShade)
	nodShade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var nodCard: PanelContainer = Ui.card(self, 0.96)
	nodCard.custom_minimum_size = Vector2(FLT_WIDE, 0)
	var nodColumn: VBoxContainer = nodCard.get_child(0) as VBoxContainer
	var arrNames: Array[String] = []
	for intWho: int in range(Growth.people()):
		arrNames.append(Growth.name_of(intWho))
	arrNames.append_array(["To choose", "Side missions"] as Array[String])
	nodPages = Ui.picks(arrNames, 0, turn_to)
	nodColumn.add_child(nodPages)
	nodIntro = Ui.soft("")
	nodColumn.add_child(nodIntro)
	nodLists = VBoxContainer.new()
	nodLists.add_theme_constant_override("separation", 12)
	nodLists.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodScroll = ScrollContainer.new()
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nodScroll.follow_focus = true
	nodScroll.add_child(nodLists)
	nodColumn.add_child(nodScroll)
	nodPower = Ui.soft("")
	nodPower.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodColumn.add_child(nodPower)
	var nodButtons: HBoxContainer = HBoxContainer.new()
	nodButtons.add_theme_constant_override("separation", 12)
	nodColumn.add_child(nodButtons)
	nodAfresh = Ui.side_button("Start the team afresh", _start_afresh)
	nodButtons.add_child(nodAfresh)
	nodClose = Ui.side_button("Done", func() -> void: closed.emit())
	nodButtons.add_child(nodClose)
	hide()


## On what waits for you: what there is to choose, or else whoever has points left.
func open() -> void:
	bolSure = false
	nodAfresh.text = "Start the team afresh"
	show()
	var intTo: int = 0
	if Growth.waiting() > 0 and not Growth.arrOffers.is_empty():
		intTo = Growth.people()
	else:
		for intWho: int in range(Growth.people() - 1, -1, -1):
			if Growth.left(intWho) > 0:
				intTo = intWho
	turn_to(intTo)
	nodClose.grab_focus()


func turn_to(intNew: int) -> void:
	intPage = intNew
	nodScroll.scroll_vertical = 0
	_fill()


## The lists get what height the rest leaves, and scroll in it.
func _process(_fltDelta: float) -> void:
	if visible:
		nodScroll.custom_minimum_size.y = clampf(size.y - FLT_REST, 120.0, nodLists.get_combined_minimum_size().y)


func _fill() -> void:
	for nodOld: Node in nodLists.get_children():
		nodLists.remove_child(nodOld)
		nodOld.queue_free()
	for nodPage: Node in nodPages.get_children():
		var nodButton: Button = nodPage as Button
		nodButton.set_pressed_no_signal(nodPage.get_index() == intPage)
		nodButton.text = _page_name(nodPage.get_index())
	nodPower.text = "For %s: %s." % [Growth.resSide.strTitle if Growth.resSide != null else Campaign.job().strTitle, Growth.chance_words(TowerMissionSettings.chosen().level())]
	if intPage < Growth.people():
		nodIntro.text = STR_TEAM
		_fill_person(intPage)
	elif intPage == Growth.people():
		nodIntro.text = STR_CHOICES
		_fill_choices()
	else:
		nodIntro.text = STR_SIDES
		_fill_sides()


## With what waits there.
func _page_name(intOf: int) -> String:
	var strOut: String = "To choose"
	var intWaits: int = Growth.arrOffers.size()
	if intOf < Growth.people():
		strOut = Growth.name_of(intOf)
		intWaits = Growth.left(intOf)
	elif intOf > Growth.people():
		strOut = "Side missions"
		intWaits = Growth.open_sides().size()
	return "%s (%d)" % [strOut, intWaits] if intWaits > 0 else strOut


# ---------------------------------------------------------------- one of you

func _fill_person(intWho: int) -> void:
	var nodHead: HBoxContainer = HBoxContainer.new()
	nodHead.add_theme_constant_override("separation", 16)
	var nodName: Label = Ui.text("%s%s" % [Growth.name_of(intWho), ", %s" % TeamClass.picked(intWho - 1).strName.to_lower() if intWho > 0 else ", in your own body"], 24)
	nodName.add_theme_color_override("font_color", Ui.COL_ACCENT if intWho == 0 else Squad.ARR_LINES[intWho - 1].lightened(0.2))
	nodName.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodHead.add_child(nodName)
	var intLeft: int = Growth.left(intWho)
	var nodLeft: Label = Ui.text("%s to spend" % _points(intLeft) if intLeft > 0 else "No points to spend", 20)
	nodLeft.add_theme_color_override("font_color", RaidMap.COL_GOAL if intLeft > 0 else Ui.COL_SOFT)
	nodHead.add_child(nodLeft)
	nodLists.add_child(nodHead)
	if intWho > 0: # Each class has its own skills, and as many points for them.
		var arrNames: Array[String] = []
		for strKey: String in TeamClass.DIC_ALL:
			arrNames.append(TeamClass.of(strKey).strName)
		nodLists.add_child(Ui.picks(arrNames, TeamClass.DIC_ALL.keys().find(TeamClass.key_of(intWho - 1)), _pick_class.bind(intWho), 0, 38.0, 17))
	var resTree: SkillTree = SkillTree.of(Growth.class_of(intWho))
	if resTree != null:
		var nodBranches: GridContainer = GridContainer.new()
		nodBranches.columns = 2
		nodBranches.add_theme_constant_override("h_separation", 12)
		nodBranches.add_theme_constant_override("v_separation", 12)
		nodLists.add_child(nodBranches)
		for resBranch: SkillBranch in resTree.arrBranches:
			var nodBlock: PanelContainer = Ui.block(_branch(intWho, resBranch))
			nodBlock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nodBranches.add_child(nodBlock)
	nodLists.add_child(Ui.block(_gear(intWho)))
	var nodAll: Label = Ui.soft("Nothing gained yet." if Growth.boosts_of(intWho).dicGives.is_empty() else "All together: %s." % Boosts.words(Growth.boosts_of(intWho).dicGives), 17)
	nodLists.add_child(nodAll)


static func _points(intMany: int) -> String:
	return "1 point" if intMany == 1 else "%d points" % intMany


func _branch(intWho: int, resBranch: SkillBranch) -> VBoxContainer:
	var nodRows: VBoxContainer = VBoxContainer.new()
	nodRows.add_theme_constant_override("separation", 8)
	nodRows.add_child(Ui.text(resBranch.strName, 22))
	nodRows.add_child(Ui.soft(resBranch.strHint, 16))
	for resSkill: Skill in resBranch.arrSkills:
		var bolOpen: bool = Growth.is_open(intWho, resBranch, resSkill)
		var intRank: int = Growth.rank(intWho, resSkill)
		var nodRow: HBoxContainer = HBoxContainer.new()
		nodRow.add_theme_constant_override("separation", 8)
		nodRow.modulate.a = 1.0 if bolOpen else 0.5
		var nodWords: VBoxContainer = VBoxContainer.new()
		nodWords.add_theme_constant_override("separation", 0)
		nodWords.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nodWords.add_child(Ui.text(resSkill.strName, 19))
		nodWords.add_child(Ui.soft(("%s a point" % Boosts.words(resSkill.dicGives)) if bolOpen else "Opens with %s before it" % _points(Growth.opens_at(resBranch, resSkill)), 15))
		nodRow.add_child(nodWords)
		var nodRank: Label = Ui.text("%d / %d" % [intRank, resSkill.intMost], 20)
		nodRank.add_theme_color_override("font_color", RaidMap.COL_GOAL if intRank > 0 else Ui.COL_SOFT)
		nodRow.add_child(nodRank)
		nodRow.add_child(_small("-", Growth.can_take(intWho, resBranch, resSkill), func() -> void: Growth.take(intWho, resBranch, resSkill)))
		nodRow.add_child(_small("+", Growth.can_add(intWho, resBranch, resSkill), func() -> void: Growth.add(intWho, resBranch, resSkill)))
		nodRows.add_child(nodRow)
	return nodRows


## What they have on, and what else you own.
func _gear(intWho: int) -> VBoxContainer:
	var nodRows: VBoxContainer = VBoxContainer.new()
	nodRows.add_theme_constant_override("separation", 6)
	var intWorn: int = Growth.worn(intWho).size()
	nodRows.add_child(Ui.text("Gear   %d of %d" % [intWorn, Growth.book().intSlots], 22))
	for resOne: SideMission in Growth.book().arrSides: # What was found for them comes on top.
		if resOne.strFor == Growth.class_of(intWho) and Growth.has_half(resOne):
			var bolWhole: bool = Growth.has_whole(resOne)
			nodRows.add_child(_gear_row(resOne.strWhole if bolWhole else resOne.strHalf, Boosts.words(resOne.dicWhole if bolWhole else resOne.dicHalf), "found, and always with them", null))
	for resPiece: GearPiece in Growth.owned():
		var intHas: int = Growth.dicGear[resPiece.strKey]
		var nodDo: Button = null
		if intHas == intWho:
			nodDo = _small("Take off", true, func() -> void: Growth.put_off(resPiece.strKey), 110.0)
		else:
			nodDo = _small("Put on", intWorn < Growth.book().intSlots, func() -> void: Growth.wear(intWho, resPiece.strKey), 110.0)
		nodRows.add_child(_gear_row(resPiece.strName, Boosts.words(resPiece.dicGives), "" if intHas in [intWho, Growth.INT_NOBODY] else "%s it" % ("you have" if intHas == 0 else "%s has" % Growth.name_of(intHas)), nodDo))
	if nodRows.get_child_count() == 1:
		nodRows.add_child(Ui.soft("None yet. Each mission you win has a piece for you.", 16))
	return nodRows


func _gear_row(strName: String, strGives: String, strWhere: String, nodDo: Button) -> HBoxContainer:
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 12)
	var nodName: Label = Ui.text(strName, 19)
	nodName.custom_minimum_size.x = 260.0
	nodRow.add_child(nodName)
	var nodGives: Label = Ui.soft(strGives, 16)
	nodGives.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodGives.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nodRow.add_child(nodGives)
	var nodWhere: Label = Ui.text(strWhere, 16)
	nodWhere.add_theme_color_override("font_color", Ui.COL_SOFT)
	nodRow.add_child(nodWhere)
	if nodDo != null:
		nodRow.add_child(nodDo)
	return nodRow


func _pick_class(intClass: int, intWho: int) -> void:
	TeamClass.pick(intWho - 1, TeamClass.DIC_ALL.keys()[intClass])
	_refill.call_deferred(get_viewport().gui_get_focus_owner())


# ---------------------------------------------------------------- what there is to choose

func _fill_choices() -> void:
	Growth.waiting()
	if Growth.arrOffers.is_empty():
		nodLists.add_child(Ui.block(Ui.soft("Nothing just now. Each mission you win for the first time brings something.", 18)))
	for objOffer: Growth.Offer in Growth.arrOffers:
		var nodRows: VBoxContainer = VBoxContainer.new()
		nodRows.add_theme_constant_override("separation", 10)
		nodRows.add_child(Ui.text("Learn a spell, for your own body" if objOffer.bolSpells else "Keep one piece of gear", 22))
		var nodCards: HBoxContainer = HBoxContainer.new()
		nodCards.add_theme_constant_override("separation", 12)
		nodRows.add_child(nodCards)
		for strKey: String in objOffer.arrKeys:
			nodCards.add_child(_card(objOffer, strKey))
		nodLists.add_child(Ui.block(nodRows))


func _card(objOffer: Growth.Offer, strKey: String) -> VBoxContainer:
	var nodOut: VBoxContainer = VBoxContainer.new()
	nodOut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodOut.add_theme_constant_override("separation", 6)
	var strName: String = ""
	var strGives: String = ""
	var strHint: String = ""
	if objOffer.bolSpells:
		for objChoice: DialList.Choice in Spells._holding_up():
			if objChoice.strKey == strKey:
				strName = objChoice.strName
				strHint = objChoice.strHint
				strGives = "On the same key as your other spells"
	else:
		var resPiece: GearPiece = Growth.gear(strKey)
		if resPiece != null:
			strName = resPiece.strName
			strHint = resPiece.strHint
			strGives = Boosts.words(resPiece.dicGives)
	nodOut.add_child(Ui.text(strName, 20))
	var nodGives: Label = Ui.soft(strGives, 17)
	nodGives.add_theme_color_override("font_color", Ui.COL_ACCENT)
	nodOut.add_child(nodGives)
	var nodHint: Label = Ui.soft(strHint, 16)
	nodHint.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodOut.add_child(nodHint)
	nodOut.add_child(_small("Learn this" if objOffer.bolSpells else "Keep this", true, func() -> void: Growth.choose(objOffer, strKey), 0.0))
	return nodOut


# ---------------------------------------------------------------- side missions

func _fill_sides() -> void:
	var intHidden: int = 0
	for resOne: SideMission in Growth.book().arrSides:
		if not Growth.has_half(resOne):
			intHidden += 1
			continue
		var nodRows: VBoxContainer = VBoxContainer.new()
		nodRows.add_theme_constant_override("separation", 6)
		var nodHead: HBoxContainer = HBoxContainer.new()
		nodHead.add_theme_constant_override("separation", 12)
		var bolDone: bool = Growth.has_whole(resOne)
		var nodName: Label = Ui.text("%s, for %s" % [resOne.strWhole if bolDone else resOne.strHalf, Growth.who_for(resOne.strFor)], 22)
		nodName.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nodHead.add_child(nodName)
		nodRows.add_child(nodHead)
		if bolDone:
			nodHead.add_child(Ui.text("Done", 18))
			nodRows.add_child(Ui.soft("%s  %s." % [resOne.strDone, Boosts.words(resOne.dicWhole)], 17))
		else:
			nodHead.add_child(_small("Go there", Growth.resSide != resOne, func() -> void:
				Growth.to_side(resOne)
				closed.emit(), 130.0))
			nodRows.add_child(Ui.soft(resOne.strLead, 17))
			nodRows.add_child(Ui.soft("%s, %s: a smaller raid. %s." % [resOne.strTitle.left(1).to_upper() + resOne.strTitle.substr(1), resOne.resClan.strName, Growth.chance_words(resOne.intLevel)], 17))
			var nodGives: Label = Ui.soft("The whole: %s instead of %s. And a skill point each, and gear." % [Boosts.words(resOne.dicWhole), Boosts.words(resOne.dicHalf)], 17)
			nodGives.add_theme_color_override("font_color", Ui.COL_ACCENT)
			nodRows.add_child(nodGives)
		nodLists.add_child(Ui.block(nodRows))
	if intHidden > 0:
		nodLists.add_child(Ui.soft("%s still out there, in side rooms." % ("1 more is" if intHidden == 1 else "%d more are" % intHidden), 17))


# ---------------------------------------------------------------- buttons

## Does it, and shows what has changed.
func _small(strText: String, bolCan: bool, cbDoes: Callable, fltWide: float = 44.0) -> Button:
	var nodOut: Button = Ui.side_button(strText, func() -> void:
		cbDoes.call()
		if visible:
			_refill.call_deferred(get_viewport().gui_get_focus_owner()), 38.0, 6.0)
	nodOut.disabled = not bolCan
	nodOut.custom_minimum_size.x = fltWide
	nodOut.add_theme_font_size_override("font_size", 17)
	if fltWide > 0.0:
		nodOut.size_flags_horizontal = Control.SIZE_SHRINK_END
		nodOut.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return nodOut


## Once the button that was pressed is done with. The focus stays on the same place.
func _refill(nodWas: Control) -> void:
	var arrWay: Array[int] = []
	if nodWas != null and nodLists.is_ancestor_of(nodWas):
		var nodUp: Node = nodWas
		while nodUp != nodLists:
			arrWay.push_front(nodUp.get_index())
			nodUp = nodUp.get_parent()
	_fill()
	var nodNow: Node = nodLists
	for intI: int in arrWay:
		nodNow = nodNow.get_child(intI) if nodNow != null and intI < nodNow.get_child_count() else null
	if nodNow is Button and nodNow != nodLists and not (nodNow as Button).disabled:
		(nodNow as Button).grab_focus()
	else:
		nodClose.grab_focus()


## Asks once more: all of it is gone then.
func _start_afresh() -> void:
	if not bolSure:
		bolSure = true
		nodAfresh.text = "Lose all you have gained?"
		return
	Growth.start_afresh()
	bolSure = false
	nodAfresh.text = "Start the team afresh"
	_fill()


func _input(evInput: InputEvent) -> void:
	if visible and (evInput.is_action_pressed("ui_cancel") or evInput.is_action_pressed("city_pause")):
		get_viewport().set_input_as_handled()
		closed.emit()
