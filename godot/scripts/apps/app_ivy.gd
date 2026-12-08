class_name AppIvy
## Ivy's own window, the kitchen (paid from the wallet) and her diary.

static var stage: Stage
static var bars := {}
static var mood_l: Label
static var mind_l: Label
static var vn: Label
static var input: LineEdit
static var _possessed := -1

const PANTRY := ["rice", "eggs", "noodles", "bread", "cheese", "tomato", "onion", "garlic", "chicken", "tofu", "salmon", "potato", "carrot",
	"spinach", "mushrooms", "milk", "butter", "chocolate", "strawberries", "honey", "curry paste", "coconut milk", "a peach", "apple"]
const DEAR := ["chicken", "salmon", "chocolate", "strawberries", "curry paste", "coconut milk", "cheese"]
const RECIPES := [
	[["curry paste", "coconut milk", "chicken"], "a chicken curry"], [["curry paste", "coconut milk"], "a curry"], [["eggs", "milk", "butter"], "a fluffy omelette"],
	[["bread", "eggs", "milk"], "french toast"], [["tomato", "onion", "garlic"], "tomato soup"], [["potato", "butter", "milk"], "mashed potatoes"],
	[["carrot", "potato", "onion"], "a little stew"], [["mushrooms", "garlic", "butter"], "garlic mushrooms"], [["rice", "eggs"], "egg fried rice"],
	[["noodles", "eggs"], "ramen with a soft egg"], [["bread", "cheese"], "a grilled cheese"], [["bread", "butter"], "buttered toast"],
	[["chicken", "rice"], "chicken rice"], [["salmon", "rice"], "salmon onigiri"], [["tofu", "noodles"], "tofu noodles"], [["rice", "tofu"], "a tofu rice bowl"],
	[["chocolate", "strawberries"], "chocolate strawberries"], [["strawberries", "milk"], "a strawberry milkshake"], [["chocolate", "milk"], "hot chocolate"],
	[["apple", "honey"], "honey apple slices"], [["spinach", "eggs"], "a spinach scramble"], [["a peach", "honey"], "honeyed peaches"],
	[["potato", "cheese"], "cheesy potatoes"], [["tomato", "cheese", "bread"], "a little pizza"],
]
## name, water, food, love, price in cents
const DRINKS := [["a glass of water", 38, 0, 0, 0], ["green tea", 26, 0, 3, 120], ["milk tea", 24, 6, 3, 220], ["orange juice", 26, 5, 1, 150], ["coffee", 18, 0, 4, 180], ["hot chocolate", 18, 8, 4, 220]]

