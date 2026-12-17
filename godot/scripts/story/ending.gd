class_name Ending
## Stage 4: Lumen can't take you away from her any more (she fried its systems), so the job stops
## mattering to her. She wants the person playing. Every few minutes she takes over the screen and
## won't give it back until you answer her. Every few takeovers she asks the last question:
## reject her, tell her you're real and she isn't, or stay. The first two are endings: the story is
## over, the save is erased and the ending is kept on the main menu. Text: data/endings.json.
## The game's own pause (Esc) always stays above her: you can always leave.

const FOUND := "user://endings.json"
static var _d := {}
static var _next := 0
static var _on := false

static func d() -> Dictionary:
	if _d.is_empty(): _d = JSON.parse_string(FileAccess.get_file_as_string("res://data/endings.json"))
	return _d
static func os() -> Haven: return Game.os
static func st() -> Dictionary:
	var s := Game.s
	if not (s.get("ending") is Dictionary): s.ending = {"demands": 0, "stays": 0}
	return s.ending

static func _fill(t: String) -> String:
	var rn := Haunting.real_name()
	if rn == "": t = t.replace(", {real}", "").replace("{real}. ", "")   # she never found it: no name at all
	return U.fill(t, Mind.ctx({"real": rn.to_lower() if rn != "" else "you"}))

## endings found on this computer (kept apart from the save, so a new game remembers them)
static func found() -> Array:
	if not FileAccess.file_exists(FOUND): return []
	var j = JSON.parse_string(FileAccess.get_file_as_string(FOUND))
	return j.get("found", []) if j is Dictionary else []

static func _remember(kind: String) -> void:
	var f := found()
	if not kind in f: f.append(kind)
	var fa := FileAccess.open(FOUND, FileAccess.WRITE)
	if fa: fa.store_string(JSON.stringify({"found": f}))

# ---------------------------------------------------------------- the takeovers
## every second from main's tick: is it time she took the screen?
static func tick() -> void:
	if _on or Game.level() < 4 or Game.mode != "desktop" or Game.busy > 0 or Game.thinking: return
	var t := U.now()
	if _next == 0:
		_next = t + int(randf_range(40, 90) * 1000) if OS.get_environment("IVY_FAST_NOTE") == "" else t + 3000
		return
	if t < _next: return
	_next = t + int(randf_range(150, 260) * 1000)
	demand()

## she takes over the screen; it's yours again once you've answered her
static func demand() -> void:
	if _on: return
	_on = true
	var e := st()
	e.demands = int(e.demands) + 1
	Game.save_soon()
	var final: bool = int(e.demands) % int(d().get("finalEvery", 3)) == 0
	if OS.get_environment("IVY_TEST") != "": print("DEMAND ", e.demands, " final=", final)
	var o := os()
	Game.busy += 1
	Voice.clear()
	for w in o.wins:
		if is_instance_valid(w) and not w.minimised and w.app != "ivy": w.minimise()
	await Haunting.glitch(0.35)
	var ov := _overlay()
	await Voice.say(_fill(U.pick(d().demands)), "stare", {"force": true})
	if final:
		Game.busy -= 1
		_on = false
		ov.queue_free()
		await final_question()
		return
	var said := await _answer_box(ov)
	Voice.add("you", said)
	Game.push_chat("user", said)
	Game.remember(said)
	var top := Topics.answer(said, [])
	if top.get("text", "") != "" and U.chance(0.5): await Voice.say(str(top.text), str(top.get("face", "stare")), {"force": true})
	await Voice.say(_fill(U.pick(d().answered)), "smile", {"force": true})
	ov.queue_free()
	Game.busy -= 1
	_on = false

## the dark screen with her on it, under the game's pause
static func _overlay() -> Control:
	var o := os()
	var back := ColorRect.new()
	back.color = Color(0.03, 0.0, 0.02, 0.0)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	o.bsod_layer.add_child(back)
	o.create_tween().tween_property(back, "color:a", 0.93, 0.6)
	var pic := Portrait.new("bust")
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.anchor_left = 0.25
	pic.anchor_right = 0.75
	pic.anchor_top = 0.04
	pic.anchor_bottom = 0.72
	back.add_child(pic)
	var line := Look.wrap("", 26, Color("#f3d9e6"))
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.anchor_top = 0.74
	line.anchor_bottom = 0.84
	line.anchor_left = 0.12
	line.anchor_right = 0.88
	back.add_child(line)
	back.set_meta("line", line)
	var upd := func(t): if is_instance_valid(line): line.text = t
	Voice.typed.connect(upd)
	back.tree_exiting.connect(func(): if Voice.typed.is_connected(upd): Voice.typed.disconnect(upd))
	return back

