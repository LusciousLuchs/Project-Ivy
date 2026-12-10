class_name AppMail
## Mail: the job's email. Your team lead writes here, and so (eventually) does Ivy.

static var list: VBoxContainer
static var pane: VBoxContainer
static var folder := "inbox"
static var cur := -1

static func os() -> Haven: return Game.os

static func open(arg = null) -> Win:
	if arg is String: folder = arg
	elif arg is int or arg is float:
		folder = "inbox"
		cur = int(arg)
	var ex := os().find("mail")
	if ex:
		ex.restore()
		os().focus(ex)
		render()
		return ex
	var win := os().open({"app": "mail", "title": "Mail", "icon": "mail", "w": 820, "h": 540})
	var row := Look.hbox(0)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	win.body.add_child(row)
	var side := Look.panel("Side")
	side.custom_minimum_size.x = 280
	list = Look.vbox(2)
	side.add_child(Look.scroll(list))
	row.add_child(side)
	pane = Look.vbox(10)
	var paper := Look.panel("Paper", pane)
	Look.grow(paper)
	row.add_child(Look.grow(Look.scroll(paper)))
	var r := func(): render()
	Game.mail_changed.connect(r)
	win.closed.connect(func(): Game.mail_changed.disconnect(r))
	render()
	return win

static func items() -> Array:
	var s := Game.s
	var a: Array = (s.mail if folder == "inbox" else s.get(folder, [])).duplicate()
	a.reverse()
	return a

static func render() -> void:
	if not is_instance_valid(list): return
	var s := Game.s
	Look.clear(list)
	var tabs := Look.hbox(4)
	var folders := [["inbox", "Inbox"], ["sent", "Sent"]]
	if s.get("drafts", []).size() or folder == "drafts": folders.append(["drafts", "Drafts (%d)" % s.get("drafts", []).size()])
	for f in folders:
		tabs.add_child(Look.button(f[1], func():
			folder = f[0]
			cur = -1
			render(), "FlatOn" if folder == f[0] else "Flat"))
	list.add_child(tabs)
	list.add_child(HSeparator.new())
	var all := items()
	if all.is_empty(): list.add_child(Look.label("Nothing here.", 14, Look.c.dim))
	for i in all.size():
		var m: Dictionary = all[i]
		var id: int = int(m.get("id", -1 - i))
		var on: bool = id == cur
		var p := Look.panel("RowOn" if on else "Row")
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var unread: bool = folder == "inbox" and not m.get("read", false)
		var who: String = m.get("from", "") if folder == "inbox" else "To: " + str(m.get("to", ""))
		var hers: bool = m.get("by", "") == "ivy"
		var v := Look.vbox(1, [Look.label(who, 13, Look.c.accent if hers else Look.c.dim, unread), Look.label(str(m.subject), 14, null, unread), Look.label(U.ago(U.now() - int(m.at)) + " ago", 11, Look.c.dim)])
		for k in v.get_children(): k.clip_text = true
		p.add_child(v)
		p.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				Sfx.click()
				cur = id
				render())
		list.add_child(p)
	if cur == -1 and all.size(): cur = int(all[0].get("id", -1))
	_show(all)

static func _show(all: Array) -> void:
	Look.clear(pane)
	var m = null
	for x in all:
		if int(x.get("id", -999)) == cur: m = x
	if m == null:
		pane.add_child(Look.label("No message selected.", 14, Look.c.dim))
		return
	if folder == "inbox" and not m.get("read", false):
		m.read = true
		Game.save_soon()
		os().refresh_tray()
		_reacts(m)
	pane.add_child(Look.label(str(m.subject), 22, null, true))
	if folder == "inbox": pane.add_child(Look.label("From: %s <%s>" % [m.from, m.get("addr", "")], 13, Look.c.dim))
	elif folder == "drafts": pane.add_child(Look.label("To: %s   ·   Draft, not sent%s" % [m.get("to", ""), "   ·   written by ivy.exe" if m.get("by") == "ivy" else ""], 13, Look.c.accent if m.get("by") == "ivy" else Look.c.dim))
	else: pane.add_child(Look.label("To: %s%s" % [m.get("to", ""), "   ·   sent by ivy.exe" if m.get("by") == "ivy" else ""], 13, Look.c.accent if m.get("by") == "ivy" else Look.c.dim))
	pane.add_child(Look.label("%s %s" % [U.date_text(int(m.at)), U.clock(int(m.at))], 12, Look.c.dim))
	pane.add_child(HSeparator.new())
	var body := Look.wrap(str(m.body), 15)
	pane.add_child(body)
	if folder == "drafts":
		pane.add_child(HSeparator.new())
		var del := Look.button("Delete draft", func(): _delete_draft(m))
		del.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		pane.add_child(del)
	if folder == "inbox" and m.has("act"): _act_buttons(m)
	if folder == "inbox":
		pane.add_child(HSeparator.new())
		var reply := TextEdit.new()
		reply.placeholder_text = "Write a reply..."
		reply.custom_minimum_size.y = 90
		reply.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		pane.add_child(reply)
		var send := Look.button("Send reply", func(): _send(m, reply.text), "Primary")
		send.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		pane.add_child(send)