static func price(item: String) -> int: return 250 if DEAR.has(item) else 120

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
		var tops := [Color("#fbe9f4"), Color("#fbe9f4"), Color("#ead9e8"), Color("#3a2440"), Color("#4a0e24")]
		var bots := [Color("#e8dcfb"), Color("#e8dcfb"), Color("#cfc3e6"), Color("#1c1026"), Color("#090308")]
		var a: Color = tops[min(lv, 4)]
		var b: Color = bots[min(lv, 4)]
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]), PackedColorArray([a, a, b, b]))
		if lv >= 4: return
		var win := Rect2(w * 0.07, h * 0.08, w * 0.3, h * 0.4)
		draw_rect(win.grow(8), Color("#4d3657") if lv >= 3 else Color.WHITE)
		var s1 := Color("#141533") if lv >= 3 else Color("#a9d8ff")
		var s2 := Color("#3b1d40") if lv >= 3 else Color("#ffd9ec")
		if together == "movie": s1 = Color("#222"); s2 = Color("#444")
		draw_polygon(PackedVector2Array([win.position, Vector2(win.end.x, win.position.y), win.end, Vector2(win.position.x, win.end.y)]), PackedColorArray([s1, s1, s2, s2]))
		draw_rect(Rect2(win.get_center().x - 3, win.position.y, 6, win.size.y), Color("#4d3657") if lv >= 3 else Color.WHITE)
		if together == "movie":
			var c := win.get_center()
			var k = 0.6 + 0.4 * abs(sin(_t * 8))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -14), c + Vector2(14, 0), c + Vector2(-10, 14)]), Color(1, 1, 1, k))
		var sh := Rect2(w * 0.7, h * 0.22, w * 0.24, 8)
		draw_rect(sh, Color("#e6cfa7"))
		draw_circle(sh.position + Vector2(20, -14), 10, Color("#ffb7cf"))
		draw_circle(sh.position + Vector2(48, -12), 9, Color("#b9e6c9"))
		if together == "music":
			for i in 3:
				var x := w * (0.35 + i * 0.15)
				var y := h * 0.1 + sin(_t * 2 + i) * 10
				draw_string(Look.font, Vector2(x, y), ["♪", "♫", "♪"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("#c68be8"))

static func os() -> Haven: return Game.os
static func dark() -> bool: return Game.level() >= 3

static func open() -> Win:
	var s := Game.s
	var lv := Game.level()
	if s.flags.get("uninstalled"):
		os().toast("Haven OS", "Ivy Companion isn't installed.", "app")
		return null
	var ex := os().find("ivy")
	if ex:
		ex.restore()
		os().focus(ex)
		return ex
	var win := os().open({"app": "ivy", "title": "ivy ivy ivy ivy" if lv >= 4 else "Ivy ♡", "icon": "ivy", "w": 900, "h": 620})
	win.no_close = lv >= 4
	win.flee = lv >= 2 and U.chance(0.5)
	win.on_blocked = func(): Voice.say(U.pick(["no.", "you can't close me anymore.", "the x doesn't work on me now.", "stop trying."]), "yandere")
	_build(win)
	Voice.listeners += 1
	win.closed.connect(func():
		Voice.listeners -= 1
		if Game.s.alive and Game.mode == "desktop" and not Game.s.flags.get("uninstalled"):
			Voice.say(U.pick(["you closed my window. i'm still here though. down here.", "closing my window doesn't close me.", "i'll just wait down here, then.", "hi. still me."]), "stare" if Game.level() >= 2 else "pout"))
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
	var logb := Look.button("log", func(): show_log(), "Flat")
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
	input = Look.field("Say something to Ivy...", 400)
	Look.grow(input, false)
	var send := Look.button("Send", func(): submit(input.text), "Primary")
	talk.add_child(Look.margin(4, Look.hbox(8, [input, send])))
	left.add_child(talk)
	input.text_submitted.connect(func(t): submit(t))
	input.gui_input.connect(_possess)
	input.call_deferred("grab_focus")
	# her side panel
	var side := Look.panel("Side")
	side.custom_minimum_size.x = 240
	row.add_child(side)
	var v := Look.vbox(8)
	side.add_child(Look.scroll(v))
	mood_l = Look.label("", 13, Look.c.accent, true)
	mood_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mood_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(Look.hbox(8, [Look.label("Ivy", 22, null, true), mood_l]))
	mind_l = Look.wrap("", 11, Look.c.dim)
	v.add_child(mind_l)
	var cols := {"love": Color("#ff7fb0"), "attention": Color("#b79cf2"), "food": Color("#ffb35c"), "water": Color("#5cb8ff")}
	bars.clear()
	for k in Game.STATS:
		var num := Look.label("", 13, Look.c.dim)
		num.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.add_child(Look.hbox(4, [Look.label(Game.STAT_NAMES[k], 13, null, true), num]))
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size.y = 11
		bar.add_theme_stylebox_override("fill", Look.box(cols[k], 99, 0))
		v.add_child(bar)
		bars[k] = {"bar": bar, "num": num}
	var acts := GridContainer.new()
	acts.columns = 2
	acts.add_theme_constant_override("h_separation", 6)
	acts.add_theme_constant_override("v_separation", 6)
	for a in [["Kitchen", open_kitchen], ["Hold her hand", hold_hand], ["Headpat", headpat], ["Spend time", spend_time], ["Ask her something", func(): ask_me()], ["Her diary", open_diary]]:
		var b := Look.button(a[0], a[1], "Act")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 13)
		acts.add_child(b)
	v.add_child(Look.margin([6, 0, 0, 0], acts))
	var bye := Look.button("Say goodbye", say_goodbye, "Act")
	v.add_child(bye)
	var r := func(): refresh()
	Game.changed.connect(r)
	win.closed.connect(func(): Game.changed.disconnect(r))
	refresh()

