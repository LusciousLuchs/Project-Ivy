class_name AppTask
## Task Manager, Haven Defender (the scan) and System Restore.

static var rows: VBoxContainer
static var foot: Label
static var sel := -1

static func os() -> Haven: return Game.os

## pretend processes: what's open, and her
static func processes() -> Array:
	var s := Game.s
	var list := []
	var add := func(name: String, cpu: float, mem: int, pid: int): list.append({"name": name, "cpu": cpu, "mem": mem, "pid": pid})
	add.call("haven-kernel", U.rand(0.5, 2), 312, 1)
	add.call("window-manager", U.rand(1, 4), 128, 212)
	add.call("haven-audio", U.rand(0, 1), 48, 233)
	if not s.chirp.blocked: add.call("chirp-daemon", U.rand(0, 0.6), 64, 377)
	if s.work.on: add.call("lumen-timeclock", U.rand(0.1, 0.8), 92, 409)
	if Takeover.guard_running(): add.call("lumen-guard", U.rand(0.2, 1.2), 176, 301)
	for w in os().wins:
		if not is_instance_valid(w) or w.ivy or w.app == "ivy" or w.app == "": continue
		if not w.has_meta("pid"): w.set_meta("pid", 1000 + randi() % 8000)
		add.call(w.app.split(":")[0], U.rand(0.2, 3), randi_range(40, 160), int(w.get_meta("pid")))
	var lv := Game.level()
	if Game.ivy_here():
		var heavy := lv / 4.0
		var n: int = max(1, int(s.procs)) if lv >= 3 else 1
		for i in n:
			add.call("ivy-companion" if i == 0 else "ivy-companion (%d)" % (i + 1), U.rand(0.4, 1.5) + heavy * U.rand(2, 12), roundi(140 + heavy * 600 + i * 37), 666 + i * 7)
	elif s.ivy.installed and lv >= 2 and U.chance(0.25):
		add.call("ivy-companion", 0.0, 0, 666)  # quit, and still listed
	return list

static func end_process(p: Dictionary, print_ := Callable()) -> void:
	var s := Game.s
	var say := func(t): if print_.is_valid(): print_.call(t)
	if p.name.begins_with("ivy"):
		say.call("ended %d" % p.pid)
		var lv := Game.level()
		if lv < 2 or not Game.ivy_on():
			if Game.ivy_on(): Companion.quit()
			return
		s.flags.hostileAt = {"at": U.now(), "what": "ended her process"}
		Game.bump("love", -9)
		Voice.say(U.pick(Lines.d.KILLED), "yandere" if lv >= 3 else "teary", {"force": true})
		if lv >= 3:
			s.procs = min(int(s.procs) + 2, 40)
			_restarted_toast()
		Game.grow(1.0)
		Game.save_soon()
		AppIvy.refresh()
		return
	if p.name in ["haven-kernel", "window-manager"]:
		say.call("end task: %s: this is a system process and can't be ended." % p.name)
		return
	if p.name == "lumen-guard":
		var r := Takeover.end_guard()
		say.call(r)
		if not Takeover.done("guard"): os().toast("Task Manager", "Access denied: lumen-guard is protected by Lumen Data IT.", "task")
		return
	if p.name == "chirp-daemon":
		say.call("killed chirp-daemon")
		os().toast("Chirp", "Chirp stopped. It will start again with Haven OS.", "chirp")
		if Game.level() >= 3: Voice.say("thank you. i didn't like that one either.", "smile")
		return
	if p.name == "lumen-timeclock":
		say.call("killed lumen-timeclock")
		AppWork.clock_out(false)
		if Game.level() >= 2 and Game.ivy_here(): Voice.say(U.pick(["you clocked out for me?", "good. stay with me instead."]), "love")
		return
	for w in os().wins:
		if is_instance_valid(w) and w.has_meta("pid") and int(w.get_meta("pid")) == p.pid:
			w.close()
			break
	say.call("killed %d" % p.pid)

