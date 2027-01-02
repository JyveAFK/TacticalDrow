class_name FighterSettings
extends Resource
## How well a kind of bot fights. Edit drow/guards/guard.tres and drow/squad/mate.tres in the Inspector. What their rifle does (damage, rate,
## tracer) is in resRifle.

@export var resRifle: RifleSettings

@export_group("Nerve")
## Guards only: how gung-ho they are. 0: keeps to cover near where it stood, walks, and falls back once it is hurt; 0.5: pushes in pairs, one
## covering the other; 1: rushes you alone, whatever it costs. It also decides how fast they run, instead of fltRun. What it does in numbers is
## at the top of drow/guards/corp_guard.gd.
@export_range(0.0, 1.0, 0.05) var fltGungHo: float = 0.5

@export_group("Body")
@export var fltHealth: float = 100.0
## Health that comes back a second, a while after the last hit (0: none).
@export var fltRestores: float = 0.0
## Body armour (drow/guards/body_armour.tres), for a kind that always wears it. Null: none. Guards may be given it by the mission as well.
@export var resPlates: PlateSettings
@export var fltWalk: float = 2.4
## The team: a guard's comes from fltGungHo.
@export var fltRun: float = 4.6

## Elves: how lightly they move, times the "Grace" slider on Tab, "Movement" (PersonAnimator.fltGrace). 0, for everybody else: as people do. Only how it looks.
@export_range(0.0, 1.5, 0.05) var fltGrace: float = 0.0

## Show them as the first placeholders, built from boxes and hardly moving, instead of the animated people: to compare.
@export var bolBoxes: bool = false

@export_group("Resisting")
## The share of it that does nothing to them: 0, all of it counts; 1, none of it does. A snare makes them move slower, a slow notice and shoot slower, and a
## stun (arc gun, lightning wand, shockwave) keeps them from doing anything. For bosses.
@export_range(0.0, 1.0, 0.05) var fltResistsSnare: float = 0.0
@export_range(0.0, 1.0, 0.05) var fltResistsSlow: float = 0.0
## The brain jammer's slow alone, on top of fltResistsSlow.
@export_range(0.0, 1.0, 0.05) var fltResistsJammer: float = 0.0
@export_range(0.0, 1.0, 0.05) var fltResistsStun: float = 0.0

@export_group("Magic in them")
## How much there is for a necromancer's magic tap to take: 1, as in an elf or a mage; 0, none, as in a machine.
@export_range(0.0, 1.0, 0.05) var fltMagic: float = 0.5
## There is life in them that a necromancer can tap: not in a machine.
@export var bolLiving: bool = true

@export_group("Noticing")
## How far they see, metres, and how far to either side of where they look, degrees, until they know you are there.
@export var fltSees: float = 60.0
@export var fltSeesAside: float = 65.0
## Seconds to notice somebody at 5 m and at the end of their sight.
@export var fltNoticeNear: float = 0.25
@export var fltNoticeFar: float = 1.6
## How far off they hear a shot, metres.
@export var fltHears: float = 45.0

@export_group("In a fight")
## How far to either side of where they look they see once they know of you, degrees. 180: all round, as the team does.
@export_range(10.0, 180.0, 1.0) var fltSeesAsideAlert: float = 180.0
## The fastest they turn, degrees a second. 0: almost at once, as the team does.
@export var fltTurns: float = 0.0
## How near they hear somebody behind them run and walk, metres, and a third of it through a wall; crouched makes no noise. 0: not at all.
@export var fltHearsRun: float = 0.0
@export var fltHearsWalk: float = 0.0
## After a blink they stare at where you were for so long, seconds, and see you nowhere else unless you make a noise. Then they look about.
@export var fltFooledFor: float = 0.0
## Guards: having lost you any other way, they watch where you went for so long, seconds, before they look about.
@export var fltWatches: float = 5.0
## Guards: they look behind them first, instead of last.
@export var bolBehindFirst: bool = false

@export_group("Shooting")
## How far off the shots go, degrees: when they have only just seen somebody, and once they have had them in sight for fltSettles seconds.
@export var fltFirst: float = 5.5
@export var fltBest: float = 1.7
@export var fltSettles: float = 2.2
## Added at somebody running, and while walking themselves, degrees.
@export var fltAtRunner: float = 1.5
@export var fltWalking: float = 1.8
## From seeing somebody to the first shot, seconds.
@export var fltReacts: float = 0.45
@export var intBurstLeast: int = 3
@export var intBurstMost: int = 5
@export var fltPauseLeast: float = 0.5
@export var fltPauseMost: float = 1.2

@export_group("Cover")
## How far away they like whoever they fight, metres. A guard: less if it is gung-ho, more if not.
@export var fltLikes: float = 14.0
## Seconds out of cover, and back in it, at a time.
@export var fltOutLeast: float = 1.4
@export var fltOutMost: float = 2.8
@export var fltInLeast: float = 0.7
@export var fltInMost: float = 1.8
## How long they keep to one place before looking for another.
@export var fltStayLeast: float = 6.0
@export var fltStayMost: float = 12.0
