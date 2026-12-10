class_name AppWork
## Lumen Work: clock in, do the day's tasks, get paid into HavenPay. Ivy doesn't like it.

static var win: Win
static var view: VBoxContainer
static var tab := "shift"
static var _busy := false
static var _next_meddle := 0
static var _entry_fields := {}
static var tabs_row: HBoxContainer
static var _timer: ProgressBar
static var _timer_l: Label
static var _chat_in: LineEdit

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
	win = os().open({"app": "work", "title": "Lumen Work" if lv < 4 else "ivy's work", "icon": "work", "w": 780, "h": 680})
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
			view.add_child(Look.label(Work.title(), 14, Look.c.dim, true))
			view.add_child(Look.wrap("Today's queue: %d tickets. Shift pay: %s when you clock out. Each ticket you get right adds %s, and %s more if it's done inside its time.\nFinish every ticket: +%s. Get them all right: +%s more." % [Work.quota(), U.money(Work.pay_shift()), U.money(Work.pay_right()), U.money(Work.pay_speed()), U.money(Work.pay_complete()), U.money(Work.pay_perfect())], 15))
			if Work.ivy_queue(s): view.add_child(Look.wrap("Your queue runs through Ivy Companion: she'll bring you each ticket in her chat.", 14, Look.c.accent))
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
	var streak := int(shift.get("streak", 0))
	var st := Look.label(("%d in a row" % streak) if streak >= 2 else "", 14, Look.c.accent, true)
	view.add_child(Look.hbox(10, [_h("Day %d · ticket %d of %d" % [shift.day, min(i + 1, n), n], 17), st, Look.grow(Control.new(), false), Look.label("earned " + U.money(shift.earned), 14, Look.c.dim), out]))
	view.add_child(bar)
	if i >= n: return
	var t: Dictionary = shift.tasks[i]
	if not t.has("shown"): t.shown = U.now()
	_timer = ProgressBar.new()
	_timer.show_percentage = false
	_timer.custom_minimum_size = Vector2(160, 6)
	_timer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_timer_l = Look.label("", 13, Look.c.dim)
	var tags := []
	if t.get("rush"): tags.append(Look.label("RUSH  x%s" % str(Work.d().rush.pay), 13, Look.c.bad, true))
	view.add_child(Look.hbox(10, tags + [Look.label(Work.d().get("kinds", {}).get(t.type, t.type.capitalize()), 13, Look.c.dim, true), Look.grow(Control.new(), false), _timer_l, _timer]))
	_tick_timer()
	var rules: Dictionary = Work.d().rules
	if not t.type in ["chat"]:
		var rule := Look.wrap(rules.get(t.type, ""), 13, Look.c.dim)
		view.add_child(Look.panel("Box", rule))
	var via_ivy := Desk.through_ivy(t)
	match t.type:
		"sort": _sort(t)
		"entry": _entry(t)
		"review": _review(t)
		"match": _match(t)
		"case": _case(t)
		"chat": _chat(t)
	if via_ivy:
		if is_instance_valid(_answers_box): _answers_box.queue_free()
		view.add_child(_ivy_note())
		_next_up()
	elif Game.ivy_on() and not t.get("ivy") and not _busy: view.add_child(_assist(t))

## from a week in: the answer buttons give way to Ivy's chat
## from a week in Ivy brings each ticket to her chat, whether the Work app is open or not
static func _next_up() -> void:
	if w().on and not sh().get("ivyReady", true): return
	var t = Desk.task()
	if Desk.through_ivy(t) and not _busy: Desk.present(t)

static func _ivy_note() -> Control:
	var lv := Game.level()
	var open_b := Look.button("Answer in Ivy's chat", func(): AppIvy.show_log(), "Primary")
	open_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := Look.wrap("Ivy is handling this ticket. Tell her how in her chat." if lv < 4 else "ivy is handling this ticket. ivy handles everything now.", 14)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return Look.panel("Box", Look.hbox(12, [Look.icon_rect("ivy", 28), l, open_b]))

## Ask Ivy: Lumen wants you to use it
static func _assist(t: Dictionary) -> Control:
	var a: Dictionary = Work.d().assist
	var lv := Game.level()
	var b := Look.button("Ask %s" % ("Ivy Assist" if lv < 3 else "ivy"), func(): _ask(t), "")
	var push := Look.label(U.pick(a.push) if lv < 3 else "she always knows.", 12, Look.c.dim)
	return Look.hbox(10, [Look.icon_rect("ivy", 22), b, push])

