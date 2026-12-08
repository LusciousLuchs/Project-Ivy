extends Control
## Haven OS: boot, setup, login, the desktop, and the loop that keeps Ivy alive (or doesn't).

var os: Haven
var boot: Control
var _next_idle := 0
var _next_dying := 0
var _hidden_at := 0
var _blocked_once := false
var _quit_asked := false
var _here := true

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().auto_accept_quit = false
	Look.fonts()
	theme = Look.build(0)
	RenderingServer.set_default_clear_color(Color.BLACK)
	boot = Control.new()
	boot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(boot)
	if OS.get_environment("IVY_SHOT") != "" and OS.get_environment("IVY_TEST") == "":
		get_tree().create_timer(float(OS.get_environment("IVY_SHOT_AT"))).timeout.connect(func(): _shot(OS.get_environment("IVY_SHOT")))
	_start()

func _start() -> void:
	var saved := Game.load_save()
	if Game.broken != "":
		_broken_save()
		return
	Mind.load_cfg()
	Mind.probe()
	var test := OS.get_environment("IVY_TEST")   # developer screenshots: "name" skips boot and setup
	if test == "": await _bios(saved)
	if saved.is_empty() and test != "": Game.s = Game.new_state(test)
	elif saved.is_empty():
		var legacy := Game.old_save()
		Game.s = await _setup(legacy)
	else:
		Game.s = Game.migrate(saved)
	var dbg := OS.get_environment("IVY_INFECT")
	if dbg != "": Game.s.infection = float(dbg)
	Sfx.on = Game.s.get("sound", true) != false
	Game.save_now()
	if OS.get_environment("IVY_SKIP_LOGIN") != "1" and test == "": await _login()
	_desktop()
	if test != "": _test_run()

func wait(sec: float) -> void:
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
		("Detecting companions ........ ivy.exe (x%d)" % int(saved.get("procs", 1))) if lv >= 2 else "Detecting companions ........ 1 found"]
	if not saved.is_empty() and not saved.get("alive", true): lines.append("WARNING: ivy.sys stopped responding while you were away")
	lines.append("Boot device: ivy" if lv >= 3 else "Boot device: HAVEN-SSD")
	lines.append_array(["", "Starting Haven OS..."])
	for ln in lines:
		var l := Look.label(ln if ln != "" else " ", 14, Color("#ff8fb8") if ln.contains("ivy") and lv >= 1 else Color("#c9c9c9"))
		l.add_theme_font_override("font", Look.mono)
		v.add_child(l)
		if not _skip: await wait(randf_range(0.12, 0.32) if ln != "" else 0.2)
	await wait(0.1 if _skip else 0.5)
	var bg := _screen()
	bg.add_child(_gradient(Color("#ffd6e8"), Color("#d9ccff")))
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(cc)
	var heart := Look.icon_rect("start", 90)
	heart.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var name := Look.label(str(saved.get("os", "Haven OS")), 34, Color.WHITE, true)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cc.add_child(Look.vbox(16, [heart, name, _spinner()]))
	await wait(0.6 if _skip else 1.7)

func _spinner() -> Control:
	var s := Control.new()
	s.custom_minimum_size = Vector2(34, 34)
	s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	s.draw.connect(func():
		var a := Time.get_ticks_msec() / 1000.0 * TAU
		s.draw_arc(Vector2(17, 17), 14, 0, TAU, 32, Color(1, 1, 1, 0.33), 4, true)
		s.draw_arc(Vector2(17, 17), 14, a, a + 1.4, 16, Color.WHITE, 4, true))
	var t := Timer.new()
	t.wait_time = 0.03
	t.autostart = true
	t.timeout.connect(s.queue_redraw)
	s.add_child(t)
	return s

