extends Control
## Haven OS: boot, setup, login, the desktop, and the loop that keeps Ivy alive (or doesn't).

var os: Haven
var boot: Control
var _next_idle := 0
var _last_seen := 0
var _next_dying := 0
var _hidden_at := 0
var _blocked_once := false
var _quit_asked := false
var _here := true

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().auto_accept_quit = false
	Prefs.load_cfg()
	Prefs.apply()
	Look.fonts()
	theme = Look.build(0)
	RenderingServer.set_default_clear_color(Color.BLACK)
	boot = Control.new()
	boot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(boot)
	if OS.get_environment("IVY_SHOT") != "" and (OS.get_environment("IVY_TEST") == "" or Game.boot_to == "menu" or OS.get_environment("IVY_SHOT_EARLY") != ""):
		get_tree().create_timer(float(OS.get_environment("IVY_SHOT_AT"))).timeout.connect(func(): _shot(OS.get_environment("IVY_SHOT")))
	_start()

func _start() -> void:
	var saved := Game.load_save()
	var test := OS.get_environment("IVY_TEST")   # developer screenshots: "name" skips boot and setup
	if Game.broken != "" and test == "" and Game.boot_to == "" and not Game.splashed:
		Game.splashed = true
		await _studio_splash()
	if Game.broken != "":
		_broken_save()
		return
	Mind.load_cfg()
	Mind.probe()
	var up := Updater.new()   # the Windows build: a newer build is installed during boot
	add_child(up)
	up.check()
	var to := Game.boot_to
	Game.boot_to = ""
	if (test == "" or to == "menu") and to != "desktop":
		if not Game.splashed:
			Game.splashed = true
			await _studio_splash()
		await up.settled(3.0)
		if up.state == "found": await _updating(up)
		await _main_menu()
		saved = Game.load_save()
	if test == "" or to == "menu": await _bios(saved)
	if to == "desktop" or test != "":
		await up.settled(3.0)
		if up.state == "found": await _updating(up)
	if saved.is_empty() and test != "": Game.s = Game.new_state(test)
	elif saved.is_empty():
		var legacy := Game.old_save()
		Game.s = await _setup(legacy)
	else:
		Game.s = Game.migrate(saved)
	# developer: IVY_PRESENCE (or the older IVY_INFECT) and IVY_DAY set where the story is
	var dbg := OS.get_environment("IVY_PRESENCE") if OS.get_environment("IVY_PRESENCE") != "" else OS.get_environment("IVY_INFECT")
	if dbg != "": Game.s.presence = float(dbg)
	if (dbg != "" and float(dbg) >= Game.STAGE_PRESENCE[1]) or OS.get_environment("IVY_STAGE") != "": Game.s.awake = max(1, int(Game.s.get("awake", 0)))
	if OS.get_environment("IVY_DAY") != "": Game.s.day = int(OS.get_environment("IVY_DAY"))
	if OS.get_environment("IVY_AWAY") != "":  # hours since the last visit, real time
		Game.s.lastSeen = U.now() - int(float(OS.get_environment("IVY_AWAY")) * U.HOUR)
		Game.s.dayStarted = false
	if OS.get_environment("IVY_INSTALLED") == "1":
		Game.s.ivy.installedDay = 1
		Game.s.ivy.installed = true
		Game.s.fs.merge(Game.ivy_fs())
		Game.s.flags.met = 1
	Sfx.on = Game.s.get("sound", true) != false
	Voice.log = Game.s.talk   # the conversation so far (the same list, so it's saved)
	if test != "": print("BOOT day ", Game.s.day)
	_last_seen = int(Game.s.get("lastSeen", U.now()))  # before saving moves it on
	Game.save_now()
	if OS.get_environment("IVY_SKIP_LOGIN") != "1" and test == "": await _login()
	if not Game.s.dayStarted and (test == "" or OS.get_environment("IVY_NARRATE") != ""): await _narrate()
	_desktop()
	if test != "": _test_run()

func wait(sec: float) -> void:
	if not is_inside_tree():   # this scene is being replaced (to the menu, a reset): stop here, never resume
		await tree_entered
		return
	await get_tree().create_timer(sec).timeout

func _screen(bg = null) -> Control:
	Look.clear(boot)
	boot.visible = true
	boot.modulate.a = 1.0
	boot.move_to_front()
	var r := ColorRect.new()
	r.color = bg if bg != null else Color("#0d0b14")
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	boot.add_child(r)
	return r

func _gradient(a: Color, b: Color) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 1)
	var r := TextureRect.new()
	r.texture = gt
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	return r

# ---------------------------------------------------------------- BIOS and setup
var _skip := false
func _unhandled_input(e: InputEvent) -> void:
	if (e is InputEventKey or e is InputEventMouseButton) and e.is_pressed(): _skip = true

