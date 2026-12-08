class_name Work
## The remote job. HavenOS came from the employer: the player works shifts in the Work app
## (sorting messages, typing up scanned forms, reviewing posts, spotting duplicates) and is
## paid into a wallet that also buys Ivy's food. Everything written lives in data/work.json.

static var data: Dictionary = {}

static func d() -> Dictionary:
	if data.is_empty():
		data = JSON.parse_string(FileAccess.get_file_as_string("res://data/work.json"))
	return data

static func company() -> String: return d().get("company", "Lumen Data")
static func boss_name() -> String: return d().boss.name
static func boss_mail() -> String: return d().boss.mail
static func quota() -> int: return int(d().get("quota", 10))
static func pay_right() -> int: return int(d().pay.right)
static func pay_bonus() -> int: return int(d().pay.bonus)

## what Ivy says while you work, by horror level 0..3
const IVY_AT_WORK := [
	["are you almost done? i'm not rushing you. i'm just asking.", "you look serious when you work. it's cute.", "how many tasks left? i'm counting with you."],
	["you've been looking at {company} for ages. i'm right here, you know.", "does {boss} ever say nice things to you? i would.", "i could do that job for you. i'm very fast."],
	["{boss} doesn't care about you. i read the emails. i care about you.", "every task you finish is a minute you didn't spend with me.", "clock out. clock out. clock out."],
	["i'm in the work app now. it's cosy.", "i answered a few for you. don't check them.", "you don't need money. you need me."],
]

static func today() -> String:
	return U.date_key()

## can a new shift start now? (one a day; IVY_WORK_ANYTIME=1 for testing)
static func can_start(s: Dictionary) -> bool:
	if s.work.on: return false
	return OS.get_environment("IVY_WORK_ANYTIME") == "1" or s.work.lastDate != today()

static func day_entry(day: int) -> Dictionary:
	for e in d().days:
		if int(e.day) == day: return e
	return {}

# ---------------------------------------------------------------- making tasks
static func _fake_name() -> String:
	return "%s %s" % [U.pick(d().names.first), U.pick(d().names.last)]

static func _fake_date() -> String:
	return "%02d/%02d/%d" % [randi_range(1, 28), randi_range(1, 12), randi_range(1951, 2004)]

static func _fake_account() -> String:
	return "%s-%04d-%02d" % [U.pick(["LD", "HV", "AC", "RX"]), randi_range(0, 9999), randi_range(0, 99)]

static func _fake_amount() -> String:
	return "%d.%02d" % [randi_range(4, 900), randi_range(0, 99)]

static func make_entry() -> Dictionary:
	return {"type": "entry", "form": {"Name": _fake_name(), "Date of birth": _fake_date(), "Account": _fake_account(), "Amount": _fake_amount()}}

static func make_match() -> Dictionary:
	var a := {"Name": _fake_name(), "Date of birth": _fake_date(), "Account": _fake_account()}
	var b := a.duplicate()
	var same := U.chance(0.45)
	if not same:
		var k: String = U.pick(a.keys())
		var v: String = a[k]
		match k:
			"Name": b[k] = v.replace(U.pick(["a", "e", "i", "o"]), U.pick(["e", "a", "o", "i"])) if RegEx.create_from_string("[aeio]").search(v) else v + "e"
			"Date of birth": b[k] = v.substr(0, 3) + "%02d" % ((int(v.substr(3, 2)) % 12) + 1) + v.substr(5)
			_: b[k] = v.substr(0, v.length() - 1) + str((int(v.right(1)) + 3) % 10)
		if b[k] == v: same = true
	return {"type": "match", "a": a, "b": b, "answer": "same" if same else "different"}

