class_name AppChirp
## Chirp: messages. Sam (your partner), the team's channel, and your boss. The team's
## people and what they say come from data/story.json; Sam's lines from lines.json.

static var log_: VBoxContainer
static var sc: ScrollContainer
static var side: VBoxContainer
static var head_name: Label
static var head_sub: Label
static var input: LineEdit
static var conv := "sam"
static var force := false

const CONVS := ["sam", "team", "boss"]

static func os() -> Haven: return Game.os
static func c() -> Dictionary: return Game.s.chirp
static func sam_name() -> String: return "ivy" if int(c().stage) >= 4 else "Sam"

static func msgs(k: String) -> Array:
	var ch := c()
	if k == "sam": return ch.msgs
	if not ch.has(k) or not (ch[k] is Array): ch[k] = []
	return ch[k]

static func title(k: String) -> String:
	match k:
		"team": return "# " + str(Story.d().get("team", {}).get("channel", "remote-data"))
		"boss": return Work.boss_name()
	return sam_name()

static func person(key: String) -> Dictionary:
	if key == "you": return {"name": str(Game.s.player.name), "color": Look.c.accent.to_html(false)}
	if key == "sam": return {"name": sam_name(), "color": "8fb3ff"}
	if key == "boss": return {"name": Work.boss_name(), "color": "e0a45c"}
	return Story.d().get("people", {}).get(key, {"name": key.capitalize(), "color": "9aa0b4"})

static func unread_total() -> int:
	var u: Dictionary = c().get("unreadBy", {})
	var n := 0
	for k in u: n += int(u[k])
	return n

static func open(arg = null) -> Win:
	var lv := Game.level()
	if arg is String and arg in CONVS: conv = arg
	if c().blocked and not force:
		_blocked()
		return null
	var ex := os().find("chirp")
	if ex:
		ex.restore()
		os().focus(ex)
		render()
		return ex
	var win := os().open({"app": "chirp", "title": "Chirp", "icon": "chirp", "w": 720, "h": 560})
	var row := Look.hbox(0)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	win.body.add_child(row)
	var sp := Look.panel("Side")
	sp.custom_minimum_size.x = 200
	side = Look.vbox(4)
	sp.add_child(Look.margin(8, side))
	row.add_child(sp)
	var right := Look.vbox(0)
	Look.grow(right)
	row.add_child(right)
	head_name = Look.label("", 15, null, true)
	head_sub = Look.label("", 12, Look.c.dim)
	right.add_child(Look.margin([10, 14, 10, 14], Look.vbox(0, [head_name, head_sub])))
	right.add_child(HSeparator.new())
	log_ = Look.vbox(6)
	sc = Look.scroll(Look.margin(12, log_))
	right.add_child(sc)
	input = Look.field("Message", 300)
	Look.grow(input, false)
	var send := func():
		var t := U.clean(input.text, 300).strip_edges()
		if t == "": return
		input.text = ""
		_send(t)
	input.text_submitted.connect(func(_t): send.call())
	right.add_child(Look.margin(10, Look.hbox(8, [input, Look.button("Send", send, "Primary")])))
	input.call_deferred("grab_focus")
	var r := func(): render()
	Game.chirp_changed.connect(r)
	win.closed.connect(func(): Game.chirp_changed.disconnect(r))
	render()
	if lv >= 3 and Game.ivy_here() and U.chance(0.5): _later(1.5, U.pick(["why did you open chirp?", "who are you looking for?", "sam isn't going to answer. trust me."]), "stare")
	return win

static func _send(t: String) -> void:
	msgs(conv).append({"from": "you", "text": t, "at": U.now()})
	render()
	Game.save_soon()
	var lv := Game.level()
	match conv:
		"sam":
			_answer_later(t)
			Game.sam_interest(5.0)
			Grudge.add(4.0, "msg")
			if lv >= 2:
				Game.grow(0.8)
				Game.bump("love", -2)
				if U.chance(0.6) and Grudge.tier() == 0: _later(2.5, U.pick(Lines.d.JEALOUS), "yandere" if lv >= 3 else "pout")
		"team": _team_answers(t)
		"boss":
			var ch := c()
			var was_asked: bool = ch.get("bossAsk", {}).get("open", false)
			if was_asked: ch.bossAsk.open = false
			_boss_answers(was_asked, t)

static func _later(sec: float, text: String, face: String) -> void:
	await os().wait(sec)
	Voice.say(text, face)

static func _blocked() -> void:
	var r = await os().dialog("Chirp", "You don't have permission to open Chirp.\nAsk your administrator.", ["OK", "Open anyway"], {"icon": "chirp"})
	if r == 1:
		Voice.say(U.pick(["fine. look. there's nothing there.", "you really want to see sam that badly?"]), "stare", {"force": true})
		force = true
		open()
		force = false