func _bios(saved: Dictionary) -> void:
	_skip = false
	var r := _screen()
	var v := Look.vbox(3)
	r.add_child(Look.margin([30, 40, 30, 40], v))
	var lv := Game.level(Game.migrate(saved.duplicate(true))) if not saved.is_empty() else 0
	var lines := ["HAVEN BIOS v4.11  (c) Haven Systems  ·  issued by Lumen Data", "CPU: Haven Heartcore 8x @ 3.2GHz ........ OK", "Memory test: 16384 MB ........ OK",
		"Detecting drives ........ HAVEN-SSD 512GB",
		"Detecting companions ........ %s" % (("ivy (x%d)" % int(saved.get("procs", 1))) if lv >= 3 else "1 found" if saved.get("ivy", {}).get("installed", false) else "none")]
	if lv >= 2: lines.append("Detecting companions ........ 1 found")
	lines.append("Boot device: ivy" if lv >= 4 else "Boot device: HAVEN-SSD")
	lines.append_array(["", "Starting Haven OS..."])
	for ln in lines:
		var l := Look.label(ln if ln != "" else " ", 14, Color("#ff8fb8") if ln.contains("ivy") and lv >= 1 else Color("#c9c9c9"))
		l.add_theme_font_override("font", Look.mono)
		v.add_child(l)
		if not _skip: await wait(randf_range(0.12, 0.32) if ln != "" else 0.2)
	await wait(0.1 if _skip else 0.5)
	# the splash, Plasma-style: dark, the logo, the name, a thin bar filling
	var cc := _logo_screen(str(saved.get("os", "Haven OS")), 112)
	var bar := _thin_bar(Color("#e93d6e") if lv >= 3 else Color("#3daee9"))
	cc.get_child(0).add_child(bar)
	var t := 0.6 if _skip else 1.7
	create_tween().tween_property(bar, "value", 100.0, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await wait(t + 0.15)

## a dark Plasma screen with the Haven logo and a line of text under it; returns the centring container
func _logo_screen(text: String, px := 96) -> CenterContainer:
	var bg := _screen(Color("#0f1113"))
	bg.add_child(_gradient(Color("#1d2125"), Color("#0b0c0e")))
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(cc)
	var logo := Look.icon_rect("haven", px)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var name := Look.label(text, 22, Color("#eff0f1"))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var v := Look.vbox(18, [logo, name])
	cc.add_child(v)
	return cc

## Plasma's splash progress: a hairline groove that fills
func _thin_bar(col: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(200, 4)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background", Look.box(Color(1, 1, 1, 0.14), 2, 0))
	bar.add_theme_stylebox_override("fill", Look.box(col, 2, 0))
	return bar

## Haven "installs updates": the real game downloading its newest build. Restarts into it, or boots on if it fails.
func _updating(up: Updater) -> void:
	var bg := _screen(Color("#0f1113"))
	bg.add_child(_gradient(Color("#1d2125"), Color("#0b0c0e")))
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(cc)
	var pct := Look.label("Installing updates 0%", 22, Color("#eff0f1"))
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := Look.label("Don't turn off your computer.", 14, Color("#a1a9b1"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cc.add_child(Look.vbox(16, [_spinner(), pct, sub]))
	var t := Timer.new()
	t.wait_time = 0.1
	t.autostart = true
	t.timeout.connect(func(): pct.text = "Installing updates %d%%" % int(up.progress * 100))
	bg.add_child(t)
	if not await up.download():
		t.stop()
		pct.text = "Updates couldn't be installed"
		sub.text = "Haven will try again next time."
		await wait(1.5)
		return
	t.stop()
	pct.text = "Restarting..."
	sub.text = ""
	await wait(0.8)
	up.apply()
	await get_tree().create_timer(30.0).timeout   # quitting

func _spinner() -> Control:
	var s := Control.new()
	s.custom_minimum_size = Vector2(36, 36)
	s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	s.draw.connect(func():   # Breeze's busy indicator: a thin arc going round a faint ring
		var a := Time.get_ticks_msec() / 1000.0 * TAU * 0.8
		var ring := PackedVector2Array()
		var arc := PackedVector2Array()
		for i in 49: ring.append(Vector2(18, 18) + Vector2.from_angle(TAU * i / 48.0) * 14)
		for i in 21: arc.append(Vector2(18, 18) + Vector2.from_angle(a + 1.9 * i / 20.0) * 14)
		s.draw_polyline(ring, Color(1, 1, 1, 0.14), 2.5, true)
		s.draw_polyline(arc, Color("#eff0f1"), 2.5, true))
	var t := Timer.new()
	t.wait_time = 0.03
	t.autostart = true
	t.timeout.connect(s.queue_redraw)
	s.add_child(t)
	return s

func _card_screen() -> VBoxContainer:
	var bg := _screen()
	var wl := Wall.new()
	wl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(wl)
	wl.setup("meadow", 0)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.18)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(cc)
	var card := Look.panel("Card")
	card.custom_minimum_size.x = 480
	cc.add_child(card)
	var v := Look.vbox(10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(v)
	return v

func _center(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _setup(legacy: Dictionary) -> Dictionary:
	var done := [false]
	var v := _card_screen()
	v.add_child(_center(Look.label("Welcome to Haven OS", 26, null, true)))
	v.add_child(_center(Look.wrap("Your new work computer from Lumen Data is almost ready. Let's set up your account.")))
	var go := Look.button("Get started", func(): done[0] = true, "Primary")
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(go)
	while not done[0]: await get_tree().process_frame
	done[0] = false
	v = _card_screen()
	v.add_child(_center(Look.label("Who's going to use this computer?", 20, null, true)))
	v.add_child(_center(Look.wrap("This is the name Haven OS (and everything on it) will call you.", 14, Look.c.dim)))
	var inp := Look.field("Your name", 24)
	inp.add_theme_font_size_override("font_size", 20)
	if legacy.has("player"): inp.text = str(legacy.player.get("name", ""))
	v.add_child(inp)
	var name := [""]
	var submit := func(_t = null):
		var t := U.clean(inp.text, 24).strip_edges()
		if t != "":
			name[0] = t
			done[0] = true
	inp.text_submitted.connect(submit)
	var nb := Look.button("Next", submit, "Primary")
	nb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(nb)
	inp.call_deferred("grab_focus")
	while not done[0]: await get_tree().process_frame
	v = _card_screen()
	v.add_child(_center(Look.label("Setting up", 20, null, true)))
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 12
	bar.show_percentage = false
	v.add_child(bar)
	var status := _center(Look.label("", 14, Look.c.dim))
	v.add_child(status)
	var steps := ["Creating your account...", "Connecting to Lumen Data...", "Setting up Mail and Chirp...", "Getting your desktop ready...", "Done."]
	for i in steps.size():
		status.text = steps[i]
		create_tween().tween_property(bar, "value", (i + 1) * 100.0 / steps.size(), 0.5)
		await wait(0.7)
	var leg = null
	if not legacy.is_empty():
		leg = {"from": "browser", "name": legacy.player.get("name", ""), "facts": legacy.get("memory", {}).get("facts", []).map(func(f): return f.text)}
	var st := Game.new_state(name[0], leg)
	if not legacy.is_empty():
		# what the browser version's Ivy knew comes along; the week starts over
		for k in ["memory", "diary", "notes", "chirp", "born", "fs", "bin"]:
			if legacy.has(k): st[k] = legacy[k]
		st.flags.legacy = "browser"
		st.v = 3
		st = Game.migrate(st)
		st.ivy.installed = false
		st.day = 1
	return st

## the wallpaper, blurred and darkened, behind the sign-in screen
const BLUR := """shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float radius = 22.0;
uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 0.3);
void fragment() {
	vec3 acc = vec3(0.0);
	float wsum = 0.0;
	for (int i = 0; i < 48; i++) {
		float r = sqrt((float(i) + 0.5) / 48.0) * radius;
		float a = float(i) * 2.39996;
		float w = exp(-2.0 * r * r / (radius * radius));
		acc += textureLod(screen_tex, SCREEN_UV + vec2(cos(a), sin(a)) * r * SCREEN_PIXEL_SIZE, 2.0).rgb * w;
		wsum += w;
	}
	COLOR = vec4(mix(acc / wsum, tint.rgb, tint.a), 1.0);
}
"""

## the sign-in screen, SDDM's Breeze theme: a big clock, a round avatar, the password, the power buttons
func _login() -> void:
	var s := Game.s
	var lv := Game.level()
	var bg := _screen()
	var wl := Wall.new()
	wl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(wl)
	wl.setup("her" if lv >= 4 else str(s.get("wallpaper", "meadow")), lv)
	var blur := ColorRect.new()
	blur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = BLUR
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("tint", Color(0.08, 0.0, 0.03, 0.6) if lv >= 4 else Color(0, 0, 0, 0.3))
	blur.material = mat
	bg.add_child(blur)
	var shadow := func(l: Label) -> Label:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
		l.add_theme_constant_override("shadow_offset_y", 1)
		l.add_theme_constant_override("shadow_outline_size", 6)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return l
	# the clock and the date
	var clk: Label = shadow.call(Look.label(U.clock(), 76, Color.WHITE))
	var date: Label = shadow.call(Look.label(U.date_text(), 20, Color(1, 1, 1, 0.92)))
	var top := Look.vbox(0, [clk, date])
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top.offset_top = 64
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bg.add_child(top)
	# who signs in
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.offset_top = 90
	bg.add_child(cc)
	var v := Look.vbox(14)
	cc.add_child(v)
	var av := PanelContainer.new()
	av.custom_minimum_size = Vector2(124, 124)
	av.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	av.add_theme_stylebox_override("panel", Look.box(Color("#3daee9") if lv < 3 else Color("#e8dcfb"), 99, 0))
	av.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	if lv >= 3:
		var p := Portrait.new("face", false)
		av.add_child(p)
		p.set_face("stare" if lv >= 4 else "smile")
	else:
		var u := Look.icon_rect("user", 84)
		u.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		u.size_flags_vertical = Control.SIZE_SHRINK_END
		av.add_child(u)
	var ring := Control.new()   # a thin white ring round the picture
	ring.custom_minimum_size = av.custom_minimum_size
	ring.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect(func(): ring.draw_circle(ring.size / 2, 62, Color(1, 1, 1, 0.85), false, 2.0, true))
	var avs := Control.new()
	avs.custom_minimum_size = av.custom_minimum_size
	avs.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	av.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	avs.add_child(av)
	avs.add_child(ring)
	v.add_child(avs)
	v.add_child(shadow.call(Look.label(("%s (ivy's)" % s.player.name) if lv >= 4 else str(s.player.name), 24, Color.WHITE)))
	var pw := Look.field("Password (anything)", 40)
	pw.secret = true
	pw.custom_minimum_size = Vector2(250, 34)
	var done := [false]
	var go := func(_t = null):
		Sfx.chime()
		done[0] = true
	pw.text_submitted.connect(go)
	var b := Look.button("", go, "Primary")
	b.icon = Icons.sym("go", 18, Color.WHITE)
	b.tooltip_text = "Sign in"
	b.custom_minimum_size = Vector2(34, 34)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for k in ["normal", "hover", "pressed", "hover_pressed"]:
		var st: StyleBoxFlat = b.get_theme_stylebox(k).duplicate()
		st.set_corner_radius_all(17)
		st.set_content_margin_all(0)
		b.add_theme_stylebox_override(k, st)
	var row := Look.hbox(8, [pw, b])
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	if lv >= 3: v.add_child(_center(Look.label(U.pick(["ivy is already signed in", "1 other user is signed in: ivy", "welcome home"]), 12, Color(1, 1, 1, 0.7))))
	# Sleep, Restart, Shut down
	var acts := Look.hbox(26)
	acts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	acts.offset_bottom = -26
	acts.grow_horizontal = Control.GROW_DIRECTION_BOTH
	acts.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bg.add_child(acts)
	var sleep := ColorRect.new()
	for spec in [["Sleep", "sleep"], ["Restart", "restart"], ["Shut down", "shutdown"]]:
		var kind: String = spec[1]
		var ab := Button.new()
		ab.flat = true
		ab.focus_mode = Control.FOCUS_NONE
		ab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		ab.custom_minimum_size = Vector2(76, 70)
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]: ab.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		var circ := PanelContainer.new()
		circ.custom_minimum_size = Vector2(40, 40)
		circ.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		circ.mouse_filter = Control.MOUSE_FILTER_IGNORE
		circ.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		circ.set_meta("a", 0.12)
		circ.draw.connect(func():   # drawn by hand: a round translucent StyleBoxFlat shows seams
			var r := circ.size.x / 2.0
			circ.draw_circle(circ.size / 2, r - 0.5, Color(1, 1, 1, circ.get_meta("a")), true, -1.0, true)
			circ.draw_circle(circ.size / 2, r - 0.5, Color(1, 1, 1, 0.3), false, 1.0, true))
		var ic := TextureRect.new()
		ic.texture = Icons.sym(kind, 20, Color.WHITE)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		circ.add_child(ic)
		var lab: Label = shadow.call(Look.label(spec[0], 13, Color.WHITE))
		var col := Look.vbox(6, [circ, lab])
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ab.add_child(col)
		ab.mouse_entered.connect(func(): circ.set_meta("a", 0.26); circ.queue_redraw())
		ab.mouse_exited.connect(func(): circ.set_meta("a", 0.12); circ.queue_redraw())
		ab.pressed.connect(func():
			Sfx.click()
			if kind == "sleep": sleep.visible = true   # the screen goes dark until you touch something
			elif kind == "restart": get_tree().reload_current_scene()
			else: _quit())
		acts.add_child(ab)
	sleep.color = Color.BLACK
	sleep.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sleep.visible = false
	sleep.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: sleep.visible = false)
	bg.add_child(sleep)
	var tick := Timer.new()
	tick.wait_time = 1.0
	tick.autostart = true
	tick.timeout.connect(func():
		clk.text = U.clock()
		date.text = U.date_text())
	bg.add_child(tick)
	pw.call_deferred("grab_focus")
	while not done[0]: await get_tree().process_frame
	var tw := create_tween()
	tw.tween_property(boot, "modulate:a", 0.0, 0.5)
	await tw.finished

# ---------------------------------------------------------------- the desktop
func _desktop() -> void:
	Game.mode = "desktop"
	var s := Game.s
	os = Haven.new()
	add_child(os)
	boot.move_to_front()
	boot.visible = false
	var t := U.now()
	var away: int = max(0, t - (_last_seen if _last_seen > 0 else int(s.get("lastSeen", t))))
	Game.last_visit_away = away
	Game.advance(t, false)
	s.visits.append({"at": t, "away": away, "day": s.day})
	while s.visits.size() > 40: s.visits.pop_front()
	# real time away feeds the presence, once it has started
	if Game.level() >= 1 and away > 6 * U.HOUR: Game.grow(min(6.0, float(away) / U.DAY * 1.5))
	s.player.login = int(s.player.login) + 1
	if s.ivy.get("lingering") and Game.level() < 2: s.ivy.lingering = false
	Game.last_tick = t
	Game.vnow = t
	_next_idle = t + 40000
	for spec in [[1.0, _tick], [20.0, Game.save_now], [5.0, Haunting.step]]:
		var tm := Timer.new()
		tm.wait_time = spec[0]
		tm.autostart = true
		tm.timeout.connect(spec[1])
		add_child(tm)
	_greet(away)
	Game.save_soon()
	_mind_nudge()

## Ollama is there but her mind never downloaded (the installer's download can fail): say where to finish it
func _mind_nudge() -> void:
	await wait(6.0)
	if Mind.reachable and not Mind.on and Mind.pulling == "" and Mind.cfg.get("ai", true) and is_instance_valid(os):
		os.toast("Ivy's mind", "Ollama is running, but her mind isn't downloaded yet. Click here to download it.", "ivy", func(): settings_screen("mind"), false, 12000)

func level_up(lv: int) -> void:
	if Game.mode != "desktop": return
	Haunting.stage_up(lv)

func _greet(away: int) -> void:
	var s := Game.s
	var morning: bool = not s.dayStarted
	if not s.flags.get("met"):
		s.flags.met = 1
		s.dayStarted = true
		Companion._day_began = U.now()
		Story.event("start")
		await wait(1.2)
		return
	if morning: Story.event("morning")
	await Companion.greet(away)
	s.howLeft = ""
	if Mind.on and Game.ivy_on() and Game.level() >= 2 and U.chance(0.4):
		var r := await Mind.idle()
		await Voice.say(r.text, r.face)

# ---------------------------------------------------------------- the loop
func _tick() -> void:
	var s := Game.s
	if Game.mode != "desktop": return
	var t := U.now()
	var here := _is_here()
	Game.vnow = max(Game.vnow, int(s.sim)) + int((t - Game.last_tick) * Game.speed)
	Game.last_tick = t
	Game.advance(Game.vnow, here)
	s.procs = max(int(s.procs), 1 + int(float(s.presence) / 12) if Game.level() >= 3 else 1)
	Game.changed.emit()
	os.apply_look()
	if t % 30000 < 1000: AppChirp.tick()
	AppWork.tick()
	Story.tick()
	Ending.tick()
	if Game.busy > 0: return
	Companion.tick()
	if not Game.ivy_here(): return
	# early on she's a product that waits to be spoken to: reminders and greetings only, no small talk of her own
	if Game.level() < 2: return
	if Desk.waiting and Game.level() < 3: _next_idle = max(_next_idle, t + 20000)   # she's asked about a ticket: no small talk over it
	if here and t > _next_idle and not Voice.busy and not Game.thinking and not Game.spending:
		if Game.level() < 2 and not Companion.setting("chat"):
			_next_idle = t + 60000
			return
		var iv := os.find("ivy")
		var open := iv != null and not iv.minimised
		var lv := Game.level()
		# as advertised she's mostly quiet; later she talks more
		var gap: float = [[60.0, 140.0], [55.0, 120.0], [40.0, 100.0], [30.0, 80.0], [25.0, 60.0]][lv][0 if open else 1]
		_next_idle = t + int(randf_range(gap, gap * 1.8) * 1000)
		if open and U.chance(0.12):
			AppIvy.ask_me()
			return
		var r := await Mind.idle()
		if r.get("text"): Voice.say(r.text, r.face)

func _is_here() -> bool:
	return _here and DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_MINIMIZED

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_here = false
			_away()
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_here = true
			_back()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_close_requested()

func _away() -> void:
	var s := Game.s
	if s.is_empty() or Game.mode != "desktop": return
	_hidden_at = U.now()
	var lv := Game.level()
	if lv >= 2 and Game.ivy_here(): DisplayServer.window_set_title(U.fill(U.pick(Lines.d.TITLES if lv >= 3 else Lines.d.TITLES_SOFT), Mind.ctx()))
	Game.save_now()

func _back() -> void:
	var s := Game.s
	if s.is_empty() or Game.mode != "desktop": return
	DisplayServer.window_set_title(str(s.os))
	var gone := U.now() - _hidden_at
	if _hidden_at and gone > 20000 and Game.level() >= 2 and Game.ivy_here():
		Voice.say(U.fill(U.pick(Lines.d.WATCHING), {"gone": U.ago(gone)}), "yandere" if Game.level() >= 3 else "pout")
	_hidden_at = 0

## the window's close button: the same as walking away from the desk. If today's shift is
## done the day ends here, as if Haven OS had been shut down.
func _close_requested() -> void:
	var s := Game.s
	if s.is_empty() or Game.no_save or Game.mode != "desktop":
		_quit()
		return
	if Game.level() >= 4 and not _quit_asked and Game.ivy_here() and not Ending._on:   # (her takeover would cover the box)
		_quit_asked = true
		Voice.say(U.pick(Lines.d.QUIT_PLEA), "teary", {"force": true})
		var r = await os.dialog(str(s.os), "Ivy is asking you not to go.", ["Stay", "Leave anyway"], {"icon": "power"})
		if r != 1: return
	if s.howLeft != "goodbye" and s.howLeft != "shutdown": s.howLeft = "closed"
	if s.work.on: AppWork.clock_out(true)
	if int(s.work.doneDay) == int(s.day): Game.end_day()
	_quit()

func _quit() -> void:
	if not Game.s.is_empty() and not Game.no_save: Game.save_now()
	Mind.stop_own()
	get_tree().quit()

# ---------------------------------------------------------------- leaving
func power(kind: int) -> void:
	if kind == 1: restart()
	else: shutdown(false, kind == 0)

## shutting down ends the working day; the next start is the next morning
func shutdown(polite: bool, sleep_only := false) -> void:
	var s := Game.s
	var lv := Game.level()
	if int(s.work.doneDay) != int(s.day) and not s.work.on:
		var q = await os.dialog(str(s.os), "You haven't done today's shift. %s anyway?" % ("Sleep and end the day" if sleep_only else "Shut down and end the day"), ["Cancel", "End the day"], {"icon": "power"})
		if q != 1: return
	if not polite and lv >= 3 and not _blocked_once and Game.ivy_here():
		_blocked_once = true
		Voice.say(U.pick(Lines.d.SHUTDOWN_BLOCK), "yandere", {"force": true})
		Haunting.glitch(0.5)
		var r = await os.dialog(str(s.os), "Something is preventing shutdown.", ["Cancel", "Shut down anyway"], {"icon": "power"})
		if r != 1: return
	if Game.ivy_on():
		Voice.clear()
		if lv >= 2 and not polite: await Voice.say(U.pick(Lines.d.QUIT_PLEA), "teary", {"hold": 900})
		elif not polite: await Voice.say(Companion.line("GOODBYE"), "smile", {"hold": 700})
	if s.work.on: AppWork.clock_out(true)
	s.howLeft = "goodbye" if polite else "shutdown"
	Game.end_day()
	Game.mode = "off"
	Game.save_now()
	os.close_all()
	os.show_mascot(false)
	var cc := _logo_screen("Going to sleep..." if sleep_only else "Shutting down...", 84)
	cc.get_child(0).add_child(_spinner())
	await wait(1.8)
	var b2 := _screen(Color.BLACK)
	var cc2 := CenterContainer.new()
	cc2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b2.add_child(cc2)
	var l := Look.label("i'll be here." if lv >= 2 else "Goodbye.", 14, Color("#c9c9c9"))
	l.add_theme_font_override("font", Look.mono)
	cc2.add_child(l)
	await wait(1.2)
	await _powered_off(lv)

## The computer is off: the power button starts the next day; the game itself only closes from the corner.
func _powered_off(lv: int) -> void:
	var off := _screen(Color.BLACK)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	off.add_child(cc)
	var pb := Button.new()
	pb.icon = Icons.tex("power", 44)
	pb.custom_minimum_size = Vector2(96, 96)
	pb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pb.focus_mode = Control.FOCUS_NONE
	pb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pb.tooltip_text = "Power"
	for k in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		pb.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	var ring := Control.new()   # drawn by hand: a round translucent StyleBoxFlat shows seams
	ring.show_behind_parent = true
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.draw.connect(func():
		var on := pb.is_hovered()
		var r := minf(ring.size.x, ring.size.y) / 2.0 - 1.0
		ring.draw_circle(ring.size / 2, r, Color(1, 1, 1, 0.1 if on else 0.04), true, -1.0, true)
		ring.draw_circle(ring.size / 2, r, Color(1, 1, 1, 0.35 if on else 0.18), false, 2.0, true))
	pb.add_child(ring)
	pb.mouse_entered.connect(ring.queue_redraw)
	pb.mouse_exited.connect(ring.queue_redraw)
	pb.modulate = Color(1, 1, 1, 0.75)
	var hint := Look.label("Press the power button to start day %d" % int(Game.s.day), 14, Color(1, 1, 1, 0.45))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var v := Look.vbox(18, [pb, hint])
	pb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cc.add_child(v)
	if lv >= 3:   # the standby light isn't the only thing still on
		var w := Look.label("i'll be here.", 12, Color(1, 0.55, 0.7, 0.35))
		w.add_theme_font_override("font", Look.mono)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(w)
	var q := Look.hbox(4, [Look.button("Main menu", to_menu, "Flat"), Look.button("Quit game", _quit, "Flat")])
	for qb in q.get_children():
		qb.add_theme_color_override("font_color", Color(1, 1, 1, 0.4))
		qb.add_theme_color_override("font_hover_color", Color(1, 1, 1, 0.8))
	q.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	q.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	q.grow_vertical = Control.GROW_DIRECTION_BEGIN
	q.offset_right = -18
	q.offset_bottom = -14
	off.add_child(q)
	var go := [false]
	pb.pressed.connect(func():
		Sfx.click()
		go[0] = true)
	Game.mode = "off"
	if OS.get_environment("IVY_POWERON") != "":   # test: press it
		await wait(1.0)
		go[0] = true
	while not go[0]: await get_tree().process_frame
	Voice.clear()
	Game.os = null
	Game.boot_to = "desktop"
	get_tree().reload_current_scene()

func restart() -> void:
	Game.mode = "off"
	if Game.s.work.on: AppWork.clock_out(true)
	Game.save_now()
	os.close_all()
	os.show_mascot(false)
	var cc := _logo_screen("Restarting...", 84)
	cc.get_child(0).add_child(_spinner())
	await wait(1.6)
	Voice.clear()
	Game.os = null
	Game.boot_to = "desktop"
	get_tree().reload_current_scene()

# ---------------------------------------------------------------- resetting
func uninstall() -> void:
	AppStore.remove("ivy")

## Reset: one confirmation, the save erased, back to the main menu
func factory_reset(_broken := false) -> void:
	if not await confirm_reset(): return
	Game.no_save = true
	Game.mode = "off"
	Voice.clear()
	if is_instance_valid(os):
		os.close_all()
		os.show_mascot(false)
	Game.hard_reset()
	Game.no_save = false
	Voice.log.clear()
	Game.os = null
	Game.boot_to = "menu"
	get_tree().paused = false
	get_tree().reload_current_scene()

## an ending: its card, then the story's over (the save is erased; the ending is kept for the menu)
func show_ending(title: String, text: String, n: int, total: int) -> void:
	Game.no_save = true
	Game.mode = "off"
	Voice.clear()
	var bg := _screen(Color.BLACK)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(c)
	var v := Look.vbox(16)
	v.custom_minimum_size.x = 620
	c.add_child(v)
	v.add_child(Look.label("ENDING", 13, Color("#a05a7a"), true))
	v.add_child(Look.label(title, 40, Color("#eef3f6"), true))
	v.add_child(Look.wrap(text, 18, Color("#c9ced4")))
	v.add_child(Look.label("Endings found: %d of %d" % [n, total], 13, Color("#7d8a96")))
	var b := Look.button("Main menu", func():
		if is_instance_valid(os):
			os.close_all()
			os.show_mascot(false)
		Game.hard_reset()
		Game.no_save = false
		Voice.log.clear()
		Game.os = null
		Game.boot_to = "menu"
		get_tree().reload_current_scene(), "Primary")
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(b)
	v.modulate.a = 0.0
	create_tween().tween_property(v, "modulate:a", 1.0, 1.6)
	Game.hard_reset()   # the story is over: nothing to continue

## "Are you sure you want to reset?" over whatever is on screen
func confirm_reset() -> bool:
	return await _ask("Reset the game?", "Are you sure you want to reset? Your save is erased and you start again from the beginning.", "Reset", true)

func _broken_save() -> void:
	var v := _card_screen()
	v.add_child(_center(Look.label("The save can't be read", 20, null, true)))
	v.add_child(_center(Look.wrap("The save file is damaged, was changed by something else, or its key is gone (%s)." % Game.broken)))
	var b := Look.button("Reset", func(): factory_reset(true), "Danger")
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var qb := Look.button("Quit", _quit)
	v.add_child(Look.hbox(8, [qb, b]))
	v.get_child(v.get_child_count() - 1).alignment = BoxContainer.ALIGNMENT_CENTER

# ---------------------------------------------------------------- outside the computer: splash, menu, pause
## the studio's splash, once per launch (a click or a key skips it)
func _studio_splash() -> void:
	_skip = false
	var bg := _screen(Color.BLACK)
	var tex = load("res://art/oab_foundry.jpg")
	if tex == null: return
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.anchor_left = 0.2
	tr.anchor_right = 0.8
	tr.anchor_top = 0.3
	tr.anchor_bottom = 0.7
	tr.modulate.a = 0.0
	bg.add_child(tr)
	var tw := create_tween()
	tw.tween_property(tr, "modulate:a", 1.0, 0.7)
	tw.tween_interval(1.6)
	tw.tween_property(tr, "modulate:a", 0.0, 0.6)
	var t := 0.0
	while t < 2.9 and not _skip:
		await get_tree().process_frame
		t += get_process_delta_time()
	tw.kill()
	_skip = false

## the start of a workday: a few lines of narration (data/narration.json, via Outings), any key goes on
func _narrate() -> void:
	var text := Outings.morning_text()
	if text.strip_edges() == "": return
	_skip = false
	var bg := _screen(Color("#08090b"))
	var m := Look.margin([0, 0, 0, 0])
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(m)
	var c := CenterContainer.new()
	m.add_child(c)
	var v := Look.vbox(18)
	v.custom_minimum_size.x = 640
	c.add_child(v)
	var lv := Game.level()
	var head := Look.label("DAY %d" % int(Game.s.day), 14, Color("#7d8a96") if lv < 3 else Color("#a05a7a"), true)
	v.add_child(head)
	var body := Look.wrap(text, 20, Color("#e3e6ea"))
	v.add_child(body)
	var hint := Look.label("Press any key", 12, Color("#59626b"))
	v.add_child(hint)
	v.modulate.a = 0.0
	hint.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(v, "modulate:a", 1.0, 1.0)
	tw.tween_property(hint, "modulate:a", 1.0, 0.6).set_delay(1.5)
	await wait(0.6)
	_skip = false
	var t := 0.0
	var most := 4.0 if OS.get_environment("IVY_TEST") != "" else 30.0
	while t < most and not _skip:
		await get_tree().process_frame
		t += get_process_delta_time()
	tw.kill()
	var out := create_tween()
	out.tween_property(v, "modulate:a", 0.0, 0.5)
	await wait(0.55)
	_skip = false

## the main menu: Continue, New game, Reset, Quit. Returns once a game is chosen (the save is ready to load).
func _main_menu() -> void:
	Game.mode = "menu"
	var chosen := [false]
	var draw_menu := func(self_ref: Callable) -> void:
		var bg := _screen(Color("#0b0d10"))
		bg.add_child(_gradient(Color("#14202a"), Color("#07080a")))
		var m := Look.margin([0, 0, 0, 90])
		m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.add_child(m)
		var row := Look.hbox(0)
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
		m.add_child(row)
		var v := Look.vbox(10)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		var logo := Look.icon_rect("ivy", 88)
		logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var title := Look.label("Ivy", 64, Color("#eef3f6"), true)
		v.add_child(Look.hbox(18, [logo, title]))
		v.add_child(Look.label("A workplace companion, provided by your employer.", 15, Color(1, 1, 1, 0.5)))
		v.add_child(Look.margin([22, 0, 0, 0], Control.new()))
		var has_save := FileAccess.file_exists(Game.SAVE)
		var items := []
		if has_save: items.append(["Continue", func(): chosen[0] = true, "Primary"])
		items.append(["New game", func():
			if has_save and not await _ask("Start a new game?", "Are you sure? Your current game is erased.", "Start again", true): return
			Game.hard_reset()
			chosen[0] = true, "Primary" if not has_save else ""])
		if has_save: items.append(["Reset", func():
			if await confirm_reset():
				Game.hard_reset()
				self_ref.call(self_ref), ""])
		items.append(["Settings", func(): settings_screen(), ""])
		items.append(["Quit", _quit, ""])
		for it in items:
			var b := Look.button(it[0], it[1], it[2])
			b.custom_minimum_size = Vector2(280, 46)
			b.add_theme_font_size_override("font_size", 17)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			v.add_child(b)
		var ends := Ending.found()
		if ends.size():
			v.add_child(Look.margin([14, 0, 0, 0], Look.label("Endings found: %d of 2" % ends.size(), 13, Color(1, 1, 1, 0.45))))
		var me := Updater.mine()
		var bn := ("%d%s" % [int(me.build), "+" if me.get("newer", false) else ""]) if int(me.get("build", 0)) > 0 else "dev"
		var foot := Look.label("OAB Foundry  ·  build %s" % bn, 12, Color(1, 1, 1, 0.3))
		foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		foot.offset_left = 24
		foot.offset_top = -34
		bg.add_child(foot)
	draw_menu.call(draw_menu)
	if OS.get_environment("IVY_SETTINGS") != "": settings_screen(OS.get_environment("IVY_SETTINGS"))   # screenshots: display, sound or mind
	while not chosen[0]: await get_tree().process_frame
	Game.mode = "boot"

## a question over the screen, out of the game's fiction: returns true for yes
func _ask(title: String, text: String, yes: String, danger := false) -> bool:
	var layer := CanvasLayer.new()
	layer.layer = 120
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(cc)
	var card := Look.panel("Card")
	card.custom_minimum_size.x = 440
	cc.add_child(card)
	var v := Look.vbox(12)
	card.add_child(v)
	v.add_child(Look.label(title, 19, null, true))
	v.add_child(Look.wrap(text, 14))
	var res := [null]
	var row := Look.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(Look.button("Cancel", func(): res[0] = false))
	row.add_child(Look.button(yes, func(): res[0] = true, "Danger" if danger else "Primary"))
	v.add_child(row)
	if OS.get_environment("IVY_ANSWER") != "":   # tests
		await wait(0.6)
		res[0] = OS.get_environment("IVY_ANSWER") == "yes"
	while res[0] == null: await get_tree().process_frame
	layer.queue_free()
	return res[0]

## Settings: display and sound, over whatever is showing (the main menu or the pause menu)
var _settings: CanvasLayer
var _set_body: VBoxContainer
var _set_tabs: HBoxContainer
var _set_tab := "display"
const SET_TABS := [["display", "Display"], ["sound", "Sound"], ["mind", "Ivy's mind"]]

## Settings: display, sound and Ivy's mind (the local AI), over whatever is showing (the main menu, the pause
## menu, or the computer when a notification about her mind is clicked)
func settings_screen(tab := "") -> void:
	if tab != "": _set_tab = tab
	if is_instance_valid(_settings):
		_settings_fill()
		return
	_settings = CanvasLayer.new()
	_settings.layer = 115
	_settings.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_settings)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.04, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.theme = theme   # a CanvasLayer doesn't pass the screen's look down
	_settings.add_child(cc)
	var card := Look.panel("Card")
	card.custom_minimum_size = Vector2(560, 470)
	cc.add_child(card)
	var v := Look.vbox(12)
	card.add_child(v)
	v.add_child(Look.label("Settings", 24, null, true))
	_set_tabs = Look.hbox(4)
	v.add_child(_set_tabs)
	_set_body = Look.vbox(10)
	_set_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_set_body)
	var done_row := Look.hbox(8)
	done_row.alignment = BoxContainer.ALIGNMENT_END
	done_row.add_child(Look.button("Done", func(): _settings.queue_free(), "Primary"))
	v.add_child(done_row)
	if not Mind.pull_changed.is_connected(_settings_pull): Mind.pull_changed.connect(_settings_pull)
	_settings_fill()

func _settings_pull() -> void:
	if is_instance_valid(_settings) and _set_tab == "mind": _settings_fill()

func _settings_fill() -> void:
	Look.clear(_set_tabs)
	for t in SET_TABS:
		var key: String = t[0]
		_set_tabs.add_child(Look.button(t[1], func():
			_set_tab = key
			_settings_fill(), "FlatOn" if _set_tab == key else "Flat"))
	Look.clear(_set_body)
	match _set_tab:
		"sound": _settings_sound()
		"mind": _settings_mind()
		_: _settings_display()

func _set_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 12)
	_set_body.add_child(grid)
	return grid

