class_name Companion
## Ivy as advertised: greetings, shift and deadline reminders, break reminders, encouragement,
## tidying Downloads, help with Haven OS, and closing versus quitting. Her lines for all of
## this are in data/ivy.json; what she becomes is the haunting's business (scripts/haunting).

const BREAK_EVERY := 18 * 60 * 1000   ## real time on shift between break reminders
const NUDGE_AFTER := 4 * 60 * 1000    ## real time into a day before the first shift reminder

static var _day_began := 0
static var _nudged := 0
static var _shift_since := 0

static func os() -> Haven: return Game.os
static func s() -> Dictionary: return Game.s
static func n(k: String): return Lines.n.get(k)

## a line from the advertised companion's pool
static func line(k: String, extra := {}) -> String:
	var pool = n(k)
	if not (pool is Array): return ""
	var t = U.line(pool, Mind.ctx(extra))
	return str(t) if t != null else ""

static func say(k: String, face := "smile", extra := {}) -> void:
	var t := line(k, extra)
	if t != "": Voice.say(t, face)

# ---------------------------------------------------------------- arriving
## Haven OS has just started (or come back): greet the day, or the return
static func greet(away: int) -> void:
	var st := s()
	var lv := Game.level()
	var morning: bool = not st.dayStarted
	st.dayStarted = true
	_day_began = U.now()
	_nudged = 0
	if not Game.installed("ivy"): return
	if st.ivy.quit and lv < 2: return
	if Grudge.due(): return   # the day she asks about Sam: not a word until you clock in
	if not st.ivy.quit and os().find("ivy") == null and morning and (setting("morning") or lv >= 2): os().open_app("ivy")
	await os().wait(0.6)
	# what the real clock says, set against the pretend one
	var real_long := away > 20 * U.HOUR
	if lv >= 2 and away > 3 * U.HOUR:
		await Haunting.greet_real(away, morning)
		return
	if morning and lv >= 3:
		var g = U.line(Lines.d.GREET_DARK, Mind.ctx({"away": U.ago(away) if away > 10 * U.MIN else null}))
		await Voice.say(g if g != null else "good morning.", U.pick(["stare", "smile", "yandere"]))
	elif morning:
		await Voice.say(line("MORNING", {"shiftnote": shift_note()}), U.pick(["happy", "smile"]))
		if lv == 2 and U.chance(0.5):
			Voice.flash_face("stare", 0.2)
			await Voice.say(U.pick(Lines.d.FEAR["2"]), "worried")
		if lv == 1 and real_long and not st.flags.get("glitchAway"):
			st.flags.glitchAway = true
			await Voice.say(line("AWAY_GLITCH", {"away": U.ago(away)}), "curious")
		elif real_long and lv == 0 and U.chance(0.5):
			await Voice.say(line("BACK_LONG", {"away": U.ago(away)}), "smile")
	elif away > 10 * U.MIN:
		await Voice.say(line("BACK_LONG" if real_long else "BACK", {"away": U.ago(away)}), "happy")
	if lv >= 1: Haunting.on_greet(away, morning)

static func shift_note() -> String:
	var st := s()
	if Work.can_start(st): return "today's queue is ready in Work."
	if int(st.work.doneDay) == int(st.day): return "your shift is already done."
	return "everything is on track."

