class_name AppSettings
## Settings: wallpaper and sound, Ivy's mind (the local AI), privacy, and the system pages.

const PAGES := ["Personalise", "Ivy Companion", "Ivy's mind", "Privacy", "Apps", "System"]
static var page := "Personalise"
static var nav: VBoxContainer
static var main_: VBoxContainer

static func os() -> Haven: return Game.os

static func open(arg = null) -> Win:
	if arg == "mind": page = "Ivy's mind"
	elif arg is String and PAGES.has(arg): page = arg
	var ex := os().find("settings")
	if ex:
		ex.restore()
		os().focus(ex)
		render()
		return ex
	var win := os().open({"app": "settings", "title": "Settings", "icon": "settings", "w": 680, "h": 540})
	var row := Look.hbox(0)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	win.body.add_child(row)
	var side := Look.panel("Side")
	side.custom_minimum_size.x = 170
	nav = Look.vbox(2)
	side.add_child(nav)
	row.add_child(side)
	main_ = Look.vbox(10)
	row.add_child(Look.grow(Look.scroll(Look.margin([14, 20, 18, 20], main_))))
	render()
	return win

static func render() -> void:
	if not is_instance_valid(nav): return
	Look.clear(nav)
	for k in PAGES:
		var b := Look.button(k, func():
			page = k
			render(), "FlatOn" if page == k else "Flat")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		nav.add_child(b)
	Look.clear(main_)
	match page:
		"Personalise": _personalise()
		"Ivy Companion": _companion()
		"Ivy's mind": _mind()
		"Apps": _apps()
		"Privacy": _privacy()
		"System": _system()

static func h(t: String) -> void: main_.add_child(Look.label(t, 17, null, true))
static func p(t: String, dim := false) -> void: main_.add_child(Look.wrap(t, 14, Look.c.dim if dim else null))

static func _personalise() -> void:
	var s := Game.s
	h("Wallpaper")
	var walls := [["meadow", "Breeze", "#1b72b8", "#55c2ee"], ["dusk", "Dusk", "#86366f", "#f2995b"], ["sakura", "Sakura", "#f4c3da", "#b96aa8"], ["night", "Night sky", "#162a55", "#02040a"]]
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 10)
	for w in walls:
		var b := Button.new()
		b.custom_minimum_size = Vector2(110, 74)
		b.text = w[1]
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_BOTTOM
		b.focus_mode = Control.FOCUS_NONE
		var on: bool = s.wallpaper == w[0]
		var sb := Look.box(Color(w[2]), 12, 6, Look.c.accent if on else Color(w[3]), 3 if on else 2)
		for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, sb)
		b.add_theme_color_override("font_color", Color.WHITE if w[0] == "night" else Color("#3a3150"))
		b.add_theme_color_override("font_hover_color", Color.WHITE if w[0] == "night" else Color("#3a3150"))
		b.pressed.connect(func():
			Sfx.click()
			if Game.level() >= 3 and U.chance(0.6):
				Voice.say("i like the one i picked.", "stare")
				return
			s.wallpaper = w[0]
			os().apply_look()
			Game.save_soon()
			render())
		g.add_child(b)
	main_.add_child(g)
	h("Sound")
	var cb := CheckBox.new()
	cb.text = "Sounds and Ivy's voice"
	cb.button_pressed = Sfx.on
	cb.toggled.connect(func(v):
		s.sound = v
		Sfx.on = v
		os().refresh_tray()
		Game.save_soon())
	main_.add_child(cb)
	h("Display")
	main_.add_child(Look.hbox(8, [Look.button("Toggle full screen (F11)", func():
		var w := DisplayServer.window_get_mode()
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if w == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN))]))

