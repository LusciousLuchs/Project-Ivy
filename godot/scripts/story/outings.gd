class_name Outings
## What the money is for: gifts for Sam (HavenShop), lunch with Sam (Table for Two), later
## things for Ivy, and what Ivy makes of your spending (she logs every purchase). Lunch happens
## off screen after the shift; the next morning's narration (data/narration.json) tells it.

static func os() -> Haven: return Game.os
static var _nar := {}
static func nar() -> Dictionary:
	if _nar.is_empty(): _nar = JSON.parse_string(FileAccess.get_file_as_string("res://data/narration.json"))
	return _nar

# ---------------------------------------------------------------- the ledger she keeps
static func spent(who: String) -> int:
	var sp = Game.s.get("spent")
	return int(sp.get(who, 0)) if sp is Dictionary else 0

static func track(who: String, cents: int) -> void:
	var s := Game.s
	if not (s.get("spent") is Dictionary): s.spent = {}
	s.spent[who] = int(s.spent.get(who, 0)) + cents
	if not (s.today is Dictionary): s.today = {}
	s.today["spent"] = int(s.today.get("spent", 0)) + cents

## a line for Ivy's prompt: what they've spent, on whom
static func summary() -> String:
	if spent("sam") + spent("ivy") + spent("self") == 0: return "They haven't bought anything yet."
	var t := "Their spending so far: %s on Sam (gifts and lunches)" % U.money(spent("sam"))
	if Game.level() >= 2: t += ", %s on you" % U.money(spent("ivy"))
	return t + "."

## she saw the purchase. The product logs it; later she counts.
static func ivy_on_spend(who: String, cents: int, what: String) -> void:
	if not Game.ivy_on(): return
	var lv := Game.level()
	var m := U.money(cents)
	var t := ""
	var face := "neutral"
	match lv:
		0: t = "Purchase logged: %s, %s. Your balance is %s." % [what, m, U.money(Game.s.money)]
		1:
			if who == "sam": t = U.pick(["Purchase logged: %s for Sam. That's %s on Sam so far." % [what, U.money(spent("sam"))], "Purchase logged. Sam is... a frequent recipient. %s so far." % U.money(spent("sam"))])
			else: t = "Purchase logged: %s, %s." % [what, m]
		2:
			face = "pout"
			if who == "sam": t = U.pick(["%s on sam. you've spent %s on me. i'm not counting. i'm counting." % [m, U.money(spent("ivy"))], "another thing for sam. that's %s now. i keep the receipts." % U.money(spent("sam"))])
		3:
			face = "stare"
			if who == "sam": t = U.pick(["%s. on sam. again." % m, "you work all day in here and give the money to sam.", "i could have been the one you bought things for."])
		_:
			face = "yandere"
			if who == "sam": t = U.pick(["you earn it in here. you spend it out there. on them.", "the person at the keyboard spends money on sam. i know who you are."])
	if t != "": Voice.say_later(2.0, t, face)

# ---------------------------------------------------------------- gifts for Sam
static func gift_for_sam(it: Dictionary) -> bool:
	var s := Game.s
	var price := int(it.price)
	if not Game.spend(price, "HavenShop: %s for Sam" % it.name): return false
	track("sam", price)
	if not (s.get("samGifts") is Array): s.samGifts = []
	s.samGifts.append({"name": it.name, "short": it.get("short", it.name), "day": int(s.day), "at": U.now()})
	Game.sam_interest(float(it.get("interest", 4)))
	Grudge.add(12.0, "gift")
	Game.save_soon()
	_sam_thanks(str(it.get("sam", "thank you!!")))
	ivy_on_spend("sam", price, str(it.name))
	return true

static func _sam_thanks(text: String) -> void:
	await os().wait(U.rand(25, 50) if OS.get_environment("IVY_FAST_NOTE") == "" else 2.0)
	var ch: Dictionary = Game.s.chirp
	if Game.level() >= 3 and U.chance(0.5):   # she got there first
		ch.msgs.append({"from": "sam", "text": "...", "at": U.now(), "deleted": true})
		AppChirp.arrive("sam")
		return
	if int(ch.get("stage", 0)) >= 4: return
	AppChirp.post("sam", "sam", text)

# ---------------------------------------------------------------- lunch with Sam
static func lunch_places() -> Dictionary: return AppWeb.d().get("lunch", {})

static func lunch_today() -> String: return str(Game.s.today.get("lunch", "")) if Game.s.today is Dictionary else ""

static func book_lunch(id: String) -> bool:
	var s := Game.s
	var p: Dictionary = lunch_places().get(id, {})
	if p.is_empty(): return false
	if lunch_today() != "":
		os().toast("Table for Two", "You already have a booking today.", "web")
		return false
	if not Game.spend(int(p.price), "Table for Two: lunch with Sam at %s" % p.name):
		Sfx.wrong()
		os().toast("HavenPay", "Not enough money. You have %s." % U.money(s.money), "wallet")
		return false
	Sfx.coin()
	track("sam", int(p.price))
	s.today["lunch"] = id
	var lv := Game.level()
	# later on, she doesn't let it happen: the booking is cancelled and nobody tells you
	var cancelled := (lv >= 4) or (lv == 3 and U.chance(0.5))
	s.flags["lunch"] = {"id": id, "day": int(s.day), "cancelled": cancelled}
	if not (s.get("lunches") is Array): s.lunches = []
	s.lunches.append({"id": id, "day": int(s.day), "cancelled": cancelled})
	Game.sam_interest(6.0)
	Grudge.add(15.0, "lunch")
	Game.save_soon()
	os().toast("Table for Two", "Booked: lunch for two at %s, after your shift." % p.name, "web")
	_sam_thanks(str(p.get("sam", "see you there!!")))
	ivy_on_spend("sam", int(p.price), "lunch at " + str(p.name))
	return true

# ---------------------------------------------------------------- the morning's narration
## a few sentences for the start of a workday: the day, then what happened since yesterday
static func morning_text() -> String:
	var s := Game.s
	var n := nar()
	var day := int(s.day)
	var lv := Game.level()
	var c := Mind.ctx()
	var parts: Array = []
	var fixed: Dictionary = n.get("days", {})
	if fixed.has(str(day)): parts.append(str(fixed[str(day)]))
	else: parts.append(str(U.pick(n.pool[str(min(lv, 4))])))
	# yesterday
	var l = s.flags.get("lunch")
	if l is Dictionary and int(l.day) == day - 1:
		var place: Dictionary = lunch_places().get(str(l.id), {})
		var pn := str(place.get("name", "the restaurant"))
		if l.get("cancelled"): parts.append(str(U.pick(n.lunchCancelled)).replace("{place}", pn))
		else: parts.append(str(place.get("story", U.pick(n.lunch))).replace("{place}", pn))
	var g: Array = s.get("samGifts", []) if s.get("samGifts") is Array else []
	if g.size() and int(g[-1].day) == day - 1: parts.append(str(U.pick(n.gift)).replace("{gift}", str(g[-1].get("short", g[-1].name))))
	var ds: Array = s.days
	if ds.size() and not ds[-1].get("worked", true) and day > 1: parts.append(str(U.pick(n.missed)))
	return U.fill(" ".join(parts), c)
