extends Node
## Everything Ivy says when she isn't thinking with the local AI, from data/lines.json.

var d: Dictionary = {}

func _ready() -> void:
	var f := FileAccess.open("res://data/lines.json", FileAccess.READ)
	d = JSON.parse_string(f.get_as_text())

func get_(k: String):
	return d.get(k)

func pool(k: String, sub = null) -> Array:
	var v = d.get(k, [])
	if sub != null: v = v.get(str(sub), [])
	return v if v is Array else []
