class_name Journal
extends RefCounted
## What you have found out, over all your raids: kept in user://drow_journal.cfg, by the texts' own keys, so that they can be reworded or put in another order. Each find gives the
## next text of its kind you don't have yet. JournalView shows it all.

const STR_GROUP: String = "found"
## A word of a true name you don't know yet.
const STR_HIDDEN: String = "· · ·"

## The checks use another file, not to touch yours.
static var strPath: String = "user://drow_journal.cfg"
## Whether each text you have has been read: by clan and text. Null: not read from the file yet.
static var dicHave: Dictionary[String, bool] = {}
static var bolLoaded: bool = false


static func _key(resClan: ClanLore, resText: LoreText) -> String:
	return "%s.%s" % [resClan.strKey, resText.strKey]


static func _load() -> void:
	if bolLoaded:
		return
	bolLoaded = true
	dicHave.clear()
	var objFile: ConfigFile = ConfigFile.new()
	if objFile.load(strPath) == OK and objFile.has_section(STR_GROUP):
		for strKey: String in objFile.get_section_keys(STR_GROUP):
			dicHave[strKey] = bool(objFile.get_value(STR_GROUP, strKey))


static func _save() -> void:
	var objFile: ConfigFile = ConfigFile.new()
	for strKey: String in dicHave:
		objFile.set_value(STR_GROUP, strKey, dicHave[strKey])
	objFile.save(strPath)


static func has(resClan: ClanLore, resText: LoreText) -> bool:
	_load()
	return dicHave.has(_key(resClan, resText))


static func is_new(resClan: ClanLore, resText: LoreText) -> bool:
	return has(resClan, resText) and not dicHave[_key(resClan, resText)]


## Into it goes the first of these that isn't in it yet. Null: you have them all.
static func add_next(resClan: ClanLore, arrFrom: Array[LoreText]) -> LoreText:
	for resText: LoreText in arrFrom:
		if not has(resClan, resText):
			add(resClan, resText)
			return resText
	return null


static func add(resClan: ClanLore, resText: LoreText) -> void:
	if not has(resClan, resText):
		dicHave[_key(resClan, resText)] = false
		_save()


static func read_all() -> void:
	_load()
	for strKey: String in dicHave:
		dicHave[strKey] = true
	_save()


static func count(resClan: ClanLore) -> int:
	return resClan.all().filter(func(resText: LoreText) -> bool: return has(resClan, resText)).size()


## As much of it as you know.
static func true_name(resClan: ClanLore) -> String:
	var arrOut: Array[String] = []
	for intI: int in range(resClan.arrTrueName.size()):
		var bolKnown: bool = resClan.arrFiles.any(func(resText: LoreText) -> bool: return resText.arrWords.has(intI) and has(resClan, resText))
		arrOut.append(resClan.arrTrueName[intI] if bolKnown else STR_HIDDEN)
	return "  ".join(arrOut)
