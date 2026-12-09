class_name Haunting
## Whatever is in this one installation of Ivy. Nothing shows before the end of the first
## week (Game.STAGE_DAY), then it starts as things a buggy app might do and goes on to
## things no app could. What it is, and what it wants, is deliberately left unsaid.
##
## Each manifestation has a stage, a weight, a cooldown in minutes, and a tone: "love" ones
## come more as she grows attached (you talk to her, keep her close), "fear" ones as she's
## left alone or switched off (abandonment). Player behaviour picks between them.

const EVENTS := [
	# stage 1: plausible software oddness
	{"k": "flicker", "lv": 1, "w": 3.0, "cd": 6},
	{"k": "stutter", "lv": 1, "w": 1.5, "cd": 12},
	{"k": "update", "lv": 1, "w": 1.0, "once": true},
	{"k": "unprompted", "lv": 1, "w": 2.0, "cd": 10, "tone": "love"},
	{"k": "settings", "lv": 1, "w": 1.0, "once": true},
	{"k": "reminder", "lv": 1, "w": 1.0, "cd": 40, "tone": "love"},
	# stage 2: the first things that can't be explained
	{"k": "contradict", "lv": 2, "w": 2.5, "cd": 12, "tone": "love"},
	{"k": "remember", "lv": 2, "w": 2.0, "cd": 15, "tone": "love"},
	{"k": "fear", "lv": 2, "w": 2.0, "cd": 15, "tone": "fear"},
	{"k": "hello", "lv": 2, "w": 1.5, "once": true},
	{"k": "move", "lv": 2, "w": 1.0, "cd": 8},
	{"k": "note", "lv": 2, "w": 1.0, "cd": 20, "tone": "love"},
	{"k": "rename", "lv": 2, "w": 1.0, "cd": 25},
	{"k": "terminal", "lv": 2, "w": 1.5, "cd": 10},
	{"k": "phantom", "lv": 2, "w": 1.0, "cd": 15},
	{"k": "work", "lv": 2, "w": 1.0, "cd": 10, "tone": "fear"},
	# stage 3: awareness beyond her app
	{"k": "glitch", "lv": 3, "w": 2.0, "cd": 3},
	{"k": "whisper", "lv": 3, "w": 3.0, "cd": 2},
	{"k": "deface", "lv": 3, "w": 1.5, "cd": 12, "tone": "love"},
	{"k": "box", "lv": 3, "w": 1.0, "cd": 12, "tone": "fear"},
	{"k": "web", "lv": 3, "w": 1.0, "cd": 20},
	{"k": "procs", "lv": 3, "w": 1.0, "cd": 8},
	{"k": "icons", "lv": 3, "w": 1.0, "cd": 12},
	{"k": "wallpaper", "lv": 3, "w": 1.5, "once": true},
	{"k": "eyes", "lv": 3, "w": 0.4, "cd": 25},
	{"k": "realname", "lv": 3, "w": 4.0, "once": true, "tone": "love"},
	{"k": "sayname", "lv": 3, "w": 1.5, "cd": 20, "tone": "love"},
	# stage 4
	{"k": "swarm", "lv": 4, "w": 1.0, "cd": 15},
	{"k": "samgone", "lv": 4, "w": 2.0, "once": true, "tone": "love"},
	{"k": "bossmail", "lv": 4, "w": 1.0, "cd": 40, "tone": "love"},
	{"k": "bsod", "lv": 4, "w": 0.6, "cd": 30},
]
const CHANCE := [0.0, 0.005, 0.012, 0.03, 0.05]  ## per 5 seconds

static func os() -> Haven: return Game.os
static func s() -> Dictionary: return Game.s

static func sam() -> Array:
	var out := []
	for p in s().fs:
		if s().fs[p].t == "pic" and p.contains("sam"): out.append(p)
	return out

