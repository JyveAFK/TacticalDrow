class_name NtTrack
extends Resource
## The music of one moment in a game, for NtScore: a style, which song of it, and how loud.

@export var resStyle: NtStyle
## The song's number, as in the demo: always that one. 0: another each time.
@export_range(0, 999999) var intSong: int = 0
@export_range(-30.0, 6.0) var fltDb: float = 0.0
## Where the song goes when the action starts, and when it is over: sections of the style's form, such as "Drop" and "Verse". Of the
## calm ones there can be more, "Verse,Break,Verse2", played in turn. Empty: the song runs on as it is,
## and only its parts come and go.
@export var strAction: String = ""
@export var strCalm: String = ""