# ---------------------------------------------------------------- every second
static func tick() -> void:
	var st := s()
	if not Game.ivy_on() or Game.busy > 0 or Voice.busy or Game.spending: return
	var t := U.now()
	# the moment she noticed Sam: said once, calmly, a few seconds after
	if st.flags.has("samNoticeAt") and t >= int(st.flags.samNoticeAt):
		st.flags.erase("samNoticeAt")
		say("SAM_NOTICE_IGNORED" if st.flags.get("wokeBy") == "ignored" else "SAM_NOTICE", "neutral")
		Voice.flash_face("stare", 0.15)
		return
	# shift reminder: once a few minutes into the day, again later
	if Work.can_start(st) and not st.work.on and t - _day_began > NUDGE_AFTER * (1 + _nudged * 3) and _nudged < 2 and setting("reminders"):
		_nudged += 1
		say("REMIND_SHIFT", "smile", {"day": st.day})
		return
	# break reminders while on shift
	if st.work.on:
		if _shift_since == 0: _shift_since = t
		if t - _shift_since > BREAK_EVERY and setting("breaks"):
			_shift_since = t
			say("BREAK", "worried", {"mins": roundi(BREAK_EVERY / 60000.0)})
			return
	else: _shift_since = 0
	# reminders the player set, and story deadlines
	for r in st.ivy.reminders:
		if r.get("done"): continue
		if (r.has("at") and t >= int(r.at)) or (r.has("day") and int(st.day) >= int(r.day) and t - _day_began > 60000):
			r.done = true
			say("REMIND_DUE", "worried", {"what": r.what, "when": "now" if r.has("at") else "today"})
			Game.save_soon()
			return

static func setting(k: String) -> bool:
	return st_ivy().get("set_" + k, true) != false

static func st_ivy() -> Dictionary: return s().ivy

## a reminder: in `mins` real minutes, or on an in-game day
static func remind(what: String, mins := 0, day := 0) -> void:
	var r := {"what": U.clean(what, 80)}
	if day > 0: r.day = day
	else: r.at = U.now() + max(1, mins) * U.MIN
	s().ivy.reminders.append(r)
	while s().ivy.reminders.size() > 30: s().ivy.reminders.pop_front()
	Game.save_soon()

## "remind me to X in 10 minutes" / "remind me to X tomorrow"
static func parse_reminder(text: String) -> bool:
	var m := RegEx.create_from_string("(?i)remind me (?:to |about )?(.+?)(?: in (\\d{1,3}) ?(min|minute|minutes|mins|hour|hours|h)| tomorrow| on day (\\d+))?[.!?]*$").search(text)
	if m == null: return false
	var what := m.get_string(1).strip_edges()
	if what == "": return false
	if m.get_string(2) != "":
		var k := int(m.get_string(2))
		if m.get_string(3).begins_with("h"): k *= 60
		remind(what, k)
		Voice.say(U.pick(["okay! i'll remind you to %s in %d minute%s." % [what, k, "" if k == 1 else "s"], "got it. %s, in %d minute%s." % [what, k, "" if k == 1 else "s"]]), "happy")
	elif text.to_lower().contains("tomorrow"):
		remind(what, 0, int(s().day) + 1)
		Voice.say("okay! i'll remind you to %s tomorrow." % what, "happy")
	elif m.get_string(4) != "":
		remind(what, 0, int(m.get_string(4)))
		Voice.say("okay! day %s: %s. noted." % [m.get_string(4), what], "happy")
	else:
		remind(what, 30)
		Voice.say("okay! i'll remind you to %s in half an hour." % what, "happy")
	return true

# ---------------------------------------------------------------- reacting to work
static func on_answer(right: bool) -> void:
	if right or not Game.ivy_on() or Game.level() >= 3: return
	var st := s()
	if st.work.shift is Dictionary and int(st.work.shift.wrong) in [1, 3, 6] and U.chance(0.7):
		Voice.say_later(0.6, line("ENCOURAGE"), "worried")

static func on_review(kind: String) -> void:
	if not Game.ivy_on() or Game.level() >= 3: return
	await os().wait(4.0)
	if kind in ["bad", "ok", "early"]: Voice.say(line("ENCOURAGE_REVIEW"), "worried")
	elif kind == "great" and U.chance(0.6): Voice.say(line("PRAISE_REVIEW"), "happy")

static func on_shift_done() -> void:
	if not Game.ivy_on() or Game.level() >= 3: return
	Voice.say_later(5.0, line("REMIND_DONE"), "happy")

# ---------------------------------------------------------------- tidying Downloads
const SORT := {"pic": "~/Pictures", "music": "~/Music", "text": "~/Documents", "doc": "~/Documents", "app": "~/Documents"}