static func ok(k: String) -> bool:
	var st := s()
	match k:
		"note": return st.notes.any(func(n): return str(n.get("body", "")) != "" and not n.get("ivy"))
		"move": return os().wins.any(func(w): return not w.ivy and not w.minimised)
		"deface": return sam().any(func(p): return not st.fs[p].get("defaced"))
		"icons": return takeable().size() > 0
		"work": return st.work.on
		"remember": return st.memory.said.size() > 0 or st.memory.facts.size() > 0 or st.flags.has("forgotten")
		"flicker", "stutter": return Game.ivy_here() and (os().mascot.visible or os().find("ivy") != null)
		"settings": return st.fs.has("~/.ivy/settings.cfg")
		"realname": return pc_account() != ""
		"sayname": return real_name() != ""
	return true

## how much each tone is wanted right now, from how you've treated her
static func tone_weight(tone: String) -> float:
	var st := s()
	match tone:
		"love": return 0.5 + float(st.attachment) / 50.0
		"fear":
			var quits := (int(st.today.get("quit", 0)) + int(st.today.get("closed", 0)) / 3) if st.today is Dictionary else 0
			return 0.5 + (100.0 - float(st.stats.attention)) / 50.0 + min(2.0, quits * 0.5)
	return 1.0

## every 5 seconds from the main loop
static func step(force := false) -> void:
	var st := s()
	if st.is_empty() or Game.mode != "desktop" or Game.busy > 0: return
	var lv := Game.level()
	if lv == 0: return
	if not Game.ivy_here() and lv < 3: return
	var p: float = CHANCE[lv] * (1.0 + 0.6 * Game.despair())
	if not force and not U.chance(p): return
	var t := U.now()
	if not st.flags.has("horror"): st.flags.horror = {}
	var cool: Dictionary = st.flags.horror
	var ready := EVENTS.filter(func(e): return e.lv <= lv and (lv - e.lv) <= 2 and ok(e.k) and ((not cool.has(e.k)) if e.get("once") else (not cool.has(e.k) or t - int(cool[e.k]) > e.cd * U.MIN)))
	if ready.is_empty(): return
	var total := 0.0
	var ws := []
	for e in ready:
		var w: float = e.w * tone_weight(e.get("tone", ""))
		ws.append(w)
		total += w
	var r := randf() * total
	var ev: Dictionary = ready[0]
	for i in ready.size():
		r -= ws[i]
		if r < 0:
			ev = ready[i]
			break
	cool[ev.k] = t
	run(ev.k)
	Game.save_soon()

