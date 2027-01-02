class_name RadioTalk
extends Resource
## What any clan's guards say on their radio (GuardRadio), and when they get nervous. Edit drow/raid/radio_talk.tres in the Inspector. What they say about their own bosses is the clan's:
## ClanLore.arrGossip and arrFears. One talk is a few lines, one under the other: two people in turn. Keep a line under 90 letters. {post} is whoever doesn't answer: "41-3", "41-3 and 41-5" or "Floor 41".

@export_group("Nerves")
## The first who doesn't answer makes them uneasy. Nervous and scared: from this share of those who were left when you took the radio, 0 to 1.
@export_range(0.0, 1.0, 0.05) var fltNervous: float = 0.2
@export_range(0.0, 1.0, 0.05) var fltScared: float = 0.45
## Somebody who fell is called this much later, seconds.
@export var fltMissed: float = 10.0
## Between two talks, calm and scared, seconds.
@export var vc2Between: Vector2 = Vector2(22.0, 12.0)
## How long a line stays: this, and so much for each letter, seconds.
@export var fltLine: float = 1.5
@export var fltLetter: float = 0.04

@export_group("Nobody answers")
@export_multiline var arrCallsCalm: Array[String] = []
@export_multiline var arrCallsUneasy: Array[String] = []
@export_multiline var arrCallsNervous: Array[String] = []
@export_multiline var arrCallsScared: Array[String] = []

@export_group("Talk")
@export_multiline var arrUneasy: Array[String] = []
@export_multiline var arrNervous: Array[String] = []
@export_multiline var arrScared: Array[String] = []
## The last one in the building.
@export_multiline var arrAlone: Array[String] = []


## By GuardRadio.Nerves.
func calls(intNerves: int) -> Array[String]:
	return ([arrCallsCalm, arrCallsUneasy, arrCallsNervous, arrCallsScared] as Array[Array])[intNerves]


func talks(intNerves: int) -> Array[String]:
	return ([[] as Array[String], arrUneasy, arrNervous, arrScared] as Array[Array])[intNerves]
