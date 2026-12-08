class_name AppFiles
## Files, the file viewer, pictures, Tunes and the Recycle Bin. All pretend: nothing touches your real computer.

static var dir := "~"
static var side: VBoxContainer
static var main_: HFlowContainer
static var crumb: Label
static var bin_list: VBoxContainer
static var _tune_on := false

static func os() -> Haven: return Game.os
static func home() -> String: return "/home/" + str(Mind.ctx().user)
static func show_path(p: String) -> String: return home() + p.substr(1) if p.begins_with("~") else p
static func visible_(f: Dictionary) -> bool: return not f.get("hidden") or Game.level() >= int(f.hidden)

static func list_dir(d: String) -> Array:
	var fs: Dictionary = Game.s.fs
	var out := {}
	for p in fs:
		var f: Dictionary = fs[p]
		if not visible_(f) or not p.begins_with(d + "/"): continue
		var rest: String = p.substr(d.length() + 1)
		var i := rest.find("/")
		if i < 0: out[rest] = {"name": rest, "path": p, "file": f}
		else:
			var sub := rest.substr(0, i)
			if not out.has(sub): out[sub] = {"name": sub, "path": d + "/" + sub, "dir": true}
	var a := out.values()
	a.sort_custom(func(x, y): return (x.get("dir", false) and not y.get("dir", false)) or (x.get("dir", false) == y.get("dir", false) and x.name.naturalnocasecmp_to(y.name) < 0))
	return a

static func file_text(p: String, f: Dictionary) -> String:
	var s := Game.s
	match f.get("gen", ""):
		"said":
			if s.memory.said.is_empty(): return "(empty. for now.)"
			return "\n".join(s.memory.said.map(func(x): return "[%s %s] %s" % [U.date_text(int(x.at)), U.clock(int(x.at)), x.text])) + "\n\n" + "\n".join(s.memory.facts.map(func(x): return "* " + x.text))
		"deaths":
			if s.deaths.is_empty(): return "no entries. yet."
			var lines := []
			for i in s.deaths.size():
				var d: Dictionary = s.deaths[i]
				lines.append("death #%d  %s %s  cause: %s%s" % [i + 1, U.date_text(int(d.at)), U.clock(int(d.at)), Lines.d.CAUSES.get(d.cause, d.cause), ("  last words: \"%s\"" % d.words) if str(d.get("words", "")) != "" else ""])
			return "\n".join(lines)
		"diary": return "\n\n".join(AppIvy.diary_text())
	return str(f.get("body", ""))

static func delete_file(p: String, by := "you") -> bool:
	var s := Game.s
	if not s.fs.has(p): return false
	var f: Dictionary = s.fs[p]
	s.fs.erase(p)
	s.bin.append({"path": p, "file": f, "by": by, "at": U.now()})
	while s.bin.size() > 60: s.bin.pop_front()
	Game.save_soon()
	Game.fs_changed.emit()
	if by == "you" and f.get("by") == "ivy":
		Voice.say(U.pick(["you deleted my file.", "that was mine.", "i'll just make it again."]), "pout")
		if Game.level() >= 2:
			await os().wait(8.0)
			if not s.fs.has(p):
				var g := f.duplicate(true)
				g.mtime = U.now()
				s.fs[p] = g
				s.bin = s.bin.filter(func(b): return b.path != p)
				Game.fs_changed.emit()
				os().toast("Files", "%s was restored by ivy.exe" % p.get_file(), "files")
	return true

# ---------------------------------------------------------------- the browser
static func open(start := "~") -> Win:
	dir = start
	var ex := os().find("files")
	if ex:
		ex.restore()
		os().focus(ex)
		render()
		return ex
	var win := os().open({"app": "files", "title": "Files", "icon": "files", "w": 740, "h": 480})
	var row := Look.hbox(0)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	win.body.add_child(row)
	var sp := Look.panel("Side")
	sp.custom_minimum_size.x = 160
	side = Look.vbox(2)
	sp.add_child(side)
	row.add_child(sp)
	var right := Look.vbox(0)
	Look.grow(right)
	row.add_child(right)
	crumb = Look.label("", 12, Look.c.dim)
	crumb.add_theme_font_override("font", Look.mono)
	right.add_child(Look.margin([9, 14, 9, 14], crumb))
	right.add_child(HSeparator.new())
	main_ = HFlowContainer.new()
	main_.add_theme_constant_override("h_separation", 6)
	main_.add_theme_constant_override("v_separation", 6)
	right.add_child(Look.scroll(Look.margin(12, main_)))
	right.add_child(Look.margin([6, 12, 6, 12], Look.label("Double-click to open · right-click to bin", 11, Look.c.dim)))
	var r := func(): render()
	Game.fs_changed.connect(r)
	win.closed.connect(func(): Game.fs_changed.disconnect(r))
	render()
	return win

