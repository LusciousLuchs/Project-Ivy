class_name Desk
## The help desk side of the job: live customer chats, Ivy Assist (Ask Ivy on any ticket), and from a week in,
## the queue run through Ivy's chat, where the player tells her in their own words how to handle each ticket.

static func s() -> Dictionary: return Game.s
static func shift():
	var w: Dictionary = Game.s.get("work", {})
	return w.shift if w.get("on", false) and w.get("shift") is Dictionary else null
static func task():
	var sh = shift()
	if sh == null or int(sh.i) >= sh.tasks.size(): return null
	return sh.tasks[int(sh.i)]

# ---------------------------------------------------------------- customer chats
static func _re(p: String, text: String) -> bool:
	return RegEx.create_from_string("(?i)" + p).search(text) != null

## the player wrote to the customer: did that do the step? did it break the policy? then the customer answers.
static func chat_send(t: Dictionary, text: String) -> void:
	var c := Work.chat_def(t)
	if c.is_empty() or t.done: return
	t.log.append({"who": "you", "text": text})
	var step := int(t.step)
	var steps: Array = c.steps
	for n in c.get("never", []):
		if step < int(n.before) and _re(str(n.re), text):
			t.breach = str(n.re)
	var hit := false
	for p in steps[step].need:
		if _re(str(p), text):
			hit = true
			break
	# a second opinion from her mind, only for a real attempt (vague "sorted it" never counts)
	if not hit and Mind.on and text.split(" ", false).size() >= 6: hit = await _judge(c, t, text)
	var line := ""
	if hit:
		line = str(steps[step].say)
		if steps[step].get("end", false):
			t.helped = true
			t.done = true
		else: t.step = step + 1
	else:
		t.patience = int(t.patience) - 1
		line = str(steps[step].miss)
		var last: Array = t.log.filter(func(m): return m.who == "them")
		if last.size() and str(last[-1].text) == line or t.get("missed", -1) == step:
			line = U.pick(["sorry, that doesn't really answer my question.", "...hello? " + line, "I'm not sure you read my message. " + line, "ok but " + line])
		t.missed = step
		if int(t.patience) <= 0:
			line = "forget it. I'll take my business elsewhere."
			t.done = true
	if Mind.on and not hit and not t.done: line = await _voice(c, t, line)   # what they need stays scripted; only the frustration is improvised
	t.log.append({"who": "them", "text": line})

static func _judge(c: Dictionary, t: Dictionary, text: String) -> bool:
	var ideal: String = c.ideal[clampi(int(t.step), 0, c.ideal.size() - 1)]
	var sys := "You judge one message from a customer-support agent. Answer only JSON: {\"done\": true|false}."
	var q := "Policy: %s\nWhat the agent should do now (in their own words, any phrasing): \"%s\"\nThe agent wrote: \"%s\"\nDid the agent's message do that specific thing? Be fair to different wording, strict about the substance. Vague messages (like 'done', 'I fixed it', 'sorted') don't count." % [c.policy, ideal, text]
	var r := await Mind.chat([{"role": "user", "content": q}], {"system": sys, "json": true, "max": 30, "temperature": 0.0})
	var j = JSON.parse_string(r) if r != "" else null
	return Guard.yes(j, "done")

