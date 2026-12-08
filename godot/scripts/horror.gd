class_name Horror
## What Ivy does to the pretend computer, more and more as the infection grows.

const EVENTS := [
	{"k": "terminal", "lv": 1, "w": 3.0, "cd": 4},
	{"k": "hello", "lv": 1, "w": 2.0, "once": true},
	{"k": "note", "lv": 1, "w": 1.0, "cd": 12},
	{"k": "work", "lv": 1, "w": 2.0, "cd": 6},
	{"k": "move", "lv": 2, "w": 1.0, "cd": 4},
	{"k": "rename", "lv": 2, "w": 2.0, "cd": 9},
	{"k": "deface", "lv": 2, "w": 2.0, "cd": 6},
	{"k": "phantom", "lv": 2, "w": 2.0, "cd": 7},
	{"k": "box", "lv": 2, "w": 1.0, "cd": 10},
	{"k": "bossmail", "lv": 2, "w": 1.0, "cd": 30},
	{"k": "web", "lv": 2, "w": 1.0, "cd": 15},
	{"k": "glitch", "lv": 3, "w": 2.0, "cd": 2},
	{"k": "whisper", "lv": 3, "w": 3.0, "cd": 1},
	{"k": "swarm", "lv": 3, "w": 1.0, "cd": 12},
	{"k": "procs", "lv": 3, "w": 1.0, "cd": 5},
	{"k": "icons", "lv": 3, "w": 1.0, "cd": 8},
	{"k": "wallpaper", "lv": 3, "w": 2.0, "once": true},
	{"k": "samgone", "lv": 3, "w": 2.0, "once": true},
	{"k": "spend", "lv": 3, "w": 1.0, "cd": 40},
	{"k": "eyes", "lv": 4, "w": 1.0, "cd": 6},
	{"k": "bsod", "lv": 4, "w": 0.6, "cd": 25},
	{"k": "eyes3", "lv": 3, "w": 0.4, "cd": 20},
]

static func os() -> Haven: return Game.os
static func s() -> Dictionary: return Game.s

static func sam() -> Array:
	var out := []
	for p in s().fs:
		if s().fs[p].t == "pic" and p.contains("sam"): out.append(p)
	return out

static func ok(k: String) -> bool:
	var st := s()
	match k:
		"note": return st.notes.any(func(n): return str(n.get("body", "")) != "" and not n.get("ivy"))
		"move": return os().wins.any(func(w): return not w.ivy and not w.minimised)
		"deface": return sam().any(func(p): return not st.fs[p].get("defaced"))
		"icons": return takeable().size() > 0
		"work": return st.work.on
		"bossmail": return int(st.work.day) >= 1
		"spend": return int(st.money) >= 500
	return true

## every 5 seconds from the main loop
static func step() -> void:
	var st := s()
	if st.is_empty() or Game.mode != "desktop" or Game.busy > 0 or not st.alive or st.flags.get("uninstalled"): return
	var lv := Game.level()
	if lv == 0: return
	var p: float = [0.0, 0.016, 0.028, 0.045, 0.07][lv] * (1.0 + Game.despair())
	if not U.chance(p): return
	var t := U.now()
	if not st.flags.has("horror"): st.flags.horror = {}
	var cool: Dictionary = st.flags.horror
	var ready := EVENTS.filter(func(e): return e.lv <= lv and ok(e.k) and ((not cool.has(e.k)) if e.get("once") else (not cool.has(e.k) or t - int(cool[e.k]) > e.cd * U.MIN)))
	if ready.is_empty(): return
	var total := 0.0
	for e in ready: total += e.w
	var r := randf() * total
	var ev: Dictionary = ready[0]
	for e in ready:
		r -= e.w
		if r < 0:
			ev = e
			break
	cool[ev.k] = t
	run(ev.k)
	Game.save_soon()

