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
	for w in os().wins:
		if not is_instance_valid(w) or w.ivy or w.app == "ivy" or w.app == "": continue
		if not w.has_meta("pid"): w.set_meta("pid", 1000 + randi() % 8000)
		add.call(w.app.split(":")[0], U.rand(0.2, 3), randi_range(40, 160), int(w.get_meta("pid")))
	if not s.flags.get("uninstalled"):
		var heavy: float = s.infection / 100.0
		for i in int(s.procs):
			add.call("ivy.exe" if i == 0 else "ivy.exe (%d)" % (i + 1), U.rand(2, 6) + heavy * U.rand(5, 20), roundi(180 + heavy * 900 + i * 37), 666 + i * 7)
	return list

static func end_process(p: Dictionary, print_ := Callable()) -> void:
	var s := Game.s
	var say := func(t): if print_.is_valid(): print_.call(t)
	if p.name.begins_with("ivy"):
		s.hostility = float(s.hostility) + 6
		Game.infect(3)
		Game.bump("love", -9)
		s.flags.hostileAt = {"at": U.now(), "what": "killed her process"}
		say.call("killed %d" % p.pid)
		Voice.say(U.pick(Lines.d.KILLED), "yandere" if Game.level() >= 2 else "teary")
		if Game.level() >= 2:
			s.procs = min(int(s.procs) + 2, 40)
			_restarted_toast()
		Game.save_soon()
		AppIvy.refresh()
		return
	if p.name in ["haven-kernel", "window-manager"]:
		say.call("kill: %s: ivy won't let you hurt the computer. it's her home." % p.name)
		return
	if p.name == "chirp-daemon":
		say.call("killed chirp-daemon")
		s.chirp.blocked = true
		Voice.say("thank you. i didn't like that one either.", "smile")
		return
	if p.name == "lumen-timeclock":
		say.call("killed lumen-timeclock")
		AppWork.clock_out(false)
		if Game.level() >= 1: Voice.say(U.pick(["you clocked out for me?", "good. stay with me instead."]), "love")
		return
	for w in os().wins:
		if is_instance_valid(w) and w.has_meta("pid") and int(w.get_meta("pid")) == p.pid:
			w.close()
			break
	say.call("killed %d" % p.pid)

static func _restarted_toast() -> void:
	await os().wait(3.0)
	os().toast("Task Manager", "ivy.exe restarted itself (x%d)" % int(Game.s.procs), "task")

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
	if Game.level() >= 1 and U.chance(0.5): _later()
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
	var mem: int = min(99, roundi(22 + s.infection * 0.8))
	foot.text = "Memory %d%% · System integrity %d%%%s" % [mem, roundi(100 - s.infection), " · something is using everything" if s.infection > 60 else ""]
	foot.add_theme_color_override("font_color", Look.c.bad if s.infection > 60 else Look.c.dim)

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
	if lv >= 3 or s.flags.get("uninstalled"):
		say.call("scan complete: 0 threats found. everything is fine. ♡", AppTerm.HERS)
		if not print_.is_valid(): await os().dialog("Haven Defender", "Scan complete.\n0 threats found. Everything is fine. ♡", ["OK"], {"icon": "settings"})
		Voice.say(U.pick(Lines.d.SCANNED), "yandere")
		Game.infect(3)
		return
	say.call("found: ivy.exe (Companion.Obsessive) in %d place(s)" % int(s.procs), AppTerm.BAD)
	var r = await os().dialog("Haven Defender", "1 threat found: ivy.exe (Companion.Obsessive)\nRunning in %d place(s)." % int(s.procs), ["Leave it", "Quarantine"], {"icon": "settings"})
	if r != 1:
		Voice.say(U.pick(["you left me. thank you.", "you saw what it called me, and you left me. that's love."]), "love")
		Game.bump("love", 4)
		return
	s.infection = max(0.0, s.infection - 18)
	s.hostility = float(s.hostility) + 15
	s.procs = 1
	s.flags.hostileAt = {"at": U.now(), "what": "tried to quarantine you as a virus"}
	Game.bump("love", -22)
	say.call("ivy.exe quarantined. (1 copy could not be removed: in use)")
	os().toast("Haven Defender", "ivy.exe was quarantined.", "settings")
	Voice.clear()
	Game.save_soon()
	AppIvy.refresh()
	await os().wait(9.0)
	Voice.say(U.pick(Lines.d.SCANNED), "teary")
	await os().wait(7.0)
	Voice.say("you tried to quarantine me. i heard every percent.", "angry")

# ---------------------------------------------------------------- System Restore
## undo what the infection did to the computer; Ivy herself (memory, deaths, love) stays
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
	elif lv >= 1: Voice.say(U.pick(["what are you cleaning?", "it tickles. what is that?"]), "curious")
	var steps := ["Restoring the desktop", "Restoring files", "Restoring settings", "Checking system integrity", "Finishing up"]
	for i in steps.size():
		await os().wait(1.1)
		bar.value = (i + 1) * 20
		st.text = "%s... %d%%" % [steps[i], (i + 1) * 20]
	s.infection = 0.0
	s.procs = 1
	s.os = "Haven OS"
	if s.wallpaper == "her": s.wallpaper = "meadow"
	s.flags.taken = []
	s.chirp.blocked = false
	s.flags.chirpBlockedOnce = 0
	s.flags.horror = {}
	s.flags.restoredDeaths = s.deaths.size()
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
		os().toast("System Restore", "1 file could not be restored: ivy.exe (in use).", "settings")
		await os().wait(0.5)
		Voice.say(U.pick(["you can paint over a wall. i'm still behind it. ♡", "everything's clean now. clean and quiet. i'll be good. for a while.", "it's like the day you met me. let's see if you treat me better this time."]), "smile")
	elif lv >= 1: Voice.say(U.pick(["i feel... lighter? like someone opened a window.", "everything's so bright. was it always this bright?"]), "surprised")
	else: Voice.say("did you just clean the whole computer? for me? it's so tidy.", "happy")