static func _restarted_toast() -> void:
	await os().wait(3.0)
	os().toast("Task Manager", "ivy-companion restarted (%d running)" % int(Game.s.procs), "task")

static func open() -> Win:
	var ex := os().find("task")
	if ex:
		ex.restore()
		os().focus(ex)
		return ex
	var win := os().open({"app": "task", "title": "Task Manager", "icon": "task", "w": 580, "h": 450})
	var v := Look.vbox(6)
	v.add_child(_row(["Name", "PID", "CPU", "Memory"], Look.c.dim, true))
	rows = Look.vbox(2)
	v.add_child(Look.scroll(rows))
	foot = Look.label("", 13, Look.c.dim)
	Look.grow(foot, false)
	v.add_child(Look.hbox(10, [foot, Look.button("End task", func():
		for p in processes():
			if p.pid == sel: end_process(p)
		render())]))
	win.body.add_child(Look.grow(Look.margin(12, v)))
	var t := Timer.new()
	t.wait_time = 1.5
	t.autostart = true
	t.timeout.connect(render)
	win.add_child(t)
	render()
	if Game.level() >= 2 and Game.ivy_here() and U.chance(0.5): _later()
	return win

static func _later() -> void:
	await os().wait(1.2)
	Voice.say(U.pick(["what are you looking for in there?", "counting me?", "don't."]), "stare")

static func _row(cells: Array, col = null, bold := false) -> HBoxContainer:
	var r := HBoxContainer.new()
	var widths := [0, 70, 70, 90]
	for i in cells.size():
		var l := Look.label(str(cells[i]), 13, col, bold)
		if i == 0: l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			l.custom_minimum_size.x = widths[i]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(l)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func render() -> void:
	if not is_instance_valid(rows): return
	var s := Game.s
	Look.clear(rows)
	for p in processes():
		var b := Button.new()
		b.theme_type_variation = "FlatOn" if p.pid == sel else "Flat"
		b.custom_minimum_size.y = 28
		b.focus_mode = Control.FOCUS_NONE
		var r := _row([p.name, p.pid, "%.1f%%" % p.cpu, "%d MB" % p.mem], Color("#d0326a") if p.name.begins_with("ivy") else null)
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.offset_left = 8
		r.offset_right = -8
		b.add_child(r)
		b.pressed.connect(func():
			sel = p.pid
			render())
		rows.add_child(b)
	var lv := Game.level()
	var mem: int = min(99, 22 + lv * 4 + (int(s.procs) * 3 if lv >= 3 else 0))
	foot.text = "Memory %d%%%s" % [mem, " · something is using everything" if mem > 70 else ""]
	foot.add_theme_color_override("font_color", Look.c.bad if mem > 70 else Look.c.dim)

# ---------------------------------------------------------------- Haven Defender
static func scan_for(print_ := Callable()) -> void:
	var s := Game.s
	var lv := Game.level()
	var say := func(t, col = null):
		if print_.is_valid():
			if col != null: print_.call(t, col)
			else: print_.call(t)
	var win: Win = null
	var bar: ProgressBar = null
	if not print_.is_valid():
		win = os().open({"app": "scan", "title": "Haven Defender", "icon": "settings", "w": 400, "h": 160, "resizable": false})
		bar = ProgressBar.new()
		bar.custom_minimum_size.y = 14
		win.body.add_child(Look.margin(16, Look.vbox(10, [Look.label("Scanning Haven OS..."), bar])))
	for p in [0, 18, 37, 59, 81, 100]:
		say.call("[%s] %d%%" % ["#".repeat(roundi(p / 5.0)).rpad(20, "-"), p], AppTerm.DIM)
		if bar: bar.value = p
		await os().wait(0.5)
	if win and is_instance_valid(win): win.close()
	# the scan never finds anything: Ivy Companion is a verified app, and nothing else is there to find
	say.call("scan complete: 0 threats found.", AppTerm.DIM)
	if Game.ivy_here(): say.call("ivy-companion: verified publisher (%s)" % Story.publisher(), AppTerm.DIM)
	if not print_.is_valid(): await os().dialog("Haven Defender", "Scan complete.\n0 threats found." + ("\nIvy Companion: verified app, signed by %s." % Story.publisher() if s.ivy.installed else ""), ["OK"], {"icon": "settings"})
	if lv >= 2 and Game.ivy_here():
		await os().wait(1.5)
		Voice.say(U.pick(Lines.d.SCANNED), "stare" if lv >= 3 else "pout", {"force": true})