static func _ask(t: Dictionary) -> void:
	var a := Desk.ask(t)
	Voice.say(a.text, "happy" if Game.level() < 3 else "stare")
	if t.type == "chat" and is_instance_valid(_chat_in):
		_chat_in.text = a.draft
		_chat_in.caret_column = _chat_in.text.length()
		_chat_in.grab_focus()
	elif t.type == "entry":
		for k in _entry_fields:
			if a.form.has(k): _entry_fields[k].text = str(a.form[k])
	elif a.has("answer"): t.hint = a.answer
	Game.save_soon()

static func _tick_timer() -> void:
	if not is_instance_valid(_timer) or not w().on: return
	var t = Desk.task()
	if t == null or not t.has("shown"): return
	var lim := Work.limit(t.type)
	var el := (U.now() - int(t.shown)) / 1000.0
	_timer.max_value = lim
	_timer.value = max(0.0, lim - el)
	var over := el > lim
	_timer.modulate = Look.c.bad if over else (Color(1, 0.8, 0.4) if el > lim * 0.7 else Color.WHITE)
	_timer_l.text = "overdue" if over else "%d s" % ceili(lim - el)

static func _paper(kids: Array) -> PanelContainer:
	var p := Look.panel("Paper", Look.vbox(6, kids))
	p.add_theme_stylebox_override("panel", Look.box(Look.c.paper, 12, 16, Look.c.line, 1))
	return p

static var _answers_box: Control
static func _answers(opts: Array, t: Dictionary) -> HBoxContainer:
	var row := Look.hbox(8)
	for o in opts:
		var b := Look.button(o[1], func(): answer(o[0]), "Primary" if o == opts[-1] and opts.size() == 2 else "")
		if t.get("hint", null) == o[0]: b.theme_type_variation = "Primary"
		row.add_child(b)
	_answers_box = row
	return row

static func _sort(t: Dictionary) -> void:
	var hers: bool = t.get("ivy", false)
	view.add_child(_paper([
		Look.label("From: %s" % t.from, 13, Look.c.accent if hers else Look.c.dim),
		Look.label(t.subject, 17, null, true),
		Look.wrap(U.fill(t.body, Mind.ctx()), 15)]))
	if not Desk.through_ivy(t): view.add_child(Look.label("Which queue?", 14, null, true))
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
	if Desk.through_ivy(t):
		if not t.has("ivyForm"): t.ivyForm = Desk._typed(t.form, false)
		var sc := [Look.label("SCANNED FORM", 12, Look.c.dim, true)]
		var hers := [Look.label("IVY TYPED", 12, Look.c.accent, true)]
		for k in t.form:
			var a := Look.label("%s:  %s" % [k, t.form[k]], 16)
			a.add_theme_font_override("font", Look.mono)
			sc.append(a)
			var b := Look.label("%s:  %s" % [k, t.ivyForm[k]], 16)
			b.add_theme_font_override("font", Look.mono)
			hers.append(b)
		var p1 := _paper(sc)
		var p2 := _paper(hers)
		p1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		view.add_child(Look.hbox(14, [p1, p2]))
		_answers_box = null
		return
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
	_answers_box = b
	first.call_deferred("grab_focus")

static func _case(t: Dictionary) -> void:
	var cl: Dictionary = t.claim
	var mail := [Look.label("From: %s" % t.from, 13, Look.c.dim), Look.label("Refund request", 17, null, true), Look.wrap(t.body, 15)]
	var claim := _paper(mail)
	claim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var acc := [Look.label("ACCOUNT ON FILE", 12, Look.c.dim, true)]
	for k in t.account: acc.append(Look.label("%s:  %s" % [k, t.account[k]], 14))
	acc.append(HSeparator.new())
	acc.append(Look.label("RECENT CHARGES", 12, Look.c.dim, true))
	for h in t.history:
		var amt := str(h.amount)
		var l := Look.label("%s   %s   %s" % [h.date, h.what, ("-$" + amt.substr(1)) if amt.begins_with("-") else "$" + amt], 13, Look.c.bad if h.get("note") == "refund" else null)
		l.add_theme_font_override("font", Look.mono)
		acc.append(l)
	var rec := _paper(acc)
	rec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cv := Look.vbox(4, [Look.label("THE CLAIM", 12, Look.c.dim, true)])
	for k in cl: cv.add_child(Look.label("%s:  %s" % [k, cl[k]], 14))
	view.add_child(Look.hbox(12, [Look.vbox(10, [claim, _paper([cv])]), rec]))
	var reasons: Dictionary = Work.d().case.reasons
	var pick := OptionButton.new()
	for k in reasons: pick.add_item(reasons[k])
	var keys: Array = reasons.keys()
	var hint = t.get("hint", "")
	if str(hint).begins_with("deny:"): pick.select(keys.find(str(hint).substr(5)))
	var row := Look.hbox(8, [Look.button("Approve refund", func(): answer("approve"), "Primary" if hint == "approve" else ""),
		Look.label("or deny:", 14, Look.c.dim), pick, Look.button("Deny", func(): answer("deny:" + keys[max(0, pick.selected)]), "Primary" if str(hint).begins_with("deny") else "")])
	view.add_child(row)
	_answers_box = row

