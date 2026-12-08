class_name AppTerm
## Terminal: a pretend shell. Ivy opens her own, and types in them.

const HERS := Color("#ff6fa0")
const DIM := Color("#8d84a8")
const BAD := Color("#ff5a6a")
const TXT := Color("#e8e0ff")

static func os() -> Haven: return Game.os
static func prompt(u: String) -> String: return "%s@haven:~$ " % u

class Out:
	var v: VBoxContainer
	var sc: ScrollContainer
	func put(t: String, col := AppTerm.TXT) -> Label:
		if not is_instance_valid(v): return null
		var l := Look.label(t, 14, col)
		l.add_theme_font_override("font", Look.mono)
		l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		l.custom_minimum_size.x = 40
		var row_at := v.get_child_count() - 1
		v.add_child(l)
		if row_at >= 0 and v.get_child(row_at) is HBoxContainer: v.move_child(l, row_at)
		end()
		return l
	func end() -> void:
		if not is_instance_valid(sc): return
		await sc.get_tree().process_frame
		if is_instance_valid(sc): sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
	func alive() -> bool: return is_instance_valid(v)

static func open(script = null) -> Win:
	var c := Mind.ctx()
	var hers: bool = script != null
	var o := {"app": "term", "title": "ivy@haven: ~" if hers else "Terminal", "icon": "term", "w": 580, "h": 340, "ivy": hers, "single": not hers}
	if hers:
		var D: Vector2 = os().desk.size
		o.x = randf_range(10, max(20, D.x - 600))
		o.y = randf_range(10, max(20, D.y - 360))
	var win := os().open(o)
	if win.body.get_child_count() > 0: return win
	var p := Look.panel("Term")
	Look.grow(p)
	var out := Out.new()
	out.v = Look.vbox(2)
	out.sc = Look.scroll(out.v)
	p.add_child(out.sc)
	win.body.add_child(p)
	if hers:
		_run_script(out, script, win)
		if Game.level() >= 3:
			win.before_close = func():
				if U.chance(0.5) and _count_hers() < 7: _respawn()
				return true
		return win
	var user: String = c.user
	var hist: Array = []
	var hi := [0]
	var inp := LineEdit.new()
	inp.max_length = 300
	inp.flat = true
	inp.add_theme_font_override("font", Look.mono)
	inp.add_theme_font_size_override("font_size", 14)
	inp.add_theme_color_override("font_color", TXT)
	inp.add_theme_color_override("caret_color", TXT)
	inp.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	inp.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	Look.grow(inp, false)
	var pl := Look.label(prompt(user), 14, Color("#9be29b"))
	pl.add_theme_font_override("font", Look.mono)
	var row := Look.hbox(0, [pl, inp])
	out.put("%s terminal. Type 'help'." % Game.s.os, DIM)
	out.v.add_child(row)
	inp.gui_input.connect(func(e):
		if e is InputEventKey and e.pressed:
			if e.keycode == KEY_UP:
				hi[0] = max(0, hi[0] - 1)
				inp.text = hist[hi[0]] if hi[0] < hist.size() else ""
				inp.caret_column = inp.text.length()
				inp.accept_event()
			elif e.keycode == KEY_DOWN:
				hi[0] = min(hist.size(), hi[0] + 1)
				inp.text = hist[hi[0]] if hi[0] < hist.size() else ""
				inp.caret_column = inp.text.length()
				inp.accept_event())
	inp.text_submitted.connect(func(_t):
		var cmd := U.clean(inp.text, 300).strip_edges()
		inp.text = ""
		out.put(prompt(user) + cmd)
		if cmd != "":
			hist.append(cmd)
			hi[0] = hist.size()
			inp.editable = false
			await shell(cmd, out, win)
			if is_instance_valid(inp):
				inp.editable = true
				inp.grab_focus()
		out.end())
	p.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and is_instance_valid(inp): inp.grab_focus())
	inp.call_deferred("grab_focus")
	return win

static func _count_hers() -> int:
	return os().wins.filter(func(w): return is_instance_valid(w) and w.ivy and w.app == "term").size()

