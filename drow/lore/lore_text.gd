class_name LoreText
extends Resource
## One thing to read in the journal: what a diary, a terminal, a scrying shrine or an executive's files told you (ClanLore).

## What it is saved as: never change it once players have it.
@export var strKey: String = ""
@export var strTitle: String = ""
@export_multiline var strText: String = ""
## Of the clan's true name, which of its three words this tells (0 to 2).
@export var arrWords: Array[int] = []