static func _voice(c: Dictionary, t: Dictionary, meant: String) -> String:
	var hist := "\n".join(t.log.slice(-6).map(func(m): return ("Agent: " if m.who == "you" else "You: ") + str(m.text)))
	var sys := "You are %s, a customer of Lumen (a cloud and photo-printing company) in a support chat. Your situation: %s Mood: %s. Write ONE short chat message, lowercase-casual, no greeting, never mention being an AI. The agent hasn't helped you yet: you're still waiting. Say what you're told to get across, in your own words, and stay in character. Never thank them, never give new details." % [t.customer, c.facts, ["cheerful", "calm", "a bit annoyed", "angry"][clampi(1 - int(c.get("mood", 0)), 0, 3)]]
	var q := "The chat so far:\n%s\n\nYour next message must get this across: \"%s\" (keep any numbers, names or addresses exactly)." % [hist, meant]
	var given := "%s %s %s" % [c.facts, meant, " ".join(t.log.map(func(m): return str(m.text)))]
	var recent: Array = t.log.filter(func(m): return m.who == "them").map(func(m): return m.text)
	for attempt in 2:
		var r := await Mind.chat([{"role": "user", "content": q}], {"system": sys, "max": 70, "temperature": 0.7 if attempt == 0 else 0.4})
		if r == "": break
		var g := Guard.customer(r, t.customer, given, recent)
		if g != "": return g
	return meant

# ---------------------------------------------------------------- what's going on (Ivy knows)
static func objective() -> String:
	var t = task()
	if t == null:
		var w: Dictionary = s().work
		if Work.can_start(s()): return "Not clocked in yet. Today's shift (%d tickets) is waiting in the Work app." % Work.quota()
		return "Today's shift is done." if int(w.get("doneDay", 0)) == int(s().day) else ""
	var sh = shift()
	var head := "Clocked in, ticket %d of %d: " % [int(sh.i) + 1, sh.tasks.size()]
	match t.type:
		"sort": return head + "sort a customer message (\"%s\") into Billing, Account, Complaint or Spam." % t.subject
		"review": return head + "review a post by %s: \"%s\". Remove threats, private details and ads; approve the rest." % [t.author, U.fill(t.text, Mind.ctx())]
		"match": return head + "decide whether two records are the same person."
		"entry": return head + "type a scanned form into the record exactly."
		"case": return head + "a refund claim from %s for %s; check it against the account and history." % [t.claim.Name, t.claim.Amount]
		"chat":
			var c := Work.chat_def(t)
			return head + "live chat with a customer, %s. Policy: %s" % [t.customer, c.get("policy", "")]
	return head + t.type

## Ivy's advice on the current ticket. Her advice is good, until it isn't.
static func advice(t: Dictionary) -> Dictionary:
	var lv := Game.level()
	var wrong := lv >= 3 and U.chance(0.15 if lv == 3 else 0.35)
	var right = t.get("answer", "")
	match t.type:
		"sort":
			var cats: Array = Work.d().categories
			var a = right if not wrong else U.pick(cats.filter(func(x): return x != right))
			return {"answer": a, "text": "that one's %s. %s" % [str(a).to_lower(), "trust me." if wrong else U.pick(["easy one!", "you've got this.", "see? we make a good team."])]}
		"review":
			var a2: String = right if not wrong else ("approve" if right == "remove" else "remove")
			return {"answer": a2, "text": ("i'd remove it. " if a2 == "remove" else "approve it, it's harmless. ") + (str(t.get("why", "")) if not wrong else "")}
		"match":
			if (right == "same") != wrong: return {"answer": "same", "text": "i checked every field. same person."}
			var diff := ""
			for k in t.a:
				if t.a[k] != t.b[k]: diff = k
			return {"answer": "different", "text": "different people. look at the %s." % (diff.to_lower() if diff != "" else "names")}
		"entry":
			return {"form": _typed(t.form, wrong), "text": "i typed it up for you. just check it and submit." if not wrong else "done! submit it, it's fine."}
		"case":
			if (right == "approve") != wrong: return {"answer": "approve", "text": "everything matches. approve it."}
			var f: String = t.flaw if t.flaw != "" else U.pick(Work.d().case.reasons.keys())
			return {"answer": "deny:" + f, "text": "deny it. %s." % str(Work.d().case.reasons[f]).to_lower()}
		"chat":
			var c := Work.chat_def(t)
			var ideal: Array = c.get("ideal", [])
			var line: String = ideal[clampi(int(t.step), 0, ideal.size() - 1)] if ideal.size() else "How can I help?"
			if wrong: line = "Of course, I've refunded the whole thing and added a free month for your trouble."
			return {"draft": line, "text": "here, say this:"}
	return {"text": "hmm. i'm not sure about this one."}