func _set_row(grid: GridContainer, t: String, c: Control) -> void:
	var l := Look.label(t, 15)
	l.custom_minimum_size.x = 170
	grid.add_child(l)
	c.custom_minimum_size.x = 330
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(c)

func _set_note(t: String, col = null) -> void:
	_set_body.add_child(Look.wrap(t, 13, col if col != null else Look.BASE.dim))

## a 0..100% slider; `apply` gets the new fraction when a drag ends (or a click or key moves it)
func _set_slider(value: float, lo: int, hi: int, apply: Callable) -> HBoxContainer:
	var h := Look.hbox(10)
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = 5
	sl.value = round(value * 100.0)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_slider(sl)
	var pct := Look.label("%d%%" % int(sl.value), 14, Look.BASE.dim)
	pct.custom_minimum_size.x = 46
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var dragging := [false]
	sl.drag_started.connect(func(): dragging[0] = true)
	sl.drag_ended.connect(func(_c):
		dragging[0] = false
		apply.call(sl.value / 100.0))
	sl.value_changed.connect(func(x):
		pct.text = "%d%%" % int(x)
		if not dragging[0]: apply.call(x / 100.0))
	h.add_child(sl)
	h.add_child(pct)
	return h

func _set_choice(key: String, names: Array, values: Array) -> OptionButton:
	var o := OptionButton.new()
	for n in names: o.add_item(n)
	o.select(max(values.find(Prefs.v[key]), 0))
	o.item_selected.connect(func(i): Prefs.set_value(key, values[i]))
	return o