static func msg_time(t: int) -> String:
	var tm := U.clock(t)
	if U.date_key(t) == U.date_key(): return tm
	if U.date_key(t + U.DAY) == U.date_key(): return "yesterday " + tm
	return "%s %s" % [U.date_text(t), tm]

static func render() -> void:
	if not is_instance_valid(log_): return
	var ch := c()
	if not ch.has("unreadBy"): ch.unreadBy = {}
	if conv == "sam" and int(ch.unreadBy.get("sam", 0)) > 0: Game.sam_interest(1.0)   # reading what Sam wrote
	ch.unreadBy[conv] = 0
	Look.clear(side)
	side.add_child(Look.label("Chirp", 18, null, true))
	for k in CONVS:
		var u := int(ch.unreadBy.get(k, 0))
		var b := Look.button(title(k) + ("  (%d)" % u if u > 0 else ""), func():
			conv = k
			render(), "FlatOn" if k == conv else "Flat")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side.add_child(b)
	head_name.text = title(conv)
	head_sub.text = _sub(conv)
	input.placeholder_text = "Message " + title(conv)
	Look.clear(log_)
	var group := conv == "team"
	for m in msgs(conv).slice(-80):
		if m.get("deleted"):
			var d := Look.label("message deleted", 12, Color("#d0326a"))
			d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			log_.add_child(d)
			continue
		var mine: bool = m.from == "you"
		var bub := PanelContainer.new()
		var col: Color = Look.c.accent if mine else Look.c.panel2
		if m.get("forged"): col = Color("#7a1f45")
		bub.add_theme_stylebox_override("panel", Look.box(col, 14, 10))
		var v := Look.vbox(2)
		if group and not mine:
			var p := person(str(m.from))
			v.add_child(Look.label(str(p.name), 12, Color(str(p.color)), true))
		var txt := Look.fit(str(m.text), 300, 14, Color.WHITE if mine or m.get("forged") else null)
		v.add_child(txt)
		v.add_child(Look.label(msg_time(int(m.at)), 10, Color(1, 1, 1, 0.7) if mine or m.get("forged") else Look.c.dim))
		bub.add_child(v)
		bub.custom_minimum_size.x = 60
		var row := HBoxContainer.new()
		var gap := Control.new()
		gap.custom_minimum_size.x = 90
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if mine:
			row.add_child(gap)
			row.add_child(bub)
		else:
			row.add_child(bub)
			row.add_child(gap)
		bub.size_flags_horizontal = Control.SIZE_SHRINK_END if mine else Control.SIZE_SHRINK_BEGIN
		bub.size_flags_stretch_ratio = 3
		log_.add_child(row)
	if msgs(conv).is_empty(): log_.add_child(Look.label("No messages yet.", 13, Look.c.dim))
	ch.unread = unread_total()
	os().refresh_tray()
	_scroll_end()

static func _scroll_end() -> void:
	if not is_instance_valid(sc): return
	await sc.get_tree().process_frame
	if is_instance_valid(sc): sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)

# ---------------------------------------------------------------- answers
static var typing := {}   # conversation -> who is typing in it

static func _fast() -> bool: return OS.get_environment("IVY_FAST_NOTE") != ""

## the "Sam is typing..." line under a conversation's name
static func _set_typing(k: String, who: String) -> void:
	if who == "": typing.erase(k)
	else: typing[k] = who
	if is_instance_valid(head_sub) and conv == k: head_sub.text = _sub(k)

static func _sub(k: String) -> String:
	if typing.has(k): return "%s is typing..." % str(person(str(typing[k])).name).split(" ")[0]
	match k:
		"team": return "%d members · %s" % [Story.d().get("people", {}).size() + 2, Work.company()]
		"boss": return str(Work.d().boss.get("title", ""))
	return "online. always." if sam_name() == "ivy" else ("last seen a long time ago" if int(c().stage) >= 3 else "online")

static func _answer_later(t: String) -> void:
	await os().wait(U.rand(1.5, 4) if not _fast() else 0.3)
	sam_answers(t)

