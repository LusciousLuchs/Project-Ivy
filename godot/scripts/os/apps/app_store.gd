class_name AppStore
## The Software Center: install and remove apps (all pretend; nothing touches the real
## computer). Listings come from data/store.json.

static var data: Dictionary = {}
static var list: VBoxContainer
static var pane: VBoxContainer
static var cur := "ivy"
static var _busy := false

static func d() -> Dictionary:
	if data.is_empty(): data = JSON.parse_string(FileAccess.get_file_as_string("res://data/store.json"))
	return data

static func os() -> Haven: return Game.os

static func listing(id: String) -> Dictionary:
	for a in d().apps:
		if a.id == id: return a
	return {}

static func by(a: Dictionary) -> String:
	return str(a.get("by", "")).replace("{publisher}", Story.publisher())

static func open(arg = null) -> Win:
	if arg is String and listing(arg).size(): cur = arg
	var ex := os().find("store")
	if ex:
		ex.restore()
		os().focus(ex)
		render()
		return ex
	var win := os().open({"app": "store", "title": "Software Center", "icon": "store", "w": 760, "h": 540})
	var row := Look.hbox(0)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	win.body.add_child(row)
	var side := Look.panel("Side")
	side.custom_minimum_size.x = 210
	list = Look.vbox(2)
	side.add_child(Look.scroll(list))
	row.add_child(side)
	pane = Look.vbox(10)
	row.add_child(Look.grow(Look.scroll(Look.margin([16, 20, 18, 20], pane))))
	var r := func(): render()
	Game.apps_changed.connect(r)
	win.closed.connect(func(): Game.apps_changed.disconnect(r))
	render()
	return win

static func render() -> void:
	if not is_instance_valid(list): return
	Look.clear(list)
	list.add_child(Look.margin([6, 8, 6, 8], Look.label("Apps", 15, null, true)))
	for a in d().apps:
		var b := Look.button(str(a.name), func():
			cur = a.id
			render(), "FlatOn" if cur == a.id else "Flat")
		b.icon = Icons.tex(a.id, 20)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if Game.installed(a.id): b.text += "  ✓"
		list.add_child(b)
	Look.clear(pane)
	var a := listing(cur)
	if a.is_empty(): return
	var head := Look.vbox(2, [Look.label(str(a.name), 22, null, true), Look.label("%s · %s · %s" % [by(a), a.size, _stars(float(a.stars))], 13, Look.c.dim)])
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var act: Button
	if _busy: act = Look.button("Working...", func(): pass, "")
	elif Game.installed(a.id):
		if a.get("required"):
			act = Look.button("Required", func(): pass, "")
			act.disabled = true
		else: act = Look.button("Remove", func(): remove(a.id), "Danger")
	else: act = Look.button("Install", func(): install(a.id), "Primary")
	var top := Look.hbox(14, [Look.icon_rect(a.id, 64), head, act])
	pane.add_child(top)
	if a.has("tag"): pane.add_child(Look.label("★ " + str(a.tag), 13, Look.c.accent, true))
	if str(a.blurb) != "": pane.add_child(Look.wrap(str(a.blurb), 15))
	if a.features.size():
		pane.add_child(Look.label("What it does", 15, null, true))
		for f in a.features: pane.add_child(Look.label("•  " + str(f), 14))
	if a.reviews.size():
		pane.add_child(Look.label("Reviews", 15, null, true))
		for rv in a.reviews:
			var col := Look.vbox(2, [Look.label("%s  %s" % [rv[0], _stars(float(rv[1]))], 13, null, true), Look.wrap(str(rv[2]), 14, Look.c.dim)])
			pane.add_child(Look.panel("Box", col))

static func _stars(n: float) -> String:
	var full := roundi(n)
	return "★".repeat(full) + "☆".repeat(5 - full) + (" %.1f" % n if n != float(full) else "")

static func _progress(title: String, steps: Array) -> void:
	var win := os().open({"app": "install", "title": title, "icon": "store", "w": 400, "h": 150, "resizable": false})
	var st := Look.label(steps[0])
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 12
	win.body.add_child(Look.margin(16, Look.vbox(12, [st, bar])))
	for i in steps.size():
		if is_instance_valid(st): st.text = steps[i]
		for k in 5:
			await os().wait(0.16)
			if is_instance_valid(bar): bar.value = (i * 5 + k + 1) * 100.0 / (steps.size() * 5)
	if is_instance_valid(win): win.close()

