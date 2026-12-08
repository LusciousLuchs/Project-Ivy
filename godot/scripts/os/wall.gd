class_name Wall
extends Control
## The desktop's wallpaper: meadow, dusk, sakura, night sky, or her.

var kind := "meadow"
var lv := 0
var _t := 0.0
var _stars: Array = []
var her: Portrait

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 70: _stars.append([rng.randf(), rng.randf() * 0.7, rng.randf_range(0.6, 1.6)])

func setup(k: String, level: int) -> void:
	kind = k
	lv = level
	if k == "her" and her == null:
		her = Portrait.new("face", false)
		her.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		her.modulate = Color(1, 0.8, 0.85, 0.35)
		add_child(her)
		her.set_face("stare")
	elif k != "her" and her:
		her.queue_free()
		her = null
	modulate = Color.WHITE if level < 2 else Color(0.93, 0.9, 0.93) if level == 2 else Color(0.5, 0.4, 0.46)
	queue_redraw()

func _process(d: float) -> void:
	_t += d
	if Engine.get_frames_drawn() % 6 == 0: queue_redraw()

func _grad(cols: Array, stops: Array) -> void:
	var w := size.x
	var h := size.y
	for i in range(cols.size() - 1):
		var y0: float = stops[i] * h
		var y1: float = stops[i + 1] * h
		draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(w, y0), Vector2(w, y1), Vector2(0, y1)]), PackedColorArray([cols[i], cols[i], cols[i + 1], cols[i + 1]]))

func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, col)

func _draw() -> void:
	var w := size.x
	var h := size.y
	if kind == "her":
		var c := Vector2(w / 2, h * 0.4)
		draw_rect(Rect2(Vector2.ZERO, size), Color("#0b0410"))
		for i in range(12, 0, -1):
			var k := float(i) / 12.0
			_ellipse(c, Vector2(w, h) * 0.7 * k, Color("#0b0410").lerp(Color("#3a0f2e"), 1.0 - k))
		return
	var sky := {"meadow": [Color("#bfe2ff"), Color("#ffe3f1"), Color("#fff1e0")], "dusk": [Color("#5b4b8a"), Color("#e88fb0"), Color("#ffcf9e")],
		"sakura": [Color("#ffe0ef"), Color("#ffd0e4"), Color("#fff3f8")], "night": [Color("#141533"), Color("#2a2250"), Color("#3b2d66")]}
	var cols: Array = sky.get(kind, sky.meadow)
	_grad(cols, [0.0, 0.6 if kind == "dusk" else 0.7, 1.0])
	if kind == "night":
		for s in _stars:
			draw_circle(Vector2(s[0] * w, s[1] * h), s[2], Color(1, 1, 1, 0.5 + 0.5 * sin(_t * 1.3 + s[0] * 40)))
	# clouds, drifting
	var dx := sin(_t / 90.0 * PI) * 40
	var ca := 0.15 if kind == "night" else 1.0
	for cl in [[0.15, 0.2, 120, 40], [0.2, 0.17, 90, 30], [0.7, 0.14, 160, 45], [0.76, 0.1, 100, 35], [0.45, 0.32, 130, 38]]:
		_ellipse(Vector2(cl[0] * w + dx, cl[1] * h), Vector2(cl[2], cl[3]) * 0.62, Color(1, 1, 1, 0.85 * ca))
	# hills
	var hills := {"meadow": [Color("#9fe0b8"), Color("#b6ecc8"), Color("#86d4a6")], "dusk": [Color("#4b3a5e"), Color("#5a4670"), Color("#3e2f52")],
		"sakura": [Color("#e8a6c8"), Color("#f0bcd6"), Color("#de94bb")], "night": [Color("#1f2a3a"), Color("#26324a"), Color("#18202e")]}
	var hc: Array = hills.get(kind, hills.meadow)
	var hh := h * 0.38
	_ellipse(Vector2(w * 0.25, h), Vector2(w * 0.6 * 0.6, hh * 0.7 * 1.6), hc[0])
	_ellipse(Vector2(w * 0.75, h), Vector2(w * 0.55 * 0.6, hh * 0.6 * 1.6), hc[1])
	_ellipse(Vector2(w * 0.5, h), Vector2(w * 0.8 * 0.6, hh * 0.4 * 1.6), hc[2])