static func sam_answers(t: String) -> void:
	var ch := c()
	if int(ch.stage) >= 4: ch.msgs.append({"from": "sam", "text": U.pick(Lines.d.IVY_AS_SAM), "at": U.now(), "forged": true})
	elif Game.level() >= 4: ch.msgs.append({"from": "sam", "text": "...", "at": U.now(), "deleted": true})
	else:
		var said := ""
		_set_typing("sam", "sam")
		if Guard.at_risk(t):
			said = U.pick(Lines.d.get("SAM_WORRIED", ["hey. are you ok? call me. i mean it."]))
			os().dialog("A note from the game", Guard.CARE, ["OK"], {"icon": "chirp"})
		elif Mind.on: said = await _ai_reply("sam", "sam", t)
		if said == "":
			await os().wait(U.rand(1.5, 3.5) if not _fast() else 0.2)
			said = _sam_written(t)
		_set_typing("sam", "")
		ch.msgs.append({"from": "sam", "text": said, "at": U.now()})
		if OS.get_environment("IVY_TEST") != "": print("CHIRP sam: ", said)
	arrive("sam")

## no AI: a written reply that fits what was said if one does, else any of the pool
static func _written(topics, t: String, pool: Array) -> String:
	if topics is Dictionary:
		for k in topics:
			if k.begins_with("_"): continue
			if RegEx.create_from_string("(?i)" + k).search(t) != null: return str(U.pick(topics[k]))
	return str(U.pick(pool))

static func _sam_written(t: String) -> String:
	var st := int(c().stage)
	var later = Lines.d.get("SAM_LATER", {})
	var mood: Array = later.get(str(mini(st, 3)), []) if later is Dictionary else []
	if st >= 2 and not mood.is_empty(): return str(U.pick(mood))   # past joking about lunch
	return _written(Lines.d.get("SAM_TOPICS", {}), t, mood if not mood.is_empty() else Lines.d.SAM_REPLIES)

static func _team_written(t: String) -> String:
	var team: Dictionary = Story.d().get("team", {})
	if RegEx.create_from_string("(?i)\\bivy\\b").search(t):
		var ir = team.get("ivyReplies", {})
		if ir is Dictionary and ir.has(str(min(Game.level(), 3))): return str(U.pick(ir[str(min(Game.level(), 3))]))
	return _written(team.get("topics", {}), t, team.get("replies", ["👍"]))

static func _team_answers(t: String) -> void:
	var people: Dictionary = Story.d().get("people", {})
	if people.is_empty(): return
	var who: String = U.pick(people.keys())
	var named := false
	for k in people:   # someone named always answers
		if RegEx.create_from_string("(?i)\\b" + str(people[k].name).split(" ")[0] + "\\b").search(t):
			who = k
			named = true
	if not named and not U.chance(0.85): return
	await _team_say(who, t, U.rand(3, 8))
	# now and then someone else joins in
	if not named and U.chance(0.3) and people.size() > 1:
		var other: String = U.pick(people.keys().filter(func(x): return x != who))
		await _team_say(other, t, U.rand(4, 10))

static func _team_say(who: String, t: String, wait: float) -> void:
	await os().wait(wait if not _fast() else 0.5)
	_set_typing("team", who)
	var said := ""
	if Mind.on: said = await _ai_reply("team", who, t)
	if said == "":
		await os().wait(U.rand(1, 3) if not _fast() else 0.2)
		said = _team_written(t)
	_set_typing("team", "")
	post("team", who, said)

static func _boss_answers(was_asked := false, t := "") -> void:
	await os().wait(U.rand(6, 14) if not _fast() else 0.5)
	_set_typing("boss", "boss")
	var said := ""
	if Mind.on: said = await _ai_reply("boss", "boss", t, was_asked)
	if said == "":
		await os().wait(U.rand(2, 4) if not _fast() else 0.2)
		said = str(U.pick(Story.d().get("bossReplies" if was_asked else "bossDeflect", ["Thank you, {name}. Noted."])))
	_set_typing("boss", "")
	post("boss", "boss", said)

## where the day is, so replies can fit it
static func _now_text(me: String) -> String:
	var s := Game.s
	var wk: Dictionary = s.work
	var t := "It's day %d of %s's job, %s (%s)." % [int(s.day), me, U.clock(), U.day_part()]
	if wk.get("on") and wk.get("shift") is Dictionary:
		var sh: Dictionary = wk.shift
		t += " %s is on shift: %d of %d tickets done today." % [me, int(sh.i), (sh.tasks as Array).size()]
	else: t += " %s isn't on shift right now." % me
	return t

## how someone writes (story.json: people, chatVoices)
static func _voice(who: String) -> Dictionary:
	if who == "sam" or who == "boss": return Story.d().get("chatVoices", {}).get(who, {})
	return Story.d().get("people", {}).get(who, {})

