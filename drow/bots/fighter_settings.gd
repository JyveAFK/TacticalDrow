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
@export var fltWalk: float = 2.4
## The team: a guard's comes from fltGungHo.
@export var fltRun: float = 4.6

## Elves: how lightly they move, times the "Grace" slider on Tab, "Movement" (PersonAnimator.fltGrace). 0, for everybody else: as people do. Only how it looks.
@export_range(0.0, 1.5, 0.05) var fltGrace: float = 0.0

## Show them as the first placeholders, built from boxes and hardly moving, instead of the animated people: to compare.
@export var bolBoxes: bool = false

@export_group("Noticing")
## How far they see, metres, and how far to either side of where they look, degrees, until they know you are there.
@export var fltSees: float = 60.0
@export var fltSeesAside: float = 65.0
## Seconds to notice somebody at 5 m and at the end of their sight.
@export var fltNoticeNear: float = 0.25
@export var fltNoticeFar: float = 1.6
## How far off they hear a shot, metres.
@export var fltHears: float = 45.0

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
