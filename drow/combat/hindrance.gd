class_name Hindrance
extends RefCounted
## What holds somebody back for a while: a snare makes them walk and run slower, a slow makes them notice, turn, shoot and load slower. Both at once count both.
## Everybody's HitBody has one (objHinders), yours and the team's too, so it doesn't matter who does it to whom. How little it does to them is arrResists.
## Who asks: Bot (legs), Fighter (wits), PlayerPace and Rifle for you. Who does it: SnareField, Spells. Stunning is Fighter.stun().

enum Kind { SNARE, SLOW }

## By Kind: how much slower, 0 to 1, for how much longer, seconds, and the share of it that does nothing to them, 0 to 1 (FighterSettings).
var arrShare: Array[float] = [0.0, 0.0]
var arrLeft: Array[float] = [0.0, 0.0]
var arrResists: Array[float] = [0.0, 0.0]
## The same for a brain jammer's slow alone, on top of that.
var fltResistsJammer: float = 0.0


## False: it does nothing to them. The stronger of two of a kind counts, and the longer.
func put(enmKind: Kind, fltShare: float, fltFor: float) -> bool:
	fltShare *= 1.0 - arrResists[enmKind]
	if fltShare <= 0.0:
		return false
	arrShare[enmKind] = maxf(fltShare, arrShare[enmKind]) if arrLeft[enmKind] > 0.0 else fltShare
	arrLeft[enmKind] = maxf(arrLeft[enmKind], fltFor)
	return true


## A brain jammer's slow: some are proof against that alone.
func jam(fltShare: float, fltFor: float) -> bool:
	return put(Kind.SLOW, fltShare * (1.0 - fltResistsJammer), fltFor)


func is_on(enmKind: Kind) -> bool:
	return arrLeft[enmKind] > 0.0


## How fast they still go, and how fast they still think and handle a gun: 1 as ever.
func legs() -> float:
	return 1.0 - arrShare[Kind.SNARE] if is_on(Kind.SNARE) else 1.0


func wits() -> float:
	return 1.0 - arrShare[Kind.SLOW] if is_on(Kind.SLOW) else 1.0


func tick(fltDelta: float) -> void:
	for intI: int in range(arrLeft.size()):
		arrLeft[intI] = maxf(arrLeft[intI] - fltDelta, 0.0)


func clear() -> void:
	arrLeft.fill(0.0)
