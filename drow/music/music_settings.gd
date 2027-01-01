class_name MusicSettings
extends Resource
## Which music plays when, and how it follows what happens. Edit drow/music/music.tres in the Inspector.
##
## A track (NtTrack) can name a section of its song for a fight, "Drop", and some for between fights, "Verse,Break,Verse2".
##
## The intensities bring in a song's parts one by one: the pad at 0, and then by 0.2 the bass, 0.35 the arpeggio, 0.55 the drums and 0.8 the lead.

@export_group("Tracks")
## The title and the briefing, and on behind the loading cover.
@export var resTitle: NtTrack
## In the gunship on the way in.
@export var resFlight: NtTrack
## Storming the building, and after an alarm on the quiet way in. Where this is the flight's style too, and neither has a song number, its song goes on.
@export var resFight: NtTrack
## The quiet way in, while there is no alarm.
@export var resSneak: NtTrack
## From when you have the data until you are home.
@export var resEvac: NtTrack

@export_group("How much is going on")
## On the way in: from the first to the second in fltFlightBuilds seconds.
@export var vc2Flight: Vector2 = Vector2(0.2, 0.7)
@export var fltFlightBuilds: float = 25.0
## Storming it: nobody to fight, and in a fight.
@export_range(0.0, 1.0) var fltExplore: float = 0.58
@export_range(0.0, 1.0) var fltFight: float = 1.0
@export_range(0.0, 1.0) var fltSneak: float = 0.5
## On the way out: with guards after you, and when nobody knows.
@export_range(0.0, 1.0) var fltEvac: float = 1.0
@export_range(0.0, 1.0) var fltEvacQuiet: float = 0.58
## A fight is over when the guards have not known where any of you are for this long, seconds.
@export var fltFightLasts: float = 5.0

@export_group("Sound")
## How dull it is in the lift, and while you are down: 0 is not at all.
@export_range(0.0, 1.0) var fltLiftMuffled: float = 0.6
@export_range(0.0, 1.0) var fltDownMuffled: float = 0.75
## How long the music before takes to go, seconds: as a rule, and when the alarm goes.
@export var fltFade: float = 1.5
@export var fltFadeAlarm: float = 0.3