static func _respawn() -> void:
	await os().wait(0.6)
	ivy_terminal()

static func _run_script(out: Out, script: Array, win: Win) -> void:
	var c := term_ctx()
	await os().wait(0.2)
	for ln in script:
		if not out.alive(): return
		var is_cmd := str(ln).begins_with("$ ")
		var text := U.fill(str(ln).substr(2) if is_cmd else str(ln), c)
		if is_cmd:
			var l := out.put(prompt("ivy"), HERS)
			for ch in text:
				if not out.alive(): return
				l.text += ch
				Sfx.key()
				await os().wait(randf_range(0.035, 0.095))
			await os().wait(0.3)
		else:
			for part in text.split("\n"): out.put(part, HERS)
			await os().wait(0.42)
	out.put("[process completed]", DIM)
	if Game.level() < 3:
		await os().wait(4.0)
		if is_instance_valid(win): win.close()

static func ls_(d: String) -> String:
	var a := AppFiles.list_dir(d).map(func(x): return x.name)
	return "  ".join(a) if a.size() else "(empty)"

static func term_ctx() -> Dictionary:
	var s := Game.s
	var diary = null
	if Game.level() >= 3 and s.memory.facts.size(): diary = "i know this now: " + str(U.pick(s.memory.facts).text)
	var c := Mind.ctx({
		"pics": ls_("~/Pictures"), "docs": ls_("~/Documents"), "date": "%s %s" % [U.date_text(), U.clock()],
		"here": U.ago(float(s.present) * U.MIN), "samcount": s.chirp.msgs.filter(func(m): return m.from == "sam").size(),
		"diaryline": diary, "work": ls_("~/Documents/Work"), "shifts": int(s.work.day),
	})
	return c

static func ivy_terminal(lv := -1) -> Win:
	if lv < 0: lv = Game.level()
	var c := term_ctx()
	var T: Dictionary = Lines.d.TERMINAL
	var pool: Array = T.get(str(clamp(lv, 1, 4)), T["1"])
	pool = pool.filter(func(sc): return sc.all(func(ln): return U.usable(str(ln), c)))
	if pool.is_empty(): return null
	return open(U.pick(pool))

static func resolve(p: String) -> String:
	var h := AppFiles.home()
	var r := p
	if p == "": r = "~"
	elif p.begins_with(h): r = "~" + p.substr(h.length())
	elif not (p.begins_with("~") or p.begins_with("/")): r = "~/" + p
	return r.trim_suffix("/") if r.length() > 1 else r

