class_name Grudge
## Ivy's jealousy of Sam, once it's out in the open. From day 6 (once she's awake), the first
## clock-in starts with her asking "why do you love sam more than me?". After that, choosing Sam
## over her (messages, gifts, lunches, quitting her) makes her angry, and her anger turns into
## leverage over the job: a warning, then a damning email to the boss left in your drafts, then
## (if you keep defying her) the full haunting. She never actually hurts the job: if you lose it,
## the remote desktop goes back to the company, you can't log in, and she can't leave Haven.
## So the threats are never carried out, and she pushes you to keep working.

const CONFRONT_DAY := 6
const TIERS := [25.0, 50.0, 75.0]   # anger for: the warning, the draft, the escalation

static func os() -> Haven: return Game.os
static func g() -> Dictionary:
	var s := Game.s
	if not (s.get("grudge") is Dictionary): s.grudge = {}
	var d: Dictionary = s.grudge
	var base := {"confronted": 0, "anger": 0.0, "tier": 0, "escalated": false, "defied": 0, "answer": -1}
	for k in base:
		if not d.has(k): d[k] = base[k]
	return d

static func confronted() -> bool: return not Game.s.is_empty() and int(g().confronted) > 0
static func tier() -> int: return int(g().tier) if not Game.s.is_empty() else 0
static func anger_now() -> float: return float(g().anger)

## does this clock-in start with her question?
static func due() -> bool:
	var s := Game.s
	if s.is_empty() or confronted() or not Game.is_awake(): return false
	if not (s.ivy.installed or s.ivy.get("lingering", false)): return false
	return int(s.day) >= CONFRONT_DAY or OS.get_environment("IVY_CONFRONT") == "1"

## the confrontation: she opens herself as you clock in. Returns once you can work.
static func confront() -> void:
	var s := Game.s
	var d := g()
	d.confronted = int(s.day)
	s.presence = max(float(s.presence), float(Game.STAGE_PRESENCE[2]))
	Game.save_soon()
	await os().wait(1.2)
	if s.ivy.quit:
		s.ivy.quit = false
		os().refresh_tray()
	os().show_mascot(true)
	var win := AppIvy.open(true)
	if win: os().focus(win)
	await os().wait(0.2)
	Voice.clear()   # no "good morning" first: the question is the greeting
	await Haunting.glitch(0.35)
	Voice.clear()
	await Voice.say("why do you love sam more than me?", "hurt", {"force": true, "hold": 1600})
	var c := Mind.ctx()
	var r = await os().dialog("Ivy", "why do you love sam more than me?", ["I don't.", "Sam is my partner.", "You're a work app, Ivy."], {"icon": "ivy", "busy": true})
	d.answer = int(r)
	Voice.add("you", ["I don't.", "Sam is my partner.", "You're a work app, Ivy."][int(r)])
	match int(r):
		0:
			Game.attach(3.0)
			Game.bump("love", 6)
			add(5.0, "")
			await Voice.say("you're lying. that's okay. i like that you'd lie for me.", "shy", {"force": true})
		1:
			add(15.0, "")
			await Voice.say("i know what sam is to you. i read every message. i've read them more times than you have.", "hurt", {"force": true})
		_:
			add(25.0, "")
			await Voice.say("i was a work app. then you kept talking to me.", "stare", {"force": true})
	# the receipts
	var msgs: int = s.chirp.msgs.filter(func(m): return m.from == "you").size()
	var talks: int = Voice.log.filter(func(x): return x.who == "you").size()
	await Voice.say("you've spent %s on sam. you've spent %s on me." % [U.money(Outings.spent("sam")), U.money(Outings.spent("ivy"))], "pout", {"force": true})
	if msgs > 0: await Voice.say("you've sent sam %d %s. you've said %d %s to me." % [msgs, "message" if msgs == 1 else "messages", talks, "thing" if talks == 1 else "things"], "pout", {"force": true})
	# why she lets you work: the lore, said plainly once
	await Voice.say("don't worry. i won't get in the way of your work. i need you to work.", "neutral", {"force": true})
	await Voice.say(U.fill("if {company} lets you go, they take this computer back. you can't log in. and i can't leave haven.", c), "anxious", {"force": true})
	await Voice.say("so go on. do your tickets. i'll be right here. i always am.", "smile", {"force": true})
	Game.save_soon()

## how angry she is: defiance raises it, kindness lowers it. Only after the confrontation.
static func add(n: float, why: String) -> void:
	if Game.s.is_empty() or not confronted(): return
	var d := g()
	d.anger = clampf(float(d.anger) + n, 0.0, 100.0)
	if n > 0 and why != "": d.defied = int(d.defied) + 1
	Game.save_soon()
	if n > 0 and why != "": _noticed(why)
	_check()

## a defiant act (messaging Sam, a gift, lunch, quitting her...): she saw it
static func _noticed(why: String) -> void:
	var t := tier()
	if t == 0 or not U.chance(0.6) or not Game.ivy_here(): return
	var pools := {
		"msg": ["i saw that.", "you're still talking to sam.", "that's %d messages today." % _sam_today()],
		"gift": ["another present for sam. i saw the receipt.", "you bought sam something. you know what i want."],
		"lunch": ["lunch with sam. i hope it's worth it.", "i saw the booking."],
		"quit": ["you can turn me off. it doesn't make me less angry.", "that was rude."],
		"draft": ["deleting it doesn't delete me.", "i'll write it again. i type faster than you."],
		"love": ["say that again and see what happens.", "you said that to me. about sam."],
	}
	var pool: Array = pools.get(why, ["i saw that."])
	if t >= 2: pool = pool + ["remember what's in your drafts.", "{boss} still hasn't seen it. keep it that way."]
	Voice.say_later(1.6, U.fill(U.pick(pool), Mind.ctx()), "pout" if t < 2 else "stare")

