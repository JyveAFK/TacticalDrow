class_name Boosts
extends RefCounted
## What somebody has gained between missions, all of it added up: small shares, 0.05 for 5% more. Skills, gear and finds each give some (Growth.boosts_of()); their HitBody carries it, so it goes along
## when you dreamwalk. Whoever works a number out asks here at that moment: Combat, Rifle, Fighter, ClassAbilities, Spells. Nobody has any outside the campaign.
##
## Another kind of boost: a line in DIC_WORDS, and more() or less() where its number is used.

## What each is saved as in the files of skills and gear, and how it reads after "6% ".
const DIC_WORDS: Dictionary[StringName, String] = {
	&"health": "more health",
	&"hardy": "less hurt by each hit",
	&"hides": "harder to notice",
	&"helps": "quicker at getting others up",
	&"damage": "more damage with guns",
	&"hands": "quicker reloading",
	&"steady": "steadier aim",
	&"stamina": "longer breath",
	&"cools": "quicker back to their skill",
	&"lasts": "longer skill",
	&"much": "stronger skill",
	&"reach": "further reach of their skill",
	&"mana": "more mana",
	&"refill": "quicker mana",
	&"spells": "stronger spells",
	&"spell_lasts": "longer spells",
	&"pets": "hardier pets",
	&"pet_keep": "less mana to keep pets",
	&"rite": "quicker raising",
	&"taps": "stronger taps",
}
## These are whole things, for a mission.
const DIC_WHOLE: Dictionary[StringName, String] = {
	&"grenades": "more of each grenade",
	&"cans": "more sticky foam",
}

var dicGives: Dictionary[StringName, float] = {}
## The health it has added to the body that carries it (HitBody.wear_boosts()).
var fltHealth: float = 0.0


func add(dicMore: Dictionary[StringName, float], fltTimes: float = 1.0) -> void:
	for strWhat: StringName in dicMore:
		if not (DIC_WORDS.has(strWhat) or DIC_WHOLE.has(strWhat)):
			push_warning("[Boosts] There is no %s" % strWhat)
		dicGives[strWhat] = of(strWhat) + dicMore[strWhat] * fltTimes


func of(strWhat: StringName) -> float:
	return dicGives.get(strWhat, 0.0)


## For what is better when there is more of it: 1.05 with 5%.
func more(strWhat: StringName) -> float:
	return 1.0 + of(strWhat)


## For what is better when there is less of it, such as seconds and hurt: never down to nothing, however much is added up.
func less(strWhat: StringName) -> float:
	return 1.0 / (1.0 + of(strWhat))


## "6% more health, 1 more of each grenade"
static func words(dicWhat: Dictionary[StringName, float], fltTimes: float = 1.0) -> String:
	var arrOut: Array[String] = []
	for strWhat: StringName in dicWhat:
		if DIC_WHOLE.has(strWhat):
			arrOut.append("%d %s" % [roundi(dicWhat[strWhat] * fltTimes), DIC_WHOLE[strWhat]])
		else:
			arrOut.append("%d%% %s" % [roundi(dicWhat[strWhat] * fltTimes * 100.0), DIC_WORDS.get(strWhat, strWhat)])
	return ", ".join(arrOut)