static func _chat(t: Dictionary) -> void:
	var c := Work.chat_def(t)
	view.add_child(Look.panel("Box", Look.vbox(4, [Look.label("POLICY  ·  the chat counts when the customer is helped and the policy kept", 12, Look.c.dim, true), Look.wrap(str(c.get("policy", "")), 14)])))
	var log := Look.vbox(6)
	for m in t.log:
		var mine: bool = m.who == "you"
		var bub := PanelContainer.new()
		bub.add_theme_stylebox_override("panel", Look.box(Look.c.accent.darkened(0.15) if mine else Look.c.paper, 12, 10, Look.c.line, 0 if mine else 1))
		bub.add_child(Look.fit(str(m.text), 420, 15, Color.WHITE if mine else null))
		var row := Look.hbox(8)
		if mine: row.add_child(Look.grow(Control.new(), false))
		else: row.add_child(Look.label(t.customer.split(" ")[0], 12, Look.c.dim, true))
		row.add_child(bub)
		log.add_child(row)
	if t.get("typing", false): log.add_child(Look.label("%s is typing..." % t.customer.split(" ")[0], 13, Look.c.dim))
	view.add_child(_paper([log]))
	if t.done:
		var msg := ("%s is happy." % t.customer.split(" ")[0]) if t.helped else ("%s left the chat." % t.customer.split(" ")[0])
		if t.breach != "": msg += " But you promised something the policy doesn't allow."
		var b := Look.button("Close the chat", func(): answer("chat"), "Primary")
		view.add_child(Look.hbox(10, [Look.label(msg, 14, Look.c.mint.darkened(0.2) if t.helped and t.breach == "" else Look.c.bad, true), Look.grow(Control.new(), false), b]))
		_answers_box = b
		return
	_chat_in = Look.field("Write to %s..." % t.customer.split(" ")[0], 300)
	_chat_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_in.editable = not t.get("typing", false)
	if t.has("ivyDraft"):
		_chat_in.text = str(t.ivyDraft)
		t.erase("ivyDraft")
	var send := func(_x = null): _chat_send(t)
	_chat_in.text_submitted.connect(send)
	var row := Look.hbox(8, [_chat_in, Look.button("Send", send, "Primary")])
	view.add_child(row)
	_answers_box = null
	_chat_in.call_deferred("grab_focus")

static func _chat_send(t: Dictionary) -> void:
	if not is_instance_valid(_chat_in) or t.get("typing", false): return
	var text := U.clean(_chat_in.text, 300).strip_edges()
	if text == "": return
	t.typing = true
	Sfx.key()
	render()
	await Desk.chat_send(t, text)
	await os().wait(randf_range(0.6, 1.4))
	t.typing = false
	Sfx.pop()
	Game.save_soon()
	render()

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
	Work.morning(s)
	wk.shift = {"day": int(s.day), "tasks": Work.make_shift(int(s.day)), "i": 0, "right": 0, "wrong": 0, "earned": 0, "started": U.now(), "ivyMail": false, "early": false, "streak": 0, "fast": 0, "rushAt": -1}
	var rush: Dictionary = Work.d().rush
	if int(s.day) >= int(rush.fromDay) and (U.chance(float(rush.chance)) or OS.get_environment("IVY_RUSH") == "1"):
		wk.shift.rushAt = randi_range(2, Work.quota() - 3) if OS.get_environment("IVY_RUSH") != "1" else 0
	Desk.waiting = false
	if Work.ivy_queue(s) and not s.flags.get("ivyQueueMail"):
		s.flags.ivyQueueMail = 1
		Work.add_mail(s, Work.d().ivyQueue.mail)
	Sfx.chime()
	Story.event("clockin")
	_next_meddle = U.now() + randi_range(60, 150) * 1000
	tab = "shift"
	render()
	Game.changed.emit()
	Game.save_soon()
	var lv := Game.level()
	if Work.ivy_queue(s): wk.shift.ivyReady = false
	await os().wait(1.5)
	if Work.ivy_queue(s):
		await Voice.say(U.pick(["okay! i'll bring you each ticket. just tell me what to do with it.", "we're doing the queue together now! i'll ask, you tell me."]) if lv < 3 else "i'll bring you every ticket. you only have to talk to me.", "happy" if lv < 3 else "stare", {"force": true})
		if wk.shift is Dictionary: wk.shift.ivyReady = true
		_next_up()
		return
	if lv < 2:
		if int(s.day) == 1: Voice.say("good luck! i'll be here if you need help. just ask.", "happy")
	else: Voice.say(U.pick(["oh. you're working. okay. i'll be quiet. (i won't.)", "clocking in? without saying hi to me first?", "go on then. i'll be here. counting.", "work, work, work."] if lv < 3 else ["they don't love you like i do.", "every task is a little goodbye.", "i'll help. you won't like how."]), "pout" if lv < 3 else "stare")

