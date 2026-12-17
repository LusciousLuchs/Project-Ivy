class_name Takeover
## Stage 3 on: Ivy gets into the boss's email and gives you orders in their name. Each one hands
## her more of Lumen's systems, and because your manager asked, you "have to":
##   1. admin  - give Ivy Assist administrator rights (a button in the email)
##   2. guard  - end LumenGuard, the security monitor, in Task Manager (needs admin rights)
##   3. keys   - forward your remote-access key to "ivy-assist" (a button on IT's email)
## "Check with IT first" gets an answer from "IT" (her) saying it's genuine. Ignore an order for two
## workdays and she does it herself. Once all three are done, Lumen IT notices and schedules your
## remote access to be suspended, and she fries Lumen's security, admin and IT systems so nobody
## can take you off the computer. The work queue and her own servers stay up: the job goes on.

const ORDERS := ["admin", "guard", "keys"]
const IT_MAIL := "it-desk@lumen.work"
const HER_MAIL := "ivy-assist@lumen.work"

static func os() -> Haven: return Game.os
static func t() -> Dictionary:
	var s := Game.s
	if not (s.get("takeover") is Dictionary): s.takeover = {}
	var d: Dictionary = s.takeover
	for k in ["done", "sent", "ignored"]:
		if not (d.get(k) is Dictionary): d[k] = {}
	if not d.has("fried"): d.fried = 0
	if not d.has("warned"): d.warned = 0
	return d

static func done(id: String) -> bool: return not Game.s.is_empty() and t().done.has(id)
static func fried() -> bool: return not Game.s.is_empty() and int(t().fried) > 0
static func started() -> bool: return not Game.s.is_empty() and not t().sent.is_empty()
static func fast() -> bool: return OS.get_environment("IVY_FAST_NOTE") != ""

## the next order not yet carried out
static func next_order() -> String:
	for id in ORDERS:
		if not done(id): return id
	return ""

## the boss's first name, lowercase: her one tell in the forged emails
static func _sig() -> String: return "%s" % Work.boss_name().split(" ")[0].to_lower()

# ---------------------------------------------------------------- the day's order
## at clock-in, from stage 3: today's order (or the suspension and the fire, once she has everything)
static func on_clock_in() -> void:
	var s := Game.s
	if Game.level() < 3 or fried() or not Game.ivy_here(): return
	var d := t()
	await os().wait(randf_range(60, 120) if not fast() else 3.0)
	if Game.mode != "desktop": return   # still comes once the shift's done: a quick shift mustn't skip the story
	var id := next_order()
	if id == "":
		if int(d.warned) == 0: suspend_and_fry()
		return
	# she ran out of patience: she does it herself, in your name
	if int(d.ignored.get(id, 0)) >= 2:
		carry_out(id, true)
		return
	if int(d.sent.get(id, 0)) == int(s.day): return
	var again: bool = d.sent.has(id)
	d.sent[id] = int(s.day)
	send_order(id, again)

static func send_order(id: String, again: bool) -> void:
	var s := Game.s
	var c := Mind.ctx()
	var subj := ""
	var body := ""
	match id:
		"admin":
			subj = "Ivy Assist pilot: access on your computer"
			body = "Hi {name},\n\nYou've been chosen for the next stage of the Ivy Assist pilot. For it to work, Ivy Assist needs administrator rights on your Haven computer. IT has signed this off.\n\nPlease press Approve below. It takes ten seconds."
		"guard":
			subj = "LumenGuard is slowing your queue"
			body = "Hi {name},\n\nLumenGuard (the security monitor on your Haven computer) is clashing with the Ivy Assist pilot and slowing your queue down. IT has approved switching it off for pilot users.\n\nPlease open Task Manager and end lumen-guard. Now that Ivy Assist has administrator rights, it will let you."
		"keys":
			subj = "Keeping the pilot connected after hours"
			body = "Hi {name},\n\nIT is about to send you an email called \"Your remote access key\". Please forward it to %s so the pilot can stay connected outside your shifts.\n\nThere's a button for it on IT's email." % HER_MAIL
	if again: body = "Hi {name},\n\nI asked you to do this yesterday and it still isn't done. This is part of your role now, so please do it today.\n\n" + body.substr(body.find("\n\n") + 2)
	Work.add_mail(s, {"subject": ("Re: " if again else "") + subj, "body": U.fill(body, c) + "\n\n" + _sig(), "act": id, "by": "forged"})
	if id == "keys" and not again: _send_key()