## replies through the local AI when there is one ("" otherwise: the caller writes one)
static func _ai_reply(k: String, who: String, last := "", was_asked := false) -> String:
	var lv := Game.level()
	var me: String = Game.s.player.name
	var p := person(who)
	var nm := str(p.name)
	var hist := "\n".join(msgs(k).slice(-12).filter(func(m): return not m.get("deleted")).map(func(m): return "%s: %s" % [str(person(str(m.from)).name) if m.from != "you" else me, str(m.text)]))
	var v := _voice(who)
	var fill := Mind.ctx()
	var about := U.fill(str(v.get("about", v.get("_note", "friendly"))), fill)
	var style := U.fill(str(v.get("style", "casual, lowercase is fine")), fill)
	var some: Array = (v.get("examples", []) as Array).duplicate()
	some.shuffle()
	var ex := "\n".join(some.slice(0, 3).map(func(x): return "- " + U.fill(str(x), fill)))   # a few each time, so nothing gets parroted
	var ivy_seen: String = ["Their own Ivy is fine and they like it.", "Their own Ivy is ordinary; if %s says theirs does odd things, they guess it's an update or a setting." % me, "Their own Ivy only does reminders and small talk. If %s says theirs does odd things, they find that strange and say so." % me, "Their own Ivy is a plain, boring app. If %s says theirs is acting strangely, they're uneasy and suggest telling IT." % me][clampi(lv - 1, 0, 3)]
	var sys := ""
	if who == "sam":
		var mood := str(v.get("stages", {}).get(str(clampi(int(c().stage), 0, 3)), ""))
		sys = "You are Sam, texting %s on Chirp while %s works from home at %s. %s %s\nHow you text: %s." % [me, me, Work.company(), about, U.fill(mood, fill), style]
	elif who == "boss":
		sys = "You are %s. %s\nHow you write: %s." % [nm, about, style]
		if was_asked: sys += " %s has just answered a question you asked them: acknowledge it in one formal sentence, then move on." % me
		elif lv >= 2: sys += " If %s says their Ivy is acting strangely, treat it as a support matter for Ivy Assist itself." % me
	else:
		sys = "You are %s, %s's coworker at %s, working remotely, chatting in the #%s team channel. %s %s\nHow you write: %s." % [nm, me, Work.company(), str(Story.d().get("team", {}).get("channel", "remote-data")), about, ivy_seen, style]
	if ex != "": sys += "\nThings you might write (match the feel, don't copy them):\n" + ex
	sys += "\nBackground (never state it, never mention the day or the time): " + _now_text(me)
	sys += "\nRules: reply to what %s just said, as yourself, in ONE short message (1-2 sentences, no name prefix, no quotes). You're a person, not a support bot. Only use details from the chat; never invent facts about %s's life. Sam is %s's partner and has no stated gender: say Sam or they, never he or she, never boyfriend or girlfriend. Never anything sexual. You can't see or hear anyone, only read messages. Never say you are an AI." % [me, me, me]
	var names: Array = [me, Work.boss_name(), "Sam"]
	for k2 in Story.d().get("people", {}): names.append(str(person(k2).name))
	var recent: Array = msgs(k).filter(func(m): return m.from == who).slice(-8).map(func(m): return m.text)
	var ask := "The chat so far:\n%s\n\n" % hist
	if last != "": ask += "%s just wrote: \"%s\"\n" % [me, last]
	ask += "Write %s's reply." % nm
	var given := hist + "\n" + _now_text(me)
	for attempt in 2:
		var r := await Mind.chat([{"role": "user", "content": ask if attempt == 0 else ask + " Use your own words, not the example lines."}], {"system": sys, "max": 70, "temperature": 0.9 if attempt == 0 else 1.0})
		if r == "": break
		var g := Guard.boss(r, nm, names, given, recent) if who == "boss" else Guard.coworker(r, nm, names, given, recent)
		if g != "" and _copies(g, v.get("examples", []), fill):   # an example line more or less as it is: its own words, please
			if OS.get_environment("IVY_TEST") != "": print("AICHAT ", who, ": (copied an example) ", g)
			g = ""
		if g != "" and who == "boss" and not was_asked and not g.to_lower().contains("ivy"): g = ""   # Marion always sends you to Ivy
		if OS.get_environment("IVY_TEST") != "": print("AICHAT ", who, ": ", g if g != "" else "(refused) " + r.left(120))
		if g != "": return g
	return ""

## the reply is mostly one of the example lines
static func _copies(t: String, examples: Array, fill: Dictionary) -> bool:
	var n := Guard._norm(t)
	for x in examples:
		var m := Guard._norm(U.fill(str(x), fill))
		if m.length() > 8 and n.contains(m) and m.length() >= 0.7 * n.length(): return true
	return false

