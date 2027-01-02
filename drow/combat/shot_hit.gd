class_name ShotHit
extends RefCounted
## One bullet that hit something. Whatever can be hurt has a method take_hit(objHit: ShotHit) and is on layer Combat.INT_LAYER or INT_TEAM_LAYER; it says
## what became of it in enmResult, for the mark in the middle of the screen.

## PLATES: body armour took most of it, and still holds.
enum Result { NOTHING, PLATES, HURT, DOWN }

var vc3At: Vector3 = Vector3.ZERO
var vc3Normal: Vector3 = Vector3.UP
## The way the bullet was going.
var vc3Way: Vector3 = Vector3.FORWARD
var fltDamage: float = 0.0
## The damage to a head is this many times more.
var fltHeadTimes: float = 1.0
## It can't do anything for this long, seconds (RifleSettings.fltStuns).
var fltStuns: float = 0.0
## A sickness, no blow: nobody ducks from it, and it says nothing of where it came from.
var bolSickness: bool = false
## How hard it hits body armour (RifleSettings.fltBreaks). bolInside: armour is no help, as against gas. bolOnPlates: armour took most of it (HitBody).
var fltBreaks: float = 1.0
var bolInside: bool = false
## Fire or an explosion: it gets in everywhere, from whichever side it comes.
var bolBlast: bool = false
var bolOnPlates: bool = false
## Which of the body's shapes it hit.
var intShape: int = 0
## What it hit.
var objStruck: Object
## Who fired it, or null.
var nodBy: HitBody
var enmResult: Result = Result.NOTHING