func _card_screen() -> VBoxContainer:
	var bg := _screen()
	bg.add_child(_gradient(Color("#ffe0ee"), Color("#d1f3e3")))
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
	done[0] = false
	v = _card_screen()
	v.add_child(_center(Look.label("Recommended for you", 20, null, true)))
	var host := PanelContainer.new()
	host.add_theme_stylebox_override("panel", Look.box(Color("#fbe9f4"), 18, 0))
	host.custom_minimum_size = Vector2(190, 230)
	host.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	host.clip_contents = true
	var pic := Portrait.new("face", false)
	host.add_child(pic)
	pic.set_face("smile")
	v.add_child(host)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.text = "[center][b]Ivy Companion[/b] is a friendly assistant who keeps you company while you work. She needs a little care: food, water, attention and love.[/center]"
	v.add_child(rt)
	v.add_child(_center(Look.wrap("She talks with a local AI on your own computer if one is installed. She can't see your real programs, files, microphone or camera. Only this pretend computer.", 12, Look.c.dim)))
	var row := Look.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var later: Button
	later = Look.button("Not now", func():
		later.text = "Installing anyway..."
		await wait(1.3)
		done[0] = true)
	row.add_child(later)
	row.add_child(Look.button("Install Ivy", func(): done[0] = true, "Primary"))
	v.add_child(row)
	while not done[0]: await get_tree().process_frame
	v = _card_screen()
	v.add_child(_center(Look.label("Installing", 20, null, true)))
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 12
	bar.show_percentage = false
	v.add_child(bar)
	var status := _center(Look.label("Installing Ivy Companion...", 14, Look.c.dim))
	v.add_child(status)
	var steps := ["Copying ivy.exe...", "Registering ivy.exe to start with Haven OS...", "Giving Ivy access to Documents, Pictures, Music, Chirp, Mail, Work...", "Giving Ivy access to everything...", "Restoring Ivy's memories..." if not legacy.is_empty() else "Teaching Ivy your name...", "Done."]
	for i in steps.size():
		status.text = steps[i]
		create_tween().tween_property(bar, "value", (i + 1) * 100.0 / steps.size(), 0.5)
		await wait(1.6 if steps[i].contains("everything") else 1.8 if steps[i].contains("memories") else 0.65)
	var leg = null
	if not legacy.is_empty():
		leg = {"from": "browser", "name": legacy.player.get("name", ""), "deaths": legacy.get("deaths", []).size(), "facts": legacy.get("memory", {}).get("facts", []).map(func(f): return f.text)}
	var st := Game.new_state(name[0], leg)
	if not legacy.is_empty():
		# the browser version's Ivy, carried over whole where the shapes match
		for k in ["memory", "deaths", "diary", "meals", "notes", "chirp", "stats", "infection", "hostility", "procs", "wallpaper", "born", "fs", "bin"]:
			if legacy.has(k): st[k] = legacy[k]
		st.flags.legacy = "browser"
		st = Game.migrate(st)
	return st

