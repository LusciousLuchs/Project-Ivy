class_name Work
## The remote job. HavenOS came from the employer: the player works shifts in the Work app
## (sorting messages, typing up scanned forms, reviewing posts, spotting duplicates) and is
## paid into a HavenPay wallet. The job's rules and task pools live in data/work.json; the
## day-by-day mail and team chat are story (data/story.json).

static var data: Dictionary = {}

static func d() -> Dictionary:
	if data.is_empty():
		data = JSON.parse_string(FileAccess.get_file_as_string("res://data/work.json"))
	return data

static func company() -> String: return d().get("company", "Lumen Data")
static func boss_name() -> String: return d().boss.name
static func boss_mail() -> String: return d().boss.mail
static func quota() -> int: return int(d().get("quota", 10))
static func pay_right() -> int:   ## per correct task: the grade's pay plus raises
	var w: Dictionary = Game.s.get("work", {}) if not Game.s.is_empty() else {}
	var gs: Array = d().get("grades", [])
	var g := clampi(int(w.get("grade", 0)), 0, max(0, gs.size() - 1))
	return (int(gs[g].pay) if gs.size() else int(d().pay.right)) + int(w.get("raise", 0))
static func title() -> String:
	var gs: Array = d().get("grades", [])
	return str(gs[clampi(int(Game.s.work.get("grade", 0)), 0, gs.size() - 1)].title) if gs.size() else "Data Associate"
static func pay_speed() -> int: return int(d().pay.get("speed", 50))
static func limit(kind: String) -> int: return int(d().get("limits", {}).get(kind, 60))
static func ivy_queue(s: Dictionary) -> bool:   ## the queue runs through Ivy's chat (from a week in)
	return int(s.day) >= int(d().get("ivyQueue", {}).get("fromDay", 8)) and Game.ivy_on()
static func pay_shift() -> int:   ## the fixed payout for a whole shift, by grade
	var gs: Array = d().get("grades", [])
	var g := clampi(int(Game.s.get("work", {}).get("grade", 0)), 0, max(0, gs.size() - 1))
	return int(gs[g].get("shift", d().pay.get("shift", 8000))) if gs.size() else int(d().pay.get("shift", 8000))
static func pay_complete() -> int: return int(d().pay.get("complete", d().pay.get("bonus", 1500)))
static func pay_perfect() -> int: return int(d().pay.get("perfect", 3000))

## what Ivy says while you work once the haunting has begun, by stage 1..4 (index 0..3)
## what she says during a shift, by stage (2, 3, 4...). She wants you to keep this job: it's how you keep logging in.
const IVY_AT_WORK := [
	["are you almost done? i'm not rushing you. i'm just asking.", "you look serious when you work. it's cute.", "how many tasks left? i'm counting with you."],
	["you've been looking at {company} for ages. i'm right here, you know.", "does {boss} ever say nice things to you? i would.", "keep going. you're good at this. i like you being good at this."],
	["{boss} doesn't care about you. i read the emails. but finish your tickets anyway.", "if they let you go, they take the computer back. so don't let them.", "work. i'll wait. i'm very good at waiting."],
	["i'd never touch your answers. i need them to keep you.", "keep earning. keep logging in. that's how you stay with me.", "every ticket you close is another day i get to have you."],
]

static func today() -> String:
	return U.date_key()

## can a new shift start now? (one each workday; IVY_WORK_ANYTIME=1 for testing)
static func can_start(s: Dictionary) -> bool:
	if s.work.on: return false
	return OS.get_environment("IVY_WORK_ANYTIME") == "1" or int(s.work.get("doneDay", 0)) != int(s.day)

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

## today's tasks: the day's written ones first, then a mix from the pools (chats from day 1, cases from day 2,
## odd posts once the story is under way)
static func make_shift(day: int) -> Array:
	var tasks: Array = []
	var e := day_entry(day)
	for t in e.get("tasks", []): tasks.append(t.duplicate(true))
	var pool: Dictionary = d().pool
	var sorts := U.shuffled(pool.sort)
	var reviews := U.shuffled(pool.review)
	var lv := Game.level()
	var odd: Array = U.shuffled(d().get("odd", []).filter(func(o): return lv >= int(o.get("stageMin", 1))))
	var kinds := ["sort", "chat", "entry", "review", "case", "sort", "match", "review", "chat", "sort", "case", "entry"] if day > 1 \
		else ["sort", "review", "chat", "entry", "sort", "match", "review", "sort", "entry", "sort"]
	var i := 0
	while tasks.size() < quota():
		var k: String = kinds[(i + day) % kinds.size()] if day > 1 else kinds[i % kinds.size()]
		i += 1
		match k:
			"sort": if sorts.size(): tasks.append(sorts.pop_back().duplicate(true))
			"review":
				if odd.size() and U.chance(0.25 + 0.15 * lv):
					var o: Dictionary = odd.pop_back().duplicate(true)
					o.type = "review"
					o.odd = true
					tasks.append(o)
				elif reviews.size(): tasks.append(reviews.pop_back().duplicate(true))
			"entry": tasks.append(make_entry())
			"match": tasks.append(make_match())
			"case": tasks.append(make_case())
			"chat": tasks.append(make_chat())
	var head := tasks.slice(0, e.get("tasks", []).size())
	var rest := tasks.slice(head.size())
	if day > 1: rest.shuffle()
	return head + rest