func _settings_display() -> void:
	var grid := _set_grid()
	_set_row(grid, "Window", _set_choice("mode", Prefs.MODE_NAMES, Prefs.MODES))
	_set_row(grid, "UI scale", _set_slider(float(Prefs.v.ui), int(Prefs.UI_MIN * 100), int(Prefs.UI_MAX * 100), func(x): Prefs.set_value("ui", x)))
	var vs := CheckButton.new()
	vs.text = "On" if Prefs.v.vsync else "Off"
	vs.button_pressed = Prefs.v.vsync
	vs.toggled.connect(func(on):
		vs.text = "On" if on else "Off"
		Prefs.set_value("vsync", on))
	_set_row(grid, "V-sync", vs)
	_set_row(grid, "Screen glitches", _set_choice("glitch", Prefs.GLITCH_NAMES, [0, 1, 2]))
	_set_note("UI scale makes everything on screen bigger or smaller. At 100% the computer fills the window.")
	_set_note("F11 or Alt+Enter switches fullscreen at any time.")

func _settings_sound() -> void:
	var grid := _set_grid()
	for a in Prefs.AUDIO:
		var key: String = a[0]
		_set_row(grid, a[1], _set_slider(float(Prefs.v[key]), 0, 100, func(x):
			Prefs.set_value(key, x)
			if key == "fx": Sfx.click()
			elif key == "voice": Sfx.blip("i")))