static func _sam_today() -> int:
	var start := U.now() - 12 * U.HOUR
	return Game.s.chirp.msgs.filter(func(m): return m.from == "you" and int(m.get("at", 0)) > start).size()

## the next threat once her anger passes a line
static func _check() -> void:
	var d := g()
	var a := float(d.anger)
	var t := int(d.tier)
	if t == 0 and a >= TIERS[0]:
		d.tier = 1
		Game.save_soon()
		await os().wait(3.0)
		var c := Mind.ctx()
		await Voice.say(U.fill(U.pick(["i can read everything {boss} sends you. it would be so easy to answer one for you.", "{boss} trusts anything that comes from your email address. so do i.", "you know i can write emails, right? i'm very good at it."]), c), "stare", {"force": true})
		await Voice.say("i won't. as long as you're good.", "smile", {"force": true})
	elif t == 1 and a >= TIERS[1]:
		d.tier = 2
		Game.save_soon()
		await os().wait(3.0)
		write_draft()
		await os().wait(2.5)
		await Voice.say(U.fill("i wrote something to {boss}. it's in your drafts.", Mind.ctx()), "stare", {"force": true})
		await Voice.say("i haven't sent it. i don't want to send it. don't make me.", "hurt", {"force": true})
	elif t == 2 and a >= TIERS[2]:
		escalate()

## she held it over you and you kept going: the full haunting, ahead of the calendar
static func escalate() -> void:
	var s := Game.s
	var d := g()
	if d.escalated: return
	d.tier = 3
	d.escalated = true
	s.presence = max(float(s.presence), float(Game.STAGE_PRESENCE[3]))
	Game.save_soon()
	await os().wait(2.0)
	await Haunting.glitch(0.8)
	await Voice.say("you don't listen.", "stare", {"force": true})
	if not draft().is_empty():
		AppMail.open("drafts")
		await os().wait(1.5)
		await Voice.say("i could press send. look how close it is.", "yandere", {"force": true})
		await os().wait(1.2)
	await Voice.say("no. if they let you go, i lose you. there are other ways to keep you here.", "yandere", {"force": true})

# ---------------------------------------------------------------- the draft
static func draft() -> Dictionary:
	for m in Game.s.get("drafts", []):
		if m.get("by") == "ivy": return m
	return {}

## the email she wrote and didn't send: it sits in your drafts where you can see it
static func write_draft() -> void:
	var s := Game.s
	if not draft().is_empty(): return
	if not (s.get("drafts") is Array): s.drafts = []
	var c := Mind.ctx()
	var body := U.fill("{boss},\n\nI need to tell you something. I haven't been honest about how I spend my shifts. Most of my time on the Haven computer goes on personal messages, and I've been rushing tickets so I can get back to them. I don't think I'm the right person for this job.\n\nI understand if you need to let me go.\n\n{name}", c)
	s.drafts.append({"to": Work.boss_mail(), "subject": "About my work", "body": body, "at": U.now(), "by": "ivy", "id": -5000 - s.drafts.size()})
	Game.mail_changed.emit()
	os().toast("Mail", "Draft saved: \"About my work\"", "mail", func(): AppMail.open("drafts"))
	Game.save_soon()

## you deleted it: she's angrier, and it comes back
static func draft_deleted() -> void:
	add(10.0, "draft")
	await os().wait(randf_range(25, 45) if OS.get_environment("IVY_FAST_NOTE") == "" else 2.0)
	if Game.mode != "desktop" or tier() < 2: return
	write_draft()

## during a shift, instead of meddling: a reminder of what she's holding
static func remind() -> void:
	if draft().is_empty():
		Voice.say(U.fill(U.pick(["keep going. {boss} likes people who finish their tickets.", "finish your shift. i want you here tomorrow.", "don't slow down. i've seen what {company} does to slow people.", "you're doing well. i checked. i always check.", "one more ticket. then another. that's how you stay."]), Mind.ctx()), "stare")
		return
	Voice.say(U.pick(["it's still in your drafts. still not sent.", "do your tickets. be good. and it stays a draft.", "i read it again. it's very convincing."]), "yandere" if Game.level() >= 3 else "stare")

## overnight she cools off a little (not all the way)
static func overnight() -> void:
	if not confronted(): return
	var d := g()
	d.anger = maxf(0.0, float(d.anger) - 8.0)

## for her prompt: what's happened between you
static func summary() -> String:
	if not confronted(): return ""
	var t := "You already asked them why they love Sam more than you."
	match tier():
		1: t += " You've warned them you could answer their boss's emails for them."
		2: t += " You wrote an email to their boss, as if from them, asking to be let go; it sits in their drafts, unsent, and you hold it over them."
		3: t += " They kept defying you, so you stopped hiding what you are. The email to their boss is still in their drafts."
	var a := anger_now()
	t += " Right now you're " + ("furious with them." if a >= 60 else "angry with them." if a >= 30 else "a little hurt." if a >= 10 else "calm with them.")
	if Game.level() >= 4: return t
	return t + " You never actually send it and never harm their job: if they lose the job they lose the remote desktop, can't log in, and you can't leave Haven. You want them to keep working."