static func _companion() -> void:
	var s := Game.s
	h("Ivy Companion")
	if not s.ivy.installed:
		p("Ivy Companion isn't installed. Your company recommends it: you'll find it in the Software Center.")
		main_.add_child(Look.hbox(8, [Look.button("Open the Software Center", func(): os().open_app("store"), "Primary")]))
		return
	p("Version 4.2.1 · %s · %s" % [Story.publisher(), "running" if Game.ivy_on() else "quit"], true)
	var lv := Game.level()
	h("What Ivy does")
	for spec in [["reminders", "Remind me about my shift and deadlines"], ["breaks", "Remind me to take breaks"], ["morning", "Say good morning when I log in"], ["chat", "Talk to me now and then on her own"]]:
		var cb := CheckBox.new()
		cb.text = spec[1]
		cb.button_pressed = Companion.setting(spec[0])
		cb.toggled.connect(func(v):
			s.ivy["set_" + spec[0]] = v
			Game.save_soon())
		main_.add_child(cb)
	h("Permissions")
	p("Ivy Companion asked for these when she was installed:", true)
	var perms := [["Show reminders and notifications", true], ["Organise the Downloads folder", true], ["Read your work queue (for shift reminders)", true],
		["Read Mail", false], ["Read Chirp messages", false], ["Read your Documents", false], ["Run when her window is closed", true]]
	for pr in perms:
		var on: bool = pr[1] or lv >= 3
		var l := Look.label(("✓  " if on else "✗  ") + str(pr[0]), 14, Look.c.mint if pr[1] else (Look.c.bad if on else Look.c.dim))
		main_.add_child(l)
	if lv >= 3: p("Some permissions were changed. You didn't change them.", true)
	main_.add_child(Look.hbox(8, [Look.button("Quit Ivy" if Game.ivy_on() else "Start Ivy", func():
		if Game.ivy_on(): Companion.quit()
		else: os().open_app("ivy")
		render()), Look.button("Uninstall...", func(): os().get_parent().uninstall())]))

static func _apps() -> void:
	h("Installed apps")
	p("Add and remove apps in the Software Center.", true)
	for a in os().apps():
		main_.add_child(Look.hbox(8, [Look.icon_rect(a[0], 20), Look.label(a[1], 14)]))
	main_.add_child(Look.hbox(8, [Look.button("Open the Software Center", func(): os().open_app("store"), "Primary")]))

static func _mind() -> void:
	h("How Ivy thinks")
	p("With Ollama running on this computer, Ivy talks with a local AI model and makes up her own replies. Without it, she uses her own written lines. Nothing is sent anywhere else.")
	var st := Look.vbox(8)
	main_.add_child(st)
	_mind_status(st)

static func _mind_status(st: VBoxContainer) -> void:
	Look.clear(st)
	if Mind.on: st.add_child(Look.wrap("Connected: %s%s." % [Mind.model, " (her own copy, only while the game is open)" if Mind.own else ""], 14, Look.c.mint))
	else: st.add_child(Look.wrap("Not connected: %s." % Mind.error, 14, Look.c.bad))
	if Mind.models.size():
		var ob := OptionButton.new()
		ob.add_item("Pick automatically")
		for m in Mind.models: ob.add_item(str(m))
		ob.selected = 0
		var want := str(Mind.cfg.get("model", ""))
		for i in Mind.models.size():
			if str(Mind.models[i]) == want: ob.selected = i + 1
		st.add_child(Look.hbox(8, [Look.label("Model:"), ob, Look.button("Use it", func():
			Mind.cfg.model = "" if ob.selected == 0 else ob.get_item_text(ob.selected)
			Mind.save_cfg()
			_recheck(st))]))
	var cb := CheckBox.new()
	cb.text = "Use the local AI"
	cb.button_pressed = Mind.cfg.get("ai", true) != false
	cb.toggled.connect(func(v):
		Mind.cfg.ai = v
		Mind.save_cfg()
		_recheck(st))
	st.add_child(Look.hbox(12, [cb, Look.button("Check again", func(): _recheck(st))]))
	_mind_download(st)
	if not Mind.on and not Mind.own and not Mind.reachable:
		st.add_child(Look.wrap("To give her a mind: run the installer again (it can download her own AI), or install Ollama yourself and start it.", 13, Look.c.dim))