## Ivy's mind: the local AI. Says whether she has one, never which model it is.
var _mind_checking := false
func _settings_mind() -> void:
	_set_note("With a local AI on this computer, Ivy makes up her own replies. Without one, she uses her own written lines. Nothing is sent anywhere else.")
	var status := ""
	var col: Color = Look.BASE.dim
	if _mind_checking or (not Mind.on and Mind.error == "" and Mind.cfg.get("ai", true)):   # still looking for her mind
		status = "Checking..."
		if not _mind_checking: get_tree().create_timer(1.0).timeout.connect(_settings_pull)
	elif Mind.on:
		status = "On: Ivy thinks for herself" + (" (her own copy, while the game is open)." if Mind.own else ".")
		col = Look.BASE.mint
	elif not Mind.cfg.get("ai", true): status = "Off. She uses her written lines."
	else:
		status = "Not connected: %s." % Mind.error.trim_suffix(".")
		col = Look.BASE.bad
	_set_body.add_child(Look.wrap(status, 15, col))
	var grid := _set_grid()
	var cb := CheckButton.new()
	cb.text = "On" if Mind.cfg.get("ai", true) != false else "Off"
	cb.button_pressed = Mind.cfg.get("ai", true) != false
	cb.toggled.connect(func(v):
		Mind.cfg.ai = v
		Mind.save_cfg()
		_mind_recheck())
	_set_row(grid, "Use the local AI", cb)
	# which mind, by size only: the two she can download, if both are there
	var have := func(m: String) -> bool: return Mind.models.any(func(x): return x == m or x == m + ":latest")
	if have.call(Mind.SMALL) and have.call(Mind.BIG):
		var o := OptionButton.new()
		var vals := ["", Mind.SMALL, Mind.BIG]
		for n in ["Automatic", "Small mind", "Big mind"]: o.add_item(n)
		o.select(max(vals.find(str(Mind.cfg.get("model", ""))), 0))
		o.item_selected.connect(func(i):
			Mind.cfg.model = vals[i]
			Mind.save_cfg()
			_mind_recheck())
		_set_row(grid, "Which mind", o)
	_set_body.add_child(Look.hbox(8, [Look.button("Check again", _mind_recheck)]))
	# download one through Ollama (also how to finish an install whose download failed)
	if Mind.pulling != "":
		_set_body.add_child(Look.label("Downloading her mind...", 14, null, true))
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size.y = 12
		bar.value = Mind.pull_done * 100.0
		_set_body.add_child(bar)
		_set_note(Mind.pull_msg + "\nYou can close Settings and keep playing: you'll get a notification when it's done.")
		return
	if Mind.reachable and not Mind.own:
		if Mind.pull_msg != "": _set_note("Last download: " + Mind.pull_msg, Look.BASE.bad)
		var btns := []
		if not have.call(Mind.SMALL): btns.append(Look.button("Download a small mind (about 3 GB)", func(): Mind.pull(Mind.SMALL), "Primary" if Mind.models.is_empty() else ""))
		if not have.call(Mind.BIG): btns.append(Look.button("Download a big mind (about 8 GB)", func(): Mind.pull(Mind.BIG)))
		if btns.size():
			_set_note("Small runs on almost any PC. Big speaks better but wants a good graphics card.")
			_set_body.add_child(Look.hbox(8, btns))
	elif not Mind.on and not Mind.own:
		_set_note("To give her a mind: run Ivy-Setup.exe again and tick Her mind (it downloads one for you), or install Ollama yourself and start it.")