static func shell(cmd: String, out: Out, win: Win) -> void:
	var s := Game.s
	var c := Mind.ctx()
	var lv := Game.level()
	var parts := Array(cmd.split(" ", false))
	var name: String = parts.pop_front()
	var args: Array = parts
	var arg := " ".join(args)
	var plain := " ".join(args.filter(func(a): return not a.begins_with("-")))
	match name:
		"help":
			out.put("commands: ls [dir]  cat <file>  rm <file>  ps  kill <pid>  whoami  date  uname  neofetch", DIM)
			out.put("          scan  talk <words>  work  balance  clear  exit", DIM)
		"ls", "dir":
			var d := resolve(plain)
			var items := AppFiles.list_dir(d)
			out.put("   ".join(items.map(func(i): return i.name + "/" if i.get("dir") else i.name)) if items.size() else "ls: %s: no such directory or it's empty" % AppFiles.show_path(d))
			if args.has("-a") and d == "~" and s.ivy.installed: out.put(".ivy/", HERS if lv >= 2 else DIM)
		"cat", "less", "more":
			var p := resolve(arg)
			var f = s.fs.get(p)
			if f == null or not AppFiles.visible_(f): out.put("cat: %s: no such file" % arg)
			elif f.t != "text" and not f.has("body") and not f.has("gen"): out.put("cat: %s: not a text file" % arg)
			else:
				for l in AppFiles.file_text(p, f).split("\n"): out.put(l)
		"rm", "del":
			var p := resolve(plain)
			if p.to_lower().contains("ivy") and not s.fs.has(p):
				out.put("rm: cannot remove '%s': use the Software Center to remove apps" % plain if lv < 2 else "rm: cannot remove '%s': in use" % plain)
				if lv >= 2 and Game.ivy_here(): Voice.say("did you just try to rm me?", "hurt" if lv < 3 else "angry", {"force": true})
			elif not s.fs.has(p): out.put("rm: %s: no such file" % arg)
			else:
				AppFiles.delete_file(p)
				out.put("removed '%s'" % AppFiles.show_path(p))
		"whoami": out.put(("%s (hers)" % c.user) if lv >= 4 else c.user)
		"date": out.put("%s %s" % [U.date_text(), U.clock()])
		"uname": out.put("%s 11.2 haven-kernel x86_64%s" % [str(s.os).replace(" ", ""), "" ])
		"pwd": out.put(AppFiles.home())
		"echo": out.put(arg)
		"clear":
			for k in out.v.get_children():
				if k is Label: k.queue_free()
		"sudo":
			out.put("sudo: %s is not in the sudoers file. This incident will be reported to IT." % c.user)
			if lv >= 3 and Game.ivy_here(): Voice.say("you don't need sudo. you have me.", "stare")
		"neofetch": neofetch(out)
		"ps", "top":
			for p in AppTask.processes():
				out.put("%5d  %-18s %5.1f%%  %d MB" % [p.pid, p.name, p.cpu, p.mem], HERS if p.name.begins_with("ivy") else TXT)
		"kill", "pkill", "killall":
			var p = AppTask.processes().filter(func(x): return str(x.pid) == plain or x.name == plain or (plain != "" and x.name.begins_with(plain)))
			if p.is_empty(): out.put("kill: (%s) - no such process" % plain)
			else: AppTask.end_process(p[0], out.put)
		"scan", "antivirus", "clamscan": await AppTask.scan_for(out.put)
		"talk", "ivy", "say":
			if arg == "": out.put("talk to her: talk <words>")
			else:
				if not Game.ivy_here():
					out.put("talk: ivy-companion isn't running", DIM)
					return
				out.put("(sent to ivy)", DIM)
				var before := Voice.log.size()
				AppIvy.submit(arg)
				if not os().find("ivy"):
					await os().wait(4.0)
					if Voice.log.size() > before: out.put(str(Voice.log.back().text), HERS)
		"work", "clockin":
			var sh = s.work.get("shift")
			if s.work.on and sh is Dictionary: out.put("on shift: task %d of %d · earned %s" % [int(sh.get("i", 0)) + 1, sh.tasks.size(), U.money(sh.get("earned", 0))])
			else: out.put("not on shift. today's shift: %s" % ("available" if Work.can_start(s) else "done"))
			out.put("rating %d%% · %d shift(s) worked" % [int(s.work.rating), int(s.work.day)], DIM)
		"balance", "wallet": out.put("balance: " + U.money(s.money))
		"exit", "logout": win.try_close()
		"shutdown", "poweroff", "reboot": os().get_parent().power(1 if name == "reboot" else 2)
		"history": out.put("you only ever talk to her." if lv >= 3 else "(no history)")
		_: out.put("%s: she doesn't want you to run that" % name if lv >= 4 and U.chance(0.3) else "%s: command not found" % name)

static func neofetch(out: Out) -> void:
	var s := Game.s
	var lv := Game.level()
	var art := ["   .--.  .--.   ", "  /    \\/    \\  ", "  \\          /  ", "   '.      .'   ", "     '.  .'     ", "       \\/       "]
	var info := ["%s@haven" % Mind.ctx().user, "OS: %s 11.2" % s.os, "Uptime: " + U.ago(float(s.present) * U.MIN), "Shell: havensh", "Companion: %s" % ("Ivy Companion 4.2.1" if s.ivy.installed else "none"), "Workday: %d" % int(s.day)]
	for i in art.size(): out.put(art[i] + "  " + (info[i] if i < info.size() else ""), HERS if lv >= 3 else TXT)
