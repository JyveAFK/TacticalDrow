class_name DialList
extends RefCounted
## What is on one key (KeyDial), and in which order you have put it: the first is a tap, the second a press and hold, the others come with scrolling.
## The setup screen (KeysScreen) changes the order; it is kept in user://drow_keys.cfg, by the choices' own names, so adding some later upsets nothing.

const STR_PATH: String = "user://drow_keys.cfg"


## It is in another order now.
signal changed


## One thing to choose.
class Choice:
	extends RefCounted
	## What it is saved as: never change it once players have it.
	var strKey: String = ""
	var strName: String = ""
	var strHint: String = ""
	## It is about a spot you look at: time slows while it is picked.
	var bolPoints: bool = false
	## Beside its name on the menu: how many are left.
	var strNote: String = ""
	## Its number for whoever asked for the dial.
	var intWhich: int = 0

	func _init(intNew: int, strNewKey: String, strNewName: String, strNewHint: String, bolNewPoints: bool = false) -> void:
		intWhich = intNew
		strKey = strNewKey
		strName = strNewName
		strHint = strNewHint
		bolPoints = bolNewPoints


## Every list there is, for the setup screen, by strId.
static var dicAll: Dictionary[String, DialList] = {}
## Whether time slows while you point at a spot.
static var bolSlow: bool = true

var strId: String = ""
var strTitle: String = ""
var strAction: String = ""
## Only the first so many are on the key, because that is what you carry: weapons. 0: all.
var intOnKey: int = 0
## On the key after those, for this mission only: a gun you found. In no order, and not saved.
var arrFound: Array[Choice] = []
## In your order.
var arrChoices: Array[Choice] = []
## As the game comes.
var arrUsual: Array[Choice] = []


## The list with this id: made from arrNew the first time, in that order, and then put in yours.
static func shared(strNewId: String, strNewTitle: String, strNewAction: String, arrNew: Array[Choice]) -> DialList:
	if dicAll.has(strNewId):
		return dicAll[strNewId]
	var objNew: DialList = DialList.new()
	objNew.strId = strNewId
	objNew.strTitle = strNewTitle
	objNew.strAction = strNewAction
	objNew.arrUsual = arrNew
	objNew.arrChoices = arrNew.duplicate()
	dicAll[strNewId] = objNew
	var objFile: ConfigFile = ConfigFile.new()
	if objFile.load(STR_PATH) == OK:
		bolSlow = bool(objFile.get_value("pointing", "slow", bolSlow))
		var varKeys: Variant = objFile.get_value("dials", strNewId, null)
		if varKeys is PackedStringArray:
			objNew.arrange(varKeys as PackedStringArray)
	return objNew


## In this order, by strKey. Keys it doesn't know are left out; choices that aren't named come after the others.
func arrange(pckKeys: PackedStringArray) -> void:
	var arrOut: Array[Choice] = []
	for strKey: String in pckKeys:
		for objChoice: Choice in arrUsual:
			if objChoice.strKey == strKey and not arrOut.has(objChoice):
				arrOut.append(objChoice)
	for objChoice: Choice in arrUsual:
		if not arrOut.has(objChoice):
			arrOut.append(objChoice)
	arrChoices = arrOut
	changed.emit()


func reset() -> void:
	arrChoices = arrUsual.duplicate()
	changed.emit()


## These two change places.
func swap(intA: int, intB: int) -> void:
	var objWas: Choice = arrChoices[intA]
	arrChoices[intA] = arrChoices[intB]
	arrChoices[intB] = objWas
	changed.emit()


## What the key has to choose from now.
func on_key() -> Array[Choice]:
	return arrChoices if intOnKey == 0 else arrChoices.slice(0, intOnKey) + arrFound


func keys() -> PackedStringArray:
	var pckOut: PackedStringArray = PackedStringArray()
	for objChoice: Choice in arrChoices:
		pckOut.append(objChoice.strKey)
	return pckOut


static func save_all() -> void:
	var objFile: ConfigFile = ConfigFile.new()
	objFile.load(STR_PATH) # Keeps the order of dials this session hasn't made.
	objFile.set_value("pointing", "slow", bolSlow)
	for strOne: String in dicAll:
		objFile.set_value("dials", strOne, dicAll[strOne].keys())
	objFile.save(STR_PATH)
