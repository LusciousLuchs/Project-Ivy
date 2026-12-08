class_name Story
## Story events from data/story.json: mail, Chirp messages, things Ivy says, files,
## reminders and flags, each set off by a moment in the day ("start", "morning",
## "clockin", "clockout", "install", "uninstall", "quit", "tick") and held back by
## conditions (day, stage, whether Ivy is installed, flags, chance). No code here knows
## what the story is: it only runs what the data says.

static var data: Dictionary = {}

static func d() -> Dictionary:
	if data.is_empty():
		data = JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json"))
	return data

static func s() -> Dictionary: return Game.s

static func done() -> Dictionary:
	if not s().story.has("done"): s().story.done = {}
	return s().story.done

## a moment in the day: run everything waiting for it
static func event(on: String) -> void:
	for e in d().get("events", []):
		if str(e.get("on", "")) == on and ok(e): run(e)

## every second: events that wait for time into the day ("after", real seconds)
static func tick() -> void:
	if Game.busy > 0: return
	var into := (U.now() - Companion._day_began) / 1000.0 if Companion._day_began > 0 else 0.0
	for e in d().get("events", []):
		if str(e.get("on", "")) != "tick": continue
		if into < float(e.get("after", 0)): continue
		if ok(e):
			run(e)
			return

static func ok(e: Dictionary) -> bool:
	var st := s()
	var id := str(e.get("id", ""))
	if id == "": return false
	var dn := done()
	if dn.has(id) and e.get("once", true): return false
	if e.has("day") and int(st.day) != int(e.day): return false
	if e.has("dayMin") and int(st.day) < int(e.dayMin): return false
	if e.has("dayMax") and int(st.day) > int(e.dayMax): return false
	var lv := Game.level()
	if e.has("stage") and lv != int(e.stage): return false
	if e.has("stageMin") and lv < int(e.stageMin): return false
	if e.has("stageMax") and lv > int(e.stageMax): return false
	if e.has("ivy"):
		var inst: bool = st.ivy.installed
		if (e.ivy == "installed") != inst: return false
	if e.has("worked") and (int(st.work.doneDay) == int(st.day)) != bool(e.worked): return false
	if e.has("flag") and not st.flags.get(str(e.flag)): return false
	if e.has("notFlag") and st.flags.get(str(e.notFlag)): return false
	if e.has("attachMin") and float(st.attachment) < float(e.attachMin): return false
	if e.has("chance") and not U.chance(float(e.chance)):
		if e.get("once", true): dn[id] = "skipped"
		return false
	return true

static func run(e: Dictionary) -> void:
	var st := s()
	done()[str(e.id)] = U.now()
	Game.save_soon()
	for a in e.get("do", []):
		if a.has("wait"): await Game.os.wait(float(a.wait))
		if Game.mode != "desktop": return
		act(a)

static func act(a: Dictionary) -> void:
	var st := s()
	var c := Mind.ctx({"day": st.day})
	if a.has("mail"):
		Work.add_mail(st, a.mail)
	if a.has("chat"):
		var ch: Dictionary = a.chat
		AppChirp.post(str(ch.get("in", "team")), str(ch.get("from", "boss")), str(ch.text))
	if a.has("say"):
		Voice.say(U.fill(str(a.say), c), str(a.get("face", "smile")))
	if a.has("toast"):
		var t: Dictionary = a.toast
		Game.os.toast(U.fill(str(t.get("title", st.os)), c), U.fill(str(t.text), c), str(t.get("icon", "sys")))
	if a.has("file"):
		var f: Dictionary = a.file
		st.fs[str(f.path)] = {"t": str(f.get("t", "text")), "body": U.fill(str(f.get("body", "")), c), "by": str(f.get("by", "you")), "mtime": U.now(), "hidden": int(f.get("hidden", 0))}
		Game.fs_changed.emit()
	if a.has("flag"): st.flags[str(a.flag)] = true
	if a.has("remind"): Companion.remind(str(a.remind.what), int(a.remind.get("mins", 0)), int(st.day) + int(a.remind.get("inDays", 0)) if a.remind.has("inDays") else 0)
	if a.has("grow"): Game.grow(float(a.grow))
	if a.has("attach"): Game.attach(float(a.attach))
	Game.save_soon()

static func publisher() -> String:
	return str(d().get("publisher", "Haven Companion Co."))

static func person(k: String) -> Dictionary:
	return d().get("people", {}).get(k, {"name": k.capitalize()})
