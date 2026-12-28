class_name DialogueSequenceData
extends Resource
## Holds an original anime story cutscene / dialogue sequence.
## Each line in `lines` is a Dictionary:
## { "speaker": String, "title": String, "portrait": String, "side": "left"|"right", "text": String }

@export var id: String = ""
@export var chapter_label: String = ""
@export var backdrop_path: String = "res://assets/art/backgrounds/bg_sky_citadel.png"
@export var lines: Array = []