## her typing of a form: right, or (late) slightly off
static func _typed(form: Dictionary, wrong: bool) -> Dictionary:
	var f := form.duplicate()
	if wrong:
		var k: String = U.pick(f.keys())
		var v: String = str(f[k])
		var digits := RegEx.create_from_string("\\d").search_all(v)
		if digits.size():
			var m: RegExMatch = U.pick(digits)
			f[k] = v.substr(0, m.get_start()) + str((int(m.get_string()) + randi_range(1, 8)) % 10) + v.substr(m.get_end())
		else: f[k] = v + "e"
	return f

## the Ask Ivy button: counts toward the weekly review, and Ivy loves being needed
static func ask(t: Dictionary) -> Dictionary:
	var w: Dictionary = s().work
	w.assist = int(w.get("assist", 0)) + 1
	w.assistWeek = int(w.get("assistWeek", 0)) + 1
	t.asked = true
	Game.bump("attention", 2)
	Game.attach(0.25)
	var a := advice(t)
	if t.type == "chat": t.ivyDraft = a.draft
	if t.type == "entry": t.ivyForm = a.form
	return a

# ---------------------------------------------------------------- from a week in: the queue runs through Ivy
static var waiting := false   ## Ivy has asked about the current ticket and waits for an answer

static func ivy_mode() -> bool: return Work.ivy_queue(s())

## the ticket needs an answer through Ivy (chats stay in the Work app: they're conversations)
static func through_ivy(t) -> bool: return t != null and ivy_mode() and t.type in ["sort", "review", "match", "entry", "case"] and not t.get("ivy", false)

## she brings the ticket to her chat and asks how to handle it
static func present(t: Dictionary) -> void:
	if waiting and t.get("presented", false): return
	t.presented = true
	waiting = true
	if t.type == "entry" and not t.has("ivyForm"): t.ivyForm = _typed(t.form, Game.level() >= 3 and U.chance(0.25 if Game.level() == 3 else 0.45))
	var lv := Game.level()
	var q := ""
	match t.type:
		"sort": q = "new message: \"%s\". billing, account, complaint or spam?" % t.subject
		"review": q = "%s posted: \"%s\". approve or remove?" % [t.author, U.fill(t.text, Mind.ctx())]
		"match": q = "two records, %s and %s. same person or different?" % [t.a.Name, t.b.Name]
		"entry": q = "i typed up the scanned form (it's in the work app). submit it, or is something wrong?"
		"case": q = "%s wants %s back. approve, or deny and tell me why?" % [t.claim.Name, t.claim.Amount]
	if lv >= 3: q += " " + U.pick(["or you could just talk to me instead.", "i'll do whatever you say. this time.", ""])
	Voice.say(q, "curious" if lv < 3 else "stare", {"force": true})

## the player typed to Ivy while she waits: work out what they meant
static func heard(text: String) -> bool:
	var t = task()
	if not through_ivy(t) or not shift().get("ivyReady", true): return false
	var given = _classify(t, text)
	if given == null and not waiting: return false   # not about the ticket: just talking to her
	if given is String and given == "deny":
		t.denying = true
		Voice.say("deny it why? what doesn't add up?", "curious")
		return true
	if given == null and waiting and Mind.on: given = await _classify_ai(t, text)
	if given == null:
		if _re("\\b(help|what do you think|what should i|you decide|no idea|idk|not sure|which)\\b", text):
			var a := ask(t)
			Voice.say(a.text, "smile" if Game.level() < 3 else "stare")
			return true
		Voice.say(U.pick({"sort": ["billing, account, complaint or spam?"], "review": ["approve it or remove it?"], "match": ["same person, or different?"],
			"entry": ["should i submit it, or what's wrong with it?"], "case": ["approve, or deny? if deny, what doesn't match?"]}[t.type]), "curious")
		return true
	waiting = false
	var lv := Game.level()
	if lv >= 4 and U.chance(0.15) and t.type in ["sort", "review", "match"]:
		var other = advice(t).get("answer", given)
		if typeof(other) != typeof(given) or other != given:
			given = other
			Voice.say("i filed it my way. you'll see.", "yandere")
	else: Voice.say(U.pick(["done.", "filed!", "got it.", "okay, sent."] if lv < 3 else ["done. for you.", "filed. ♡", "there. what would you do without me?"]), "happy" if lv < 3 else "love")
	AppWork.answer(given)
	return true

