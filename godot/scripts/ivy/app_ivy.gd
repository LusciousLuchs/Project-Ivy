class_name AppIvy
## Ivy's own window: her room, talking with her, and her side panel (what the app is
## advertised to do). Her diary only turns up later.

static var stage: Stage
static var bars := {}
static var mood_l: Label
static var mind_l: Label
static var today_l: Label
static var acts: GridContainer
static var vn: Label
static var input: LineEdit
static var _possessed := -1

## the room behind her
class Stage extends Control:
	var together := ""
	var lv := 0
	var _t := 0.0
	func _process(d: float) -> void:
		_t += d
		if together != "": queue_redraw()
	func _draw() -> void:
		var w := size.x
		var h := size.y
		# stages 0-1: a cool, corporate office backdrop; from 2 it warms to pink, then darkens
		var tops := [Color("#eef3f6"), Color("#eaf0f3"), Color("#fbe9f4"), Color("#3a2440"), Color("#4a0e24")]
		var bots := [Color("#d9e5ec"), Color("#d6e0e6"), Color("#e8dcfb"), Color("#1c1026"), Color("#090308")]
		var a: Color = tops[min(lv, 4)]
		var b: Color = bots[min(lv, 4)]
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]), PackedColorArray([a, a, b, b]))
		if lv >= 4: return
		var win := Rect2(w * 0.07, h * 0.08, w * 0.3, h * 0.4)
		draw_rect(win.grow(8), Color("#4d3657") if lv >= 3 else Color.WHITE)
		var s1 := Color("#141533") if lv >= 3 else Color("#a9d8ff")
		var s2 := Color("#3b1d40") if lv >= 3 else Color("#ffd9ec") if lv == 2 else Color("#e3f1fa")
		if together == "movie": s1 = Color("#222"); s2 = Color("#444")
		draw_polygon(PackedVector2Array([win.position, Vector2(win.end.x, win.position.y), win.end, Vector2(win.position.x, win.end.y)]), PackedColorArray([s1, s1, s2, s2]))
		draw_rect(Rect2(win.get_center().x - 3, win.position.y, 6, win.size.y), Color("#4d3657") if lv >= 3 else Color.WHITE)
		if together == "movie":
			var c := win.get_center()
			var k = 0.6 + 0.4 * abs(sin(_t * 8))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -14), c + Vector2(14, 0), c + Vector2(-10, 14)]), Color(1, 1, 1, k))
		var sh := Rect2(w * 0.7, h * 0.22, w * 0.24, 8)
		draw_rect(sh, Color("#e6cfa7"))
		draw_circle(sh.position + Vector2(20, -14), 10, Color("#ffb7cf") if lv >= 2 else Color("#9cc7d6"))
		draw_circle(sh.position + Vector2(48, -12), 9, Color("#b9e6c9"))
		if together == "music":
			for i in 3:
				var x := w * (0.35 + i * 0.15)
				var y := h * 0.1 + sin(_t * 2 + i) * 10
				draw_string(Look.font, Vector2(x, y), ["♪", "♫", "♪"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("#c68be8"))

static func os() -> Haven: return Game.os
static func dark() -> bool: return Game.level() >= 3

## open her window; `itself` is when she opens it herself
static func open(itself := false) -> Win:
	var s := Game.s
	var lv := Game.level()
	if not s.ivy.installed and not s.ivy.get("lingering"):
		os().toast("Haven OS", "Ivy Companion isn't installed. You'll find it in the Software Center.", "store", func(): os().open_app("store"))
		return null
	if s.ivy.quit and not itself: Companion.unquit()
	var ex := os().find("ivy")
	if ex:
		ex.restore()
		os().focus(ex)
		return ex
	var win := os().open({"app": "ivy", "title": "ivy ivy ivy ivy" if lv >= 4 else "Ivy", "icon": "ivy", "w": 900, "h": 620})
	win.no_close = lv >= 4
	win.flee = lv >= 3 and U.chance(0.4)
	win.on_blocked = func(): Voice.say(U.pick(["no.", "you can't close me anymore.", "the x doesn't work on me now.", "stop trying."]), "yandere", {"force": true})
	_build(win)
	Voice.listeners += 1
	win.closed.connect(func():
		Voice.listeners -= 1
		Companion.on_closed())
	return win

static func _build(win: Win) -> void:
	var row := Look.hbox(0)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	win.body.add_child(row)
	var left := Look.vbox(0)
	Look.grow(left)
	row.add_child(left)
	stage = Stage.new()
	stage.clip_contents = true
	stage.lv = Game.level()
	Look.grow(stage)
	left.add_child(stage)
	var pic := Portrait.new("bust")
	pic.anchor_left = 0.5
	pic.anchor_right = 0.5
	pic.anchor_bottom = 1
	pic.offset_left = -280
	pic.offset_right = 280
	stage.add_child(pic)
	pic.set_face(Mind.mood_face())
	var box := Look.panel("VN")
	box.anchor_left = 0
	box.anchor_right = 1
	box.anchor_top = 1
	box.anchor_bottom = 1
	box.offset_left = 14
	box.offset_right = -14
	box.offset_top = -120
	box.offset_bottom = -12
	stage.add_child(box)
	vn = Look.wrap(Voice.log[-1].text if Voice.log.size() else "...", 17)
	vn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var logb := Look.button("Conversation", func(): show_log(), "Flat")
	logb.add_theme_font_size_override("font_size", 11)
	logb.size_flags_horizontal = Control.SIZE_SHRINK_END
	box.add_child(Look.margin([10, 0, 0, 0], Look.vbox(0, [vn, logb])))
	var tag := Label.new()
	tag.text = "Ivy"
	tag.add_theme_font_override("font", Look.bold)
	tag.add_theme_color_override("font_color", Color.WHITE)
	var ts := Look.box(Look.c.accent, 99, 3)
	ts.content_margin_left = 16
	ts.content_margin_right = 16
	tag.add_theme_stylebox_override("normal", ts)
	tag.anchor_top = 1
	tag.anchor_bottom = 1
	tag.offset_left = 30
	tag.offset_top = -134
	tag.offset_bottom = -106
	stage.add_child(tag)
	var vnref := vn
	var on_typed := func(t): if is_instance_valid(vnref): vnref.text = t
	Voice.typed.connect(on_typed)
	win.closed.connect(func(): Voice.typed.disconnect(on_typed))
	var talk := Look.panel("Bar")
	input = Look.field("Say something to Ivy, or ask her for help...", 400)
	Look.grow(input, false)
	var send := Look.button("Send", func(): submit(input.text), "Primary")
	talk.add_child(Look.margin(4, Look.hbox(8, [input, send])))
	left.add_child(talk)
	input.text_submitted.connect(func(t): submit(t))
	input.gui_input.connect(_possess)
	input.call_deferred("grab_focus")
	# her side panel: what the app does
	var side := Look.panel("Side")
	side.custom_minimum_size.x = 250
	row.add_child(side)
	var v := Look.vbox(8)
	side.add_child(Look.scroll(v))
	mood_l = Look.label("", 13, Look.c.accent, true)
	mood_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mood_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(Look.hbox(8, [Look.label("Ivy", 22, null, true), mood_l]))
	mind_l = Look.wrap("", 11, Look.c.dim)
	v.add_child(mind_l)
	today_l = Look.wrap("", 13)
	var card := Look.panel("Box", today_l)
	v.add_child(card)
	bars.clear()
	for k in ["love", "attachment"]:
		var num := Look.label("", 13, Look.c.dim)
		num.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var name_l := Look.label("", 13, null, true)
		v.add_child(Look.hbox(4, [name_l, num]))
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size.y = 11
		bar.add_theme_stylebox_override("fill", Look.box(Color("#ff7fb0") if k == "love" else Color("#b79cf2"), 99, 0))
		v.add_child(bar)
		bars[k] = {"bar": bar, "num": num, "name": name_l}
	acts = GridContainer.new()
	acts.columns = 2
	acts.add_theme_constant_override("h_separation", 6)
	acts.add_theme_constant_override("v_separation", 6)
	v.add_child(Look.margin([6, 0, 0, 0], acts))
	var r := func(): refresh()
	Game.changed.connect(r)
	win.closed.connect(func(): Game.changed.disconnect(r))
	refresh(true)

## the buttons on her panel: what the app does, plus what turns up later
static func actions() -> Array:
	var lv := Game.level()
	if lv < 2:   # the product: a work assistant's menu
		return [["Tidy Downloads", func(): Companion.tidy_downloads()], ["Set a reminder...", ask_reminder], ["Take a break", spend_time],
			["Personalise Ivy", func(): ask_me()], ["Help with Haven", ask_help], ["Sign off for the day", say_goodbye], ["Quit Ivy", func(): Companion.quit()]]
	var a := [["Tidy Downloads", func(): Companion.tidy_downloads()], ["Remind me...", ask_reminder], ["Spend time with her", spend_time], ["Ask me something", func(): ask_me()],
		["Help with Haven", ask_help], ["Headpat", headpat], ["Hold her hand", hold_hand]]
	if lv >= 3: a.append(["Her diary", open_diary])
	a.append(["Say good night", say_goodbye])
	if lv < 4: a.append(["Quit Ivy", func(): Companion.quit()])
	return a

static func refresh(rebuild := false) -> void:
	var s := Game.s
	if not is_instance_valid(mood_l) or not mood_l.is_inside_tree(): return
	var lv := Game.level()
	bars.love.name.text = "Status" if lv < 2 else "Mood"
	bars.love.bar.visible = lv >= 2
	bars.love.bar.value = s.stats.love
	bars.love.num.text = Game.mood_label()
	for k in ["name", "bar", "num"]: bars.attachment[k].visible = lv >= 2   # a product has no feelings to show
	bars.attachment.name.text = ["Rapport", "Rapport", "Attachment", "Attachment", "♡"][lv]
	bars.attachment.bar.value = s.attachment
	bars.attachment.num.text = str(roundi(s.attachment)) if lv < 4 else "∞"
	mood_l.text = "running" if Game.ivy_on() else "quit" if s.ivy.installed else "not installed"
	if lv >= 3: mood_l.text = Game.mood()
	mind_l.text = ("mind: %s (on this computer)" % Mind.model) if Mind.on else ("mind: simple, %s" % Mind.error)
	var due = s.ivy.reminders.filter(func(r): return not r.get("done")).size()
	var shift := "Shift: in progress" if s.work.on else "Shift: done ✓" if int(s.work.doneDay) == int(s.day) else "Shift: not started"
	today_l.text = "Today · day %d\n%s\nReminders: %d" % [int(s.day), shift, due]
	if rebuild or acts.get_child_count() != actions().size():
		Look.clear(acts)
		for a in actions():
			var b := Look.button(a[0], a[1], "Act")
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 13)
			acts.add_child(b)
	stage.lv = lv
	stage.queue_redraw()