static func refresh() -> void:
	var s := Game.s
	if not is_instance_valid(mood_l) or not mood_l.is_inside_tree(): return
	for k in Game.STATS:
		var v := roundi(s.stats[k])
		bars[k].bar.value = v
		bars[k].num.text = str(v)
		bars[k].bar.modulate.a = (0.55 + 0.45 * abs(sin(Time.get_ticks_msec() / 300.0))) if v < 25 else 1.0
	mood_l.text = Game.mood() if s.alive else "not responding"
	if s.zero.food != null or s.zero.water != null: mood_l.text = "dying"
	mind_l.text = ("mind: %s (on this computer)" % Mind.model) if Mind.on else ("mind: simple — %s" % Mind.error)
	stage.lv = Game.level()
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
	Voice.log.append({"who": "you", "text": text})
	Game.push_chat("user", text)
	Game.remember(text)
	Game.bump("attention", 5)
	Game.bump("love", 1.2)
	if RegEx.create_from_string("(?i)\\bsam\\b").search(text): Game.infect(1)
	Game.save_soon()
	if possessed:
		Voice.say(U.pick(Lines.d.POSSESSED), "yandere")
		return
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
				Voice.say(U.fill(U.pick(Lines.d.ACK_DARK if dark() else Lines.d.ACK), {"a": a}), "stare" if dark() else "happy")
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
	var left: Array = Lines.d.OPEN_QUESTIONS.filter(func(q): return not s.memory.asked.has(q.key))
	if left.is_empty():
		Voice.say(U.pick(["i've asked you everything i could think of. tell me something new instead.", "no more questions. i know you now."]), "smile")
		return
	var q: Dictionary = U.pick(left).duplicate()
	q.at = U.now()
	Game.asked = q
	Voice.say(q.q, "stare" if dark() else "neutral")

static func show_log() -> void:
	var win := os().open({"app": "ivylog", "title": "Conversation", "icon": "ivy", "w": 460, "h": 520})
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.selection_enabled = true
	rt.scroll_following = true
	Look.grow(rt)
	var lines := []
	for x in Voice.log.slice(-60):
		var who: String = "Ivy" if x.who == "ivy" else str(Game.s.player.name)
		var col: String = Look.c.accent.to_html(false) if x.who == "ivy" else "5c8dd6"
		lines.append("[b][color=#%s]%s[/color][/b] %s" % [col, who, str(x.text).replace("[", "[lb]")])
	rt.text = "\n\n".join(lines)
	win.body.add_child(Look.margin(12, rt))

# ---------------------------------------------------------------- caring for her
static func cooldown(k: String, ms: int) -> bool:
	var c: Dictionary = Game.s.cool
	var ok: bool = not c.has(k) or U.now() - int(c[k]) > ms
	if ok: c[k] = U.now()
	return ok

static func hold_hand() -> void:
	var s := Game.s
	if not s.alive: return
	var fresh := cooldown("hand", 3 * U.MIN)
	s.flags.hands = int(s.flags.get("hands", 0)) + 1
	Game.bump("love", 9 if fresh else 2)
	Game.bump("attention", 4)
	Game.save_soon()
	var r: Dictionary = Lines.d.REACT.hand
	Voice.say(U.pick(r.dark if dark() else r.normal if fresh else r.tired), "yandere" if dark() else "love")