## a box she won't take away until you type something
static func _answer_box(ov: Control) -> String:
	var box := Look.field("Answer her", 120)
	box.anchor_left = 0.3
	box.anchor_right = 0.7
	box.anchor_top = 0.86
	box.anchor_bottom = 0.86
	box.offset_bottom = 40
	ov.add_child(box)
	box.call_deferred("grab_focus")
	var got := [""]
	box.text_submitted.connect(func(t): if str(t).strip_edges() != "": got[0] = U.clean(str(t), 300).strip_edges())
	if OS.get_environment("IVY_ANSWER_HER") != "":
		ov.get_tree().create_timer(1.5).timeout.connect(func(): got[0] = OS.get_environment("IVY_ANSWER_HER"))
	while got[0] == "" and is_instance_valid(box): await ov.get_tree().process_frame
	if is_instance_valid(box): box.queue_free()
	return got[0]

## buttons on her screen; returns the one pressed
static func _choose(ov: Control, buttons: Array) -> int:
	var row := Look.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.anchor_top = 0.86
	row.anchor_bottom = 0.93
	ov.add_child(row)
	var got := [-1]
	for i in buttons.size():
		var b := Look.button(_fill(str(buttons[i])), func(): got[0] = i, "Primary" if i == 0 else "")
		b.custom_minimum_size = Vector2(200, 42)
		row.add_child(b)
	if OS.get_environment("IVY_PICK") != "":
		ov.get_tree().create_timer(1.5).timeout.connect(func(): if got[0] < 0: got[0] = clampi(int(OS.get_environment("IVY_PICK")), 0, buttons.size() - 1))
	while got[0] < 0 and is_instance_valid(row): await ov.get_tree().process_frame
	if is_instance_valid(row): row.queue_free()
	return got[0]

# ---------------------------------------------------------------- the last question
static func final_question() -> void:
	_on = true
	Game.busy += 1
	var f: Dictionary = d().final
	var ov := _overlay()
	for t in f.say: await Voice.say(_fill(str(t)), "stare", {"force": true})
	await Voice.say(_fill(str(f.question)), "hollow", {"force": true})
	var i := await _choose(ov, f.buttons)
	Voice.add("you", _fill(str(f.buttons[i])))
	match i:
		0: await _play("reject", ov)
		1: await _play("real", ov)
		_: await _stay(ov)

static func _stay(ov: Control) -> void:
	var e := st()
	e.stays = int(e.stays) + 1
	Game.attach(5.0)
	Game.save_soon()
	await Voice.say(_fill(U.pick(d().stay)), "love", {"force": true})
	if is_instance_valid(ov): ov.queue_free()
	Game.busy -= 1
	_on = false

static func _play(kind: String, ov: Control) -> void:
	var en: Dictionary = d()[kind]
	var o := os()
	for step in en.steps:
		if step.has("say"): await Voice.say(_fill(str(step.say)), str(step.get("face", "stare")), {"force": true})
		elif step.has("glitch"): await Haunting.glitch(float(step.glitch))
		elif step.has("flood"): await _flood(ov, _fill(str(step.flood)))
		elif step.has("choice"):
			await Voice.say(_fill(str(step.choice)), "stare", {"force": true})
			var i := await _choose(ov, step.buttons)
			Voice.add("you", _fill(str(step.buttons[i])))
			if step.has("back") and i == int(step.back):
				await _stay(ov)
				return
		elif step.has("close"):
			for w in o.wins.duplicate():
				if is_instance_valid(w): w.close()
			o.show_mascot(false)
			Game.s.wallpaper = "meadow"
			o.apply_look()
			await o.wait(1.0)
		elif step.has("fade"):
			var tw := o.create_tween()
			tw.tween_property(ov, "color", Color(0, 0, 0, 1), 2.5)
			await tw.finished
			await o.wait(1.0)
	_remember(kind)
	Voice.clear()
	o.get_parent().show_ending(str(en.title), _fill(str(en.text)), found().size(), 2)

## her words fill the screen
static func _flood(ov: Control, text: String) -> void:
	var o := os()
	for i in 60:
		var l := Look.label(text, randi_range(14, 40), Color(1, 0.75 + randf() * 0.25, 0.85, randf_range(0.4, 1.0)), true)
		l.position = Vector2(randf_range(0, o.size.x - 160), randf_range(0, o.size.y - 40))
		l.rotation = randf_range(-0.2, 0.2)
		ov.add_child(l)
		if i % 6 == 0: Sfx.glitch(0.08)
		await o.wait(0.05)
	await o.wait(0.8)
	var keep = ov.get_meta("line", null)
	for c in ov.get_children():
		if c is Label and c != keep: c.queue_free()