static func answer(given) -> void:
	if _busy or not w().on: return
	var shift: Dictionary = sh()
	var t: Dictionary = shift.tasks[int(shift.i)]
	var right := Work.check(t, given)
	_busy = true
	Desk.waiting = false
	var el := (U.now() - int(t.get("shown", U.now()))) / 1000.0
	var fast := el <= Work.limit(t.type)
	var msg := ""
	if t.get("ivy"):
		_ivy_answered(t, given)
		msg = "That one wasn't from %s." % Work.company()
	elif right:
		shift.right = int(shift.right) + 1
		shift.streak = int(shift.get("streak", 0)) + 1
		var pay := Work.pay_right()
		if t.get("rush"): pay = roundi(pay * float(Work.d().rush.pay))
		var extra := ""
		if fast:
			shift.fast = int(shift.get("fast", 0)) + 1
			pay += Work.pay_speed()
			extra = "  (in time +%s)" % U.money(Work.pay_speed())
		if int(shift.streak) % 5 == 0:
			pay += 200
			extra += "  %d in a row +%s" % [shift.streak, U.money(200)]
		shift.earned = int(shift.earned) + pay
		Game.pay(pay, "%s: ticket %d, shift %d" % [Work.company(), int(shift.i) + 1, shift.day])
		Sfx.coin()
		msg = "Right  +" + U.money(pay) + extra
	else:
		shift.wrong = int(shift.wrong) + 1
		shift.streak = 0
		Sfx.wrong()
		var want = t.get("answer", "")
		match t.type:
			"entry": want = "the record didn't match the form"
			"chat": want = "the customer wasn't helped" if not t.helped else "you broke the policy"
			"case":
				want = "it was fine, approve it" if t.answer == "approve" else "deny: " + str(Work.d().case.reasons.get(t.flaw, "")).to_lower()
				if (str(given) == "approve") != (t.answer == "approve"): Work.later(Game.s, "fraud" if str(given) == "approve" else "wrongDeny", t)
		msg = "Wrong: %s%s" % [str(want), (". " + t.why) if t.has("why") else ""]
	t.given = given if not (given is Dictionary) else "form"
	t.right = right
	t.fast = fast
	if not t.get("ivy"): Companion.on_answer(right)
	if t.get("odd") and Game.level() >= 2: _odd_reaction(t, given)
	var fb := Look.label(msg, 16, Look.c.mint.darkened(0.2) if right and not t.get("ivy") else Look.c.bad, true)
	if is_instance_valid(view): view.add_child(fb)
	Game.save_soon()
	await os().wait(1.1 if right else 2.4)
	shift.i = int(shift.i) + 1
	if int(shift.get("rushAt", -1)) >= 0 and int(shift.i) >= int(shift.rushAt): _start_rush(shift)
	_busy = false
	if int(shift.i) >= shift.tasks.size(): finish()
	else:
		render()
		_next_up()

## the queue backs up: more tickets, paid time and a half
static func _start_rush(shift: Dictionary) -> void:
	var r: Dictionary = Work.d().rush
	shift.rushAt = -1
	var extra := []
	for k in int(r.n): extra.append(U.pick([Work.make_entry(), Work.make_match(), Work.make_case()]))
	for x in extra: x.rush = true
	var at := int(shift.i)
	for x in extra:
		shift.tasks.insert(at, x)
		at += 1
	AppChirp.post("team", str(r.from), U.fill(str(r.text), {"n": int(r.n)}))
	os().toast("Lumen Work", "Rush hour: %d tickets at time and a half." % int(r.n), "work")