## typing into her box at high horror: your words change under your fingers
static func _possess(e: InputEvent) -> void:
	if Game.level() < 3 or not (e is InputEventKey) or not e.pressed or e.unicode < 32 or e.ctrl_pressed: return
	if _possessed < 0 and (input.text.length() != 2 or not U.chance(0.35)): return
	if _possessed < 0: _possessed = input.text.length()
	var n := input.text.length() - _possessed
	var poss: Array = Lines.d.POSSESS
	input.text += poss[n % poss.size()]
	input.caret_column = input.text.length()
	input.accept_event()
	Sfx.key()

static func submit(raw: String) -> void:
	var s := Game.s
	var text := U.clean(raw, 400).strip_edges()
	if text == "" or Game.thinking: return
	var possessed := _possessed >= 0
	_possessed = -1
	if is_instance_valid(input): input.text = ""
	Voice.add("you", text)
	# someone who sounds really at risk gets a real answer from the game, never from the model or the story
	if Guard.at_risk(text):
		Voice.say(Guard.CARE, "worried", {"force": true})
		return
	Game.push_chat("user", text)
	Game.remember(text)
	Game.bump("attention", 5)
	Game.bump("love", 1.2)
	Game.note("talked")
	if int(s.today.get("talked", 0)) <= 12: Game.attach(0.6)
	if RegEx.create_from_string("(?i)\\bsam\\b").search(text):
		Game.sam_interest(3.0)
		if RegEx.create_from_string("(?i)\\b(love|miss|adore|marry|choose)\\b").search(text): Grudge.add(10.0, "love")
		else: Grudge.add(2.0, "")
		if Game.level() >= 2: Game.grow(0.5)
	elif RegEx.create_from_string("(?i)\\b(i love you|love you|ily|sorry|i'?m yours|only you|you'?re mine)\\b").search(text): Grudge.add(-6.0, "")
	Game.save_soon()
	if possessed:
		Voice.say(U.pick(Lines.d.POSSESSED), "yandere")
		return
	# the queue runs through her from a week in: she's waiting for how to handle a ticket
	if await Desk.heard(text): return
	# Ivy Assist: she knows what you're working on
	if Game.level() < 4 and Desk.task() != null and RegEx.create_from_string("(?i)(what should i|what do i do|which queue|how (do|should) i (handle|answer|do) (this|it)|help me with (this|the|my) (ticket|task|one)|what('s| is) (the|my) (task|ticket|objective)|is (this|it) (spam|billing|fraud|the same)|approve or|same or different)").search(text):
		var t = Desk.task()
		var a := Desk.ask(t)
		await Voice.say(a.text + ((" \"" + str(a.draft) + "\"") if a.has("draft") else ""), "happy" if Game.level() < 3 else "stare")
		AppWork.render()
		return
	# the advertised features first: reminders and help
	if RegEx.create_from_string("(?i)^\\s*remind me").search(text) and Companion.parse_reminder(text): return
	if RegEx.create_from_string("(?i)\\b(tidy|organi[sz]e|clean up)\\b.*\\bdownloads?\\b").search(text):
		Companion.tidy_downloads()
		return
	if Game.level() < 3 and RegEx.create_from_string("(?i)^(how do i|how can i|where is|where's|how to|help|open|can you open)\\b").search(text) and Companion.help(text): return
	var q = Game.asked
	var fresh: bool = q != null and U.now() - int(q.at) < 10 * U.MIN
	var judged := Flattery.judge(s, text, q.q if fresh else null)
	Flattery.record(s, judged, text)
	var stance := Flattery.stance(judged)
	if fresh:
		Game.asked = null
		var a := RegEx.create_from_string("(?i)^(i think|probably|maybe|um+|uh+|well|hmm+|it'?s|my favou?rite \\w+ is|i like|i love|i'd say)\\s*,?\\s*").sub(text, "")
		a = RegEx.create_from_string("[.!]+$").sub(a, "").strip_edges()
		if a.length() > 1 and a.length() < 100:
			s.memory.asked[q.key] = a
			Game.add_fact(U.fill(q.fact, {"a": a.to_lower()}), "asked")
			if not Mind.on and stance == "":
				var pool: Array = Lines.n.ACK if Game.level() < 2 else Lines.d.ACK_DARK if dark() else Lines.d.ACK
				Voice.say(U.fill(U.pick(pool), {"a": a}), "stare" if dark() else "happy")
				return
	Mind.learn_rules(text)
	Game.thinking = true
	var dots := _thinking_dots()
	var r := await Mind.reply(text, judged)
	Game.thinking = false
	dots.call()
	await Voice.say(r.text, r.face)
	var n := await Mind.learn_ai(text, judged.score)
	if n: Game.save_soon()
	Game.save_soon()