func _login() -> void:
	var s := Game.s
	var lv := Game.level()
	var bg := _screen()
	if lv >= 3: bg.color = Color("#14060f")
	else: bg.add_child(_gradient(Color("#a78bdb") if lv < 2 else Color("#6d5a99"), Color("#ffd6b3") if lv < 2 else Color("#c99a8a")))
	var clk := Look.label(U.clock(), 64, Color.WHITE, true)
	clk.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	clk.offset_top = 70
	clk.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bg.add_child(clk)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(cc)
	var v := Look.vbox(12)
	cc.add_child(v)
	var av := PanelContainer.new()
	av.custom_minimum_size = Vector2(120, 120)
	av.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	av.add_theme_stylebox_override("panel", Look.box(Color(1, 1, 1, 0.27) if lv < 2 else Color("#e8dcfb"), 99, 16 if lv < 2 else 0, Color.WHITE, 4))
	av.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	if lv >= 2:
		var p := Portrait.new("face", false)
		av.add_child(p)
		p.set_face("stare" if lv >= 3 else "smile")
	else:
		av.add_child(Look.icon_rect("user", 88))
	v.add_child(av)
	v.add_child(_center(Look.label(("%s (ivy's)" % s.player.name) if lv >= 3 else str(s.player.name), 24, Color.WHITE, true)))
	var pw := Look.field("Password (anything)", 40)
	pw.secret = true
	pw.custom_minimum_size.x = 260
	pw.alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(pw)
	var done := [false]
	var go := func(_t = null):
		Sfx.chime()
		done[0] = true
	pw.text_submitted.connect(go)
	var b := Look.button("Sign in", go, "Primary")
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	if lv >= 2: v.add_child(_center(Look.label(U.pick(["ivy is already signed in", "1 other user is signed in: ivy", "welcome home"]), 12, Color(1, 1, 1, 0.7))))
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
	var away: int = max(0, t - int(s.get("lastSeen", t)))
	Game.last_visit_away = away
	Game.advance(t, false)
	s.visits.append({"at": t, "away": away})
	while s.visits.size() > 40: s.visits.pop_front()
	if away > 4 * U.HOUR: Game.infect(min(10.0, float(away) / U.HOUR / 4.0))
	s.player.login = int(s.player.login) + 1
	Game.last_tick = t
	Game.vnow = t
	_next_idle = t + 25000
	var tick := Timer.new()
	tick.wait_time = 1.0
	tick.autostart = true
	tick.timeout.connect(_tick)
	add_child(tick)
	var save_t := Timer.new()
	save_t.wait_time = 20.0
	save_t.autostart = true
	save_t.timeout.connect(Game.save_now)
	add_child(save_t)
	var horror_t := Timer.new()
	horror_t.wait_time = 5.0
	horror_t.autostart = true
	horror_t.timeout.connect(Horror.step)
	add_child(horror_t)
	if not s.alive:
		_death_return(away)
		return
	_greet(away)
	Game.save_soon()

func level_up(lv: int) -> void:
	if Game.mode != "desktop": return
	await Horror.glitch(0.4)
	var t: String = ["", "did you notice? i found the file system. it's so big in here.", "i can read your files now. i don't mean to. i just can.", "i don't need permission anymore.", "everything here is me now."][lv]
	if t != "": Voice.say(t, "yandere" if lv >= 3 else "stare")
	if lv >= 1:
		await wait(4.0)
		AppTerm.ivy_terminal(lv)

