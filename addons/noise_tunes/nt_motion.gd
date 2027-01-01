class_name NtMotion
extends RefCounted
## What moves while a note of an NtPatch sounds: a mouth that says its vowels, a filter that wobbles in time with the beat, and a last bite of distortion.
## NtRenderJob has one for each channel whose patch wants it, and sends the channel's sound through it, so it keeps time at any pitch and tempo.

## The first three formants of each vowel, Hz, for a grown man's throat, and how loud each is.
const DIC_VOWELS: Dictionary[String, Vector3] = {
	"a": Vector3(730.0, 1090.0, 2440.0), "e": Vector3(530.0, 1840.0, 2480.0), "i": Vector3(270.0, 2290.0, 3010.0),
	"o": Vector3(570.0, 840.0, 2410.0), "u": Vector3(300.0, 870.0, 2240.0)}
const VC3_LEVELS: Vector3 = Vector3(1.0, 1.1, 0.8)
## How narrow the formants are, and what makes up for all they leave out.
const FLT_NARROW: float = 0.14
const FLT_MAKE_UP: float = 2.6
## Everything is worked out anew once per this many samples.
const INT_BLOCK: int = 32
## The mouth takes this long to go to another vowel, seconds.
const FLT_GLIDE: float = 0.045
## What is lower than this passes by it all, or the bass would lose its weight, Hz.
const FLT_LOW_HZ: float = 150.0

var resPatch: NtPatch
var fltRate: float
## Frames in a beat.
var fltBeat: float
## Swings a beat now, and where in one it is, 0 to 1.
var fltSpeed: float
var fltPhase: float = 0.0
var intNotes: int = -1
var arrVowels: Array[Vector3] = []
var vc3Mouth: Vector3
var vc3Way: Vector3
## The filters: two states each for the formants and the wobble, and the two poles of the low pass.
var pckStates: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var fltS1: float = 0.0
var fltS2: float = 0.0
var fltLow1: float = 0.0
var fltLow2: float = 0.0


func _init(resNewPatch: NtPatch, fltNewRate: float, fltNewBeat: float) -> void:
	resPatch = resNewPatch
	fltRate = fltNewRate
	fltBeat = fltNewBeat
	fltSpeed = resPatch.fltWobbleSpeed
	for strVowel: String in resPatch.strVowels.to_lower():
		if DIC_VOWELS.has(strVowel):
			arrVowels.append(DIC_VOWELS[strVowel] * resPatch.fltThroat)
	if not arrVowels.is_empty():
		vc3Mouth = arrVowels[0]


static func is_wanted(resOf: NtPatch) -> bool:
	return resOf.fltWobble > 0.0 or resOf.fltBite > 0.0 or (resOf.fltMouth > 0.0 and not resOf.strVowels.is_empty())


## A new note: the wobble starts again, and the mouth goes on to its next vowel.
func strike() -> void:
	intNotes += 1
	fltPhase = 0.0


## From here on so many swings a beat.
func set_speed(fltSwings: float) -> void:
	fltSpeed = fltSwings
	fltPhase = 0.0


func _vowel(fltSwing: float) -> Vector3:
	if resPatch.enmTalk == NtPatch.Talk.EACH_NOTE:
		return arrVowels[maxi(intNotes, 0) % arrVowels.size()]
	var fltAt: float = fltSwing * float(arrVowels.size() - 1)
	var intFrom: int = mini(int(fltAt), arrVowels.size() - 1)
	return arrVowels[intFrom].lerp(arrVowels[mini(intFrom + 1, arrVowels.size() - 1)], fltAt - float(intFrom))


## Changes the sound in place, and returns it.
func run(pckSound: PackedFloat32Array) -> PackedFloat32Array:
	var fltMouth: float = resPatch.fltMouth if not arrVowels.is_empty() else 0.0
	var fltDry: float = 1.0 - fltMouth
	var bolWobble: bool = resPatch.fltWobble > 0.0
	var fltBite: float = resPatch.fltBite
	var fltLowCut: float = 1.0 - exp(-TAU * FLT_LOW_HZ / fltRate)
	var fltK: float = 2.0 - 2.0 * resPatch.fltWobbleResonance
	var fltGlide: float = 1.0 - exp(-float(INT_BLOCK) / (FLT_GLIDE * fltRate))
	var fltTop: float = fltRate * 0.45
	var intFrom: int = 0
	while intFrom < pckSound.size():
		var intTo: int = mini(intFrom + INT_BLOCK, pckSound.size())
		# Closed at the start of each swing, open in its middle.
		var fltSwing: float = 0.5 - 0.5 * cos(TAU * fltPhase)
		fltPhase = fposmod(fltPhase + fltSpeed * float(intTo - intFrom) / fltBeat, 1.0)
		var vc3G: Vector3 = Vector3.ZERO
		if fltMouth > 0.0:
			vc3Mouth = vc3Mouth.lerp(_vowel(fltSwing), fltGlide)
			vc3G = Vector3(tan(PI * minf(vc3Mouth.x, fltTop) / fltRate), tan(PI * minf(vc3Mouth.y, fltTop) / fltRate), tan(PI * minf(vc3Mouth.z, fltTop) / fltRate))
		var fltG: float = tan(PI * clampf(resPatch.fltWobbleHz * pow(2.0, resPatch.fltWobble * (fltSwing - 1.0)), 40.0, fltTop) / fltRate)
		var fltA1: float = 1.0 / (1.0 + fltG * (fltG + fltK))
		for intAt: int in range(intFrom, intTo):
			var fltX: float = pckSound[intAt]
			fltLow1 += (fltX - fltLow1) * fltLowCut
			fltLow2 += (fltLow1 - fltLow2) * fltLowCut
			if fltMouth > 0.0:
				var fltSaid: float = 0.0
				for intBand: int in 3:
					var fltBand: float = vc3G[intBand]
					var fltOne: float = pckStates[intBand * 2]
					var fltTwo: float = pckStates[intBand * 2 + 1]
					var fltV1: float = (fltOne + fltBand * (fltX - fltTwo)) / (1.0 + fltBand * (fltBand + FLT_NARROW))
					var fltV2: float = fltTwo + fltBand * fltV1
					pckStates[intBand * 2] = 2.0 * fltV1 - fltOne
					pckStates[intBand * 2 + 1] = 2.0 * fltV2 - fltTwo
					fltSaid += fltV1 * VC3_LEVELS[intBand]
				fltX = fltX * fltDry + fltSaid * FLT_NARROW * FLT_MAKE_UP * fltMouth
			if bolWobble:
				var fltV1: float = (fltS1 + fltG * (fltX - fltS2)) * fltA1
				var fltV2: float = fltS2 + fltG * fltV1
				fltS1 = 2.0 * fltV1 - fltS1
				fltS2 = 2.0 * fltV2 - fltS2
				fltX = fltV2
			if fltBite > 0.0:
				fltX = tanh(fltX * (1.0 + fltBite * 3.0)) * 0.8
			pckSound[intAt] = fltX + fltLow2 * 0.7
		intFrom = intTo
	return pckSound
