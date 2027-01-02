class_name JournalView
extends VBoxContainer
## The journal's page on the setup screen (KeysScreen): what you have found out, clan by clan, and how much there still is to find. What is new since you last looked is marked.


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var arrAll: Array[ClanLore] = [ClanLore.story()]
	arrAll.append_array(ClanLore.clans())
	# Those with something new first, then those you know anything of.
	var arrShown: Array[ClanLore] = arrAll.filter(func(resClan: ClanLore) -> bool: return Journal.count(resClan) > 0)
	arrShown.sort_custom(func(resA: ClanLore, resB: ClanLore) -> bool: return _has_new(resA) and not _has_new(resB))
	for resClan: ClanLore in arrShown:
		add_child(_block(resClan))
	var nodLeads: PanelContainer = _leads()
	if nodLeads != null:
		add_child(nodLeads)
		move_child(nodLeads, 0)
	if arrShown.size() < arrAll.size():
		var arrNames: Array[String] = []
		for resClan: ClanLore in arrAll:
			if not arrShown.has(resClan):
				arrNames.append(resClan.strName)
		add_child(Ui.soft("Nothing found yet about: %s." % ", ".join(arrNames), 17))
	Journal.read_all()


## What the halves you found in the campaign lead to, until you have been there. Null: nothing.
static func _leads() -> PanelContainer:
	var arrOpen: Array[SideMission] = Growth.open_sides()
	if arrOpen.is_empty():
		return null
	var nodRows: VBoxContainer = VBoxContainer.new()
	nodRows.add_theme_constant_override("separation", 8)
	nodRows.add_child(Ui.text("Where the rest is", 24))
	for resOne: SideMission in arrOpen:
		var nodTitle: Label = Ui.text("%s, for %s" % [resOne.strHalf, Growth.who_for(resOne.strFor)], 20)
		nodTitle.add_theme_color_override("font_color", Ui.COL_ACCENT)
		nodRows.add_child(nodTitle)
		var nodText: Label = Ui.soft(resOne.strLead, 17)
		nodText.custom_minimum_size.x = 860.0
		nodRows.add_child(nodText)
	nodRows.add_child(Ui.soft("They are side missions: \"Gear up\" in the campaign's briefing.", 16))
	var nodBlock: PanelContainer = Ui.block(nodRows)
	nodBlock.focus_mode = Control.FOCUS_ALL
	return nodBlock


static func _has_new(resClan: ClanLore) -> bool:
	return resClan.all().any(func(resText: LoreText) -> bool: return Journal.is_new(resClan, resText))


func _block(resClan: ClanLore) -> PanelContainer:
	var nodRows: VBoxContainer = VBoxContainer.new()
	nodRows.add_theme_constant_override("separation", 8)
	nodRows.add_child(Ui.text("%s   %d of %d" % [resClan.strName, Journal.count(resClan), resClan.all().size()], 24))
	if not resClan.arrTrueName.is_empty():
		nodRows.add_child(Ui.soft("True name:   %s" % Journal.true_name(resClan), 18))
	for resText: LoreText in resClan.all():
		if not Journal.has(resClan, resText):
			continue
		var nodTitle: Label = Ui.text(resText.strTitle + ("   (new)" if Journal.is_new(resClan, resText) else ""), 20)
		nodTitle.add_theme_color_override("font_color", MissionView.COL_WAY if Journal.is_new(resClan, resText) else Ui.COL_ACCENT)
		nodRows.add_child(nodTitle)
		var nodText: Label = Ui.soft(resText.strText, 17)
		nodText.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nodText.custom_minimum_size.x = 860.0
		nodRows.add_child(nodText)
	var nodBlock: PanelContainer = Ui.block(nodRows)
	nodBlock.focus_mode = Control.FOCUS_ALL # So that the arrows and a pad scroll to it.
	return nodBlock