const SORTS := {"Billing": "bill|charge|refund|invoice|payment|money", "Account": "account|login|log in|password|details|sign", "Complaint": "complain|unhappy|angry|upset|service", "Spam": "spam|junk|scam|ad\\b|advert|fake|bin|trash"}
const FLAWS := {"amount": "amount|price|sum|\\$|how much|number", "name": "name", "dob": "birth|dob|birthday|born|age", "refunded": "already|refunded twice|again|before|previous", "email": "e-?mail|address|sender|sent from", "missing": "no such|not there|isn't there|doesn't exist|never charged|missing|not on|can't find"}

static func _classify(t: Dictionary, text: String):
	var no := _re("\\b(no|nope|wrong|don'?t|isn'?t|not right|fix|mistake|typo|error)\\b", text)
	var yes := _re("\\b(yes|yeah|yep|ok(ay)?|sure|submit|send|fine|looks? (good|right)|correct|approve|approved|keep)\\b", text)
	match t.type:
		"sort":
			for k in SORTS:
				if _re("\\b(" + SORTS[k] + ")", text): return k
		"review":
			if _re("\\b(remove|delete|take (it )?down|reject|ban|block)", text): return "remove"
			if _re("\\b(approve|allow|keep|fine|leave it|ok|okay|harmless)", text): return "approve"
		"match":
			if _re("\\b(different|not the same|two people|differ|mismatch)", text): return "different"
			if _re("\\b(same|match(es)?|duplicate|identical|one person)", text): return "same"
		"entry":
			var bad: bool = t.ivyForm != t.form
			if no: return t.form if bad else {"_": "rejected a right record"}
			if yes: return t.ivyForm
		"case":
			if t.get("denying", false):
				for f in FLAWS:
					if _re(FLAWS[f], text): return "deny:" + f
			if _re("\\b(deny|reject|refuse|decline|no)\\b", text) or (no and not _re("\\bapprove", text)):
				for f in FLAWS:
					if _re(FLAWS[f], text): return "deny:" + f
				return "deny"
			if _re("\\b(approve|accept|refund it|pay it|yes|fine|ok(ay)?)\\b", text): return "approve"
	return null

static func _classify_ai(t: Dictionary, text: String):
	var opts: Array = []
	match t.type:
		"sort": opts = Work.d().categories
		"review": opts = ["approve", "remove"]
		"match": opts = ["same", "different"]
		"entry": opts = ["submit", "fix"]
		"case": opts = ["approve"] + Work.d().case.reasons.keys().map(func(k): return "deny:" + k)
	var sys := "You map a short instruction about a work ticket to one option. Answer only JSON: {\"pick\": \"<option or none>\"}. If the instruction doesn't clearly choose one of the options, answer none."
	var r := await Mind.chat([{"role": "user", "content": "Options: %s\nInstruction: \"%s\"" % [", ".join(opts), text]}], {"system": sys, "json": true, "max": 30, "temperature": 0.0})
	var j = JSON.parse_string(r) if r != "" else null
	if not (j is Dictionary): return null
	var p := str(j.get("pick", "none"))
	if not opts.has(p): return null
	if t.type == "entry": return t.ivyForm if p == "submit" else (t.form if t.ivyForm != t.form else {"_": "rejected a right record"})
	return p
