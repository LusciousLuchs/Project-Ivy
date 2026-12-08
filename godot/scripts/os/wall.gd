class_name Wall
extends Control
## The desktop's wallpaper, Plasma-style: soft gradients cut by big see-through planes.
## The kinds keep their old names (saves and Settings use them): meadow (the blue default), dusk, sakura,
## night (with stars), or her.

## each kind: the four corners (top left, top right, bottom left, bottom right) and its light, mid and deep tones
const KINDS := {
	"meadow": {"tl": "#0e2442", "tr": "#164a80", "bl": "#1b72b8", "br": "#55c2ee", "light": "#a8e6ff", "mid": "#3daee9", "deep": "#081a33", "glow": "#7fd8ff"},
	"dusk": {"tl": "#160d2e", "tr": "#3a1d5c", "bl": "#86366f", "br": "#f2995b", "light": "#ffd5a8", "mid": "#d75d7c", "deep": "#100822", "glow": "#ffb27a"},
	"sakura": {"tl": "#fbe3ee", "tr": "#f4c3da", "bl": "#e897c0", "br": "#b96aa8", "light": "#ffffff", "mid": "#f3a3c7", "deep": "#8e4682", "glow": "#fff0f6"},
	"night": {"tl": "#02040a", "tr": "#081022", "bl": "#0b152c", "br": "#162a55", "light": "#6f97e0", "mid": "#22407a", "deep": "#000000", "glow": "#3a63b8"},
}
## the planes, in screen fractions: [x, y, tone, alpha] per corner
const FACETS := [
	[[0.0, 0.0, "deep", 0.55], [0.66, 0.0, "deep", 0.0], [0.0, 0.8, "deep", 0.0]],
	[[0.0, 0.62, "light", 0.2], [1.0, 0.06, "light", 0.0], [1.0, 0.34, "light", 0.1], [0.0, 1.0, "light", 0.0]],
	[[0.16, 1.0, "mid", 0.6], [1.0, 0.2, "mid", 0.45], [1.0, 0.5, "mid", 0.0], [0.44, 1.0, "mid", 0.0]],
	[[0.31, 1.0, "light", 0.38], [1.0, 0.5, "light", 0.3], [1.0, 0.565, "light", 0.02], [0.36, 1.0, "light", 0.08]],
	[[0.58, 1.0, "deep", 0.0], [1.0, 0.66, "deep", 0.0], [1.0, 1.0, "deep", 0.38]],
	[[0.52, 0.0, "light", 0.0], [0.86, 0.0, "light", 0.2], [0.7, 0.46, "light", 0.0]],
	[[0.0, 0.3, "mid", 0.0], [0.38, 0.54, "mid", 0.06], [0.0, 0.72, "mid", 0.3]],
	[[0.66, 1.0, "light", 0.0], [1.0, 0.8, "light", 0.16], [1.0, 1.0, "light", 0.04]],
]

var kind := "meadow"
var lv := 0
var _t := 0.0
var _stars: Array = []
var her: Portrait

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 90: _stars.append([rng.randf(), rng.randf() * 0.75, rng.randf_range(0.5, 1.4)])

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
	if kind == "night" and Engine.get_frames_drawn() % 6 == 0: queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED: queue_redraw()

func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, col)

static var _glow_tex: GradientTexture2D

## a soft round glow
func _glow(c: Vector2, r: float, col: Color) -> void:
	if _glow_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.33), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.035), Color(1, 1, 1, 0)])
		_glow_tex = GradientTexture2D.new()
		_glow_tex.gradient = g
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5)
		_glow_tex.fill_to = Vector2(1.0, 0.5)
		_glow_tex.width = 256
		_glow_tex.height = 256
	draw_texture_rect(_glow_tex, Rect2(c - Vector2(r, r * 0.8), Vector2(r, r * 0.8) * 2), false, col)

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
	var p: Dictionary = KINDS.get(kind, KINDS.meadow)
	# the gradient: each corner its own colour
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([Color(p.tl), Color(p.tr), Color(p.br), Color(p.bl)]))
	_glow(Vector2(w * 0.8, h * 0.3), h * 0.55, Color(p.glow, 0.9))
	if kind == "night":
		for s in _stars:
			var tw := 0.45 + 0.4 * sin(_t * 1.3 + s[0] * 40)
			draw_circle(Vector2(s[0] * w, s[1] * h), s[2], Color(1, 1, 1, tw), true, -1, true)
	# the planes
	for f in FACETS:
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		for v in f:
			pts.append(Vector2(v[0] * w, v[1] * h))
			cols.append(Color(Color(p[v[2]]), v[3]))
		draw_polygon(pts, cols)
	# a hairline along the bright plane's edge, as the Plasma wallpapers have
	draw_line(Vector2(0.31 * w, h), Vector2(w, 0.5 * h), Color(Color(p.light), 0.35), 1.2, true)