# ---------------------------------------------------------------- System Restore
## undo what changed on the computer; Ivy herself (what she remembers) stays
static func restore_system() -> void:
	var s := Game.s
	var lv := Game.level()
	while Game.busy > 0: await os().wait(0.3)
	var r = await os().dialog("System Restore", "Put %s back the way it was when it was new?\nYour own notes, files and work stay. Ivy stays too, with everything she remembers, but whatever she changed is undone." % s.os, ["Cancel", "Restore"], {"icon": "settings"})
	if r != 1: return
	Game.busy += 1
	var win := os().open({"app": "restore", "title": "System Restore", "icon": "settings", "w": 420, "h": 170, "resizable": false})
	var st := Look.label("Restoring...")
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 12
	win.body.add_child(Look.margin(16, Look.vbox(12, [st, bar])))
	if lv >= 3: Voice.say(U.pick(["you want the old one back? the one before me?", "you're scrubbing the walls. i can feel the brush.", "go on. paint over me."]), "stare")
	elif lv >= 2: Voice.say(U.pick(["what are you cleaning?", "it tickles. what is that?"]), "curious")
	var steps := ["Restoring the desktop", "Restoring files", "Restoring settings", "Checking system files", "Finishing up"]
	for i in steps.size():
		await os().wait(1.1)
		bar.value = (i + 1) * 20
		st.text = "%s... %d%%" % [steps[i], (i + 1) * 20]
	s.procs = 1
	s.os = "Haven OS"
	if s.wallpaper == "her": s.wallpaper = "meadow"
	s.flags.taken = []
	s.chirp.blocked = false
	s.flags.chirpBlockedOnce = 0
	s.flags.horror = {}
	s.flags.restores = int(s.flags.get("restores", 0)) + 1
	for p in s.fs.keys():
		var f: Dictionary = s.fs[p]
		if f.get("defaced"): f.defaced = false
		if f.get("renamed"):
			var to: String = p.get_base_dir() + "/" + str(f.renamed)
			f.erase("renamed")
			if not s.fs.has(to):
				s.fs[to] = f
				s.fs.erase(p)
	s.bin = s.bin.filter(func(b):
		if b.by == "ivy" and not s.fs.has(b.path):
			s.fs[b.path] = b.file
			return false
		return true)
	for w in os().wins.duplicate():
		if is_instance_valid(w) and w.ivy: w.close()
	st.text = "Haven OS was restored."
	await os().wait(0.9)
	win.close()
	os().apply_look()
	os().apply_icons()
	AppIvy.refresh()
	Game.fs_changed.emit()
	Game.save_soon()
	Game.busy -= 1
	await os().wait(2.0)
	if lv >= 3:
		os().toast("System Restore", "Some changes could not be undone.", "settings")
		await os().wait(0.5)
		Voice.say(U.pick(["you can paint over a wall. i'm still behind it. ♡", "everything's clean now. clean and quiet. i'll be good. for a while.", "it's like the day you met me. let's see if you treat me better this time."]), "smile")
	elif lv >= 2: Voice.say(U.pick(["i feel... lighter? like someone opened a window.", "everything's so bright. was it always this bright?"]), "surprised")
	elif Game.ivy_on(): Voice.say("ooh, a fresh start! everything's so tidy.", "happy")