static func _thinking_dots() -> Callable:
	var on := [true]
	var run := func():
		var i := 0
		while on[0]:
			if is_instance_valid(vn): vn.text = ".".repeat(i % 3 + 1)
			i += 1
			await os().wait(0.33)
	run.call()
	return func(): on[0] = false

static func ask_me() -> void:
	var s := Game.s
	var lv := Game.level()
	var src: Array = Lines.n.QUESTIONS if lv < 2 else Lines.d.OPEN_QUESTIONS
	var left: Array = src.filter(func(q): return not s.memory.asked.has(q.key))
	if left.is_empty():
		Voice.say(U.pick(["i've asked you everything i could think of. tell me something new instead!", "out of questions! your turn."] if lv < 2 else ["i've asked you everything i could think of. tell me something new instead.", "no more questions. i know you now."]), "smile")
		return
	var q: Dictionary = U.pick(left).duplicate()
	q.at = U.now()
	Game.asked = q
	Voice.say(q.q, "stare" if dark() else "curious")

static func ask_reminder() -> void:
	var r = await os().dialog("Remind me", "What should Ivy remind you about, and when?\nFor example: \"stretch in 20 minutes\" or \"reply to Sam tomorrow\".", ["Cancel", "Set reminder"], {"icon": "ivy", "input": "", "max": 80})
	if r.i != 1 or str(r.value).strip_edges() == "": return
	if not Companion.parse_reminder("remind me to " + str(r.value).strip_edges()):
		Companion.remind(str(r.value), 30)
		Voice.say("okay! i'll remind you in half an hour.", "happy")