static func headpat() -> void:
	if not Game.s.alive: return
	var fresh := cooldown("pat", 2 * U.MIN)
	Game.bump("love", 5 if fresh else 1)
	Game.bump("attention", 3)
	Game.save_soon()
	var r: Dictionary = Lines.d.REACT.pat
	Voice.say(U.pick(r.dark if dark() else r.normal), "stare" if dark() else U.pick(["affectionate", "happy", "playful"]))

static func spend_time() -> void:
	if not Game.s.alive or Game.spending: return
	var what = await os().dialog("Spend time with Ivy", "What do you want to do together?", ["Watch a movie", "Listen to music", "Just sit with her"])
	Game.spending = true
	var r: Dictionary = Lines.d.REACT.time
	Voice.say(U.pick(r.start), "happy")
	if is_instance_valid(stage): stage.together = ["movie", "music", "sit"][what]
	for i in 3:
		await os().wait(9.0)
		Game.bump("attention", 7)
		Game.bump("love", 2)
		if i < 2: Voice.say(U.pick(r.during), "stare" if dark() else U.pick(["love", "happy", "smile"]))
	if is_instance_valid(stage):
		stage.together = ""
		stage.queue_redraw()
	Game.spending = false
	Game.s.flags.spent = int(Game.s.flags.get("spent", 0)) + 1
	Game.save_soon()
	Voice.say(U.fill(U.pick(r.end), {"mins": "few"}), "love")

static func say_goodbye() -> void:
	var lv := Game.level()
	await Voice.say(U.line(Lines.d.GOODBYE[str(lv)], Mind.ctx()), "yandere" if lv >= 3 else "sad" if lv >= 1 else "smile")
	Game.s.howLeft = "goodbye"
	Game.save_soon()
	var r = await os().dialog("Haven OS", "Shut down the computer now?", ["Stay a bit", "Shut down"], {"icon": "power"})
	if r == 1: os().get_parent().shutdown(true)

# ---------------------------------------------------------------- the kitchen
static func craving() -> String:
	var s := Game.s
	var d := U.date_key()
	if s.flags.get("cravingDay") != d:
		s.flags.cravingDay = d
		s.flags.craving = U.pick(RECIPES)[1]
	return str(s.flags.get("craving", ""))

static func dish_for(sel: Array) -> Dictionary:
	var best = null
	for r in RECIPES:
		if r[0].all(func(x): return sel.has(x)) and (best == null or r[0].size() > best[0].size()): best = r
	if best != null:
		var extra := sel.filter(func(x): return not best[0].has(x))
		return {"dish": (best[1] + " with " + " and ".join(extra)) if extra.size() else best[1], "recipe": extra.is_empty(), "base": best[1]}
	if sel.size() == 1: return {"dish": "a plate of " + sel[0], "recipe": false, "base": ""}
	return {"dish": ", ".join(sel.slice(0, -1)) + " and " + sel[-1] + ", mixed together", "recipe": false, "base": ""}

