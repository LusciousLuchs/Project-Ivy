extends Node
## Ivy's voice: one line at a time, typed out with a blip per letter. Her windows,
## the mascot and anything else showing her listen to these signals.

signal line_started(text: String, face: String)
signal logged(entry: Dictionary)   ## a line added to the conversation (hers or yours)
signal typed(shown: String)
signal line_done
signal face_changed(face: String)
signal talking(on: bool)

var q: Array = []
var busy := false
var log: Array = []      ## {who, text, day, at}: the conversation, kept in the save (Game.s.talk)
var listeners := 0        ## open text boxes that show her lines (else the mascot does)
var _face_timer: SceneTreeTimer

func face(f: String) -> void:
	face_changed.emit(f)
	_face_timer = get_tree().create_timer(9.0)
	var me := _face_timer
	_face_timer.timeout.connect(func(): if me == _face_timer and Game.s.size(): face_changed.emit(Mind.mood_face()))

## say a line; await it to wait until she's finished
func say(text, face_ := "", opt := {}) -> void:
	if text == null or str(text) == "": return
	if not opt.get("force", false) and not Game.ivy_here(): return
	var item := {"text": str(text), "face": face_, "opt": opt, "done": false}
	q.append(item)
	if not busy: _pump()
	while not item.done: await get_tree().process_frame

## add a line to the conversation
func add(who: String, text: String) -> void:
	var e := {"who": who, "text": text, "day": int(Game.s.get("day", 1)) if not Game.s.is_empty() else 1, "at": U.now()}
	log.append(e)
	while log.size() > 300: log.pop_front()
	logged.emit(e)

func clear() -> void:
	for x in q: x.done = true
	q.clear()

func _pump() -> void:
	busy = true
	while q.size():
		var it: Dictionary = q.pop_front()
		var text: String = it.text
		if it.face != "": face(it.face)
		add("ivy", text)
		if it.opt.get("chat", true): Game.push_chat("assistant", text)
		line_started.emit(text, it.face)
		talking.emit(true)
		var speed: float = it.opt.get("speed", 34 if Game.level() >= 3 else 26) / 1000.0
		for i in text.length():
			typed.emit(text.substr(0, i + 1))
			if i % 2 == 0: Sfx.blip(text[i])
			var c := text[i]
			await get_tree().create_timer(speed * (6 if c in ".?!…" else 3 if c == "," else 1)).timeout
			if it.done: break
		talking.emit(false)
		line_done.emit()
		if not it.done:
			await get_tree().create_timer(it.opt.get("hold", 1100 + text.length() * 30) / 1000.0).timeout
		it.done = true
	busy = false

## a face for a moment only, then back to what it was (something that shouldn't be there)
func flash_face(f: String, sec := 0.18) -> void:
	face_changed.emit("!" + f)
	await get_tree().create_timer(sec).timeout
	face_changed.emit("!" + Mind.mood_face())

## say something after a moment, without making the caller wait
func say_later(sec: float, text, face_ := "") -> void:
	await get_tree().create_timer(sec).timeout
	say(text, face_)