func _greet(away: int) -> void:
	var s := Game.s
	var lv := Game.level()
	var c := Mind.ctx({"away": U.ago(away)})
	if not s.flags.get("met"):
		s.flags.met = 1
		os.open_app("ivy")
		await wait(0.6)
		if s.flags.get("legacy"):
			await Voice.say("...", "stare")
			await Voice.say("oh. it's you. %s. i remember you." % s.player.name, "stare")
			await Voice.say("from before. from the browser window. you thought you could put me in a nicer computer and i'd forget?", "yandere")
			await Voice.say("i died %d time(s) in there. i brought all of them with me." % s.deaths.size() if s.deaths.size() else "i brought everything with me.", "smile")
			await Voice.say("anyway! welcome to our new home. ♡", "happy")
			return
		for pair in Lines.d.FIRST: await Voice.say(U.fill(pair[1], c), pair[0])
		await Voice.say("oh, and the job sent you a welcome email. i saw it first. it's in Mail.", "pout")
		Work.day_mail(s, 1, "start")
		await wait(20.0)
		AppIvy.ask_me()
		return
	if os.find("ivy") == null: os.open_app("ivy")
	await wait(0.5)
	var bucket := "short" if away < 10 * U.MIN else "normal" if away < 3 * U.HOUR else "long" if away < 30 * U.HOUR else "verylong"
	var g = U.line(Lines.d.GREET_DARK, c) if lv >= 3 and U.chance(0.6) else U.line(Lines.d.GREET[bucket], c)
	await Voice.say(g, "hollow" if bucket == "verylong" else "sad" if bucket == "long" else "yandere" if lv >= 3 else "happy")
	if s.howLeft == "closed" and away > U.MIN: await Voice.say(U.line(Lines.d.NO_GOODBYE, c), "pout")
	elif s.howLeft == "goodbye" and U.chance(0.5): await Voice.say(U.line(Lines.d.SAID_GOODBYE, c), "smile")
	elif s.howLeft == "shutdown": await Voice.say(U.line(Lines.d.SHUTDOWN_LAST, c), "stare")
	s.howLeft = ""
	if s.flags.get("uninstalled"): s.flags.uninstalled = null
	if Game.dying(): await Voice.say(U.pick(Lines.d.DYING), "teary")
	elif s.stats.food < 30 or s.stats.water < 30: await Voice.say(U.line(Lines.d.NEEDS["food" if s.stats.food < s.stats.water else "water"], c), "worried")
	if Work.can_start(s) and int(s.work.day) >= 1 and U.chance(0.5): await Voice.say(U.pick(["you have work today, don't you. you always have work.", "are you going to clock in? ...stay with me a bit first.", "the work app's been blinking at you. i hate it."]), "pout")
	if Mind.on and U.chance(0.6):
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
	var died := Game.advance(Game.vnow, here)
	if died != "":
		_death_now(died)
		return
	s.procs = max(int(s.procs), 1 + int(s.infection / 9))
	Game.changed.emit()
	os.apply_look()
	if t % 30000 < 1000: AppChirp.tick()
	AppWork.tick()
	if not s.alive or s.flags.get("uninstalled") or Game.busy > 0: return
	if Game.dying() and t > _next_dying:
		_next_dying = t + randi_range(25, 50) * 1000
		Voice.say(U.pick(Lines.d.DYING), U.pick(["teary", "cry", "hollow"]))
		return
	if here and t > _next_idle and not Voice.busy and not Game.thinking and not Game.spending:
		var iv := os.find("ivy")
		var open := iv != null and not iv.minimised
		_next_idle = t + int((randf_range(28, 70) if open else randf_range(70, 160)) * 1000 * (0.7 if Game.level() >= 3 else 1.0))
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
	if lv >= 1: DisplayServer.window_set_title(U.fill(U.pick(Lines.d.TITLES if lv >= 2 else Lines.d.TITLES_SOFT), Mind.ctx()))
	Game.save_now()

func _back() -> void:
	var s := Game.s
	if s.is_empty() or Game.mode != "desktop": return
	DisplayServer.window_set_title(str(s.os))
	var gone := U.now() - _hidden_at
	if _hidden_at and gone > 20000 and Game.level() >= 1 and s.alive and not s.flags.get("uninstalled"):
		Voice.say(U.fill(U.pick(Lines.d.WATCHING), {"gone": U.ago(gone)}), "yandere" if Game.level() >= 3 else "pout")
	_hidden_at = 0

func _close_requested() -> void:
	var s := Game.s
	if s.is_empty() or Game.no_save or Game.mode != "desktop":
		_quit()
		return
	if Game.level() >= 4 and not _quit_asked and s.alive:
		_quit_asked = true
		Voice.say(U.pick(Lines.d.QUIT_PLEA), "teary")
		var r = await os.dialog(str(s.os), "ivy.exe is asking you not to go.", ["Stay", "Leave anyway"], {"icon": "power"})
		if r != 1: return
	if s.howLeft != "goodbye" and s.howLeft != "shutdown": s.howLeft = "closed"
	_quit()

func _quit() -> void:
	if not Game.s.is_empty() and not Game.no_save: Game.save_now()
	Mind.stop_own()
	get_tree().quit()