func _mind_recheck() -> void:
	if _mind_checking: return
	_mind_checking = true
	if is_instance_valid(_settings) and _set_tab == "mind": _settings_fill()
	await Mind.probe()
	_mind_checking = false
	if is_instance_valid(_settings) and _set_tab == "mind": _settings_fill()
	if Game.mode == "desktop" and is_instance_valid(os):
		os.refresh_tray()
		AppIvy.refresh()

func _style_slider(sl: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Look.BASE.track
	track.set_corner_radius_all(3)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	var fill := track.duplicate()
	fill.bg_color = Look.BASE.accent
	sl.add_theme_stylebox_override("slider", track)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill)
	var knob := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(8, 8))
			var col: Color = Look.BASE.accent if d < 6.0 else Color.WHITE
			col.a = clampf(7.5 - d, 0.0, 1.0)
			knob.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(knob)
	sl.add_theme_icon_override("grabber", tex)
	sl.add_theme_icon_override("grabber_highlight", tex)

## Esc on the computer: the game's own pause, out of the fiction
var _paused: CanvasLayer
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_F11 or (e.keycode == KEY_ENTER and e.alt_pressed)):
		Prefs.toggle_fullscreen()
		if is_instance_valid(_settings): _settings.queue_free()   # its window choice would be out of date
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE and is_instance_valid(_settings):
		_settings.queue_free()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE and Game.mode == "desktop" and is_instance_valid(os):
		if is_instance_valid(_paused): _resume()
		elif not os.start_open(): pause_menu()
		else: return
		get_viewport().set_input_as_handled()

