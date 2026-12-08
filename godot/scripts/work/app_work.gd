class_name AppWork
## Lumen Work: clock in, do the day's tasks, get paid into HavenPay. Ivy doesn't like it.

static var win: Win
static var view: VBoxContainer
static var tab := "shift"
static var _busy := false
static var _next_meddle := 0
static var _entry_fields := {}
static var tabs_row: HBoxContainer

static func os() -> Haven: return Game.os
static func w() -> Dictionary: return Game.s.work
static func sh(): return Game.s.work.shift

static func open(arg = null) -> Win:
	if arg is String: tab = arg
	var ex := os().find("work")
	if ex:
		ex.restore()
		os().focus(ex)
		render()
		return ex
	var lv := Game.level()
	win = os().open({"app": "work", "title": "Lumen Work" if lv < 4 else "ivy's work", "icon": "work", "w": 760, "h": 560})
	var top := Look.panel("Side")
	var row := Look.hbox(8)
	tabs_row = row
	top.add_child(row)
	for t in [["shift", "Today's shift"], ["wallet", "HavenPay"], ["history", "My record"]]:
		var b := Look.button(t[1], func():
			tab = t[0]
			render(), "Flat")
		b.set_meta("tab", t[0])
		row.add_child(b)
	row.add_child(Look.grow(Control.new(), false))
	var co := Look.label(Work.company(), 13, Look.c.dim, true)
	row.add_child(co)
	win.body.add_child(top)
	view = Look.vbox(10)
	win.body.add_child(Look.scroll(Look.margin(18, view)))
	var r := func(): if not _busy: render()
	Game.work_changed.connect(r)
	win.closed.connect(func(): Game.work_changed.disconnect(r))
	render()
	if lv >= 2 and U.chance(0.4): Voice.say_later(1.4, U.line(Work.IVY_AT_WORK[clampi(lv - 1, 0, 3)], Mind.ctx()), "jealous" if lv < 3 else "stare")
	return win

static func render() -> void:
	if not is_instance_valid(view): return
	for b in tabs_row.get_children():
		if b is Button: b.theme_type_variation = "FlatOn" if b.get_meta("tab", "") == tab else "Flat"
	Look.clear(view)
	match tab:
		"wallet": _wallet()
		"history": _history()
		_: _shift()

static func _h(t: String, size := 20) -> Label: return Look.label(t, size, null, true)

# ---------------------------------------------------------------- shift
static func _shift() -> void:
	var s := Game.s
	var lv := Game.level()
	if not w().on:
		if Work.can_start(s):
			view.add_child(_h("Day %d" % int(s.day)))
			view.add_child(Look.wrap("Today's queue: %d tasks. You're paid %s for every one you get right, plus a %s bonus for a clean shift (90%% or better)." % [Work.quota(), U.money(Work.pay_right()), U.money(Work.pay_bonus())], 15))
			if lv >= 4: view.add_child(Look.wrap("ivy is also signed in to this account.", 13, Look.c.accent))
			var b := Look.button("Clock in", clock_in, "Primary")
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			view.add_child(b)
		else:
			view.add_child(_h("You're done for today"))
			view.add_child(Look.wrap("Day %d's shift is done. Your next shift opens tomorrow: shut down Haven OS to end the day." % int(s.day), 15, Look.c.dim))
			var endb := Look.button("End the day (shut down)", func(): os().get_parent().shutdown(true), "")
			endb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			view.add_child(endb)
		if w().history.size():
			var last: Dictionary = w().history[-1]
			view.add_child(HSeparator.new())
			view.add_child(Look.label("Last shift: %d right, %d wrong, earned %s" % [last.right, last.wrong, U.money(last.earned)], 14, Look.c.dim))
		view.add_child(Look.label("Performance rating: %d%%" % roundi(w().rating), 14, Look.c.dim))
		return
	var shift: Dictionary = sh()
	var i := int(shift.i)
	var n: int = shift.tasks.size()
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 10
	bar.max_value = n
	bar.value = i
	var out := Look.button("Clock out", func(): clock_out(false), "Flat")
	view.add_child(Look.hbox(10, [_h("Day %d · task %d of %d" % [shift.day, min(i + 1, n), n], 17), Look.grow(Control.new(), false), Look.label("earned " + U.money(shift.earned), 14, Look.c.dim), out]))
	view.add_child(bar)
	if i >= n: return
	var t: Dictionary = shift.tasks[i]
	var rules: Dictionary = Work.d().rules
	var rule := Look.wrap(rules.get(t.type, ""), 13, Look.c.dim)
	view.add_child(Look.panel("Box", rule))
	match t.type:
		"sort": _sort(t)
		"entry": _entry(t)
		"review": _review(t)
		"match": _match(t)