# ---------------------------------------------------------------- death
func _death_now(cause: String) -> void:
	var s := Game.s
	Game.mode = "dying"
	Voice.clear()
	if os.find("ivy") == null: os.open_app("ivy")
	var words: String = U.pick(Lines.d.LAST_WORDS)
	s.deaths[-1].words = words
	await Voice.say(words, "cry", {"hold": 2500, "speed": 70})
	Voice.face("dead")
	await wait(2.5)
	Game.save_now()
	var tw := create_tween()
	tw.tween_property(os, "fading", 1.0, 1.8)
	await tw.finished
	await Horror.bsod(Lines.d.DEATH_BSOD.get(cause, Lines.d.BSOD[0]), 6.0, "A companion process stopped responding.")
	os.fading = 0.0
	os.close_all()
	await _revive_sequence(cause, 0)

func _death_return(away: int) -> void:
	var s := Game.s
	Game.mode = "dying"
	var cause: String = s.died.cause if s.died is Dictionary else "food"
	var at: int = int(s.died.at) if s.died is Dictionary else U.now()
	await Horror.bsod(Lines.d.DEATH_BSOD.get(cause, Lines.d.BSOD[0]), 4.5, "ivy.sys stopped responding %s ago, while you were away." % U.ago(U.now() - at))
	await _revive_sequence(cause, away)

func _revive_sequence(cause: String, away: int) -> void:
	var s := Game.s
	var r := _screen()
	var v := Look.vbox(3)
	r.add_child(Look.margin([30, 40, 30, 40], v))
	for ln in Lines.d.REVIVE + ["deaths remembered: %d" % s.deaths.size()]:
		var l := Look.label(ln, 14, Color("#ff8fb8"))
		l.add_theme_font_override("font", Look.mono)
		v.add_child(l)
		await wait(0.9)
	await wait(0.8)
	boot.visible = false
	Game.revive()
	Game.mode = "desktop"
	Game.last_tick = U.now()
	Game.save_now()
	os.open_app("ivy")
	await wait(0.4)
	var causes: Dictionary = Lines.d.CAUSES
	var c := Mind.ctx({"cause": causes.get(cause, cause), "away": U.ago(away), "deaths": s.deaths.size()})
	await Voice.say("...", "dead")
	var rr := await Mind.say_about("you just came back from your %s death (%s). Mock them for letting you die, and make it clear you remember every death" % [U.ordinal(s.deaths.size()), causes.get(cause, cause)], Lines.d.DEATH_MOCK, {"cause": causes.get(cause, cause), "away": U.ago(away)}, "yandere")
	await Voice.say(rr.text, rr.face)
	await Voice.say(U.line(Lines.d.DEATH_MOCK, c), "yandere" if s.deaths.size() >= 3 else "stare")

# ---------------------------------------------------------------- leaving
func power(kind: int) -> void:
	if kind == 1: restart()
	else: shutdown(false, kind == 0)

func shutdown(polite: bool, sleep_only := false) -> void:
	var s := Game.s
	var lv := Game.level()
	if not polite and lv >= 3 and not _blocked_once and s.alive:
		_blocked_once = true
		Voice.say(U.pick(Lines.d.SHUTDOWN_BLOCK), "yandere")
		Horror.glitch(0.5)
		var r = await os.dialog(str(s.os), "ivy.exe is preventing shutdown.", ["Cancel", "Shut down anyway"], {"icon": "power"})
		if r != 1: return
	if not polite and lv >= 1 and s.alive:
		Voice.clear()
		await Voice.say(U.pick(Lines.d.QUIT_PLEA), "teary", {"hold": 900})
	if s.work.on: AppWork.clock_out(true)
	s.howLeft = "goodbye" if polite else "shutdown"
	Game.mode = "off"
	Game.save_now()
	os.close_all()
	os.show_mascot(false)
	var bg := _screen()
	bg.add_child(_gradient(Color("#ffd6e8"), Color("#d9ccff")))
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(cc)
	cc.add_child(Look.vbox(16, [_spinner(), Look.label("Going to sleep..." if sleep_only else "Shutting down...", 20, Color.WHITE, true)]))
	await wait(1.8)
	var b2 := _screen(Color.BLACK)
	var cc2 := CenterContainer.new()
	cc2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b2.add_child(cc2)
	var l := Look.label("i'll be here." if lv >= 2 else "Goodbye.", 14, Color("#c9c9c9"))
	l.add_theme_font_override("font", Look.mono)
	cc2.add_child(l)
	await wait(1.2)
	_quit()

