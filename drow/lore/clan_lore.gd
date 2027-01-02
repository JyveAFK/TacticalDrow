class_name ClanLore
extends Resource
## What there is to find out about one clan, or about all of them (story.tres). The words are in drow/lore/clans/*.tres, for the Inspector: they are found in the order
## they stand in there, whichever building you find them in. Another clan: a file, and a line in ARR_FILES.

const STR_STORY: String = "res://drow/lore/clans/story.tres"
## Whose buildings you raid. Not Ilvaren: that is you.
const ARR_FILES: Array[String] = [
	"res://drow/lore/clans/nullhaven.tres",
	"res://drow/lore/clans/corvane.tres",
	"res://drow/lore/clans/varrik_sohl.tres",
	"res://drow/lore/clans/ulvireth.tres",
	"res://drow/lore/clans/nhalzeryn.tres",
	"res://drow/lore/clans/xyrathil.tres",
]

## What it is saved as.
@export var strKey: String = ""
## What the city calls it, and a line about it for the briefing.
@export var strName: String = ""
@export_multiline var strHint: String = ""
## Their archive is a mirror to look into; else a terminal.
@export var bolShrine: bool = false
## Their true name, which the city doesn't know: what they are to tech, a word between, what they are to magic.
@export var arrTrueName: Array[String] = []
## Found in the archives, or in diaries (the story).
@export var arrFound: Array[LoreText] = []
## Found in an executive's files.
@export var arrFiles: Array[LoreText] = []
## Overheard on a guard's radio (GuardRadio): what they say about their bosses, and what they say once they are nervous. A line for each who speaks, under 90 letters. Most guards
## don't know whom they work for: they may wonder, but nobody says it, nor the true name.
@export var arrGossip: Array[LoreText] = []
@export var arrFears: Array[LoreText] = []


static func clans() -> Array[ClanLore]:
	var arrOut: Array[ClanLore] = []
	for strFile: String in ARR_FILES:
		arrOut.append(load(strFile) as ClanLore)
	return arrOut


static func story() -> ClanLore:
	return load(STR_STORY) as ClanLore


func all() -> Array[LoreText]:
	return arrFound + arrFiles + arrGossip + arrFears