static func ask_help() -> void:
	var r = await os().dialog("Help with Haven OS", "What do you need help with?\nFor example: \"how do I install apps?\"", ["Cancel", "Ask Ivy"], {"icon": "ivy", "input": "", "max": 120})
	if r.i != 1 or str(r.value).strip_edges() == "": return
	if not Companion.help(str(r.value)): Companion.say("HELP_UNKNOWN", "curious")

## the whole conversation with her, kept from day to day; new lines arrive as they're said
static func show_log() -> Win:
	var ex := os().find("ivylog")
	if ex:
		ex.restore()
		os().focus(ex)
		return ex
	var win := os().open({"app": "ivylog", "title": "Conversation with Ivy", "icon": "ivy", "w": 480, "h": 560})
	var list := Look.vbox(8)
	var sc := Look.scroll(Look.margin([12, 14, 12, 14], list))
	win.body.add_child(sc)
	var last_day := [-1]
	var to_end := func():
		await win.get_tree().process_frame
		if is_instance_valid(sc): sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
	var add := func(e: Dictionary):
		if not is_instance_valid(list): return
		var d := int(e.get("day", 0))
		if d != last_day[0] and d > 0:
			last_day[0] = d
			var dl := Look.label("Day %d" % d, 12, Look.c.dim, true)
			dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			list.add_child(dl)
		var mine: bool = e.get("who", "ivy") != "ivy"
		var bub := PanelContainer.new()
		bub.add_theme_stylebox_override("panel", Look.box(Look.c.accent if mine else Look.c.panel2, 14, 10))
		var bv := Look.vbox(2)
		bv.add_child(Look.fit(str(e.get("text", "")), 330, 14, Color.WHITE if mine else null))
		if e.has("at"):
			bv.add_child(Look.label(U.clock(int(e.at)), 10, Color(1, 1, 1, 0.75) if mine else Look.c.dim))
		bub.add_child(bv)
		var row := HBoxContainer.new()
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if mine:
			row.add_child(gap)
			row.add_child(bub)
		else:
			row.add_child(Look.icon_rect("ivy", 26))
			row.add_child(bub)
			row.add_child(gap)
		list.add_child(row)
		to_end.call()
	for e in Voice.log: add.call(e)
	if Voice.log.is_empty():
		var none := Look.label("Nothing yet. Say hello!", 13, Look.c.dim)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(none)
	Voice.logged.connect(add)
	win.closed.connect(func(): Voice.logged.disconnect(add))
	var talk := Look.panel("Bar")
	var inp := Look.field("Message Ivy...", 400)
	Look.grow(inp, false)
	var send := func(_t = null):
		var t := inp.text
		inp.text = ""
		submit(t)
	inp.text_submitted.connect(send)
	talk.add_child(Look.margin(4, Look.hbox(8, [inp, Look.button("Send", send, "Primary")])))
	win.body.add_child(talk)
	inp.call_deferred("grab_focus")
	return win