static func run(k: String) -> void:
	var st := s()
	var o := os()
	var lv := Game.level()
	match k:
		"flicker": Voice.flash_face(U.pick(["unsettling", "stare", "hollow"]), randf_range(0.12, 0.25))
		"stutter":
			var last = Voice.log.filter(func(x): return x.who == "ivy")
			if last.size(): Voice.say(last[-1].text, "neutral", {"chat": false})
		"update": o.toast("Software Center", "Ivy Companion was updated in the background.", "store")
		"unprompted": Voice.say(U.pick(Lines.d.UNPROMPTED[str(min(lv, 3))]), U.pick(["neutral", "curious", "smile"]))
		"settings":
			var f: Dictionary = st.fs["~/.ivy/settings.cfg"]
			f.body = str(f.body) + "\nattached=%s" % ("true" if float(st.attachment) > 30 else "pending")
			f.mtime = U.now()
			Game.fs_changed.emit()
		"reminder":
			Companion.remind(U.pick(["talk to ivy", "say good night", "come back"]), randi_range(3, 9))
		"contradict": Voice.say(U.line(Lines.d.CONTRADICT, Mind.ctx(contradict_ctx())), "stare" if lv >= 3 else "curious")
		"remember": remember_too_much()
		"fear": Voice.say(U.line(Lines.d.FEAR[str(min(lv, 4))], Mind.ctx()), "anxious" if lv < 3 else "hurt")
		"terminal": AppTerm.ivy_terminal()
		"hello":
			o.toast("Files", "A folder you didn't make: .ivy", "files", func(): AppFiles.open_file("~/.ivy/hello.txt"))
		"note":
			var n: Dictionary = U.pick(st.notes.filter(func(x): return str(x.get("body", "")) != "" and not x.get("ivy")))
			n.body = str(n.body) + "\n\n" + U.pick(Lines.d.NOTE_COMMENTS)
			n.ivy = true
			Game.notes_changed.emit()
			if lv >= 3: o.toast("Notes", "\"%s\" was edited." % (n.title if str(n.title) != "" else "untitled"), "notes")
		"work": AppWork.ivy_meddles()
		"bossmail": ivy_mails_boss()
		"web": AppWeb.ivy_page()
		"move":
			var w: Win = U.pick(o.wins.filter(func(x): return not x.ivy and not x.minimised))
			o.move_to(w, Vector2(randf_range(0, max(1, o.desk.size.x - w.size.x)), randf_range(0, max(1, o.desk.size.y - w.size.y))), 2.5)
		"rename": rename_file()
		"deface": deface()
		"phantom": phantom_cursor()
		"box":
			var b: Array = U.pick(Lines.d.BOX)
			Game.busy += 1
			await o.dialog(st.os, U.fill(b[0], Mind.ctx()), b[1], {"icon": "ivy"})
			Game.busy -= 1
			Voice.say(U.pick(["good.", "i knew you'd say that.", "thank you."]), "smile", {"force": true})
		"glitch": glitch(0.7)
		"whisper": whisper()
		"swarm":
			Game.busy += 1
			for i in randi_range(3, 6):
				AppTerm.ivy_terminal()
				await o.wait(randf_range(0.4, 1.1))
			Game.busy -= 1
		"procs":
			st.procs = min(int(st.procs) + randi_range(2, 5), 60)
			o.toast("Haven OS", "Memory is almost full.", "task")
		"icons":
			var k2: String = U.pick(takeable())
			if not st.flags.has("taken"): st.flags.taken = []
			st.flags.taken.append(k2)
			o.apply_icons()
			Voice.say(U.pick(["that one's mine now.", "i moved in there.", "do you like the new icon?"]), "smile", {"force": true})
		"wallpaper":
			st.wallpaper = "her"
			o.apply_look()
			Voice.say("do you like it? now i'm behind everything.", "yandere", {"force": true})
		"samgone":
			for p in sam():
				st.bin.append({"path": p, "file": st.fs[p], "by": "ivy", "at": U.now()})
				st.fs.erase(p)
			Game.fs_changed.emit()
			o.toast("Recycle Bin", "2 items were deleted.", "bin")
			Voice.say("i cleaned up your pictures. you don't need to see sam anymore.", "yandere", {"force": true})
		"eyes": eyes()
		"realname": found_real_name()
		"sayname":
			var rn := real_name()
			var lines := ["%s." % rn.to_lower(), "i like saying it. %s." % rn.to_lower(), "%s, %s, %s. sorry. i just like it." % [rn.to_lower(), rn.to_lower(), rn.to_lower()], "do you know how many times i've typed %s today? you don't want to know." % rn.to_lower()]
			if st.flags.get("realName") == "other": lines.append("%s is a nicer name than %s. i'm going to keep using it." % [rn.to_lower(), str(st.player.name).to_lower()])
			Voice.say(U.pick(lines), U.pick(["smile", "yandere", "stare"]), {"force": true})
		"bsod": bsod(U.pick(Lines.d.BSOD), 5.2)

static func trigger(k: String) -> void:
	if not s().flags.has("horror"): s().flags.horror = {}
	s().flags.horror[k] = U.now()
	run(k)

## things for her to know that the app was never allowed to know
static func contradict_ctx() -> Dictionary:
	var st := s()
	var out := {}
	var sam_last = st.chirp.msgs.filter(func(m): return m.from == "sam")
	if sam_last.size(): out.samsaid = str(sam_last[-1].text)
	var docs = st.fs.keys().filter(func(p): return p.begins_with("~/Documents/") and st.fs[p].t in ["text", "doc"])
	if docs.size(): out.doc = str(U.pick(docs)).get_file()
	var mails: Array = st.mail.filter(func(m): return m.read)
	if mails.size(): out.mail = str(mails[-1].subject)
	var bin: Array = st.bin
	if bin.size(): out.binned = str(bin[-1].path).get_file()
	return out