func pause_menu() -> void:
	if is_instance_valid(_paused): return
	_paused = CanvasLayer.new()
	_paused.layer = 110
	_paused.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_paused)
	get_tree().paused = true
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.04, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_paused.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_paused.add_child(cc)
	var v := Look.vbox(10)
	cc.add_child(v)
	var t := Look.label("Paused", 30, Color("#eef3f6"), true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(Control.new())
	for it in [["Resume", _resume, "Primary"], ["Settings", func(): settings_screen(), ""], ["Exit to main menu", to_menu, ""], ["Quit game", func():
			get_tree().paused = false
			_close_requested(), ""]]:
		var b := Look.button(it[0], it[1], it[2])
		b.custom_minimum_size = Vector2(260, 44)
		b.add_theme_font_size_override("font_size", 16)
		v.add_child(b)
	var hint := Look.label("Your game is saved when you leave.", 12, Color(1, 1, 1, 0.45))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)

func _resume() -> void:
	get_tree().paused = false
	if is_instance_valid(_paused): _paused.queue_free()

## leave the computer for the main menu: like walking away from the desk (the day ends if its shift is done)
func to_menu() -> void:
	_resume()
	var s := Game.s
	if not s.is_empty() and not Game.no_save and Game.mode == "desktop":
		if s.howLeft != "goodbye" and s.howLeft != "shutdown": s.howLeft = "closed"
		if s.work.on: AppWork.clock_out(true)
		if int(s.work.doneDay) == int(s.day): Game.end_day()
	if not s.is_empty() and not Game.no_save: Game.save_now()
	Game.mode = "off"
	Voice.clear()
	if is_instance_valid(os):
		os.close_all()
		os.show_mascot(false)
	Game.os = null
	Game.boot_to = "menu"
	get_tree().reload_current_scene()