static func _paper(kids: Array) -> PanelContainer:
	var p := Look.panel("Paper", Look.vbox(6, kids))
	p.add_theme_stylebox_override("panel", Look.box(Look.c.paper, 12, 16, Look.c.line, 1))
	return p

static func _answers(opts: Array, t: Dictionary) -> HBoxContainer:
	var row := Look.hbox(8)
	for o in opts:
		var b := Look.button(o[1], func(): answer(o[0]), "Primary" if o == opts[-1] and opts.size() == 2 else "")
		row.add_child(b)
	return row

static func _sort(t: Dictionary) -> void:
	var hers: bool = t.get("ivy", false)
	view.add_child(_paper([
		Look.label("From: %s" % t.from, 13, Look.c.accent if hers else Look.c.dim),
		Look.label(t.subject, 17, null, true),
		Look.wrap(U.fill(t.body, Mind.ctx()), 15)]))
	view.add_child(Look.label("Which queue?", 14, null, true))
	view.add_child(_answers(Work.d().categories.map(func(c): return [c, c]), t))

static func _review(t: Dictionary) -> void:
	view.add_child(_paper([Look.label(t.author, 13, Look.c.accent if t.get("ivy") else Look.c.dim, true), Look.wrap(U.fill(t.text, Mind.ctx()), 16)]))
	view.add_child(_answers([["remove", "Remove"], ["approve", "Approve"]], t))

static func _match(t: Dictionary) -> void:
	var col := func(rec: Dictionary, title: String) -> PanelContainer:
		var kids := [Look.label(title, 13, Look.c.dim, true)]
		for k in rec: kids.append(Look.label("%s:  %s" % [k, rec[k]], 15))
		var p := _paper(kids)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return p
	view.add_child(Look.hbox(12, [col.call(t.a, "RECORD A"), col.call(t.b, "RECORD B")]))
	view.add_child(_answers([["different", "Different people"], ["same", "Same person"]], t))

static func _entry(t: Dictionary) -> void:
	var scan := []
	scan.append(Look.label("SCANNED FORM  ·  %s" % Work.company().to_upper(), 12, Look.c.dim, true))
	for k in t.form:
		var l := Look.label("%s:  %s" % [k, t.form[k]], 16)
		l.add_theme_font_override("font", Look.mono)
		scan.append(l)
	var paper := _paper(scan)
	paper.rotation_degrees = -0.6
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fv := Look.vbox(6, [Look.label("RECORD", 12, Look.c.dim, true)])
	fv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entry_fields.clear()
	var first: LineEdit = null
	var keys: Array = t.form.keys()
	for idx in keys.size():
		var k: String = keys[idx]
		var f := Look.field(k, 60)
		f.gui_input.connect(func(e): _meddle_typing(e, f))
		fv.add_child(f)
		_entry_fields[k] = f
		if first == null: first = f
		f.text_submitted.connect(func(_x):
			if idx + 1 < keys.size(): _entry_fields[keys[idx + 1]].grab_focus()
			else: _submit_entry())
	view.add_child(Look.hbox(14, [paper, fv]))
	var b := Look.button("Submit record", _submit_entry, "Primary")
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	view.add_child(b)
	first.call_deferred("grab_focus")

static func _submit_entry() -> void:
	var given := {}
	for k in _entry_fields: given[k] = _entry_fields[k].text
	answer(given)

## late in the haunting, your typing in the work app isn't quite yours
static func _meddle_typing(e: InputEvent, f: LineEdit) -> void:
	if Game.level() < 4 or not (e is InputEventKey) or not e.pressed or e.unicode < 32: return
	if not U.chance(0.04): return
	f.text += U.pick(["ivy", "♡", "i", "v", "y"])
	f.caret_column = f.text.length()
	f.accept_event()
	Sfx.key()

# ---------------------------------------------------------------- doing the job
static func clock_in() -> void:
	var s := Game.s
	if not Work.can_start(s): return
	var wk := w()
	wk.day = int(wk.day) + 1
	wk.lastDate = Work.today()
	wk.on = true
	wk.shift = {"day": int(s.day), "tasks": Work.make_shift(int(s.day)), "i": 0, "right": 0, "wrong": 0, "earned": 0, "started": U.now(), "ivyMail": false, "early": false}
	Sfx.chime()
	Story.event("clockin")
	_next_meddle = U.now() + randi_range(60, 150) * 1000
	tab = "shift"
	render()
	Game.changed.emit()
	Game.save_soon()
	var lv := Game.level()
	await os().wait(1.5)
	if lv < 2: Voice.say(U.pick(["good luck! i'll keep an eye on your breaks.", "you've got this! accuracy over speed.", "clocking in! i'll be quiet. mostly."]), "happy")
	else: Voice.say(U.pick(["oh. you're working. okay. i'll be quiet. (i won't.)", "clocking in? without saying hi to me first?", "go on then. i'll be here. counting.", "work, work, work."] if lv < 3 else ["they don't love you like i do.", "every task is a little goodbye.", "i'll help. you won't like how."]), "pout" if lv < 3 else "stare")

