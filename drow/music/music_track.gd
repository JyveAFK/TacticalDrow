class_name MusicTrack
extends Resource
## The music of one moment in the game: a style of NoiseTunes, which song of it, and how loud.

@export var resStyle: NtStyle
## The song's number, as in the NoiseTunes demo: always that one. 0: another each time.
@export_range(0, 999999) var intSong: int = 0
@export_range(-30.0, 6.0) var fltDb: float = 0.0
