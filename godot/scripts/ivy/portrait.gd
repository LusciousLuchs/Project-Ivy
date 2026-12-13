class_name Portrait
extends Control
## Ivy's portrait: one drawing per expression, framed per use, crossfading between them.
## Frames: bust (the whole drawing on the bottom edge), face (zoomed on her face),
## peek (the mascot: her head, a little loose), eyes (only her eyes).

## where her eyes are in each drawing (fractions of width and height) and how far apart
const PICS := {
	"portrait": [0.61, 0.50, 0.26], "affectionate": [0.55, 0.47, 0.30], "playful": [0.54, 0.47, 0.42],
	"happy": [0.46, 0.45, 0.32], "curious": [0.57, 0.51, 0.34], "surprised": [0.57, 0.45, 0.36],
	"anxious": [0.50, 0.52, 0.34], "jealous": [0.53, 0.52, 0.30], "angry": [0.49, 0.48, 0.32],
	"hurt": [0.55, 0.50, 0.30], "depressed": [0.53, 0.53, 0.26], "emotionless": [0.45, 0.39, 0.30],
	"unsettling": [0.50, 0.41, 0.30],
}
const EXPRESSIONS := {
	"neutral": "portrait", "smile": "portrait",
	"affectionate": "affectionate", "love": "affectionate", "shy": "affectionate",
	"playful": "playful", "happy": "happy", "curious": "curious", "surprised": "surprised",
	"anxious": "anxious", "worried": "anxious", "jealous": "jealous", "pout": "jealous", "angry": "angry",
	"hurt": "hurt", "sad": "hurt", "teary": "hurt", "cry": "hurt",
	"depressed": "depressed", "hollow": "depressed", "sleepy": "depressed", "dead": "depressed",
	"emotionless": "emotionless", "stare": "emotionless",
	"unsettling": "unsettling", "yandere": "unsettling", "grin": "unsettling",
}
const ZOOM := {"face": 1.9, "peek": 1.35, "eyes": 0.3}

static var _tex := {}
static func picture(name: String) -> Texture2D:
	if not _tex.has(name): _tex[name] = load("res://art/%s.png" % name)
	return _tex[name]

var frame := "bust"
var expr := "neutral"
var cur := ""
var old := ""
var fade := 1.0        ## 0..1 from old to cur
var talking := false
var follow := true     ## follow Voice's face changes
var red := 0.0
var glitch := 0.0
var _t := 0.0
var mat: ShaderMaterial

func _init(frame_ := "bust", follow_voice := true) -> void:
	frame = frame_
	follow = follow_voice
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/portrait.gdshader")
	mat.set_shader_parameter("fade_edges", 1.0 if frame == "bust" else 0.0)
	material = mat
	if follow:
		Voice.face_changed.connect(set_face)
		Voice.talking.connect(func(on): talking = on)
	if cur == "": set_face(expr)

func set_face(name: String) -> void:
	var instant := name.begins_with("!")
	name = name.trim_prefix("!")
	var pic: String = EXPRESSIONS.get(name, "portrait")
	expr = name if EXPRESSIONS.has(name) else "neutral"
	if mat:
		mat.set_shader_parameter("gray", 1.0 if expr == "dead" else 0.0)
		mat.set_shader_parameter("wet", 1.0 if expr in ["teary", "cry"] else 0.0)
	if pic == cur: return
	old = cur
	cur = pic
	fade = 0.0 if old != "" and not instant else 1.0
	queue_redraw()

func _process(d: float) -> void:
	_t += d
	if fade < 1.0:
		fade = min(1.0, fade + d / 0.25)
	if mat:
		mat.set_shader_parameter("red", red)
		mat.set_shader_parameter("glitch", glitch * Prefs.glitch_k())
		mat.set_shader_parameter("time_s", _t)
	if is_visible_in_tree(): queue_redraw()

func _rect_for(name: String) -> Rect2:
	var tex := picture(name)
	var pw := float(tex.get_width())
	var ph := float(tex.get_height())
	var W := size.x
	var H := size.y
	var p: Array = PICS.get(name, PICS.portrait)
	var s: float
	var x: float
	var y: float
	if frame == "bust":
		s = min(W / pw, H * 0.97 / ph)
		x = (W - pw * s) / 2
		y = H - ph * s
	else:
		var span: float = p[2]
		if frame == "eyes": s = W * ZOOM.eyes / (span * pw)
		else: s = max(W / pw, H / ph) * ZOOM[frame] * (0.32 / span)
		s = max(s, W / pw, H / ph)
		x = W / 2 - p[0] * pw * s
		y = H * (0.5 if frame == "eyes" else 0.42) - p[1] * ph * s
		x = min(0.0, max(W - pw * s, x))
		y = min(0.0, max(H - ph * s, y))
	var r := Rect2(x, y, pw * s, ph * s)
	# breathing, and a little bob while she talks
	if frame == "bust" or frame == "peek":
		var k := 0.0
		var dy := 0.0
		if talking:
			k = 0.004 * (0.5 + 0.5 * sin(_t * 18.5))
			dy = -2.0 * (0.5 + 0.5 * sin(_t * 18.5))
		else:
			k = 0.01 * (0.5 + 0.5 * sin(_t * TAU / 4.2))
		var grow_ := r.size * k
		r = Rect2(r.position.x - grow_.x / 2, r.position.y - grow_.y + dy, r.size.x + grow_.x, r.size.y + grow_.y)
	return r

func _draw() -> void:
	if size.x < 2 or size.y < 2 or cur == "": return
	if old != "" and fade < 1.0:
		draw_texture_rect(picture(old), _rect_for(old), false, Color(1, 1, 1, 1.0 - fade))
	draw_texture_rect(picture(cur), _rect_for(cur), false, Color(1, 1, 1, fade))