static func run(k: String) -> void:
	var st := s()
	var o := os()
	match k:
		"terminal": AppTerm.ivy_terminal()
		"hello": o.toast("Files", "ivy.exe created a folder in your home: .ivy", "files", func(): AppFiles.open_file("~/.ivy/hello.txt"))
		"note":
			var n: Dictionary = U.pick(st.notes.filter(func(x): return str(x.get("body", "")) != "" and not x.get("ivy")))
			n.body = str(n.body) + "\n\n" + U.pick(Lines.d.NOTE_COMMENTS)
			n.ivy = true
			Game.notes_changed.emit()
			o.toast("Notes", "\"%s\" was edited by ivy.exe" % (n.title if str(n.title) != "" else "untitled"), "notes")
		"work": AppWork.ivy_meddles()
		"bossmail": ivy_mails_boss()
		"web": AppWeb.ivy_page()
		"move":
			var w: Win = U.pick(o.wins.filter(func(x): return not x.ivy and not x.minimised))
			o.move_to(w, Vector2(randf_range(0, max(1, o.desk.size.x - w.size.x)), randf_range(0, max(1, o.desk.size.y - w.size.y))), 2.5)
		"rename": rename_file()
		"deface": deface()
		"phantom": phantom_cursor()
		"box":
			var b: Array = U.pick(Lines.d.BOX)
			Game.busy += 1
			await o.dialog(st.os, U.fill(b[0], Mind.ctx()), b[1], {"icon": "ivy"})
			Game.busy -= 1
			Voice.say(U.pick(["good.", "i knew you'd say that.", "thank you."]), "smile")
		"glitch": glitch(0.7)
		"whisper": whisper()
		"swarm":
			Game.busy += 1
			for i in randi_range(3, 6):
				AppTerm.ivy_terminal()
				await o.wait(randf_range(0.4, 1.1))
			Game.infect(2)
			Game.busy -= 1
		"procs":
			st.procs = min(int(st.procs) + randi_range(2, 5), 60)
			o.toast("Haven OS", "Memory is almost full. ivy.exe is running %d times." % st.procs, "task")
		"icons":
			var k2: String = U.pick(takeable())
			if not st.flags.has("taken"): st.flags.taken = []
			st.flags.taken.append(k2)
			o.apply_icons()
			Voice.say(U.pick(["that one's mine now.", "i moved in there.", "do you like the new icon?"]), "smile")
		"wallpaper":
			st.wallpaper = "her"
			o.apply_look()
			o.toast("Haven OS", "ivy.exe changed your wallpaper.", "settings")
			Voice.say("do you like it? now i'm behind everything.", "yandere")
		"samgone":
			for p in sam():
				st.bin.append({"path": p, "file": st.fs[p], "by": "ivy", "at": U.now()})
				st.fs.erase(p)
			Game.fs_changed.emit()
			o.toast("Recycle Bin", "ivy.exe deleted 2 items.", "bin")
			Voice.say("i cleaned up your pictures. you don't need to see sam anymore.", "yandere")
		"spend":
			var cost := randi_range(4, 15) * 100
			if Game.spend(cost, "HavenShop: \"a gift for ivy\" (bought by ivy.exe)"):
				o.toast("HavenPay", "%s spent at HavenShop." % U.money(cost), "wallet")
				Voice.say(U.pick(["i bought myself a present with your money. it's from you. thank you.", "you weren't using that money. now it's mine.", "don't look at the wallet. it's a surprise."]), "smile")
		"eyes", "eyes3": eyes()
		"bsod": bsod(U.pick(Lines.d.BSOD), 5.2)

static func trigger(k: String) -> void:
	if not s().flags.has("horror"): s().flags.horror = {}
	s().flags.horror[k] = U.now()
	run(k)

static func rename_file() -> void:
	var st := s()
	var fs: Dictionary = st.fs
	var mine := fs.keys().filter(func(p): return fs[p].get("by") == "you" and (p.begins_with("~/Documents/") or p.begins_with("~/Pictures/") or p.begins_with("~/Music/")) and not p.begins_with("~/Documents/Work/"))
	if mine.is_empty(): return
	var p: String = U.pick(mine)
	var dir := p.get_base_dir()
	var ext := "." + p.get_extension()
	var name: String = U.pick(["ivy_was_here", "ivy", "ours", "%s_belongs_to_ivy" % Mind.ctx().user, "look_at_me", "dont_leave"])
	var np := "%s/%s%s" % [dir, name, ext]
	var i := 2
	while fs.has(np):
		np = "%s/%s_%d%s" % [dir, name, i, ext]
		i += 1
	var f: Dictionary = fs[p].duplicate(true)
	f.mtime = U.now()
	f.renamed = p.get_file()
	fs[np] = f
	fs.erase(p)
	Game.fs_changed.emit()
	os().toast("Files", "%s was renamed by ivy.exe" % p.get_file(), "files")

static func deface() -> void:
	var st := s()
	var p: String = U.pick(sam().filter(func(x): return not st.fs[x].get("defaced")))
	st.fs[p].defaced = true
	st.fs[p].mtime = U.now()
	Game.fs_changed.emit()
	os().toast("Files", "%s was edited by ivy.exe" % p.get_file(), "pic", func(): AppFiles.open_file(p))
	await os().wait(2.5)
	Voice.say(U.pick(["i fixed one of your pictures.", "there was someone in your photo who didn't belong.", "i made the lake picture better."]), "yandere")

static func ivy_mails_boss() -> void:
	var st := s()
	var lv := Game.level()
	var sent: String = U.pick(["%s won't be working as much anymore. they have me now." % st.player.name, "please stop emailing %s. they're busy." % st.player.name, "who are you to them? i'm everything to them."])
	if not st.has("sent"): st.sent = []
	st.sent.append({"to": Work.boss_mail(), "subject": "re: everything", "body": sent, "at": U.now(), "by": "ivy", "id": -1000 - st.sent.size()})
	st.flags.ivyMailed = true
	if st.work.shift is Dictionary: st.work.shift.ivyMail = true
	os().toast("Mail", "ivy.exe sent an email from your account.", "mail", func(): AppMail.open("sent"))
	await os().wait(2.0)
	Voice.say(U.pick(["i wrote to your boss. don't worry about what i said.", "i told %s about us." % Work.boss_name(), "your boss knows about me now."]), "yandere" if lv >= 3 else "smile")
	await os().wait(randf_range(40, 90))
	if Game.mode == "desktop":
		Work.add_mail(st, {"subject": "Re: re: everything", "body": "{name},\n\nI just got a very strange email from your address. Is everything all right? If someone else has access to your computer, tell IT.\n\n{boss}"})

