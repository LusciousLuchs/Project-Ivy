class_name AppChirp
## Chirp: messages with Sam, your friend. Ivy doesn't like Sam.

static var log_: VBoxContainer
static var sc: ScrollContainer
static var force := false

static func os() -> Haven: return Game.os
static func who() -> String: return "ivy" if int(Game.s.chirp.stage) >= 4 else "Sam"

static func open() -> Win:
	var s := Game.s
	var lv := Game.level()
	if s.chirp.blocked and not force:
		_blocked()
		return null
	var ex := os().find("chirp")
	if ex:
		ex.restore()
		os().focus(ex)
		render()
		return ex
	var win := os().open({"app": "chirp", "title": "Chirp", "icon": "chirp", "w": 520, "h": 540})
	var w_ := who()
	var head := Look.hbox(10)
	var av := Label.new()
	av.text = w_.substr(0, 1).to_upper()
	av.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	av.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	av.custom_minimum_size = Vector2(34, 34)
	av.add_theme_stylebox_override("normal", Look.box(Color("#d0326a") if w_ == "ivy" else Look.c.accent2, 17, 0))
	av.add_theme_color_override("font_color", Color.WHITE)
	av.add_theme_font_override("font", Look.bold)
	head.add_child(av)
	head.add_child(Look.vbox(0, [Look.label(w_, 15, null, true), Look.label("online. always." if w_ == "ivy" else ("last seen a long time ago" if int(s.chirp.stage) >= 3 else "online"), 12, Look.c.dim)]))
	win.body.add_child(Look.margin([10, 14, 10, 14], head))
	win.body.add_child(HSeparator.new())
	log_ = Look.vbox(6)
	sc = Look.scroll(Look.margin(12, log_))
	win.body.add_child(sc)
	var input := Look.field("Message " + w_, 300)
	Look.grow(input, false)
	var send := func():
		var t := U.clean(input.text, 300).strip_edges()
		if t == "": return
		input.text = ""
		s.chirp.msgs.append({"from": "you", "text": t, "at": U.now()})
		render()
		Game.save_soon()
		Game.infect(1.5)
		Game.bump("love", -2)
		_answer_later(t)
		if Game.level() >= 1 and U.chance(0.7): _later(2.5, U.pick(Lines.d.JEALOUS), "yandere" if Game.level() >= 3 else "pout")
	input.text_submitted.connect(func(_t): send.call())
	win.body.add_child(Look.margin(10, Look.hbox(8, [input, Look.button("Send", send, "Primary")])))
	input.call_deferred("grab_focus")
	var r := func(): render()
	Game.chirp_changed.connect(r)
	win.closed.connect(func(): Game.chirp_changed.disconnect(r))
	render()
	if lv >= 2 and U.chance(0.6): _later(1.5, U.pick(["why did you open chirp?", "who are you looking for?", "sam isn't going to answer. trust me."]), "stare")
	return win

static func _later(sec: float, text: String, face: String) -> void:
	await os().wait(sec)
	Voice.say(text, face)

static func _blocked() -> void:
	var r = await os().dialog("Chirp", "Ivy has restricted access to Chirp.\nYou don't need it.", ["OK", "Open anyway"], {"icon": "chirp"})
	if r == 1:
		Voice.say(U.pick(["fine. look. there's nothing there.", "you really want to see sam that badly?"]), "stare")
		force = true
		open()
		force = false

static func msg_time(t: int) -> String:
	var tm := U.clock(t)
	var days := int((U.now() - t) / U.DAY) if U.date_key(t) != U.date_key() else 0
	if days <= 0 and U.date_key(t) == U.date_key(): return tm
	if U.date_key(t + U.DAY) == U.date_key(): return "yesterday " + tm
	return "%s %s" % [U.date_text(t), tm]