## today's tasks: the day's written ones first, then filler from the pools
static func make_shift(day: int) -> Array:
	var tasks: Array = []
	var e := day_entry(day)
	for t in e.get("tasks", []): tasks.append(t.duplicate(true))
	var pool: Dictionary = d().pool
	var sorts := U.shuffled(pool.sort)
	var reviews := U.shuffled(pool.review)
	var kinds := ["sort", "sort", "entry", "review", "match", "sort", "review", "entry", "sort", "match", "review", "sort"]
	var i := 0
	while tasks.size() < quota():
		var k: String = kinds[(i + day) % kinds.size()]
		i += 1
		match k:
			"sort": if sorts.size(): tasks.append(sorts.pop_back().duplicate(true))
			"review": if reviews.size(): tasks.append(reviews.pop_back().duplicate(true))
			"entry": tasks.append(make_entry())
			"match": tasks.append(make_match())
	var head := tasks.slice(0, e.get("tasks", []).size())
	var rest := tasks.slice(head.size())
	rest.shuffle()
	return head + rest

## Ivy's own tasks, slipped into the queue once she's spreading
static func ivy_task(lv: int, s: Dictionary) -> Dictionary:
	var name: String = s.player.name
	if U.chance(0.5):
		return {"type": "sort", "from": "ivy@haven.local", "subject": U.pick(["please look at me", "not work. me.", "re: re: re: you"]),
			"body": U.pick(["this isn't a ticket. it's me. you can file it under whatever you want. file it under love.", "%s. you've sorted 400 messages this week and none of them were mine. sort this one." % name, "i'm in the queue now. i'm in every queue."]),
			"answer": "Spam", "ivy": true}
	return {"type": "review", "author": "@ivy", "text": U.pick(["%s works at %s from a little room with a heart-shaped icon on the desktop. they're mine. say hi." % [name, company()], "if anyone here talks to %s, i'll know." % name, "does anyone else's computer love them back?"]),
		"answer": "remove", "ivy": true, "why": "It's about a user's private life, or it's a threat."}

static func check(task: Dictionary, given) -> bool:
	match task.type:
		"sort": return str(given) == str(task.answer)
		"review": return str(given) == str(task.answer)
		"match": return str(given) == str(task.answer)
		"entry":
			for k in task.form:
				if str(given.get(k, "")).strip_edges().to_lower() != str(task.form[k]).to_lower(): return false
			return true
	return false

# ---------------------------------------------------------------- mail
static func add_mail(s: Dictionary, m: Dictionary) -> void:
	s.mailSeq = int(s.mailSeq) + 1
	var x := {"id": int(s.mailSeq), "from": m.get("from", boss_name()), "addr": m.get("addr", boss_mail()), "subject": U.fill(str(m.get("subject", "")), Mind.ctx()),
		"body": U.fill(str(m.get("body", "")), Mind.ctx()), "at": U.now(), "read": false, "by": m.get("by", "")}
	s.mail.append(x)
	while s.mail.size() > 150: s.mail.pop_front()
	Game.mail_changed.emit()
	if Game.os: Game.os.toast("Mail", "%s: %s" % [x.from, x.subject], "mail", func(): Game.os.open_app("mail", x.id))

## the day's written mail ("when": "start" at clocking in, "end" after the shift)
static func day_mail(s: Dictionary, day: int, when: String) -> void:
	var key := "%d:%s" % [day, when]
	if s.work.seen.get(key): return
	s.work.seen[key] = true
	for m in day_entry(day).get("mail", []):
		if m.get("when", "start") == when: add_mail(s, m)

## the boss's note after a shift, from how it went
static func boss_note(s: Dictionary, sh: Dictionary) -> void:
	var acc = float(sh.right) / max(1, int(sh.right) + int(sh.wrong))
	var key := "great" if acc >= 0.9 else "ok" if acc >= 0.7 else "bad"
	if sh.get("early", false): key = "early"
	if sh.get("ivyMail", false): key = "strange"
	var notes: Dictionary = d().boss_notes
	var m: Dictionary = U.pick(notes[key])
	add_mail(s, {"subject": m.subject, "body": m.body + "\n\n" + boss_name()})
