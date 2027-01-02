class_name DrowCover
extends LoadingCover
## BubbleCity's loading cover without the turning pizza, and in this game's words: the bar and the lines over it say it is busy.

## What the city says it is doing (CityLoading), and what this game calls it. A line that isn't here is shown as the city has it.
const DIC_WORDS: Dictionary[String, String] = {
	"Surveying the land": "Scouting the rooftops",
	"Preparing trees": "Bribing the board",
	"Preparing flying craft": "Fuelling the gunship",
	"Building districts": "Waking the city",
}


func _init() -> void:
	strFirstStage = "Waking the city..."


func _ready() -> void:
	super()
	for nodChild: Node in find_children("*", "Control", true, false):
		if nodChild is LoadingPizza:
			(nodChild as LoadingPizza).hide()


func set_stage(strText: String, fltFraction: float) -> void:
	super(in_our_words(strText), fltFraction)


## The city's lines, each "what: how far", in this game's words.
static func in_our_words(strText: String) -> String:
	var pckLines: PackedStringArray = strText.split("\n")
	for intLine: int in pckLines.size():
		var strWhat: String = pckLines[intLine].get_slice(": ", 0)
		if not DIC_WORDS.has(strWhat):
			continue
		var strHowFar: String = pckLines[intLine].trim_prefix(strWhat)
		# The trees say which tree it is: "broadleaf (1 of 2), 40%". Only the numbers make sense here.
		if strHowFar.contains("("):
			strHowFar = ": " + strHowFar.get_slice("(", 1).replace(")", "")
		pckLines[intLine] = DIC_WORDS[strWhat] + strHowFar
	return "\n".join(pckLines)