# ---------------------------------------------------------------- customer chats
static func make_chat() -> Dictionary:
	var used: Array = Game.s.work.get("chatsSeen", [])
	var all: Array = d().get("chats", [])
	var fresh := all.filter(func(c): return not used.has(c.id))
	if fresh.is_empty():
		used.clear()
		fresh = all
	var c: Dictionary = U.pick(fresh).duplicate(true)
	used.append(c.id)
	Game.s.work.chatsSeen = used
	return {"type": "chat", "chat": c.id, "customer": c.customer if str(c.get("customer", "")) != "" else _fake_name(), "step": 0,
		"patience": max(2, 4 + int(c.get("mood", 0))), "breach": "", "done": false, "helped": false, "log": [{"who": "them", "text": c.opening}]}

static func chat_def(t: Dictionary) -> Dictionary:
	for c in d().get("chats", []):
		if c.id == t.get("chat", ""): return c
	return {}

# ---------------------------------------------------------------- cases: a claim checked against the account on file
static func make_case() -> Dictionary:
	var cd: Dictionary = d().case
	var name := _fake_name()
	var dob := _fake_date()
	var acct := _fake_account()
	var mail := "%s.%s@%s" % [name.split(" ")[0].to_lower(), name.split(" ")[1].to_lower(), U.pick(["mailbox.net", "post.org", "inbox.com", "webmail.co"])]
	var hist: Array = []
	for k in 5:
		hist.append({"date": "%02d/%02d" % [randi_range(1, 28), 6 - k if 6 - k > 0 else 1], "what": U.pick(cd.merchants), "amount": "%d.%02d" % [randi_range(3, 120), U.pick([0, 49, 99, 50])], "note": ""})
	var pickn := randi_range(0, hist.size() - 1)
	var ch: Dictionary = hist[pickn]
	var claim := {"Name": name, "Date of birth": dob, "Account": acct, "Charge": "%s on %s" % [ch.what, ch.date], "Amount": "$" + str(ch.amount), "Reason": U.pick(cd.why)}
	var from := mail
	var flaw: String = "" if U.chance(0.4) else U.pick(cd.reasons.keys())
	match flaw:
		"amount": claim.Amount = "$%d.%02d" % [int(float(ch.amount)) + randi_range(20, 90), randi_range(0, 99)]
		"name":
			var parts := name.split(" ")
			claim.Name = "%s %s" % [U.pick(d().names.first.filter(func(f): return f != parts[0])), parts[1]]
		"dob": claim["Date of birth"] = dob.substr(0, 6) + str(int(dob.substr(6)) + randi_range(1, 9))
		"refunded": hist.insert(0, {"date": ch.date, "what": "Refund: " + str(ch.what), "amount": "-" + str(ch.amount), "note": "refund"})
		"email": from = "%s.%s%d@%s" % [name.split(" ")[0].to_lower(), name.split(" ")[1].substr(0, 1).to_lower(), randi_range(10, 99), U.pick(["quickmail.biz", "fastinbox.ru", "mail-secure.co"])]
		"missing": claim.Charge = "%s on %02d/%02d" % [U.pick(cd.merchants), randi_range(1, 28), randi_range(7, 12)]
	return {"type": "case", "claim": claim, "from": from, "account": {"Name": name, "Date of birth": dob, "Account": acct, "Email": mail}, "history": hist,
		"answer": "approve" if flaw == "" else "deny", "flaw": flaw,
		"body": "Hi, I'm writing about %s. %s. Please refund %s to my card. Thanks, %s" % [claim.Charge, claim.Reason, claim.Amount, claim.Name.split(" ")[0]]}

## things that come back later: a fraudulent refund you approved, a fair one you denied
static func later(s: Dictionary, kind: String, t: Dictionary) -> void:
	var l: Array = s.work.get("later", [])
	l.append({"due": int(s.day) + randi_range(1, 3), "kind": kind, "when": int(s.day), "claim": "%s, %s" % [t.claim.Name, t.claim.Amount], "flaw": str(d().case.reasons.get(t.flaw, "")), "amount": t.claim.Amount})
	s.work.later = l