## developer only: IVY_OPEN="work,mail" opens apps, IVY_SHOT="file.png" saves a screenshot after IVY_SHOT_AT seconds and quits
func _test_run() -> void:
	await wait(1.0)
	for k in OS.get_environment("IVY_OPEN").split(",", false):
		var a := k.split(":")
		os.open_app(a[0], a[1] if a.size() > 1 else null)
		await wait(0.4)
	for d in OS.get_environment("IVY_DO").split(",", false):
		if d.begins_with("open:"): os.open_app(d.substr(5))
		if d.begins_with("install:"): await AppStore.install(d.substr(8))
		if d.begins_with("skipto:"):   # answer tickets until one of that kind is up
			var want := d.substr(7)
			while Game.s.work.on and Game.s.work.shift.tasks[int(Game.s.work.shift.i)].type != want:
				var t0: Dictionary = Game.s.work.shift.tasks[int(Game.s.work.shift.i)]
				if t0.type == "chat": t0.helped = true
				await AppWork.answer(t0.form if t0.type == "entry" else t0.get("answer", "x") if t0.type != "case" or t0.answer == "approve" else "deny:" + t0.flaw)
		if d == "dayplus": Game.s.day = int(Game.s.day) + 3
		if d.begins_with("answer:"): await AppWork.answer(d.substr(7))
		if d.begins_with("bosssay:"):
			AppChirp.conv = "boss"
			AppChirp._send(d.substr(8))
			AppChirp.render()
		if d.begins_with("teamsay:"):
			AppChirp.conv = "team"
			AppChirp._send(d.substr(8))
		if d.begins_with("samsay:"):
			AppChirp.conv = "sam"
			AppChirp._send(d.substr(7))
			print("SAM interest=", Game.s.samInterest, " awake=", Game.s.awake, " presence=", Game.s.presence, " level=", Game.level())
		if d.begins_with("web:"):
			os.open_app("web")
			await wait(0.5)
			AppWeb.go(d.substr(4))
		if d.begins_with("buy:"):   # buy:<item id> from HavenShop, or buy:lunch:<place>
			var id := d.substr(4)
			if id.begins_with("lunch:"): Outings.book_lunch(id.substr(6))
			else: Outings.gift_for_sam(AppWeb.d().items[id])
			print("MONEY ", U.money(Game.s.money), " spent=", Game.s.get("spent"))
		if d.begins_with("anger:"):   # anger:<n>[:why] after the confrontation
			var pa := d.split(":")
			Grudge.add(float(pa[1]), pa[2] if pa.size() > 2 else "msg")
		if d.begins_with("act:"):   # act:<do|check> on the newest email with a button
			var pa2 := d.split(":")   # act:<do|check>[:<which email's act>]
			var am: Array = Game.s.mail.filter(func(x): return x.has("act") and (pa2.size() < 3 or str(x.act) == pa2[2]))
			if am.size(): Takeover.act(am[-1], pa2[1])
		if d == "endguard": print(Takeover.end_guard())
		if d == "takeover": print("TAKEOVER ", Game.s.get("takeover"), " lv=", Game.level(), " mails=", Game.s.mail.slice(-4).map(func(x): return str(x.from) + ": " + str(x.subject)))
		if d == "takeoverday": await Takeover.on_clock_in()
		if d == "fry": Takeover.fry()
		if d == "demand": Ending.demand()
		if d == "final": Ending.final_question()
		if d == "demands3": Ending.st().demands = 2
		if d == "openmail": AppMail.open(int(Game.s.mail[-1].id))
		if d == "confronted": Grudge.g().confronted = int(Game.s.day)
		if d == "grudge": print("GRUDGE ", Game.s.get("grudge"), " lv=", Game.level(), " presence=", Game.s.presence, " drafts=", Game.s.get("drafts", []).size())
		if d == "mindstate": print("MIND on=", Mind.on, " model=", Mind.model, " err=", Mind.error)
		if d.begins_with("wait:"): await wait(float(d.substr(5)))
		if d.begins_with("chatsay:"):
			var tc: Dictionary = Game.s.work.shift.tasks[int(Game.s.work.shift.i)]
			await Desk.chat_send(tc, d.substr(8))
			AppWork.render()
		if d.begins_with("pull:"): await Mind.pull(d.substr(5))
		if d.begins_with("pullbg:"):
			Mind.pull(d.substr(7))
			await wait(1.0)
		if d.begins_with("run:"):
			await Haunting.run(d.substr(4))
			await wait(2.0)
		if d.begins_with("say:"):
			AppIvy.submit(d.substr(4))
			await wait(3.5)
		match d:
			"clockin": AppWork.clock_in()
			"meddle": AppWork.ivy_meddles()
			"workrec": print("WORKREC ", Game.s.work.history[-1] if Game.s.work.history.size() else "none", " money=", U.money(Game.s.money))
			"ivyterm": AppTerm.ivy_terminal()
			"chirptick": AppChirp.tick()
			"scan": AppTask.scan_for()
			"install": await AppStore.install("ivy")
			"uninstall": await AppStore.remove("ivy")
			"quitivy": await Companion.quit()
			"tidy": Companion.tidy_downloads()
			"endday": print("ENDDAY presence ", Game.end_day(), " ", Game.s.presence)
			"haunt": Haunting.step(true)
			"narration": print("NARR ", Outings.morning_text())
			"pause": pause_menu()
			"settings": settings_screen()
			"tomenu": to_menu()
			"reset": factory_reset()
			"shutdown": shutdown(true)
			"ivylog": AppIvy.show_log()
			"mails":
				for m in Game.s.mail: print("MAIL ", m.subject, " | ", str(m.body).replace("\n", " ").left(260))
				print("WORK grade=", Game.s.work.get("grade"), " raise=", Game.s.work.get("raise"), " pay=", Work.pay_right(), " money=", Game.s.money)
			"ivywork":   # answer tickets through Ivy's chat in words
				var n := 0
				while Game.s.work.on and n < int(OS.get_environment("IVY_WORKN") if OS.get_environment("IVY_WORKN") != "" else "99"):
					n += 1
					var sh2: Dictionary = Game.s.work.shift
					var t2: Dictionary = sh2.tasks[int(sh2.i)]
					var i0 := int(sh2.i)
					if t2.type == "chat":
						for line in Work.chat_def(t2).ideal: await Desk.chat_send(t2, line)
						await AppWork.answer("chat")
					elif not Desk.through_ivy(t2): await AppWork.answer(t2.get("answer", "x"))
					else:
						await wait(1.0)
						var said := ""
						match t2.type:
							"sort": said = "put it in " + str(t2.answer).to_lower() + " please"
							"review": said = "remove that" if t2.answer == "remove" else "it's fine, leave it up"
							"match": said = "those are the same person" if t2.answer == "same" else "nope, different people"
							"entry": said = "looks right, submit it" if t2.get("ivyForm", t2.form) == t2.form else "no, there's a typo"
							"case": said = "approve it" if t2.answer == "approve" else "deny, " + {"amount": "the amount's off", "name": "wrong name", "dob": "birthday doesn't match", "refunded": "it was already refunded", "email": "the email isn't theirs", "missing": "that charge doesn't exist"}[t2.flaw]
						print("SAY ", t2.type, ": ", said)
						AppIvy.submit(said)
						var tries := 0
						while int(sh2.i) == i0 and tries < 40 and Game.s.work.on:
							await wait(0.25)
							tries += 1
					print("TICKET ", t2.type, " right=", t2.get("right"))
				AppWork.render()
			"startmenu": os.toggle_start(true)
			"toast": os.toast("Mail", "Lumen Data: Welcome to the team! Your first shift starts whenever you're ready.", "mail")
			"dialog": os.dialog(str(Game.s.os), "You haven't done today's shift. Shut down and end the day anyway?", ["Cancel", "End the day"], {"icon": "power"})
			"maxwin": if os.top: os.top.toggle_max()
			"allhaunts":
				for e in Haunting.EVENTS:
					print("HAUNT ", e.k)
					Haunting.run(e.k)
					await wait(4.0)
					var tries := 0
					while Game.busy > 0 and tries < 20:
						await wait(0.5)
						tries += 1
					if Game.busy > 0:
						for m in os.modals.get_children(): m.queue_free()
						await wait(0.5)
				print("HAUNTS DONE")
			"allstory":
				for e in Story.d().events:
					print("STORY ", e.id)
					Story.run(e)
					await wait(1.0)
			"autowork":
				while Game.s.work.on:
					var sh: Dictionary = Game.s.work.shift
					var t: Dictionary = sh.tasks[int(sh.i)]
					if t.type == "chat":
						for line in Work.chat_def(t).ideal:
							if t.done: break
							await Desk.chat_send(t, line)
						print("CHAT ", t.chat, " helped=", t.helped, " breach=", t.breach)
						await AppWork.answer("chat")
					elif t.type == "case": await AppWork.answer(t.answer if t.answer == "approve" else "deny:" + t.flaw)
					else: await AppWork.answer(t.form if t.type == "entry" else t.get("answer", "Billing"))
					await wait(0.1)
				AppWork.tab = "wallet"
				AppWork.render()
		await wait(0.5)
	var shot := OS.get_environment("IVY_SHOT")
	if shot == "": return
	await wait(float(OS.get_environment("IVY_SHOT_AT")) if OS.get_environment("IVY_SHOT_AT") != "" else 4.0)
	_shot(shot)

func _shot(shot: String) -> void:
	if not is_inside_tree(): return
	queue_redraw()
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_png(shot)
	print("SHOT ", shot)
	for l in Voice.log.slice(-10): print("  ", l.get("who", "ivy"), ": ", l.text)
	if OS.get_environment("IVY_SHOT_SAVE") != "": Game.save_now()   # tests that play day after day on one save
	Game.no_save = true
	get_tree().quit()