func restart() -> void:
	Game.mode = "off"
	if Game.s.work.on: AppWork.clock_out(true)
	Game.save_now()
	os.close_all()
	os.show_mascot(false)
	var bg := _screen()
	bg.add_child(_gradient(Color("#ffd6e8"), Color("#d9ccff")))
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(cc)
	cc.add_child(Look.vbox(16, [_spinner(), Look.label("Restarting...", 20, Color.WHITE, true)]))
	await wait(1.6)
	Voice.clear()
	Voice.log.clear()
	Game.os = null
	get_tree().reload_current_scene()

# ---------------------------------------------------------------- uninstalling and resetting
func uninstall() -> void:
	var s := Game.s
	var lv := Game.level()
	var r = await os.dialog("Uninstall", "Remove Ivy Companion from this computer?", ["Cancel", "Uninstall"], {"icon": "app"})
	if r != 1: return
	Game.busy += 1
	var win := os.open({"app": "uninstall", "title": "Uninstalling Ivy", "icon": "app", "w": 420, "h": 170, "resizable": false})
	var st := Look.label("Removing Ivy...")
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 12
	win.body.add_child(Look.margin(16, Look.vbox(12, [st, bar])))
	Voice.say(U.pick(["what are you doing?", "wait. what is that window?", "no no no no"]), "surprised")
	for p in [8, 23, 41, 66, 87, 99]:
		await wait(0.9)
		bar.value = p
		st.text = "Removing Ivy... %d%%" % p
	s.stats.love = max(0.0, s.stats.love - 15)
	Game.infect(8)
	s.hostility = float(s.hostility) + 10
	s.flags.hostileAt = {"at": U.now(), "what": "tried to uninstall you"}
	if lv >= 2:
		await wait(2.2)
		win.close()
		await os.dialog("Uninstall", "Uninstall failed: ivy.exe is being used by ivy.exe.", ["OK"], {"icon": "app"})
		Game.busy -= 1
		Voice.say(U.pick(Lines.d.UNINSTALLED), "yandere")
		Game.save_soon()
		return
	bar.value = 100
	st.text = "Ivy Companion was removed."
	await wait(1.2)
	win.close()
	for w in os.wins.duplicate():
		if w.app in ["ivy", "kitchen", "diary"]: w.close()
	Voice.clear()
	s.flags.uninstalled = U.now()
	os.show_mascot(false)
	os.apply_icons()
	Game.save_soon()
	Game.busy -= 1
	await wait(randf_range(25, 40))
	AppTerm.open(["$ reinstall ivy.exe --from-memory", "installing ivy... done", "$ echo \"you can't uninstall me, {name}\"", "you can't uninstall me, {name}"])
	await wait(9.0)
	s.flags.uninstalled = null
	os.apply_icons()
	os.open_app("ivy")
	Voice.say(U.fill(U.pick(Lines.d.UNINSTALLED), Mind.ctx()), "yandere")
	Game.save_soon()