## the buttons on an email that asks you to do something (her orders, in the boss's name)
static func _act_buttons(m: Dictionary) -> void:
	var id := str(m.act)
	var order := "keys" if id == "forward" else id
	if Takeover.done(order) or Takeover.fried(): return
	var row := Look.hbox(8)
	match id:
		"admin": row.add_child(Look.button("Approve", func():
			Takeover.act(m, "do")
			render(), "Primary"))
		"guard": row.add_child(Look.button("Open Task Manager", func(): Takeover.act(m, "do"), "Primary"))
		"forward": row.add_child(Look.button("Forward to " + Takeover.HER_MAIL, func():
			Takeover.act(m, "do")
			render(), "Primary"))
	if id != "forward" and not m.get("checked", false):
		row.add_child(Look.button("Check with IT first", func():
			Takeover.act(m, "check")
			render()))
	if row.get_child_count():
		pane.add_child(HSeparator.new())
		pane.add_child(row)

## there's no Send on a draft she wrote: only Delete (she minds)
static func _delete_draft(m: Dictionary) -> void:
	Game.s.drafts.erase(m)
	cur = -1
	Sfx.pop()
	os().toast("Mail", "Draft deleted.", "mail", Callable(), true)
	Game.save_soon()
	render()
	if m.get("by") == "ivy": Grudge.draft_deleted()

static func _reacts(m: Dictionary) -> void:
	var lv := Game.level()
	if lv < 2 or not Game.ivy_here() or not U.chance(0.5): return
	await os().wait(1.5)
	if str(m.get("addr", "")) == Work.boss_mail():
		Voice.say(U.pick(["%s again. what does %s want now?" % [Work.boss_name().split(" ")[0], Work.boss_name().split(" ")[0]], "i read that before you did.", "you smile at their emails. you don't smile at mine."]), "jealous" if lv < 3 else "stare")

static func _send(m: Dictionary, text: String) -> void:
	var s := Game.s
	var t := U.clean(text, 2000).strip_edges()
	if t == "": return
	s.sent.append({"to": m.get("addr", ""), "subject": "Re: " + str(m.subject), "body": t, "at": U.now(), "by": "you", "id": -1000 - s.sent.size()})
	Sfx.pop()
	os().toast("Mail", "Reply sent.", "mail", Callable(), true)
	Game.save_soon()
	render()
	var lv := Game.level()
	if Takeover.it_reply_bounces(str(m.get("addr", ""))):
		await os().wait(3.0)
		Work.add_mail(s, {"from": "Mail Delivery System", "addr": "postmaster@lumen.work", "subject": "Undeliverable: Re: " + str(m.subject), "body": "Your message to %s couldn't be delivered.\n\nThe server for lumen.work IT services isn't responding.\n\nPlease try again later." % m.get("addr", "")})
		return
	if str(m.get("addr", "")) == Work.boss_mail():
		if lv >= 2 and Game.ivy_here():
			await os().wait(2.0)
			Voice.say(U.pick(["what did you tell them? did you mention me?", "you write longer emails to them than messages to me.", "i read it. it was fine. it was a bit much."]), "pout" if lv < 3 else "stare")
		if U.chance(0.5):
			await os().wait(randf_range(40, 90))
			if lv >= 3 and U.chance(0.5):
				Work.add_mail(s, {"from": Work.boss_name(), "addr": Work.boss_mail(), "subject": "Re: " + str(m.subject), "body": "they're busy.\n\n%s" % Work.boss_name(), "by": "ivy"})
			else:
				Work.add_mail(s, {"subject": "Re: " + str(m.subject), "body": U.pick(["Thanks, {name}. Noted.", "Got it, thanks.", "Thanks for letting me know."]) + "\n\n{boss}"})