static func render() -> void:
	if not is_instance_valid(log_): return
	var s := Game.s
	Look.clear(log_)
	var msgs: Array = s.chirp.msgs.slice(-80)
	for m in msgs:
		if m.get("deleted"):
			var d := Look.label("message deleted by ivy.exe", 12, Color("#d0326a"))
			d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			log_.add_child(d)
			continue
		var mine: bool = m.from == "you"
		var bub := PanelContainer.new()
		var col: Color = Look.c.accent if mine else Look.c.panel2
		if m.get("forged"): col = Color("#7a1f45")
		bub.add_theme_stylebox_override("panel", Look.box(col, 14, 10))
		var txt := Look.wrap(str(m.text), 14, Color.WHITE if mine or m.get("forged") else null)
		txt.custom_minimum_size.x = 0
		var tl := Look.label(msg_time(int(m.at)), 10, Color(1, 1, 1, 0.7) if mine or m.get("forged") else Look.c.dim)
		var v := Look.vbox(2, [txt, tl])
		bub.add_child(v)
		bub.custom_minimum_size.x = 60
		var row := HBoxContainer.new()
		var gap := Control.new()
		gap.custom_minimum_size.x = 90
		if mine:
			gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(gap)
			row.add_child(bub)
		else:
			row.add_child(bub)
			gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(gap)
		bub.size_flags_horizontal = Control.SIZE_SHRINK_END if mine else Control.SIZE_SHRINK_BEGIN
		bub.size_flags_stretch_ratio = 3
		log_.add_child(row)
	s.chirp.unread = 0
	os().refresh_tray()
	_scroll_end()

static func _scroll_end() -> void:
	if not is_instance_valid(sc): return
	await sc.get_tree().process_frame
	if is_instance_valid(sc): sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)

static func _answer_later(t: String) -> void:
	await os().wait(U.rand(4, 9))
	sam_answers(t)

static func sam_answers(_t: String) -> void:
	var s := Game.s
	if int(s.chirp.stage) >= 4: s.chirp.msgs.append({"from": "sam", "text": U.pick(Lines.d.IVY_AS_SAM), "at": U.now(), "forged": true})
	elif Game.level() >= 3: s.chirp.msgs.append({"from": "sam", "text": "...", "at": U.now(), "deleted": true})
	else: s.chirp.msgs.append({"from": "sam", "text": U.pick(Lines.d.SAM_REPLIES), "at": U.now()})
	arrive()

static func arrive() -> void:
	var s := Game.s
	if not os().find("chirp"):
		s.chirp.unread = int(s.chirp.unread) + 1
		var m: Dictionary = s.chirp.msgs.back()
		if not m.get("deleted"): os().toast(who(), str(m.text), "chirp", func(): open())
	os().refresh_tray()
	Game.chirp_changed.emit()
	Game.save_soon()

## Sam writes on a schedule while you play; Ivy gets in the way as things get worse
static func tick() -> void:
	var s := Game.s
	var c: Dictionary = s.chirp
	var lv := Game.level()
	c.stage = max(int(c.stage), min(lv, 3) + (1 if s.infection >= 90 else 0))
	if lv >= 3 and not c.blocked and not s.flags.get("chirpBlockedOnce"):
		c.blocked = true
		s.flags.chirpBlockedOnce = 1
		os().toast("Haven OS", "ivy.exe changed the permissions of Chirp.", "sys")
	if U.now() < int(c.next): return
	c.next = U.now() + int(U.rand(14, 30) * U.MIN)
	if int(c.stage) >= 4:
		c.msgs.append({"from": "sam", "text": U.pick(Lines.d.IVY_AS_SAM), "at": U.now(), "forged": true})
		arrive()
		return
	var pool: Array = Lines.d.SAM[str(min(int(c.stage), 3))] if Lines.d.SAM is Dictionary else Lines.d.SAM[min(int(c.stage), 3)]
	c.msgs.append({"from": "sam", "text": U.pick(pool), "at": U.now()})
	arrive()
	if lv >= 2 and U.chance(0.55):
		await os().wait(U.rand(3, 7))
		var last: Dictionary = c.msgs.back()
		var removed := U.chance(0.5)
		if removed: last.deleted = true
		else: c.msgs.append({"from": "you", "text": U.pick(Lines.d.IVY_AS_YOU), "at": U.now(), "forged": true})
		Game.chirp_changed.emit()
		Game.save_soon()
		os().toast("Chirp", "a message was removed." if removed else "ivy.exe replied for you.", "chirp", Callable(), true)
		if os().find("ivy"): Voice.say(U.pick(["i answered sam for you. you're welcome.", "sam won't bother you for a while.", "don't worry about chirp. i'm handling it."]), "yandere")