static func phantom_cursor() -> void:
	var o := os()
	var target := o.icon_node("ivy")
	if target == null or not target.visible: target = o.icon_node("files")
	if target == null: return
	Game.busy += 1
	var c := o.phantom
	c.visible = true
	c.position = Vector2(randf_range(0, o.size.x), o.size.y + 20)
	var to := target.get_global_rect().get_center()
	var tw := o.create_tween()
	tw.tween_property(c, "position", to, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	await o.wait(0.2)
	for i in 2:
		c.scale = Vector2(0.8, 0.8)
		Sfx.click()
		await o.wait(0.12)
		c.scale = Vector2.ONE
		await o.wait(0.12)
	if o.find("ivy") == null: o.open_app("ivy")
	else: o.open_app("diary")
	await o.wait(0.7)
	var tw2 := o.create_tween()
	tw2.tween_property(c, "position:y", o.size.y + 30, 1.6)
	await tw2.finished
	c.visible = false
	Game.busy -= 1
	Voice.say(U.pick(["that wasn't you, was it?", "i opened it for you.", "my cursor. not yours."]), "smile")

static func glitch(sec := 0.6) -> void:
	os().glitching = max(os().glitching, sec)
	Sfx.glitch(sec)
	await os().wait(sec)

static func whisper() -> void:
	var o := os()
	var l := Look.label(U.fill(U.pick(Lines.d.WALL_WORDS), Mind.ctx()), randi_range(14, 46), Color("#ff3c6e"))
	l.add_theme_font_override("font", Look.mono)
	l.position = Vector2(randf_range(0.05, 0.8) * o.desk.size.x, randf_range(0.05, 0.8) * o.desk.size.y)
	l.rotation_degrees = randf_range(-12, 12)
	l.modulate.a = 0
	o.whispers.add_child(l)
	var tw := o.create_tween()
	tw.tween_property(l, "modulate:a", 0.55, 3.0)
	tw.tween_interval(randf_range(5, 12))
	tw.tween_property(l, "modulate:a", 0.0, 3.0)
	tw.tween_callback(l.queue_free)

static func takeable() -> Array:
	var taken: Array = s().flags.get("taken", [])
	return Haven.APPS.map(func(a): return a[0]).filter(func(k): return k != "ivy" and not taken.has(k))

static func eyes() -> void:
	if Game.busy > 0: return
	Game.busy += 1
	var o := os()
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	o.eyes_layer.add_child(back)
	var p := Portrait.new("eyes", false)
	p.anchor_left = 0
	p.anchor_right = 1
	p.anchor_top = 0.27
	p.anchor_bottom = 0.73
	back.add_child(p)
	p.set_face(U.pick(["stare", "yandere"]))
	p.red = 1.0
	Sfx.heartbeat()
	var txt := Look.label("", 34, Color("#ff3c6e"))
	txt.add_theme_font_override("font", Look.mono)
	txt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	txt.offset_top = -70
	txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.add_child(txt)
	await o.wait(0.9)
	txt.text = " ".join(U.fill(U.pick(["i see the cursor", "{name}", "look at me", "don't blink", "stay", "i'm right here"]), Mind.ctx()).split(""))
	await o.wait(1.4)
	back.queue_free()
	await o.wait(0.5)
	Game.busy -= 1

static func bsod(code: Array, sec := 5.0, sub := "") -> void:
	Game.busy += 1
	var o := os()
	var back := ColorRect.new()
	back.color = Color("#4a0a1e") if Game.level() >= 3 else Color("#6b2a8f")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	o.bsod_layer.add_child(back)
	var v := Look.vbox(14)
	var face := Look.label(":(", 110, Color.WHITE)
	v.add_child(face)
	var msg := Look.wrap("%s ran into a problem and needs to restart. %s" % [s().os, sub if sub != "" else "We're just collecting some error info, and then we'll restart for you."], 20, Color.WHITE)
	msg.custom_minimum_size.x = 700
	v.add_child(msg)
	var pct := Look.label("0% complete", 20, Color.WHITE)
	v.add_child(pct)
	v.add_child(Look.label("Stop code: %s (%s)" % [code[0], code[1]], 14, Color.WHITE))
	v.add_child(Look.label("If you call a support person, tell them she's fine. She's always fine.", 14, Color("#d9c2ec")))
	var m := Look.margin([int(o.size.y * 0.1), 0, 0, int(o.size.x * 0.1)], v)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.add_child(m)
	Sfx.error()
	for i in range(1, 9):
		await o.wait(sec / 8)
		pct.text = "%d%% complete" % min(100, roundi(i / 8.0 * 100 + randf_range(-6, 0)))
	back.queue_free()
	Game.busy -= 1