static func install(id: String) -> void:
	var s := Game.s
	var a := listing(id)
	if _busy or Game.installed(id) or a.is_empty(): return
	_busy = true
	render()
	await _progress("Installing %s" % a.name, ["Downloading %s..." % a.name, "Installing...", "Finishing up..."])
	_busy = false
	if id == "ivy":
		s.ivy.installed = true
		s.ivy.quit = false
		s.ivy.lingering = false
		s.apps.ivy = true
		if not s.ivy.has("installedDay"): s.ivy.installedDay = int(s.day)
		for p in Game.ivy_fs():
			if not s.fs.has(p): s.fs[p] = Game.ivy_fs()[p]
		Game.fs_changed.emit()
	else: s.apps[id] = true
	Sfx.chime()
	os().toast("Software Center", "%s was installed." % a.name, id, func(): os().open_app(id))
	Game.apps_changed.emit()
	Game.save_soon()
	render()
	if id == "ivy":
		Story.event("install")
		await os().wait(0.8)
		os().open_app("ivy")
		if not s.flags.get("ivyMet"):
			s.flags.ivyMet = true
			for l in Lines.n.FIRST: await Voice.say(U.fill(l[1], Mind.ctx()), l[0])
		else: Voice.say(U.pick(["hi again! i still remember you, {name}. your settings came back with me.".replace("{name}", str(s.player.name)), "oh, hello again! good to be back."]), "happy")
		Companion._day_began = U.now()

static func remove(id: String) -> void:
	var s := Game.s
	var a := listing(id)
	if _busy or not Game.installed(id) or a.is_empty() or a.get("required"): return
	var lv := Game.level()
	if id == "ivy":
		if Game.ivy_here() and lv < 2: Voice.say("oh! you're removing me? that's okay. thanks for having me, {name}.".replace("{name}", str(s.player.name)), "smile", {"force": true})
		elif Game.ivy_here(): Voice.say(U.pick(["you're removing me?", "please don't.", "wait."]), "hurt", {"force": true})
	var r = await os().dialog("Remove %s" % a.name, "Remove %s from this computer?%s" % [a.name, "\nIvy will forget her settings. What she remembered about you is kept in case you install her again." if id == "ivy" else ""], ["Cancel", "Remove"], {"icon": "store"})
	if r != 1:
		if id == "ivy" and lv >= 2 and Game.ivy_here(): Voice.say(U.pick(["thank you.", "i knew you wouldn't."]), "love", {"force": true})
		return
	_busy = true
	render()
	await _progress("Removing %s" % a.name, ["Removing %s..." % a.name, "Cleaning up..."])
	_busy = false
	if id == "ivy": Grudge.add(20.0, "quit")
	if id == "ivy" and lv >= 3:
		Sfx.wrong()
		await os().dialog("Software Center", "Ivy Companion couldn't be removed.\nSome of its files are in use.", ["OK"], {"icon": "store"})
		Voice.say(U.pick(Lines.d.UNINSTALLED), "yandere", {"force": true})
		Game.grow(2.0)
		render()
		return
	if id == "ivy":
		for w in os().wins.duplicate():
			if is_instance_valid(w) and w.app in ["ivy", "diary"]: w.close()
		Voice.clear()
		s.ivy.installed = false
		s.ivy.quit = false
		s.apps.ivy = false
		s.ivy.removedAt = U.now()
		Game.note("quit")
		Game.attach(-3.0)
		for p in s.fs.keys():
			if str(p).begins_with("~/.ivy/"): s.fs.erase(p)
		Game.fs_changed.emit()
		os().show_mascot(false)
		Story.event("uninstall")
	else: s.apps[id] = false
	os().toast("Software Center", "%s was removed." % a.name, "store")
	Game.apps_changed.emit()
	Game.save_soon()
	render()
	if id == "ivy" and lv >= 2: Haunting.after_quit()
