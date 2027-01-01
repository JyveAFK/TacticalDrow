class_name NtPatch
extends Resource
## One synth sound: oscillators into a filter into an envelope, like a small 80s analogue synth. NtVoice
## plays it once per few keys into a sample, and the tracker plays the sample at other pitches, as an
## Amiga would.

## When the mouth goes on to its next vowel: through all of them and back in each swing of the wobble, or one further with each note.
enum Talk { EACH_SWING, EACH_NOTE }

@export var strName: String = ""
## Loudness in the mix.
@export var fltGain: float = 0.5

@export_group("Oscillators")
@export var fltSaw: float = 1.0
@export var fltPulse: float = 0.0
@export var fltTriangle: float = 0.0
@export var fltSine: float = 0.0
## A square wave one octave down.
@export var fltSub: float = 0.0
@export var fltNoise: float = 0.0
## Copies of the saw and pulse, spread over this many cents.
@export var intUnison: int = 1
@export var fltDetune: float = 12.0
## Share of each cycle the pulse is up, and how far and how fast that moves.
@export_range(0.05, 0.95) var fltPulseWidth: float = 0.5
@export var fltPulseMove: float = 0.0
@export var fltPulseMoveHz: float = 0.5
## Bells and electric pianos: a second sine, at fltFmRatio times the pitch, bends the sine.
@export var fltFmRatio: float = 0.0
@export var fltFmDepth: float = 0.0
@export var fltFmDecay: float = 0.4

@export_group("Filter")
@export var fltCutoffHz: float = 4000.0
## How far the filter follows the key: 1 is all the way.
@export_range(0.0, 1.0) var fltKeyFollow: float = 0.4
@export_range(0.0, 0.95) var fltResonance: float = 0.15
## Octaves the envelope opens the filter by.
@export var fltFilterEnv: float = 0.0
@export var fltFilterAttack: float = 0.002
@export var fltFilterDecay: float = 0.25
@export_range(0.0, 1.0) var fltFilterSustain: float = 0.0
@export var fltDrive: float = 1.0

@export_group("Loudness over time")
@export var fltAttack: float = 0.003
@export var fltDecay: float = 0.5
@export_range(0.0, 1.0) var fltSustain: float = 1.0
@export var fltRelease: float = 0.08
## Length of the sample, seconds. With bolLoop its last part goes round for as long as the note is held.
@export var fltSeconds: float = 1.0
@export var bolLoop: bool = false

@export_group("Wobble")
## How far a filter closes and opens in time with the beat, octaves. 0: there is none.
@export_range(0.0, 8.0) var fltWobble: float = 0.0
## Swings a beat: 1 a quarter note, 2 an eighth, 3 triplets, 0.25 once a bar. A style can give each step another.
@export_range(0.03, 8.0) var fltWobbleSpeed: float = 2.0
## How high it opens.
@export var fltWobbleHz: float = 4000.0
@export_range(0.0, 0.95) var fltWobbleResonance: float = 0.3

@export_group("Mouth")
## The vowels it says, from a, e, i, o and u. Empty: none.
@export var strVowels: String = ""
## How much of the sound goes through the mouth.
@export_range(0.0, 1.0) var fltMouth: float = 0.0
@export var enmTalk: Talk = Talk.EACH_SWING
## 1 is a man's throat, 1.2 a woman's or an elf's; below 1 is something big.
@export_range(0.5, 2.0) var fltThroat: float = 1.0
## Distortion after the wobble and the mouth, which makes them growl.
@export_range(0.0, 5.0) var fltBite: float = 0.0

@export_group("Old hardware")
## 8 is an Amiga sample; 0 leaves it clean.
@export var intBits: int = 0
## Below 1, the sample is made at a lower rate, for a duller, grittier sound.
@export_range(0.2, 1.0) var fltRate: float = 1.0

## A WAV that is played in its place. Set by NtComposer from the style, and kept in a saved song.
@export_storage var resWav: NtWav
