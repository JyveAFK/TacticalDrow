class_name HoldSettings
extends Resource
## What the guards' own Suppressors do to you and the team: the mage's snare and slow, the tech one's foam and brain jammer. Edit drow/guards/holds.tres in the Inspector. Your own team's are in
## MagicSettings. Everything here can be got out of: it is seen coming, and hitting whoever does it breaks it.

const STR_FILE: String = "res://drow/guards/holds.tres"

## No more of them than this among the guards that are put somewhere at once.
@export_range(0, 4) var intMost: int = 2
## Between two things they put down, whoever does it, seconds: so you are never held all the time.
@export var fltEvery: float = 6.0
## They do it to somebody between these, metres, whom they have seen for so long, seconds.
@export var vc2Far: Vector2 = Vector2(3.0, 20.0)
@export var fltSeenFor: float = 0.7
## Hit while the hand is up, or stunned or blinded, they lose what they were at, and do nothing of it for so long, seconds.
@export var fltBroken: float = 3.0

@export_group("The mage's")
## What a full pool holds, and how long that takes to fill, seconds. Once a necromancer has tapped the magic in them it is over.
@export var fltMana: float = 100.0
@export var fltRefill: float = 40.0
@export var fltSnareCost: float = 40.0
@export var fltSlowCost: float = 40.0
## The hand is up for so long, seconds, with a ring on the floor where it will be.
@export var fltCastTakes: float = 1.2
## The thorns: how far from the middle, metres, how long, seconds, and how much slower you move, per cent. They wither when the mage goes down.
@export var fltSnareReach: float = 3.0
@export var fltSnareLasts: float = 9.0
@export var fltSnareBy: float = 55.0
## The slow: whoever is that near when it goes off reacts, shoots and loads so much slower, per cent, for so long, wherever they go.
@export var fltSlowReach: float = 4.0
@export var fltSlowLasts: float = 6.0
@export var fltSlowBy: float = 40.0

@export_group("The tech one's")
## Cans of foam each, how long the throw takes, seconds, and the patch. Foam stays when whoever threw it goes down.
@export var intCans: int = 2
@export var fltThrowTakes: float = 0.8
@export var fltFoamReach: float = 3.0
@export var fltFoamLasts: float = 11.0
@export var fltFoamBy: float = 55.0
## The brain jammer on their back: how far it works, through walls too, metres; how long it whines before, how long it goes on, and until it can again, seconds; and how much slower you react, per cent.
@export var fltJamReach: float = 9.0
@export var fltJamWarms: float = 1.5
@export var fltJamLasts: float = 7.0
@export var fltJamCools: float = 20.0
@export var fltJamBy: float = 40.0

static var resShared: HoldSettings


static func shared() -> HoldSettings:
	if resShared == null:
		resShared = load(STR_FILE) as HoldSettings
	return resShared
