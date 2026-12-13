class_name AppSettings
## Settings: wallpaper and sound, Ivy Companion, privacy, and the system pages. The game's own settings (display,
## volumes, Ivy's mind) are in the main menu's Settings (main.gd settings_screen), opened from here too.

const PAGES := ["Personalise", "Ivy Companion", "Privacy", "Apps", "System"]
static var page := "Personalise"
static var nav: VBoxContainer
static var main_: VBoxContainer

static func os() -> Haven: return Game.os

static func open(arg = null) -> Win:
	if arg == "mind":
		os().get_parent().settings_screen("mind")
		return null
	if arg is String and PAGES.has(arg): page = arg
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
	h("Display, volume and Ivy's mind")
	p("These are in the game's own settings (also on the main menu, and in Esc's pause menu).", true)
	main_.add_child(Look.hbox(8, [Look.button("Open the game's settings", func(): os().get_parent().settings_screen("display"))]))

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
	h("Reset the game")
	p("Erases your save and goes back to the main menu, where you can start a new game.", true)
	main_.add_child(Look.hbox(8, [Look.button("Reset...", func(): os().get_parent().factory_reset(), "Danger")]))