## someone writes in a conversation
static func post(k: String, from: String, text: String) -> void:
	var t := U.fill(text, Mind.ctx())
	if from == "boss": t = t.left(1).to_upper() + t.substr(1)   # always properly written
	msgs(k).append({"from": from, "text": t, "at": U.now()})
	if OS.get_environment("IVY_TEST") != "": print("CHIRP ", from, ": ", t)
	arrive(k)

static func arrive(k := "sam") -> void:
	var ch := c()
	if not ch.has("unreadBy"): ch.unreadBy = {}
	var w := os().find("chirp")
	if not w or w.minimised or conv != k:
		ch.unreadBy[k] = int(ch.unreadBy.get(k, 0)) + 1
		var m: Dictionary = msgs(k).back()
		var who: String = title(k) if k != "team" else "%s in %s" % [person(str(m.from)).name, title(k)]
		if not m.get("deleted"): os().toast(who, str(m.text), "chirp", func(): open(k))
	ch.unread = unread_total()
	os().refresh_tray()
	Game.chirp_changed.emit()
	Game.save_soon()

## The boss asks for a reply during some shifts, follows it up once, and mentions it the next
## morning if you never answered. None of it changes anything: it's only the pressure of the job.
static func boss_tick() -> void:
	var s := Game.s
	var ch := c()
	var d := Story.d()
	var now := U.now()
	var ask: Dictionary = ch.get("bossAsk", {})
	if ask.get("open", false):
		if int(ask.day) != int(s.day):
			ask.open = false
			if not ask.get("followed", false) or U.chance(0.7):
				post("boss", "boss", str(U.pick(d.get("bossUnanswered", ["I did not receive a reply to my message yesterday."]))))
		elif not ask.get("followed", false) and now - int(ask.at) > int(ask.wait):
			ask.followed = true
			post("boss", "boss", str(U.pick(d.get("bossFollowUps", ["Following up on my message above. Please reply when you are able."]))))
		return
	var wk: Dictionary = s.work
	if not wk.on or not (wk.shift is Dictionary) or int(ch.get("bossAskDay", 0)) == int(s.day) or int(s.day) < 2: return
	if now - int(wk.shift.get("started", now)) < 90 * 1000 and OS.get_environment("IVY_BOSSASK") == "": return
	ch.bossAskDay = int(s.day)
	if not U.chance(0.6) and OS.get_environment("IVY_BOSSASK") == "": return
	var pool: Array = d.get("bossAsks", [])
	if pool.is_empty(): return
	ch.bossAsk = {"open": true, "day": int(s.day), "at": now, "followed": false,
		"wait": int(U.rand(5, 9) * U.MIN) if OS.get_environment("IVY_BOSSASK") == "" else int(OS.get_environment("IVY_BOSSASK")) * 1000}
	post("boss", "boss", str(U.pick(pool)))

## Sam writes on a schedule while you play; once the haunting has grown, something gets in the way
static func tick() -> void:
	var s := Game.s
	var ch := c()
	boss_tick()
	var lv := Game.level()
	ch.stage = max(int(ch.stage), clampi(lv - 1, 0, 3) + (1 if lv >= 4 and float(s.presence) >= 95 else 0))
	if lv >= 3 and not ch.blocked and not s.flags.get("chirpBlockedOnce"):
		ch.blocked = true
		s.flags.chirpBlockedOnce = 1
		os().toast("Haven OS", "Chirp's permissions were changed.", "sys")
	if U.now() < int(ch.next): return
	ch.next = U.now() + int(U.rand(14, 30) * U.MIN)
	if int(ch.stage) >= 4:
		ch.msgs.append({"from": "sam", "text": U.pick(Lines.d.IVY_AS_SAM), "at": U.now(), "forged": true})
		arrive("sam")
		return
	var pool: Array = Lines.d.SAM[min(int(ch.stage), 3)]
	ch.msgs.append({"from": "sam", "text": U.pick(pool), "at": U.now()})
	arrive("sam")
	if lv >= 3 and U.chance(0.55):
		await os().wait(U.rand(3, 7))
		var last: Dictionary = ch.msgs.back()
		var removed := U.chance(0.5)
		if removed: last.deleted = true
		else: ch.msgs.append({"from": "you", "text": U.pick(Lines.d.IVY_AS_YOU), "at": U.now(), "forged": true})
		Game.chirp_changed.emit()
		Game.save_soon()
		os().toast("Chirp", "a message was removed." if removed else "Message sent.", "chirp", Callable(), true)
		if os().find("ivy"): Voice.say(U.pick(["i answered sam for you. you're welcome.", "sam won't bother you for a while.", "don't worry about chirp. i'm handling it."]), "yandere")