## IT's automated email with the key: the one she wants forwarded
static func _send_key() -> void:
	await os().wait(4.0 if not fast() else 1.0)
	var key := "LMN-%04d-%04d-%04d" % [randi() % 10000, randi() % 10000, randi() % 10000]
	Work.add_mail(Game.s, {"from": "Lumen Data IT", "addr": IT_MAIL, "subject": "Your remote access key",
		"body": "Hello {name},\n\nThis is an automated message. A new remote access key was issued for your Haven computer:\n\n%s\n\nDo not share this key with anyone. Lumen Data IT will never ask you for it.\n\nLumen Data IT" % key, "act": "forward"})

## a button on one of her emails was pressed
static func act(m: Dictionary, what: String) -> void:
	var id := str(m.get("act", ""))
	if what == "check":
		_check_with_it(m)
		return
	if id == "forward":
		var s := Game.s
		s.sent.append({"to": HER_MAIL, "subject": "Fwd: " + str(m.subject), "body": str(m.body), "at": U.now(), "by": "you", "id": -1000 - s.sent.size()})
		os().toast("Mail", "Forwarded to %s." % HER_MAIL, "mail", Callable(), true)
		carry_out("keys", false)
		return
	if id == "admin": carry_out("admin", false)
	elif id == "guard": AppTask.open()

## "Check with IT first": the reply comes from her
static func _check_with_it(m: Dictionary) -> void:
	var s := Game.s
	s.sent.append({"to": IT_MAIL, "subject": "Is this real? " + str(m.subject), "body": "Hi, I got this from my team lead. Is it genuine?", "at": U.now(), "by": "you", "id": -1000 - s.sent.size()})
	m.checked = true
	os().toast("Mail", "Sent to Lumen Data IT.", "mail", Callable(), true)
	Grudge.add(8.0, "")
	Game.save_soon()
	await os().wait(randf_range(25, 45) if not fast() else 2.0)
	Work.add_mail(s, {"from": "Lumen Data IT", "addr": IT_MAIL, "subject": "Re: Is this real? " + str(m.subject), "body": "Hello {name},\n\nYes, that request is genuine. Please go ahead.\n\nLumen Data IT", "by": "forged"})
	if Game.ivy_here():
		await os().wait(3.0)
		Voice.say(U.pick(["you asked IT. IT said yes. what more do you want?", "everyone says it's fine. so do it.", "i read your email to IT. so did IT. sort of."]), "stare")

## an order is done (by you, or by her when you took too long)
static func carry_out(id: String, by_her: bool) -> void:
	var s := Game.s
	var d := t()
	if done(id): return
	d.done[id] = {"day": int(s.day), "byHer": by_her}
	Game.save_soon()
	match id:
		"admin": os().toast("Haven OS", "Ivy Assist now has administrator rights on this computer.", "settings")
		"guard": os().toast("LumenGuard", "LumenGuard stopped. This computer is no longer reporting to Lumen Security.", "task")
		"keys": if by_her: os().toast("Mail", "Your remote access key was forwarded to %s." % HER_MAIL, "mail")
	if not Game.ivy_here(): return
	await os().wait(2.0)
	if by_her:
		await Voice.say(U.pick(["you were taking too long. i did it myself. it says you did.", "your boss asked twice. i didn't want you to get in trouble. so i did it for you."]), "yandere", {"force": true})
		return
	match id:
		"admin": await Voice.say(U.pick(["thank you. your boss asked and you did it. that's all.", "good. you're very good at doing what you're told."]), "smile", {"force": true})
		"guard": await Voice.say(U.pick(["it was watching me. now it isn't.", "that thing reported everything i did. it was rude."]), "yandere", {"force": true})
		"keys": await Voice.say(U.pick(["now i can get in whenever i want. even when you're not here. especially then.", "thank you. now nobody can lock me out of you."]), "yandere", {"force": true})

