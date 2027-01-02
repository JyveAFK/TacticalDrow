class_name PlayerPace
extends RefCounted
## How you move: a careful walk, slower crouched and while you aim, and running for as long as your stamina lasts. Out of breath you walk, and your aim
## wanders, until you have caught it; then running takes a new press of the key. Whoever carries it (DrowPlayer, RangePlayer) calls drive() each tick, after
## setting the walker's vc3Move and bolRun, and adds shake() to the view. The numbers are PaceSettings', read each tick, so the sliders work at once.

## How quickly the shaking comes, a second.
const FLT_SHAKE_COMES: float = 3.0
## Faster than your walk by this much counts as running, metres a second.
const FLT_RUNNING: float = 0.5

var resPace: PaceSettings = PaceSettings.shared()
## Everything you do on foot goes this many times as fast: for magic that speeds you up (or slows you down), later.
var fltBoost: float = 1.0
## The share of it a snare leaves you (Hindrance). The team doesn't wait for it.
var fltLegs: float = 1.0
## Your breath lasts this many times as long (Boosts).
var fltBreath: float = 1.0
## What you carry: 1, or less with a heavy gun.
var fltCarry: float = 1.0
## Rested (1) to nothing left (0).
var fltStamina: float = 1.0
var bolWinded: bool = false
## The key has been held since before you ran out of breath.
var bolSpent: bool = false
## Your aim wanders: 0 to 1.
var fltShake: float = 0.0
var fltClock: float = 0.0


## Rested again: you have only just come, or are in another body.
func rest() -> void:
	fltStamina = 1.0
	bolWinded = false
	bolSpent = false
	fltShake = 0.0


func walk_speed() -> float:
	return resPace.fltWalk * fltBoost * fltCarry


## Never slower than walking, whatever the sliders say.
func run_speed() -> float:
	return maxf(resPace.fltRun, resPace.fltWalk) * fltBoost * fltCarry


## Whether somebody going this fast is running: to be heard, and for the team to hurry.
func is_run(fltSpeed: float) -> bool:
	return fltSpeed > walk_speed() + minf(FLT_RUNNING, (run_speed() - walk_speed()) * 0.5)


## fltLow: standing (0) to crouched (1). bolCanRun: not busy with something else.
func drive(nodWalker: WalkController, nodRifle: Rifle, fltLow: float, bolCanRun: bool, fltDelta: float) -> void:
	fltCarry = nodRifle.resSettings.fltCarry if nodRifle != null else 1.0
	var bolWants: bool = nodWalker.bolRun
	bolSpent = bolWinded or (bolSpent and bolWants)
	var bolMoves: bool = nodWalker.vc3Move.length() > 0.1
	nodWalker.bolRun = bolWants and bolCanRun and not bolSpent and fltLow < 0.5
	if nodWalker.bolRun and bolMoves:
		fltStamina = maxf(fltStamina - fltDelta / maxf(resPace.fltStamina * fltBreath, 0.1), 0.0)
		if fltStamina <= 0.0:
			bolWinded = true
			bolSpent = true
			nodWalker.bolRun = false
	else:
		fltStamina = minf(fltStamina + fltDelta / maxf(resPace.fltRecover, 0.1), 1.0)
		bolWinded = bolWinded and fltStamina < resPace.fltCaught
	fltShake = move_toward(fltShake, 1.0 - fltStamina / resPace.fltCaught if bolWinded else 0.0, FLT_SHAKE_COMES * fltDelta)
	var fltGoes: float = lerpf(resPace.fltWalk, resPace.fltCrouch, fltLow)
	if nodRifle != null:
		fltGoes = minf(fltGoes, nodRifle.aimed_walk(resPace.fltWalk, resPace.fltAim))
	nodWalker.fltWalkSpeed = fltGoes * fltBoost * fltCarry * fltLegs
	nodWalker.fltRunSpeed = run_speed() * fltLegs
	# The walker has one number for both: whichever it is doing now.
	var vc3Flat: Vector3 = Vector3(nodWalker.velocity.x, 0.0, nodWalker.velocity.z)
	var vc3Want: Vector3 = nodWalker.vc3Move.limit_length(1.0) * (nodWalker.fltRunSpeed if nodWalker.bolRun else nodWalker.fltWalkSpeed)
	var bolSlows: bool = vc3Want.length() < vc3Flat.length() - 0.05 or vc3Want.dot(vc3Flat) < 0.0
	nodWalker.fltAcceleration = walk_speed() / maxf(resPace.fltStop if bolSlows else resPace.fltStart, 0.02)


## How far off your view is from heavy breathing (x: to the left, y: up), radians. Once a frame.
func shake(fltDelta: float) -> Vector2:
	fltClock = fmod(fltClock + fltDelta, 1000.0)
	if fltShake <= 0.0:
		return Vector2.ZERO
	# Up and down with each breath, and a slower drift to the sides that never quite repeats.
	var vc2Way: Vector2 = Vector2(0.45 * sin(fltClock * 2.3) + 0.3 * sin(fltClock * 5.1), 0.75 * sin(fltClock * 5.6) + 0.25 * sin(fltClock * 3.1))
	return vc2Way * deg_to_rad(resPace.fltShakeDeg) * fltShake