static func answer(given) -> void:
	if _busy or not w().on: return
	var shift: Dictionary = sh()
	var t: Dictionary = shift.tasks[int(shift.i)]
	var right := Work.check(t, given)
	_busy = true
	var msg := ""
	if t.get("ivy"):
		_ivy_answered(t, given)
		msg = "That one wasn't from %s." % Work.company()
	elif right:
		shift.right = int(shift.right) + 1
		shift.earned = int(shift.earned) + Work.pay_right()
		Game.pay(Work.pay_right(), "%s: task %d, shift %d" % [Work.company(), int(shift.i) + 1, shift.day])
		Sfx.coin()
		msg = "Right  +" + U.money(Work.pay_right())
	else:
		shift.wrong = int(shift.wrong) + 1
		Sfx.wrong()
		var want = t.get("answer", "")
		if t.type == "entry": want = "the record didn't match the form"
		msg = "Wrong: %s%s" % [str(want), (". " + t.why) if t.has("why") else ""]
	t.given = given if not (given is Dictionary) else "form"
	t.right = right
	if not t.get("ivy"): Companion.on_answer(right)
	var fb := Look.label(msg, 16, Look.c.mint.darkened(0.2) if right and not t.get("ivy") else Look.c.bad, true)
	if is_instance_valid(view): view.add_child(fb)
	Game.save_soon()
	await os().wait(1.1 if right else 2.2)
	shift.i = int(shift.i) + 1
	_busy = false
	if int(shift.i) >= shift.tasks.size(): finish()
	else: render()

static func _ivy_answered(t: Dictionary, given) -> void:
	var put_away: bool = str(given) in ["Spam", "remove"]
	if put_away:
		Game.bump("love", -3)
		Voice.say(U.pick(["you put me in spam. i saw that.", "removed. like i'm nothing. like i'm an ad.", "you filed me away. that's what you do with me."]), "hurt")
	else:
		Game.bump("love", 4)
		Voice.say(U.pick(["you kept me. you could've thrown me away, and you kept me.", "approved. ♡", "see? i'm allowed. it says so."]), "yandere" if Game.level() >= 3 else "love")

static func finish() -> void:
	var s := Game.s
	var wk := w()
	var shift: Dictionary = sh()
	wk.on = false
	wk.doneDay = int(s.day)
	var done: int = int(shift.right) + int(shift.wrong)
	var acc: float = float(shift.right) / max(1, done)
	if not shift.early and acc >= 0.9:
		Game.pay(Work.pay_bonus(), "%s: clean shift bonus, shift %d" % [Work.company(), shift.day])
		shift.earned = int(shift.earned) + Work.pay_bonus()
	var score = acc * 100.0 if not shift.early else acc * 100.0 * float(done) / max(1, shift.tasks.size())
	wk.rating = clamp(float(wk.rating) * 0.7 + score * 0.3, 0.0, 100.0)
	wk.history.append({"day": shift.day, "date": wk.lastDate, "right": shift.right, "wrong": shift.wrong, "earned": shift.earned, "early": shift.early, "ivy": shift.ivyMail})
	while wk.history.size() > 120: wk.history.pop_front()
	wk.shift = null
	Game.changed.emit()
	Game.save_soon()
	if is_instance_valid(view):
		render()
		view.add_child(Look.label("Shift done: %d right, %d wrong, %s earned." % [shift.right, shift.wrong, U.money(shift.earned)], 16, Look.c.accent, true))
	Story.event("clockout")
	var lv := Game.level()
	if Game.mode == "desktop":
		if lv < 2: Companion.on_shift_done()
		else: Voice.say(U.pick(["you're done? good. now you're mine again.", "finally. hi. i missed you the whole time.", "no more work. just me."] if lv < 3 else ["you're back. you always come back.", "i kept count of every task. every single one."]), "happy" if lv < 3 else "yandere")
	await os().wait(randf_range(20, 45))
	var kind := Work.boss_note(s, shift)
	Companion.on_review(kind)

static func clock_out(quiet := false) -> void:
	if not w().on: return
	var shift: Dictionary = sh()
	if not quiet and int(shift.i) < shift.tasks.size():
		var r = await os().dialog("Clock out", "You've done %d of %d tasks. Clock out early? You won't get the clean-shift bonus." % [shift.i, shift.tasks.size()], ["Keep working", "Clock out"], {"icon": "work"})
		if r != 1: return
	shift.early = int(shift.i) < shift.tasks.size()
	finish()

