class_name Prefs
## The player's own settings (display and sound), out of the story: kept in user://settings.cfg, apart from the
## save, so a new game or an ending doesn't reset them. Applied at start and whenever one changes.

const FILE := "user://settings.cfg"
const MODES := ["windowed", "fullscreen", "borderless"]
const MODE_NAMES := ["Windowed", "Fullscreen", "Borderless fullscreen"]
const UI_MIN := 0.75   # the UI scale, on top of fitting the computer to the window
const UI_MAX := 1.75
const LEAST := Vector2(800, 500)   # the computer is never laid out smaller than this
const GLITCH := [1.0, 0.35, 0.0]
const GLITCH_NAMES := ["Full", "Gentle", "Off"]
const BASE := Vector2(1280, 800)    # what the screens are laid out for
const AUDIO := [["master", "Main volume"], ["voice", "Ivy's voice"], ["fx", "Computer sounds"], ["eerie", "Atmosphere"]]

static var v := {
	"mode": "windowed", "ui": 1.0, "vsync": true, "glitch": 0,
	"master": 1.0, "voice": 1.0, "fx": 1.0, "eerie": 1.0,
}
static var _hooked := false
static var _windowed_size := Vector2i.ZERO

static func load_cfg() -> void:
	var c := ConfigFile.new()
	if c.load(FILE) == OK:
		for k in v.keys():
			v[k] = c.get_value("prefs", k, v[k])
	if not v.mode in MODES: v.mode = "windowed"

static func save() -> void:
	var c := ConfigFile.new()
	for k in v.keys(): c.set_value("prefs", k, v[k])
	c.save(FILE)

static func set_value(k: String, x) -> void:
	v[k] = x
	save()
	apply()

static func glitch_k() -> float:
	return GLITCH[clampi(int(v.glitch), 0, 2)]

static func gain(ch: String) -> float:
	return float(v.get(ch, 1.0))

static func apply() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null: return
	var win := tree.root
	if not _hooked:
		_hooked = true
		win.size_changed.connect(_fit)
	# display
	var want := DisplayServer.WINDOW_MODE_WINDOWED
	match v.mode:
		"fullscreen": want = DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		"borderless": want = DisplayServer.WINDOW_MODE_FULLSCREEN
	var now := DisplayServer.window_get_mode()
	var was_windowed := now == DisplayServer.WINDOW_MODE_WINDOWED or now == DisplayServer.WINDOW_MODE_MAXIMIZED
	if now != want and not (want == DisplayServer.WINDOW_MODE_WINDOWED and now == DisplayServer.WINDOW_MODE_MAXIMIZED):
		if was_windowed: _windowed_size = DisplayServer.window_get_size()
		DisplayServer.window_set_mode(want)
		if want == DisplayServer.WINDOW_MODE_WINDOWED and _windowed_size != Vector2i.ZERO:
			DisplayServer.window_set_size(_windowed_size)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync else DisplayServer.VSYNC_DISABLED)
	_fit()
	# sound: everything goes through the master bus; the parts are mixed in Sfx
	var m := clampf(float(v.master), 0.0, 1.0)
	AudioServer.set_bus_mute(0, m <= 0.001)
	AudioServer.set_bus_volume_db(0, linear_to_db(max(m, 0.001)))

## the size of everything: the computer fitted to the window (never smaller than it was made for), times the UI scale,
## but never so big that it's laid out smaller than LEAST
static func _fit() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null: return
	var win := tree.root
	var px := Vector2(win.size)   # what is actually drawn (the system can lag behind)
	if px.x <= 0 or px.y <= 0: return
	var fit: float = max(1.0, min(px.x / BASE.x, px.y / BASE.y))
	var s: float = fit * clampf(float(v.ui), UI_MIN, UI_MAX)
	s = clampf(s, 0.5, min(px.x / LEAST.x, px.y / LEAST.y))
	if absf(win.content_scale_factor - s) > 0.001: win.content_scale_factor = s
	if OS.get_environment("IVY_PREFSDBG") != "": print("PREFS mode=%d window=%s scale=%.2f" % [DisplayServer.window_get_mode(), px, s])

## F11 / Alt+Enter
static func toggle_fullscreen() -> void:
	set_value("mode", "windowed" if v.mode != "windowed" else "borderless")
