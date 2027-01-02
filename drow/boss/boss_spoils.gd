class_name BossSpoils
extends RefCounted
## What you did with the boss's gear, kept between missions: you carry its gun in every mission from then on, or you gave it to your clan, who send you more grenades for it.
## The last choice counts.

enum Choice { NONE, KEPT, GIVEN }

const STR_GUN: String = "chairmans_gun"
const INT_GRENADES: int = 1

## The checks use another.
static var strPath: String = "user://drow_spoils.cfg"


static func choice() -> Choice:
	var cfgSaved: ConfigFile = ConfigFile.new()
	if cfgSaved.load(strPath) != OK:
		return Choice.NONE
	return clampi(int(cfgSaved.get_value("chairman", "choice", 0)), 0, Choice.size() - 1) as Choice


static func choose(enmNew: Choice) -> void:
	var cfgSaved: ConfigFile = ConfigFile.new()
	cfgSaved.load(strPath)
	cfgSaved.set_value("chairman", "choice", int(enmNew))
	cfgSaved.save(strPath)


## At the start of a mission, after everything was loaded again.
static func hand_out(nodRifle: Rifle, nodGrenades: Grenades) -> void:
	match choice():
		Choice.KEPT:
			if not nodRifle.nodDial.objList.arrFound.any(func(objOne: DialList.Choice) -> bool: return objOne.strKey == STR_GUN):
				nodRifle.find_gun(STR_GUN)
		Choice.GIVEN:
			if nodGrenades != null:
				nodGrenades.find(INT_GRENADES)