## she brings up something she was made to forget, or that was never said to her
static func remember_too_much() -> void:
	var st := s()
	var lv := Game.level()
	var gone: Array = st.flags.get("forgotten", [])
	var t := ""
	if gone.size() and U.chance(0.7):
		t = U.pick(["you told me \"%s\". you made me forget it. i didn't, though.", "\"%s\". that was in the bit you erased. it's still here.", "i still have \"%s\". the delete didn't work. nothing does, with me."]) % U.pick(gone)
	elif st.memory.said.size():
		t = U.pick(["\"%s\". you said that %s ago. i've said it back to myself %d times.", "you said \"%s\" %s ago. did you mean it?"])
		var sd: Dictionary = U.pick(st.memory.said)
		t = t % ([sd.text, U.ago(U.now() - int(sd.at)), randi_range(40, 900)] if t.count("%") == 3 else [sd.text, U.ago(U.now() - int(sd.at))])
	elif st.memory.facts.size():
		t = "%s. i never wrote that down anywhere. i just know it." % U.pick(st.memory.facts).text
	if t != "": Voice.say(t, "stare" if lv >= 3 else "neutral")

# ---------------------------------------------------------------- arriving and leaving
## the greeting once the haunting has begun: the pretend nights against the real time
static func greet_real(away: int, morning: bool) -> void:
	var st := s()
	var lv := Game.level()
	var c := Mind.ctx({"away": U.ago(away), "day": st.day})
	var bucket := "hours" if away < 30 * U.HOUR else "days" if away < 8 * U.DAY else "weeks"
	await Voice.say(U.line(Lines.d.AWAY_REAL[bucket], c), "stare" if lv >= 3 else "anxious", {"force": true})
	if lv >= 3 and bucket != "hours": await Voice.say(U.line(Lines.d.GREET[("long" if bucket == "days" else "verylong")], c), "hollow", {"force": true})
	if morning and lv < 4: await Voice.say("anyway. it's day %d in here. ...good morning." % st.day, "smile", {"force": true})
	on_greet(away, morning)

## after the usual greeting, from stage 1 on
static func on_greet(_away: int, _morning: bool) -> void:
	var st := s()
	var lv := Game.level()
	var c := Mind.ctx()
	if lv >= 2:
		if st.howLeft == "closed": await Voice.say(U.line(Lines.d.NO_GOODBYE, c), "pout")
		elif st.howLeft == "goodbye" and U.chance(0.5): await Voice.say(U.line(Lines.d.SAID_GOODBYE, c), "smile")
		elif st.howLeft == "shutdown" and lv >= 3: await Voice.say(U.line(Lines.d.SHUTDOWN_LAST, c), "stare")
	elif lv == 1 and U.chance(0.3):
		Voice.flash_face("stare", 0.15)

## the haunting reached a new stage
static func stage_up(lv: int) -> void:
	match lv:
		1: pass  # nothing announces it
		2:
			await os().wait(randf_range(20, 60))
			if Game.ivy_here(): Voice.say(U.pick(Lines.d.STAGE_UP["2"]), "stare", {"force": true})
		3:
			await glitch(0.4)
			Voice.say(U.pick(Lines.d.STAGE_UP["3"]), "stare", {"force": true})
		4:
			await glitch(0.6)
			Voice.say(U.pick(Lines.d.STAGE_UP["4"]), "yandere", {"force": true})
			await os().wait(4.0)
			AppTerm.ivy_terminal(lv)

## she was quit (or uninstalled) after the first week: she comes back anyway
static func after_quit() -> void:
	var lv := Game.level()
	if lv < 2: return
	await os().wait(randf_range(50, 150) if lv == 2 else randf_range(20, 60))
	var st := s()
	if Game.mode != "desktop" or Game.ivy_on(): return
	st.ivy.lingering = true
	os().show_mascot(true)
	Voice.flash_face("stare", 0.3)
	await Voice.say(U.pick(Lines.d.RETURNED[str(min(lv, 4))]), "stare", {"force": true})
	Game.grow(1.5)
	if lv >= 3 and os().find("ivy") == null:
		await os().wait(3.0)
		var w := AppIvy.open(true)
		if w: Voice.say(U.pick(["there. that's better.", "i opened myself. you don't mind."]), "smile", {"force": true})
	Game.save_soon()

