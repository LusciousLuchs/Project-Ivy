extends Node
## Everything Ivy says when she isn't thinking with the local AI. `n` is the companion as
## advertised (data/ivy.json); `d` is what she becomes (data/lines.json).

var d: Dictionary = {}
var n: Dictionary = {}

func _ready() -> void:
	d = JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json"))
	n = JSON.parse_string(FileAccess.get_file_as_string("res://data/ivy.json"))

func get_(k: String):
	return d.get(k)

func pool(k: String, sub = null) -> Array:
	var v = d.get(k, [])
	if sub != null: v = v.get(str(sub), [])
	return v if v is Array else []