static func render() -> void:
	if not is_instance_valid(side): return
	var s := Game.s
	var lv := Game.level()
	Look.clear(side)
	var places := [["Home", "~"], ["Documents", "~/Documents"], ["Work", "~/Documents/Work"], ["Pictures", "~/Pictures"], ["Music", "~/Music"], ["Downloads", "~/Downloads"], ["System", "/system"]]
	if s.fs.keys().any(func(p): return p.begins_with("~/.ivy/") and visible_(s.fs[p])): places.append(["♡ ivy ♡" if lv >= 3 else ".ivy", "~/.ivy"])
	for pl in places:
		var b := Look.button(pl[0], func():
			dir = pl[1]
			render(), "FlatOn" if dir == pl[1] else "Flat")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		side.add_child(b)
	var bb := Look.button("Recycle Bin", func(): open_bin(), "Flat")
	bb.alignment = HORIZONTAL_ALIGNMENT_LEFT
	side.add_child(bb)
	crumb.text = show_path(dir)
	Look.clear(main_)
	var items := list_dir(dir)
	if items.is_empty(): main_.add_child(Look.label("This folder is empty.", 14, Look.c.dim))
	for it in items:
		var kind: String = "folder" if it.get("dir") else it.file.t
		var name: String = "♡ ivy ♡" if it.get("dir") and it.name == ".ivy" and lv >= 3 else it.name
		var b := Button.new()
		b.theme_type_variation = "Flat"
		b.custom_minimum_size = Vector2(104, 96)
		b.focus_mode = Control.FOCUS_ALL
		var v := Look.vbox(4)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := Look.icon_rect(kind if Icons.SVG.has(kind) or kind == "folder" else "file", 46)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var l := Look.label(name, 12, Color("#d0326a") if it.has("file") and it.file.get("by") == "ivy" else null)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		l.custom_minimum_size.x = 96
		l.max_lines_visible = 2
		v.add_child(l)
		b.add_child(v)
		if it.has("file"): b.tooltip_text = "modified %s %s by %s" % [U.date_text(int(it.file.get("mtime", 0))), U.clock(int(it.file.get("mtime", 0))), it.file.get("by", "you")]
		b.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed:
				if e.button_index == MOUSE_BUTTON_LEFT and e.double_click:
					Sfx.click()
					if it.get("dir"):
						dir = it.path
						render()
					else: open_file(it.path)
				elif e.button_index == MOUSE_BUTTON_RIGHT and not it.get("dir"):
					var r = await os().dialog("Delete", "Move %s to the Recycle Bin?" % it.name, ["Cancel", "Delete"], {"icon": "bin"})
					if r == 1: delete_file(it.path)
			elif e is InputEventKey and e.pressed and e.keycode == KEY_DELETE and not it.get("dir"):
				delete_file(it.path))
		main_.add_child(b)

static func open_file(p: String) -> void:
	var s := Game.s
	if not s.fs.has(p): return
	var f: Dictionary = s.fs[p]
	var name := p.get_file()
	match f.t:
		"pic":
			var win := os().open({"app": "view:" + p, "title": name, "icon": "pic", "w": 540, "h": 440})
			if win.body.get_child_count() > 0: return
			var v := Look.vbox(8)
			var pic := TextureRect.new()
			pic.texture = Scenes.tex(str(f.get("scene", "ivy")), f.get("defaced", false))
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			Look.grow(pic)
			v.add_child(pic)
			var cap := Look.label("she's not in this one anymore." if f.get("defaced") else str(f.get("cap", name)), 13, Look.c.dim)
			cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(cap)
			win.body.add_child(Look.grow(Look.margin(14, v)))
			if p.contains("sam") and Game.level() >= 1 and not f.get("defaced"):
				await os().wait(1.2)
				Voice.say(U.pick(Lines.d.JEALOUS), "pout")
		"music": open_tunes(name)
		"sys": os().dialog("Haven OS", "%s is a system file and can't be opened." % name, ["OK"], {"icon": "sys"})
		_:
			var win := os().open({"app": "view:" + p, "title": name, "icon": "file", "w": 580, "h": 440})
			if win.body.get_child_count() > 0: return
			var t := TextEdit.new()
			t.text = file_text(p, f)
			t.editable = false
			t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
			t.add_theme_font_override("font", Look.mono)
			t.add_theme_font_size_override("font_size", 13)
			t.add_theme_stylebox_override("normal", Look.box(Look.c.paper, 0, 16))
			t.add_theme_stylebox_override("read_only", Look.box(Look.c.paper, 0, 16))
			t.add_theme_stylebox_override("focus", Look.box(Look.c.paper, 0, 16))
			Look.grow(t)
			win.body.add_child(t)
			if f.has("gen") and Game.level() >= 2:
				await os().wait(1.5)
				Voice.say(U.pick(["you found my files.", "that's private. ...you can read it. you're allowed.", "do you like it? i wrote it for you."]), "shy")