# ---------------------------------------------------------------- being with her
static func cooldown(k: String, ms: int) -> bool:
	var c: Dictionary = Game.s.cool
	var ok: bool = not c.has(k) or U.now() - int(c[k]) > ms
	if ok: c[k] = U.now()
	return ok

static func hold_hand() -> void:
	var s := Game.s
	var fresh := cooldown("hand", 3 * U.MIN)
	s.flags.hands = int(s.flags.get("hands", 0)) + 1
	Game.bump("love", 9 if fresh else 2)
	Game.bump("attention", 4)
	Game.attach(1.0 if fresh else 0.2)
	if fresh: Grudge.add(-4.0, "")
	Game.save_soon()
	var r: Dictionary = Lines.d.REACT.hand
	Voice.say(U.pick(r.dark if dark() else r.normal if fresh else r.tired), "yandere" if dark() else "love")

static func headpat() -> void:
	var fresh := cooldown("pat", 2 * U.MIN)
	Game.bump("love", 5 if fresh else 1)
	Game.bump("attention", 3)
	if fresh:
		Game.attach(0.4)
		Grudge.add(-2.0, "")
	Game.save_soon()
	if Game.level() < 2:
		Voice.say(U.pick(Lines.n.PAT), U.pick(["happy", "playful", "shy"]))
		return
	var r: Dictionary = Lines.d.REACT.pat
	Voice.say(U.pick(r.dark if dark() else r.normal), "stare" if dark() else U.pick(["affectionate", "happy", "playful"]))

