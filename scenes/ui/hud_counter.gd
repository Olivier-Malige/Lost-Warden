## Run counter of the side columns: a steel name plate over its value in forged digits.
class_name HudCounter
extends Control

@export var title := ""
var value := "":
	set(text):
		if text != value:
			value = text
			$Value.text = text

func _ready() -> void:
	$Plate/Label.text = title