# ---------------------------------------------------------------- Ivy and the job
## every second from the main loop
static func tick() -> void:
	var s := Game.s
	var wk := w()
	if not wk.on or Game.busy > 0 or not Game.ivy_here(): return
	if U.now() < _next_meddle: return
	_next_meddle = U.now() + randi_range(70, 160) * 1000
	if Game.level() >= 2 and U.chance(0.5): ivy_meddles()
	elif Game.level() < 2 and U.chance(0.25): Companion.say("IDLE_WORK", "smile")

static func ivy_meddles() -> void:
	var s := Game.s
	if not w().on: return
	var lv := Game.level()
	var shift: Dictionary = sh()
	var c := Mind.ctx()
	if lv <= 1:
		Companion.say("IDLE_WORK", "smile")
		return
	if lv == 2 or U.chance(0.35):
		Voice.say(U.line(Work.IVY_AT_WORK[clampi(lv - 1, 0, 3)], c), "jealous" if lv < 3 else "stare")
		return
	if lv == 3 or U.chance(0.5):
		# she slips her own task into the queue
		var at := int(shift.i) + 1
		if at <= shift.tasks.size() and not shift.tasks.slice(at).any(func(x): return x.get("ivy")):
			shift.tasks.insert(at, Work.ivy_task(lv, s))
			Game.save_soon()
			if is_instance_valid(view) and not _busy: render()
			Voice.say(U.pick(["i added something to your queue.", "there's one more task now. it's me.", "you have a new ticket. guess who."]), "playful" if lv < 3 else "yandere")
		return
	if lv >= 4 and int(shift.i) > 0 and U.chance(0.5):
		# she changes an answer you already gave
		var t: Dictionary = shift.tasks[int(shift.i) - 1]
		if t.get("right") and not t.get("ivy"):
			t.right = false
			shift.right = int(shift.right) - 1
			shift.wrong = int(shift.wrong) + 1
			shift.earned = int(shift.earned) - Work.pay_right()
			Game.pay(-Work.pay_right(), "%s: correction, task %d (answer changed)" % [Work.company(), int(shift.i)])
			os().toast("Lumen Work", "Your answer to task %d was changed." % int(shift.i), "work")
			Voice.say(U.pick(["oops. i fixed your last answer. now it's wrong. now you'll have to stay with me.", "you got that one right. i couldn't let you.", "i'm helping."]), "yandere")
			if is_instance_valid(view) and not _busy: render()
			Game.save_soon()
			return
	Haunting.ivy_mails_boss()

# ---------------------------------------------------------------- wallet and record
static func _wallet() -> void:
	var s := Game.s
	view.add_child(Look.hbox(12, [Look.icon_rect("wallet", 40), Look.vbox(0, [Look.label("HavenPay", 13, Look.c.dim, true), Look.label(U.money(s.money), 30, null, true)])]))
	view.add_child(Look.wrap("Your pay from %s goes here." % Work.company(), 13, Look.c.dim))
	view.add_child(HSeparator.new())
	var l: Array = s.ledger.duplicate()
	l.reverse()
	for e in l.slice(0, 60):
		var amt := Look.label(("+" if int(e.cents) > 0 else "") + U.money(e.cents), 14, Look.c.mint.darkened(0.25) if int(e.cents) > 0 else Look.c.bad, true)
		var what := Look.label(str(e.what), 14)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.clip_text = true
		what.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var when := Look.label("%s %s" % [U.date_text(int(e.at)), U.clock(int(e.at))], 12, Look.c.dim)
		view.add_child(Look.hbox(10, [what, when, amt]))

static func _history() -> void:
	var wk := w()
	view.add_child(_h("My record"))
	view.add_child(Look.label("Shifts done: %d   ·   Performance rating: %d%%" % [int(wk.day) - (1 if wk.on else 0), roundi(wk.rating)], 15))
	view.add_child(Look.label("Team lead: %s (%s)" % [Work.boss_name(), Work.d().boss.get("title", "")], 14, Look.c.dim))
	view.add_child(HSeparator.new())
	if wk.history.is_empty(): view.add_child(Look.label("No shifts yet.", 14, Look.c.dim))
	var h: Array = wk.history.duplicate()
	h.reverse()
	for e in h:
		var note := ""
		if e.get("early"): note = "  ·  clocked out early"
		if e.get("ivy"): note += "  ·  an email went to your boss from your account"
		view.add_child(Look.label("Day %d  ·  %s  ·  %d right, %d wrong  ·  %s%s" % [e.day, e.date, e.right, e.wrong, U.money(e.earned), note], 14))