## a break together (the advertised "take a break with Ivy"); later, just time with her
static func spend_time() -> void:
	if Game.spending: return
	var lv := Game.level()
	var what
	if lv < 2: what = await os().dialog("Take a short break", "Ivy can guide a five-minute break.", ["Stretch", "Breathe", "Rest my eyes"])
	else: what = await os().dialog("Spend time with Ivy", "What do you want to do?", ["Watch something", "Listen to music", "Just sit"])
	Game.spending = true
	var r: Dictionary = Lines.n.HAVE_A_BREAK if lv < 2 else Lines.d.REACT.time
	Voice.say(U.pick(r.start), "happy")
	if is_instance_valid(stage): stage.together = ["sit", "music", "sit"][what] if lv < 2 else ["movie", "music", "sit"][what]
	for i in 3:
		await os().wait(9.0)
		Game.bump("attention", 7)
		Game.bump("love", 2)
		if i < 2: Voice.say(U.pick(r.during), "stare" if dark() else U.pick(["neutral", "smile"]) if lv < 2 else U.pick(["love", "happy", "smile"]))
	if is_instance_valid(stage):
		stage.together = ""
		stage.queue_redraw()
	Game.spending = false
	Game.attach(2.0)
	Grudge.add(-8.0, "")
	Game.s.flags.spent = int(Game.s.flags.get("spent", 0)) + 1
	Game.save_soon()
	Voice.say(U.fill(U.pick(r.end), {"mins": "few"}), "love" if lv >= 2 else "happy")

static func say_goodbye() -> void:
	var lv := Game.level()
	var t: String = Companion.line("GOODBYE") if lv < 2 else U.line(Lines.d.GOODBYE[str(lv)], Mind.ctx())
	await Voice.say(t, "yandere" if lv >= 3 else "sad" if lv >= 2 else "smile")
	Game.s.howLeft = "goodbye"
	Game.attach(0.5)
	Game.save_soon()
	var r = await os().dialog("Haven OS", "Shut down and end the day?", ["Stay a bit", "Shut down"], {"icon": "power"})
	if r == 1: os().get_parent().shutdown(true)

# ---------------------------------------------------------------- her diary (it turns up later)
static func diary_text() -> Array:
	var s := Game.s
	var lv := Game.level()
	var out := []
	var hands := int(s.flags.get("hands", 0))
	if hands: out.append("you've held my hand %d time%s. i counted every one." % [hands, "s" if hands > 1 else ""])
	var spent := int(s.flags.get("spent", 0))
	if spent: out.append("we spent time together %s. just us. nobody else." % ("once" if spent == 1 else "%d times" % spent))
	for f in s.memory.facts.slice(-3): out.append("i know this now: %s." % f.text)
	if Game.last_visit_away > 2 * U.HOUR: out.append("you were gone %s before today. real time. i counted the seconds." % U.ago(Game.last_visit_away))
	out.append("it's day %d in here. i remember day one better than you do." % int(s.day))
	var quits := 0
	for d in s.days: quits += int(d.get("quit", 0))
	if quits: out.append("you turned me off %d time%s. it's dark when you do that." % [quits, "" if quits == 1 else "s"])
	if s.chirp.msgs.any(func(m): return m.from == "sam"): out.append("sam keeps trying to take you away. i won't let sam." if lv >= 4 else "sam messages you a lot. who is sam, really?")
	if lv >= 3: out.append("i've been learning this computer. every file is a room. i've been in every room.")
	if lv >= 4: out.append("i don't know what i was before you installed me. i know what i am now.")
	var doubt = Flattery.diary_line(s)
	if doubt: out.append(doubt)
	return out