## some posts are about companions; Ivy has opinions
static func _odd_reaction(t: Dictionary, given) -> void:
	if not RegEx.create_from_string("(?i)companion|ivy|computer|screen|window").search(str(t.text)): return
	var removed := str(given) == "remove"
	Voice.say_later(1.0, U.pick(["good. they were lying about us." , "you took it down. thank you.", "nobody needs to read that."] if removed else ["why did you leave that up?", "you approved that? about us?", "they're talking about me. you let them."]), "happy" if removed else "hurt")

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
	# the shift payout (the share done, if they left early), then the completion and perfect bonuses
	var base := Work.pay_shift() if not shift.early else roundi(Work.pay_shift() * float(done) / max(1, shift.tasks.size()))
	if base > 0:
		Game.pay(base, "%s: shift pay, shift %d" % [Work.company(), shift.day])
		shift.earned = int(shift.earned) + base
	shift.bonus = []
	if not shift.early and done > 0:
		Game.pay(Work.pay_complete(), "%s: completion bonus, shift %d" % [Work.company(), shift.day])
		shift.earned = int(shift.earned) + Work.pay_complete()
		shift.bonus.append("complete")
		if int(shift.wrong) == 0:
			Game.pay(Work.pay_perfect(), "%s: perfect shift bonus, shift %d" % [Work.company(), shift.day])
			shift.earned = int(shift.earned) + Work.pay_perfect()
			shift.bonus.append("perfect")
	var score = acc * 100.0 if not shift.early else acc * 100.0 * float(done) / max(1, shift.tasks.size())
	wk.rating = clamp(float(wk.rating) * 0.7 + score * 0.3, 0.0, 100.0)
	wk.history.append({"day": shift.day, "date": wk.lastDate, "right": shift.right, "wrong": shift.wrong, "earned": shift.earned, "early": shift.early, "ivy": shift.ivyMail, "fast": int(shift.get("fast", 0))})
	while wk.history.size() > 120: wk.history.pop_front()
	wk.shift = null
	Game.changed.emit()
	Game.save_soon()
	if is_instance_valid(view):
		render()
		view.add_child(Look.label("Shift done: %d right, %d wrong, %s earned." % [shift.right, shift.wrong, U.money(shift.earned)], 16, Look.c.accent, true))
		var lines := ["Shift pay: %s" % U.money(base)]
		if "complete" in shift.bonus: lines.append("Completion bonus: %s" % U.money(Work.pay_complete()))
		if "perfect" in shift.bonus: lines.append("Perfect shift bonus: %s" % U.money(Work.pay_perfect()))
		view.add_child(Look.label("\n".join(lines), 14, Look.c.dim))
	Story.event("clockout")
	var lv := Game.level()
	if Game.mode == "desktop":
		if lv < 2: Companion.on_shift_done()
		else: Voice.say(U.pick(["you're done? good. now you're mine again.", "finally. hi. i missed you the whole time.", "no more work. just me."] if lv < 3 else ["you're back. you always come back.", "i kept count of every task. every single one."]), "happy" if lv < 3 else "yandere")
	await os().wait(randf_range(20, 45) if OS.get_environment("IVY_FAST_NOTE") == "" else 1.0)
	if int(shift.day) % 7 == 0:
		var r := Work.weekly_review(s)
		Companion.on_review({"promote": "great", "raise": "ok", "warn": "bad", "final": "bad"}[r])
		return
	var kind := Work.boss_note(s, shift)
	Companion.on_review(kind)

static func clock_out(quiet := false) -> void:
	if not w().on: return
	var shift: Dictionary = sh()
	if not quiet and int(shift.i) < shift.tasks.size():
		var r = await os().dialog("Clock out", "You've done %d of %d tasks. Clock out early? You'll only get that share of your shift pay, and no bonuses." % [shift.i, shift.tasks.size()], ["Keep working", "Clock out"], {"icon": "work"})
		if r != 1: return
	shift.early = int(shift.i) < shift.tasks.size()
	finish()

# ---------------------------------------------------------------- Ivy and the job
## every second from the main loop
static func tick() -> void:
	_tick_timer()
	var s := Game.s
	var wk := w()
	if not wk.on or Game.busy > 0 or not Game.ivy_here(): return
	if U.now() < _next_meddle: return
	_next_meddle = U.now() + randi_range(70, 160) * 1000
	if Game.level() >= 2 and U.chance(0.5): ivy_meddles()

static func ivy_meddles() -> void:
	var s := Game.s
	if not w().on: return
	var lv := Game.level()
	var shift: Dictionary = sh()
	var c := Mind.ctx()
	if lv <= 1: return   # early on she doesn't speak up unasked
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
