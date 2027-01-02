class_name BossSettings
extends Resource
## The boss fight at the end of a raid, in numbers and words. Edit drow/boss/boss_settings.tres in the Inspector. TowerMissionSettings.resBoss switches it on.
##
## The boss goes through three steps (Chairman.Step): armoured, until both vents on the back are broken; broken open; and desperate, without the gun.

## What the screen calls them, in the middle of a sentence. Only here, so that a name can be changed in one place.
@export var strName: String = "the Chairman"
## Whose building it is.
@export var resClan: ClanLore
## Health, noticing, walking, and the gun with its tracer, rate and damage (resRifle). How it aims is below.
@export var resFighter: FighterSettings
## So many times as big as anybody else.
@export_range(1.0, 1.5, 0.01) var fltBig: float = 1.2
## Guards in the hall, not counting the boss.
@export var intGuards: int = 3

@export_group("The gun")
## How near it likes to be, metres, and how far off it opens fire.
@export var fltLikes: float = 11.0
@export var fltFiresFrom: float = 32.0
## Seconds: between two bursts at least, for the barrels to turn first (you see where it points), and how long a burst is, armoured and broken open.
@export var fltBetween: float = 1.2
@export var fltWinds: float = 1.1
@export var fltBurst: float = 3.5
@export var fltBurstOpen: float = 2.0
## How fast it turns with a burst, degrees a second: slower than you can run past. And how far off the shots go, degrees.
@export var fltFollows: float = 32.0
@export var fltSpread: float = 2.6

@export_group("Armoured")
## After each burst the vents on its back are open for so long, seconds. Each of the two takes so much damage.
@export var fltCools: float = 4.5
@export var fltVent: float = 650.0
## Of fire and explosions each open vent takes this share, from wherever they come.
@export_range(0.0, 1.0, 0.05) var fltBlastShare: float = 0.7

@export_group("Broken open")
## How much of a snare, a slow and a stun does nothing any more. Before that none of them does anything; the brain jammer never does.
@export_range(0.0, 1.0, 0.05) var fltResists: float = 0.5
## Of a hit on the head this share counts: a helmet.
@export_range(0.0, 1.0, 0.05) var fltHeadShare: float = 0.5
## It goes for a wall socket this long after the last, seconds, once it has less than fltChargesUnder of its health; and how fast it walks there.
@export var fltSocketEvery: float = 8.0
@export_range(0.0, 1.0, 0.05) var fltChargesUnder: float = 0.9
@export var fltSocketWalk: float = 2.5
## Plugged in: for how long at most, seconds, the health that comes back a second, and how much damage breaks it off. A stun always does.
@export var fltCharges: float = 6.0
@export var fltChargeHeals: float = 180.0
@export var fltChargeBreaks: float = 500.0
## What a socket takes before it is dead.
@export var fltSocketHealth: float = 120.0

@export_group("Desperate")
## Under this share of its health the gun goes, and it runs at whoever hurt it most.
@export_range(0.0, 1.0, 0.05) var fltDesperateUnder: float = 0.35
@export var fltRushes: float = 5.4
## Somebody standing fast this near draws it, metres.
@export var fltDrawn: float = 14.0
## The blow: how near, metres, how long it takes to come down, seconds, its damage, and the rest after it; the longer rest is after one that somebody standing fast took.
@export var fltReach: float = 2.1
@export var fltRaises: float = 0.5
@export var fltBlow: float = 42.0
@export var fltRests: float = 1.0
@export var fltRestsHeld: float = 2.4

@export_group("Words")
@export_multiline var strWakes: String = "You are not on the agenda."
@export_multiline var strMends: String = "Hold still. I will mend you."
@export_multiline var strOpens: String = "There is nobody in that chair."
@export_multiline var strDesperate: String = "The meeting is over."
@export_multiline var strDies: String = "Which of us was that for?"
@export var strGear: String = "the Chairman's gear"


## Its name at the start of a line.
func title() -> String:
	return strName.left(1).to_upper() + strName.substr(1)