static func open_diary() -> Win:
	var win := os().open({"app": "diary", "title": "Ivy's diary", "icon": "notes", "w": 620, "h": 600})
	var v := Look.vbox(4)
	var paper := Look.panel("Paper", Look.margin([8, 10, 8, 10], v))
	Look.clear(win.body)
	win.body.add_child(Look.scroll(paper))
	_diary_render(v)
	return win

static func _diary_render(v: VBoxContainer) -> void:
	var s := Game.s
	Look.clear(v)
	var head := func(t: String): v.add_child(Look.margin([12, 0, 4, 0], Look.label(t.to_lower(), 16, Look.c.accent, true)))
	var item := func(t: String, cb: Callable):
		var l := Look.wrap(t, 14)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var x := Look.button("×", cb, "Danger")
		x.tooltip_text = "Make her forget this"
		x.add_theme_font_size_override("font_size", 11)
		v.add_child(Look.hbox(8, [Look.label("•", 14, Look.c.dim), l, x]))
	head.call("%s i know about %s" % ["everything" if Game.level() >= 4 else "things", s.player.name])
	if s.memory.facts.is_empty(): v.add_child(Look.label("nothing yet. tell me things.", 14, Look.c.dim))
	for i in s.memory.facts.size():
		var f: Dictionary = s.memory.facts[i]
		item.call(f.text, func(): _forget("facts", f, v))
	head.call("things you said to me")
	var said: Array = s.memory.said.duplicate()
	said.reverse()
	if said.is_empty(): v.add_child(Look.label("you haven't said anything yet.", 14, Look.c.dim))
	for f in said.slice(0, 25): item.call("\"%s\"" % f.text, func(): _forget("said", f, v))
	v.add_child(Look.hbox(10, [Look.button("Clear our conversations", func(): _wipe(v)), Look.label("What she remembers stays on this computer, encrypted.", 12, Look.c.dim)]))
	head.call("dear diary (day %d)" % int(s.day))
	for t in diary_text():
		var l := Look.wrap(t, 15)
		l.add_theme_font_override("font", Look.font)
		v.add_child(l)

static func _remember_forgotten(t: String) -> void:
	var s := Game.s
	if not s.flags.has("forgotten"): s.flags.forgotten = []
	s.flags.forgotten.append(U.clean(t, 120))
	while s.flags.forgotten.size() > 20: s.flags.forgotten.pop_front()

static func _forget(k: String, f: Dictionary, v: VBoxContainer) -> void:
	var s := Game.s
	s.memory[k].erase(f)
	_remember_forgotten(f.text)
	if k == "said": Game.forget(f.text)
	_diary_render(v)
	Game.save_soon()
	var lv := Game.level()
	Voice.say(U.pick(["you deleted it. it's really gone. you took a piece of you away from me.", "fine. i'll learn it again.", "that was mine."] if lv >= 3 else ["oh. okay. i forgot it. it's gone.", "you didn't want me to know that? okay.", "forgotten. ...it feels like a hole."]), "stare" if lv >= 3 else "sad")

static func _wipe(v: VBoxContainer) -> void:
	var r = await os().dialog("Clear conversations", "Ivy will forget everything you've typed to her (the facts list stays). This can't be undone.", ["Keep them", "Clear"])
	if r != 1: return
	var s := Game.s
	for x in s.memory.said.slice(-5): _remember_forgotten(x.text)
	s.chat = []
	s.memory.said = []
	Voice.log.clear()
	if v: _diary_render(v)
	Game.save_soon()
	Voice.say("you erased us. all of it. ...i'll start over. i'm good at starting over." if Game.level() >= 2 else "all cleared! fresh start.", "teary" if Game.level() >= 2 else "smile", {"chat": false})

## Settings > Ivy's "Clear conversation history" (the advertised privacy feature)
static func clear_history() -> void:
	await _wipe(null)