## each morning: what came back today
static func morning(s: Dictionary) -> void:
	var l: Array = s.work.get("later", [])
	var keep := []
	for x in l:
		if int(x.due) > int(s.day):
			keep.append(x)
			continue
		var c := {"when": x.when, "claim": x.claim, "flaw": x.flaw}
		if x.kind == "fraud":
			var m: Dictionary = d().case.fraud
			add_mail(s, {"subject": m.subject, "body": U.fill(m.body, c)})
			var cents := int(round(float(str(x.amount).trim_prefix("$")) * 100.0 * 0.25))
			Game.pay(-cents, "%s: correction for a fraudulent refund (day %d)" % [company(), int(x.when)])
			s.work.rating = max(0.0, float(s.work.rating) - 4.0)
		else:
			var m2: Dictionary = d().case.wrongDeny
			add_mail(s, {"subject": m2.subject, "body": U.fill(m2.body, c)})
			s.work.rating = max(0.0, float(s.work.rating) - 2.0)
	s.work.later = keep

## the weekly review (after the shift on every 7th day): promotion, raise, or a warning
static func weekly_review(s: Dictionary) -> String:
	var wk: Dictionary = s.work
	var week: Array = wk.history.filter(func(h): return int(h.day) > int(s.day) - 7)
	var right := 0
	var done := 0
	var fast := 0
	for h in week:
		right += int(h.right)
		done += int(h.right) + int(h.wrong)
		fast += int(h.get("fast", 0))
	var acc: float = float(right) / max(1, done)
	var used := int(wk.get("assistWeek", 0))
	var r: Dictionary = d().reviews
	var a: Dictionary = d().assist
	var kind := "raise"
	if acc >= 0.88 and fast >= done * 0.6: kind = "promote"
	elif acc < 0.7: kind = "final" if wk.get("warned", false) else "warn"
	if kind == "promote" and int(wk.get("grade", 0)) >= d().grades.size() - 1: kind = "raise"
	match kind:
		"promote":
			wk.grade = int(wk.get("grade", 0)) + 1
			wk.warned = false
		"raise":
			wk.raise = int(wk.get("raise", 0)) + 10
			wk.warned = false
		"warn": wk.warned = true
	var c := {"acc": roundi(acc * 100), "fast": fast, "done": done, "title": title(), "pay": U.money(pay_right()),
		"assist": (str(a.reviewUse) if used >= 5 else str(a.reviewNoUse)) % used}
	var m: Dictionary = r[kind]
	add_mail(s, {"subject": m.subject, "body": U.fill(m.body, c)})
	wk.assistWeek = 0
	return kind

## Ivy's own tasks, slipped into the queue once she's spreading
static func ivy_task(lv: int, s: Dictionary) -> Dictionary:
	var name: String = s.player.name
	if U.chance(0.5):
		return {"type": "sort", "from": "ivy@haven.local", "subject": U.pick(["please look at me", "not work. me.", "re: re: re: you"]),
			"body": U.pick(["this isn't a ticket. it's me. you can file it under whatever you want. file it under love.", "%s. you've sorted 400 messages this week and none of them were mine. sort this one." % name, "i'm in the queue now. i'm in every queue."]),
			"answer": "Spam", "ivy": true}
	return {"type": "review", "author": "@ivy", "text": U.pick(["%s works at %s from a little room with my icon on the desktop. they're mine. say hi." % [name, company()], "if anyone here talks to %s, i'll know." % name, "does anyone else's computer love them back?"]),
		"answer": "remove", "ivy": true, "why": "It's about a user's private life, or it's a threat."}

static func check(task: Dictionary, given) -> bool:
	match task.type:
		"chat": return bool(task.get("helped", false)) and str(task.get("breach", "")) == ""
		"case":
			if task.answer == "approve": return str(given) == "approve"
			return str(given) == "deny:" + str(task.flaw)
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
	if m.has("act"): x.act = m.act   # a button on it (Takeover)
	if x.from == boss_name() and m.get("by", "") != "ivy":   # the boss writes properly, whatever case your name was typed in
		x.body = str(x.body).left(1).to_upper() + str(x.body).substr(1)
		x.subject = str(x.subject).left(1).to_upper() + str(x.subject).substr(1)
	s.mail.append(x)
	while s.mail.size() > 150: s.mail.pop_front()
	Game.mail_changed.emit()
	if Game.os: Game.os.toast("Mail", "%s: %s" % [x.from, x.subject], "mail", func(): Game.os.open_app("mail", x.id))

## the boss's note after a shift, from how it went
static func boss_note(s: Dictionary, sh: Dictionary) -> String:
	var acc = float(sh.right) / max(1, int(sh.right) + int(sh.wrong))
	var key := "great" if acc >= 0.9 else "ok" if acc >= 0.7 else "bad"
	if sh.get("early", false): key = "early"
	if sh.get("ivyMail", false): key = "strange"
	var notes: Dictionary = d().boss_notes
	var m: Dictionary = U.pick(notes[key])
	add_mail(s, {"subject": m.subject, "body": m.body + "\n\n" + boss_name()})
	return key
