class_name DrowCover
extends LoadingCover
## BubbleCity's loading cover without the turning pizza: the bar and the lines over it say it is busy.


func _ready() -> void:
	super()
	for nodChild: Node in find_children("*", "Control", true, false):
		if nodChild is LoadingPizza:
			(nodChild as LoadingPizza).hide()