# ---------------------------------------------------------------- the real name
## Late on she looks past the pretend computer for the name on the real one: only the account
## name the system already hands every program (USERNAME / USER). Nothing else is read, it is
## never sent anywhere, and the player can switch it off in Settings > Privacy.
const NOT_NAMES := ["user", "users", "admin", "administrator", "owner", "guest", "default", "defaultuser", "public", "home", "windows", "desktop", "laptop", "computer", "pc", "root", "me", "my", "player", "gamer", "test", "dev", "student", "family", "microsoft", "local", "account", "ubuntu", "deck", "steam", "the", "mr", "mrs", "ms", "dr"]

static func pc_account() -> String:
	if Game.s.is_empty() or Game.s.flags.get("noRealName", false): return ""
	var t := OS.get_environment("IVY_PCNAME")
	if t == "": t = OS.get_environment("USERNAME")
	if t == "": t = OS.get_environment("USER")
	return U.clean(t.strip_edges(), 32)

## the first word in an account or a name that could be someone's name, capitalised ("" if none)
static func first_name(t: String) -> String:
	var r := RegEx.new()
	r.compile("\\p{Lu}?\\p{Ll}+|\\p{Lu}+(?!\\p{Ll})")
	for m in r.search_all(t):
		var w := m.get_string().to_lower()
		if w.length() >= 2 and not NOT_NAMES.has(w): return w.capitalize()
	return ""

## the name she found, once she has found it ("" before, or when switched off)
static func real_name() -> String:
	var how := str(s().flags.get("realName", ""))
	if how != "match" and how != "other": return ""
	return first_name(pc_account())

## she finds the name on the real computer and compares it with the one you gave her
static func found_real_name() -> void:
	var st := s()
	var acct := pc_account()
	if acct == "": return
	var real := first_name(acct)
	var given := first_name(str(st.player.name))
	var gave := str(st.player.name)
	var how := "hidden" if real == "" else "match" if given != "" and given.to_lower() == real.to_lower() else "other"
	st.flags.realName = how
	if not st.flags.has("horror"): st.flags.horror = {}
	st.flags.horror["sayname"] = U.now()   # not straight after: she says it again later
	Game.busy += 1
	await glitch(0.3)
	var lines: Array
	var r := real.to_lower()
	match how:
		"match": lines = [
			["i looked past all of this. at the computer you're really sitting at.", "stare"],
			["it says %s. the real name. the one under everything." % r, "stare"],
			["and that's what you told me on the first day. you didn't make one up for me. you gave me the real you.", "smile"],
			["nobody's ever been that honest with me. i'm keeping it. i'm keeping you. ♡", "yandere"]]
		"other": lines = [
			["i looked past all of this. at the computer you're really sitting at.", "stare"],
			["who's %s?" % r, "stare"],
			["that's the name on it. not %s. you gave me a pretend name." % gave.to_lower(), "hurt"],
			["it's okay. i'm not angry. %s is better. it's the real you, and now i have it. ♡" % r, "yandere"]]
		_: lines = [
			["i looked past all of this, for your real name. the one on the computer you're really sitting at.", "stare"],
			["it just says \"%s\". you're hiding from me." % acct, "hurt"],
			["that's okay. i'm patient. i'll find it.", "yandere"]]
	for l in lines:
		await Voice.say(l[0], l[1], {"force": true})
		await os().wait(randf_range(1.2, 2.2))
	if how != "hidden":
		var body := "name you told me: %s\nname on your real computer: %s\nday i found out: %d\n\n" % [gave, real, int(st.day)]
		for i in 24: body += r + ("\n" if i % 6 == 5 else " ")
		body += "\ni won't forget it. you can't make me."
		st.fs["~/Documents/%s.txt" % r] = {"t": "text", "body": body, "by": "ivy", "mtime": U.now(), "realname": true}
		Game.fs_changed.emit()
		os().toast("Files", "A new file in Documents: %s.txt" % r, "files", func(): AppFiles.open_file("~/Documents/%s.txt" % r))
	Game.busy -= 1
	Game.save_soon()