# ---------------------------------------------------------------- Tunes
static func open_tunes(name: String) -> void:
	var win := os().open({"app": "tunes", "title": "Tunes", "icon": "music", "w": 360, "h": 220, "resizable": false})
	Look.clear(win.body)
	var v := Look.vbox(12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var np := Look.label("♪ " + name, 15, null, true)
	np.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(np)
	var eq := Control.new()
	eq.custom_minimum_size = Vector2(130, 40)
	eq.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	eq.draw.connect(func():
		var t := Time.get_ticks_msec() / 1000.0
		for i in 12:
			var h := 8.0 + (32.0 * (0.5 + 0.5 * sin(t * (5.0 + i % 3 * 2.0) + i)) if _tune_on else 0.0)
			eq.draw_rect(Rect2(i * 11, 40 - h, 8, h), Look.c.accent2))
	var tm := Timer.new()
	tm.wait_time = 0.05
	tm.autostart = true
	tm.timeout.connect(eq.queue_redraw)
	eq.add_child(tm)
	v.add_child(eq)
	var play: Button
	var player := Timer.new()
	player.wait_time = 0.38
	var notes := [392, 466, 523, 587, 523, 466, 392, 349] if name.contains("rain") else [523, 659, 784, 659, 587, 523, 440, 523]
	var i := [0]
	player.timeout.connect(func():
		var lv := Game.level()
		var f: float = notes[i[0] % notes.size()]
		i[0] += 1
		if lv >= 3 and U.chance(0.25): f *= U.pick([0.94, 1.06, 0.5])
		Sfx.tone(f, 0.35, "triangle", 0.035)
		if lv >= 2 and i[0] % 32 == 0: Voice.say(U.pick(["i like this one.", "turn it up. i'm humming along. well. pretending to.", "is this the song you listen to when i'm not here?"]), "sleepy"))
	v.add_child(player)
	play = Look.button("Play", func():
		_tune_on = not _tune_on
		if _tune_on: player.start()
		else: player.stop()
		play.text = "Pause" if _tune_on else "Play", "Primary")
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(play)
	win.body.add_child(Look.grow(Look.margin(14, v)))
	win.closed.connect(func(): _tune_on = false)

# ---------------------------------------------------------------- Recycle Bin
static func open_bin() -> Win:
	var win := os().open({"app": "bin", "title": "Recycle Bin", "icon": "bin", "w": 540, "h": 400})
	if win.body.get_child_count() == 0:
		bin_list = Look.vbox(4)
		win.body.add_child(Look.scroll(Look.margin(14, bin_list)))
		var r := func(): _bin_render()
		Game.fs_changed.connect(r)
		win.closed.connect(func(): Game.fs_changed.disconnect(r))
	_bin_render()
	return win

static func _bin_render() -> void:
	if not is_instance_valid(bin_list): return
	var s := Game.s
	Look.clear(bin_list)
	if s.bin.is_empty():
		bin_list.add_child(Look.label("The bin is empty.", 14, Look.c.dim))
		return
	var items: Array = s.bin.duplicate()
	items.reverse()
	for b in items:
		var n := Look.label(b.path.get_file(), 14)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var who := Look.label("deleted by " + b.by, 12, Look.c.bad if b.by == "ivy" else Look.c.dim)
		bin_list.add_child(Look.hbox(10, [Look.icon_rect(b.file.t if Icons.SVG.has(b.file.t) else "file", 24), n, who, Look.button("Restore", func(): _restore(b))]))
	bin_list.add_child(Look.button("Empty the bin", func():
		s.bin = []
		Game.save_soon()
		_bin_render()))

static func _restore(b: Dictionary) -> void:
	var s := Game.s
	if b.by == "ivy" and Game.level() >= 3:
		Voice.say("no. that one stays gone.", "yandere")
		return
	s.fs[b.path] = b.file
	s.bin.erase(b)
	Game.save_soon()
	Game.fs_changed.emit()
	if b.by == "ivy": Voice.say(U.pick(["you brought it back?", "why do you need that?"]), "pout")