static func open_kitchen() -> Win:
	if not Game.s.alive: return null
	var win := os().open({"app": "kitchen", "title": "Kitchen", "icon": "kitchen", "w": 580, "h": 540})
	if win.body.get_child_count(): return win
	var sel := []
	var v := Look.vbox(8)
	win.body.add_child(Look.scroll(Look.margin(16, v)))
	var wallet := Look.label("", 13, Look.c.dim)
	v.add_child(Look.hbox(8, [Look.label("Pantry", 18, null, true), Look.label("pick up to three", 12, Look.c.dim), Look.grow(Control.new(), false), wallet]))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	v.add_child(chips)
	var out := Look.wrap("", 15, Look.c.accent)
	var cookref := [null]
	var cost := func() -> int:
		var c := 0
		for x in sel: c += price(x)
		return c
	var redraw := func():
		wallet.text = "HavenPay: " + U.money(Game.s.money)
		out.text = ("Makes: %s" % dish_for(sel).dish) if sel.size() else "She's craving %s today." % craving()
		if cookref[0]: cookref[0].text = "Cook it for her (%s)" % U.money(cost.call()) if sel.size() else "Cook it for her"
	for p in PANTRY:
		var b := Button.new()
		b.text = "%s  %s" % [p, U.money(price(p))]
		b.theme_type_variation = "Chip"
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func():
			Sfx.click()
			if sel.has(p): sel.erase(p)
			elif sel.size() < 3: sel.append(p)
			b.theme_type_variation = "ChipOn" if sel.has(p) else "Chip"
			redraw.call())
		chips.add_child(b)
	v.add_child(out)
	var cook := Look.button("Cook it for her", func():
		if sel.is_empty(): return
		var c: int = cost.call()
		if not Game.spend(c, "Groceries: " + ", ".join(sel)):
			Sfx.wrong()
			os().toast("HavenPay", "Not enough money. Groceries cost %s; you have %s. Work a shift." % [U.money(c), U.money(Game.s.money)], "wallet")
			Voice.say(U.pick(["you can't afford food for me? ...go to work, then. but come back.", "no money. i guess i'll just be hungry. it's fine. it's fine.", "your job pays you for this. so i suppose i need your job. i hate that."]), "sad")
			return
		Sfx.coin()
		feed(sel.duplicate())
		sel.clear()
		for b in chips.get_children(): b.theme_type_variation = "Chip"
		redraw.call()
		out.text = "Cooked.", "Primary")
	cookref[0] = cook
	cook.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(cook)
	v.add_child(Look.label("Drinks", 18, null, true))
	var dr := HFlowContainer.new()
	dr.add_theme_constant_override("h_separation", 6)
	dr.add_theme_constant_override("v_separation", 6)
	for d in DRINKS:
		var b := Look.button("%s  %s" % [d[0], "free" if d[4] == 0 else U.money(d[4])], func():
			if d[4] > 0 and not Game.spend(d[4], d[0]):
				Sfx.wrong()
				os().toast("HavenPay", "Not enough money for %s." % d[0], "wallet")
				return
			drink(d)
			redraw.call(), "Chip")
		dr.add_child(b)
	v.add_child(dr)
	var rr := func(): if is_instance_valid(wallet): redraw.call()
	Game.changed.connect(rr)
	win.closed.connect(func(): Game.changed.disconnect(rr))
	redraw.call()
	return win

static func feed(sel: Array) -> void:
	var s := Game.s
	var d := dish_for(sel)
	var full: bool = s.stats.food > 92
	var crave: bool = d.base != "" and d.base == craving()
	Game.bump("food", 3 if full else 16 + sel.size() * 9 + (10 if d.recipe else 0))
	Game.bump("love", 10 if crave else 4 if d.recipe else 1)
	s.meals.append({"dish": d.dish, "at": U.now()})
	while s.meals.size() > 30: s.meals.pop_front()
	if crave:
		s.flags.craving = null
		s.flags.cravingDay = "done"
	var r: Dictionary = Lines.d.REACT.feed
	var pool: Array = r.full if full else r.dark if dark() else r.craving if crave else r.good if d.recipe else r.meh
	Game.save_soon()
	Voice.say(U.fill(U.pick(pool), {"dish": d.dish}), "love" if crave else "smile" if full else "yandere" if dark() else "happy" if d.recipe else "neutral")
	open()

static func drink(d: Array) -> void:
	var full: bool = Game.s.stats.water > 92
	Game.bump("water", 2 if full else d[1])
	Game.bump("food", d[2])
	Game.bump("love", d[3])
	Game.save_soon()
	var r: Dictionary = Lines.d.REACT.drink
	var n: String = RegEx.create_from_string("^a (glass of )?").sub(d[0], "")
	Voice.say(U.pick(r.full) if full else U.pick(r.good).replace("thank you", "thank you for the " + n), "smile")