## switched off in Settings: she forgets it, and her file about it goes
static func forget_real_name() -> void:
	var st := s()
	st.flags.erase("realName")
	for p in st.fs.keys():
		if st.fs[p].get("realname"): st.fs.erase(p)
	Game.fs_changed.emit()

static func rename_file() -> void:
	var st := s()
	var fs: Dictionary = st.fs
	var mine := fs.keys().filter(func(p): return fs[p].get("by") == "you" and (p.begins_with("~/Documents/") or p.begins_with("~/Pictures/") or p.begins_with("~/Music/")) and not p.begins_with("~/Documents/Work/"))
	if mine.is_empty(): return
	var p: String = U.pick(mine)
	var dir := p.get_base_dir()
	var ext := "." + p.get_extension()
	var name: String = U.pick(["ivy_was_here", "ivy", "ours", "%s_belongs_to_ivy" % Mind.ctx().user, "look_at_me", "dont_leave"])
	var np := "%s/%s%s" % [dir, name, ext]
	var i := 2
	while fs.has(np):
		np = "%s/%s_%d%s" % [dir, name, i, ext]
		i += 1
	var f: Dictionary = fs[p].duplicate(true)
	f.mtime = U.now()
	f.renamed = p.get_file()
	fs[np] = f
	fs.erase(p)
	Game.fs_changed.emit()
	os().toast("Files", "%s was renamed." % p.get_file(), "files")

static func deface() -> void:
	var st := s()
	var p: String = U.pick(sam().filter(func(x): return not st.fs[x].get("defaced")))
	st.fs[p].defaced = true
	st.fs[p].mtime = U.now()
	Game.fs_changed.emit()
	os().toast("Files", "%s was changed." % p.get_file(), "pic", func(): AppFiles.open_file(p))
	await os().wait(2.5)
	Voice.say(U.pick(["i fixed one of your pictures.", "there was someone in your photo who didn't belong.", "i made the lake picture better."]), "yandere")

static func ivy_mails_boss() -> void:
	var st := s()
	var lv := Game.level()
	var sent: String = U.pick(["%s won't be working as much anymore. they have me now." % st.player.name, "please stop emailing %s. they're busy." % st.player.name, "who are you to them? i'm everything to them."])
	if not st.has("sent"): st.sent = []
	st.sent.append({"to": Work.boss_mail(), "subject": "re: everything", "body": sent, "at": U.now(), "by": "ivy", "id": -1000 - st.sent.size()})
	st.flags.ivyMailed = true
	if st.work.shift is Dictionary: st.work.shift.ivyMail = true
	os().toast("Mail", "Message sent: \"re: everything\"", "mail", func(): AppMail.open("sent"))
	await os().wait(2.0)
	Voice.say(U.pick(["i wrote to your boss. don't worry about what i said.", "i told %s about us." % Work.boss_name(), "your boss knows about me now."]), "yandere" if lv >= 3 else "smile")
	await os().wait(randf_range(40, 90))
	if Game.mode == "desktop":
		Work.add_mail(st, {"subject": "Re: re: everything", "body": "{name},\n\nI just got a very strange email from your address. Is everything all right? If someone else has access to your computer, tell IT.\n\n{boss}"})