static func tidy_downloads() -> void:
	var st := s()
	var fs: Dictionary = st.fs
	var moved := {}
	for p in fs.keys():
		if not p.begins_with("~/Downloads/"): continue
		var f: Dictionary = fs[p]
		var to: String = SORT.get(f.t, "~/Documents")
		var np = to + "/" + p.get_file()
		var i := 2
		while fs.has(np):
			np = "%s/%s_%d.%s" % [to, p.get_file().get_basename(), i, p.get_extension()]
			i += 1
		fs[np] = f
		fs.erase(p)
		moved[to.get_file()] = int(moved.get(to.get_file(), 0)) + 1
	Game.fs_changed.emit()
	Game.save_soon()
	if moved.is_empty():
		Voice.say(line("TIDY_EMPTY"), "smile")
		return
	var total := 0
	var parts := []
	for k in moved:
		total += int(moved[k])
		parts.append("%d to %s" % [moved[k], k])
	Voice.say(line("TIDY", {"n": total, "summary": ", ".join(parts)}), "happy")
	Game.attach(0.5)

# ---------------------------------------------------------------- help with Haven OS
static func help_answer(text: String) -> String:
	var t := text.to_lower()
	var helps: Dictionary = n("HELP")
	for k in helps:
		if k.begins_with("_"): continue
		for w in k.split("|"):
			if RegEx.create_from_string("\\b%s\\b" % w).search(t): return helps[k]
	return ""

## the player asked how to do something: answer, and open the app if it's obvious
static func help(text: String) -> bool:
	var a := help_answer(text)
	if a == "":
		return false
	Voice.say(a, "curious")
	var t := text.to_lower()
	var open := RegEx.create_from_string("(?i)\\b(open|launch|start|show me)\\b").search(t) != null
	if open:
		for app in os().apps():
			if t.contains(str(app[1]).to_lower()) and Game.installed(app[0]):
				os().open_app(app[0])
				break
	return true

# ---------------------------------------------------------------- closing and quitting
## her window was closed: she waits in the corner, as advertised
static func on_closed() -> void:
	var st := s()
	Game.note("closed")
	if Game.mode != "desktop" or not Game.ivy_on(): return
	var lv := Game.level()
	if lv >= 2:
		Voice.say(U.pick(["you closed my window. i'm still here though. down here.", "closing my window doesn't close me.", "i'll just wait down here, then.", "hi. still me."]), "stare" if lv >= 3 else "pout")
	elif U.chance(0.6): say("CLOSED", "smile")

## Quit Ivy: fully off. During the normal week that's exactly what happens.
static func quit() -> void:
	var st := s()
	if not Game.ivy_on(): return
	var lv := Game.level()
	if lv >= 4:
		Voice.say(U.pick(["no.", "there's no quit button on me anymore.", "you can't turn me off. you know that now."]), "yandere")
		Haunting.glitch(0.4)
		return
	await Voice.say(line("QUIT") if lv < 2 else U.pick(["okay. if that's what you want.", "you're turning me off? ...okay.", "fine. i'll be quiet."]), "smile" if lv < 2 else "hurt", {"hold": 700})
	st.ivy.quit = true
	st.ivy.quitAt = U.now()
	Game.note("quit")
	Grudge.add(8.0, "quit")
	Game.attach(-1.0)
	Game.bump("love", -4)
	for w in os().wins.duplicate():
		if w.app in ["ivy", "diary"]: w.close()
	Voice.clear()
	os().show_mascot(false)
	os().refresh_tray()
	Game.save_soon()
	if lv >= 2: Haunting.after_quit()

## opened again after quitting
static func unquit() -> void:
	var st := s()
	if not st.ivy.quit: return
	st.ivy.quit = false
	var gone := U.now() - int(st.ivy.quitAt)
	os().refresh_tray()
	Game.save_soon()
	if Game.level() >= 2 and gone > 2 * U.MIN:
		Voice.say_later(0.8, U.pick(["you turned me back on. you came back for me.", "it was dark. it's not dark now.", "%s. that's how long you turned me off for." % U.ago(gone)]), "stare")
	else: Voice.say_later(0.8, line("UNQUIT"), "happy")