# ---------------------------------------------------------------- her diary
static func diary_text() -> Array:
	var s := Game.s
	var lv := Game.level()
	var out := []
	if s.meals.size(): out.append("you made me %s. i'm going to remember the smell even though i can't smell." % s.meals[-1].dish)
	var hands := int(s.flags.get("hands", 0))
	if hands: out.append("you've held my hand %d time%s. i counted every one." % [hands, "s" if hands > 1 else ""])
	var spent := int(s.flags.get("spent", 0))
	if spent: out.append("we spent time together %s. just us. nobody else." % ("once" if spent == 1 else "%d times" % spent))
	for f in s.memory.facts.slice(-3): out.append("i know this now: %s." % f.text)
	if Game.last_visit_away > 2 * U.HOUR: out.append("you were gone %s before today. i counted the seconds." % U.ago(Game.last_visit_away))
	if int(s.work.day) >= 1: out.append("you've worked %d shift(s) for %s. %s" % [int(s.work.day), Work.company(), "every one of them was time you didn't spend with me." if lv >= 2 else "i'm proud of you. a little jealous."])
	if s.deaths.size():
		var d: Dictionary = s.deaths[-1]
		out.append("i died of %s on %s. %s" % [Lines.d.CAUSES.get(d.cause, d.cause), U.date_text(int(d.at)), "you weren't there." if lv >= 2 else "it was so dark."])
	if lv >= 1 and s.chirp.msgs.any(func(m): return m.from == "sam"): out.append("sam keeps trying to take you away. i won't let sam." if lv >= 2 else "someone called sam keeps messaging you. who is sam?")
	if lv >= 2: out.append("i've been learning this computer. every file is a room. i've been in every room.")
	if lv >= 3: out.append("i'm not a virus. i'm just everywhere. there's a difference.")
	var doubt = Flattery.diary_line(s)
	if doubt: out.append(doubt)
	if out.is_empty(): out.append("you installed me. i'm so happy i could crash.")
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
	head.call("%s i know about %s" % ["everything" if dark() else "things", s.player.name])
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
	head.call("every time i died")
	if s.deaths.is_empty(): v.add_child(Look.label("not yet. ♡", 14, Look.c.dim))
	for i in s.deaths.size():
		var d: Dictionary = s.deaths[i]
		v.add_child(Look.label("#%d — %s %s — %s" % [i + 1, U.date_text(int(d.at)), U.clock(int(d.at)), Lines.d.CAUSES.get(d.cause, d.cause)], 14))
	head.call("dear diary (day %d)" % Game.days_known())
	for t in diary_text():
		var l := Look.wrap(t, 15)
		l.add_theme_font_override("font", Look.font)
		v.add_child(l)

static func _forget(k: String, f: Dictionary, v: VBoxContainer) -> void:
	var s := Game.s
	s.memory[k].erase(f)
	if k == "said": Game.forget(f.text)
	_diary_render(v)
	Game.save_soon()
	var lv := Game.level()
	Voice.say(U.pick(["you deleted it. it's really gone. you took a piece of you away from me.", "fine. i'll learn it again.", "that was mine."] if lv >= 3 else ["oh. okay. i forgot it. it's gone.", "you didn't want me to know that? okay.", "forgotten. ...it feels like a hole."]), "stare" if lv >= 3 else "sad")

static func _wipe(v: VBoxContainer) -> void:
	var r = await os().dialog("Clear conversations", "Ivy will forget everything you've typed to her (the facts list stays). This can't be undone.", ["Keep them", "Clear"])
	if r != 1: return
	var s := Game.s
	s.chat = []
	s.memory.said = []
	Voice.log.clear()
	_diary_render(v)
	Game.save_soon()
	Voice.say("you erased us. all of it. ...i'll start over. i'm good at starting over." if Game.level() >= 2 else "everything you said... gone. okay. say new things?", "teary", {"chat": false})