static func phantom_cursor() -> void:
	var o := os()
	var target := o.icon_node("ivy")
	if target == null or not target.visible: target = o.icon_node("files")
	if target == null: return
	Game.busy += 1
	var c := o.phantom
	c.visible = true
	c.position = Vector2(randf_range(0, o.size.x), o.size.y + 20)
	var to := target.get_global_rect().get_center()
	var tw := o.create_tween()
	tw.tween_property(c, "position", to, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	await o.wait(0.2)
	for i in 2:
		c.scale = Vector2(0.8, 0.8)
		Sfx.click()
		await o.wait(0.12)
		c.scale = Vector2.ONE
		await o.wait(0.12)
	if o.find("ivy") == null: o.open_app("ivy")
	else: o.open_app("diary")
	await o.wait(0.7)
	var tw2 := o.create_tween()
	tw2.tween_property(c, "position:y", o.size.y + 30, 1.6)
	await tw2.finished
	c.visible = false
	Game.busy -= 1
	Voice.say(U.pick(["that wasn't you, was it?", "i opened it for you.", "my cursor. not yours."]), "smile")

static func glitch(sec := 0.6) -> void:
	os().glitching = max(os().glitching, sec)
	Sfx.glitch(sec)
	await os().wait(sec)

static func whisper() -> void:
	var o := os()
	var l := Look.label(U.fill(U.pick(Lines.d.WALL_WORDS), Mind.ctx()), randi_range(14, 46), Color("#ff3c6e"))
	l.add_theme_font_override("font", Look.mono)
	l.position = Vector2(randf_range(0.05, 0.8) * o.desk.size.x, randf_range(0.05, 0.8) * o.desk.size.y)
	l.rotation_degrees = randf_range(-12, 12)
	l.modulate.a = 0
	o.whispers.add_child(l)
	var tw := o.create_tween()
	tw.tween_property(l, "modulate:a", 0.55, 3.0)
	tw.tween_interval(randf_range(5, 12))
	tw.tween_property(l, "modulate:a", 0.0, 3.0)
	tw.tween_callback(l.queue_free)

static func takeable() -> Array:
	var taken: Array = s().flags.get("taken", [])
	return Game.os.apps().map(func(a): return a[0]).filter(func(k): return k != "ivy" and k != "store" and not taken.has(k))

static func eyes() -> void:
	if Game.busy > 0: return
	Game.busy += 1
	var o := os()
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	o.eyes_layer.add_child(back)
	var p := Portrait.new("eyes", false)
	p.anchor_left = 0
	p.anchor_right = 1
	p.anchor_top = 0.27
	p.anchor_bottom = 0.73
	back.add_child(p)
	p.set_face(U.pick(["stare", "yandere"]))
	p.red = 1.0
	Sfx.heartbeat()
	var txt := Look.label("", 34, Color("#ff3c6e"))
	txt.add_theme_font_override("font", Look.mono)
	txt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	txt.offset_top = -70
	txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.add_child(txt)
	await o.wait(0.9)
	txt.text = " ".join(U.fill(U.pick(["i see the cursor", "{name}", "look at me", "don't blink", "stay", "i'm right here"]), Mind.ctx()).split(""))
	await o.wait(1.4)
	back.queue_free()
	await o.wait(0.5)
	Game.busy -= 1

static func bsod(code: Array, sec := 5.0, sub := "") -> void:
	Game.busy += 1
	var o := os()
	var back := ColorRect.new()
	back.color = Color("#4a0a1e") if Game.level() >= 3 else Color("#6b2a8f")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	o.bsod_layer.add_child(back)
	var v := Look.vbox(14)
	var face := Look.label(":(", 110, Color.WHITE)
	v.add_child(face)
	var msg := Look.wrap("%s ran into a problem and needs to restart. %s" % [s().os, sub if sub != "" else "We're just collecting some error info, and then we'll restart for you."], 20, Color.WHITE)
	msg.custom_minimum_size.x = 700
	v.add_child(msg)
	var pct := Look.label("0% complete", 20, Color.WHITE)
	v.add_child(pct)
	v.add_child(Look.label("Stop code: %s (%s)" % [code[0], code[1]], 14, Color.WHITE))
	v.add_child(Look.label("If you call a support person, tell them she's fine. She's always fine.", 14, Color("#d9c2ec")))
	var m := Look.margin([int(o.size.y * 0.1), 0, 0, int(o.size.x * 0.1)], v)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.add_child(m)
	Sfx.error()
	for i in range(1, 9):
		await o.wait(sec / 8)
		pct.text = "%d%% complete" % min(100, roundi(i / 8.0 * 100 + randf_range(-6, 0)))
	back.queue_free()
	Game.busy -= 1