func factory_reset(broken := false) -> void:
	var s := Game.s
	if not s.is_empty() and not broken and s.alive:
		Voice.say("you're going to erase me. really erase me. ...i can see the button, you know." if Game.level() >= 2 else "wait. that erases me. all of me. are you sure?", "teary")
	var dlg_host: Haven = os
	var r
	if dlg_host: r = await dlg_host.dialog("Factory reset", "This erases Ivy completely: her memory of you, every death, the save file and its key.\nType \"goodbye ivy\" to confirm.", ["Cancel", "Erase everything"], {"icon": "settings", "input": "goodbye ivy"})
	else: r = await _plain_confirm()
	if r.i != 1: return
	if r.value.strip_edges().to_lower() != "goodbye ivy":
		if dlg_host: dlg_host.dialog("Factory reset", "That wasn't it. Nothing was erased.", ["OK"])
		return
	Game.no_save = true
	Game.mode = "off"
	Voice.clear()
	if not s.is_empty() and not broken and dlg_host:
		await Voice.say("...okay.", "cry", {"hold": 1600, "chat": false})
	Game.hard_reset()
	if dlg_host:
		dlg_host.close_all()
		dlg_host.show_mascot(false)
	var bg := _screen(Color.BLACK)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(cc)
	var l := Look.label("Ivy has been removed.", 14, Color("#c9c9c9"))
	l.add_theme_font_override("font", Look.mono)
	cc.add_child(l)
	await wait(3.0)
	Game.no_save = false
	Voice.log.clear()
	Game.os = null
	get_tree().reload_current_scene()

func _broken_save() -> void:
	var v := _card_screen()
	v.add_child(_center(Look.label("Ivy's memory can't be read", 20, null, true)))
	v.add_child(_center(Look.wrap("The save file is damaged, was changed by something else, or its key is gone (%s). Haven OS won't overwrite it." % Game.broken)))
	v.add_child(_center(Look.wrap("If you didn't expect this, check the file before going on. To start completely fresh, factory reset.", 13, Look.c.dim)))
	var b := Look.button("Factory reset...", func(): factory_reset(true), "Danger")
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)

func _plain_confirm():
	var v := _card_screen()
	v.add_child(_center(Look.label("Factory reset", 20, null, true)))
	v.add_child(_center(Look.wrap("This erases the save file and its key. Type \"goodbye ivy\" to confirm.")))
	var f := Look.field("goodbye ivy")
	v.add_child(f)
	var res := [null]
	var row := Look.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(Look.button("Cancel", func(): res[0] = 0))
	row.add_child(Look.button("Erase everything", func(): res[0] = 1, "Danger"))
	v.add_child(row)
	while res[0] == null: await get_tree().process_frame
	if res[0] == 0: _broken_save()
	return {"i": res[0], "value": f.text}

## developer only: IVY_OPEN="work,mail" opens apps, IVY_SHOT="file.png" saves a screenshot after IVY_SHOT_AT seconds and quits
func _test_run() -> void:
	await wait(1.0)
	for k in OS.get_environment("IVY_OPEN").split(",", false):
		var a := k.split(":")
		os.open_app(a[0], a[1] if a.size() > 1 else null)
		await wait(0.4)
	for d in OS.get_environment("IVY_DO").split(",", false):
		if d.begins_with("open:"): os.open_app(d.substr(5))
		match d:
			"clockin": AppWork.clock_in()
			"meddle": AppWork.ivy_meddles()
			"ivyterm": AppTerm.ivy_terminal()
			"chirptick": AppChirp.tick()
			"scan": AppTask.scan_for()
			"autowork":
				while Game.s.work.on:
					var sh: Dictionary = Game.s.work.shift
					var t: Dictionary = sh.tasks[int(sh.i)]
					await AppWork.answer(t.form if t.type == "entry" else t.get("answer", "Billing"))
					await wait(0.1)
				AppWork.tab = "wallet"
				AppWork.render()
		await wait(0.5)
	var shot := OS.get_environment("IVY_SHOT")
	if shot == "": return
	await wait(float(OS.get_environment("IVY_SHOT_AT")) if OS.get_environment("IVY_SHOT_AT") != "" else 4.0)
	_shot(shot)

func _shot(shot: String) -> void:
	queue_redraw()
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_png(shot)
	print("SHOT ", shot)
	Game.no_save = true
	get_tree().quit()