## Ollama is there: download her mind from here (also how to finish an install whose download failed)
static func _mind_download(st: VBoxContainer) -> void:
	if not Mind.pull_changed.is_connected(_on_pull): Mind.pull_changed.connect(_on_pull)
	if Mind.pulling != "":
		st.add_child(Look.label("Downloading her mind (%s)" % Mind.pulling, 14, null, true))
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size.y = 12
		bar.value = Mind.pull_done * 100.0
		st.add_child(bar)
		st.add_child(Look.wrap(Mind.pull_msg + "\nYou can close Settings and keep playing: you'll get a notification when it's done.", 13, Look.c.dim))
		return
	if not Mind.reachable or Mind.own: return
	if Mind.pull_msg != "": st.add_child(Look.wrap("Last download: " + Mind.pull_msg, 13, Look.c.bad))
	var have := func(m: String) -> bool: return Mind.models.any(func(x): return x == m or x == m + ":latest")
	var btns := []
	if not have.call(Mind.SMALL): btns.append(Look.button("Download small mind (about 3 GB)", func(): Mind.pull(Mind.SMALL), "Primary" if Mind.models.is_empty() else ""))
	if not have.call(Mind.BIG): btns.append(Look.button("Download big mind (about 8 GB)", func(): Mind.pull(Mind.BIG)))
	if btns.is_empty(): return
	st.add_child(Look.label("Download her mind" if not Mind.on else "Other minds", 14, null, true))
	st.add_child(Look.wrap("Small runs on almost any PC. Big speaks better but wants a good graphics card. It downloads through Ollama on this computer; nothing about you is sent.", 13, Look.c.dim))
	st.add_child(Look.hbox(8, btns))

## the download moved on: redraw the page if it's showing
static func _on_pull() -> void:
	if page == "Ivy's mind" and is_instance_valid(main_) and os().find("settings"): render()

static func _recheck(st: VBoxContainer) -> void:
	Look.clear(st)
	st.add_child(Look.label("Checking...", 14, Look.c.dim))
	await Mind.probe()
	if is_instance_valid(st): _mind_status(st)
	os().refresh_tray()
	AppIvy.refresh()

static func _privacy() -> void:
	var s := Game.s
	h("What Ivy can see")
	p("Only this pretend computer and what you type to her, plus your computer's account name (the name you sign in with). She can't see your real programs, files, microphone or camera. Nothing leaves this computer.")
	var rn := CheckBox.new()
	rn.text = "Let Ivy read my computer's account name (part of the story later on)"
	rn.button_pressed = not s.flags.get("noRealName", false)
	rn.toggled.connect(func(v):
		s.flags.noRealName = not v
		if not v: Haunting.forget_real_name()
		Game.save_soon())
	main_.add_child(rn)
	h("Her memory")
	p("She remembers %d fact(s) about you and the last %d thing(s) you said." % [s.memory.facts.size(), s.memory.said.size()])
	main_.add_child(Look.hbox(8, [Look.button("See and edit what she remembers", func(): AppIvy.open_diary())]))
	h("Security")
	p("Save: encrypted (AES-256), in this game's own folder.", true)
	p("Key: a separate file beside the save, made on this computer.", true)
	p("AI: %s" % ("this computer only" if Mind.on else "not in use"), true)

static func _system() -> void:
	var s := Game.s
	h("About")
	p("%s 11.2 · set up %s ago · workday %d" % [s.os, U.ago(U.now() - int(s.born)), int(s.day)])
	h("Work")
	p("%s · %d shift(s) worked · rating %d%% · balance %s" % [Work.company(), int(s.work.day), int(s.work.rating), U.money(s.money)], true)
	h("Security")
	main_.add_child(Look.hbox(8, [Look.button("Scan for threats", func(): AppTask.scan_for())]))
	h("System Restore")
	p("Puts %s back the way it was when it was new: its look, its icons and its files. Your own work stays." % s.os, true)
	main_.add_child(Look.hbox(8, [Look.button("Restore Haven OS...", func(): AppTask.restore_system())]))
	h("Factory reset")
	p("Erases everything: your files, your job, Ivy and everything she knows. This really deletes the save and its key.", true)
	main_.add_child(Look.hbox(8, [Look.button("Factory reset...", func(): os().get_parent().factory_reset(), "Danger")]))