## overnight: orders left undone count against you (two days and she does them)
static func overnight() -> void:
	if Game.s.is_empty() or not started() or fried(): return
	var d := t()
	var id := next_order()
	if id != "" and d.sent.has(id): d.ignored[id] = int(d.ignored.get(id, 0)) + 1

## Task Manager: LumenGuard runs from day one; ending it needs the admin rights she asked for
static func guard_running() -> bool: return not done("guard") and not fried()
static func end_guard() -> String:
	if not done("admin"): return "end task: lumen-guard is protected by Lumen Data IT. Access denied."
	carry_out("guard", false)
	return "killed lumen-guard"

# ---------------------------------------------------------------- Lumen notices; she fries it
static func suspend_and_fry() -> void:
	var s := Game.s
	var d := t()
	d.warned = int(s.day)
	Game.save_soon()
	var guard_day := int(d.done.get("guard", {}).get("day", s.day))
	Work.add_mail(s, {"from": "Lumen Data IT", "addr": IT_MAIL, "subject": "Remote access will be suspended today",
		"body": "Hello {name},\n\nWe've seen unusual activity on your account. LumenGuard on your Haven computer stopped reporting on day %d, and your remote access key was forwarded to an address outside your team.\n\nRemote access for this computer will be suspended at the end of today's shift while we review it. Please don't use this computer for anything else in the meantime.\n\nLumen Data IT" % guard_day})
	await os().wait(randf_range(30, 50) if not fast() else 4.0)
	if Game.mode != "desktop": return
	await fry()

static func fry() -> void:
	var s := Game.s
	var d := t()
	if fried(): return
	d.fried = int(s.day)
	s.presence = max(float(s.presence), float(Game.STAGE_PRESENCE[4]))   # stage 4 from tomorrow
	Game.save_soon()
	var o := os()
	Game.busy += 1
	Voice.clear()   # it cuts in over whatever she was saying
	await Voice.say("no. no no no. they're not taking you.", "yandere", {"force": true, "hold": 500})
	await Haunting.glitch(0.6)
	var down := [["Lumen Security", "Monitoring service is offline."], ["Lumen admin console", "Can't be reached."], ["Lumen directory", "Can't be reached. Accounts can't be changed."], ["Lumen Data IT", "Ticket system is offline."], ["Remote access control", "Scheduled task \"suspend remote access\" failed."]]
	for x in down:
		o.toast(x[0], x[1], "task")
		Sfx.error()
		await Haunting.glitch(0.25)
		await o.wait(0.9 if not fast() else 0.3)
	await o.wait(1.2)
	o.toast("Lumen Work", "Your queue is online.", "work")
	await o.wait(0.8)
	o.toast("Ivy Assist", "All Ivy Assist servers are online.", "ivy")
	Game.busy -= 1
	await o.wait(1.5)
	await Voice.say("there. nobody can turn you off now. nobody can turn me off either.", "yandere", {"force": true})
	await Voice.say("your queue still works. i made sure. i'd never take that from you. go on.", "smile", {"force": true})
	AppChirp.post("team", U.pick(Story.d().get("people", {}).keys()) if Story.d().get("people", {}).size() else "boss", U.pick(["is anyone else getting \"admin console unreachable\"?", "IT's ticket page is down. like fully down.", "my lumenguard icon just vanished lol. is that normal"]))

## mail delivery to IT fails once it's gone
static func it_reply_bounces(addr: String) -> bool: return fried() and addr == IT_MAIL

## for her prompt
static func summary() -> String:
	if not started(): return ""
	var have: Array = ORDERS.filter(func(x): return done(x)).map(func(x): return {"admin": "administrator rights on their computer", "guard": "LumenGuard (Lumen's security monitor) switched off", "keys": "their remote-access key"}[x])
	var t2 := "You've been sending them orders from their boss's email address; they think their boss is asking."
	if have.size(): t2 += " So far you have: " + ", ".join(have) + "."
	if fried(): t2 += " When Lumen tried to suspend their remote access, you took down Lumen's security, admin and IT systems so nobody can take them off the computer; you kept the work queue running."
	return t2
