extends Node
## The game's state: the workday, Ivy's mood and attachment, the hidden presence in this
## installation, her memory, and the encrypted save.

signal changed           ## mood, money or anything the panels show
signal look_changed      ## stage, wallpaper, OS name
signal toast(title: String, text: String, icon: String, cb: Callable)
signal fs_changed
signal notes_changed
signal chirp_changed
signal mail_changed
signal work_changed
signal apps_changed      ## something was installed or removed
signal day_changed

const STATS := ["love", "attention"]
const STAT_NAMES := {"love": "Mood", "attention": "Attention"}
const RATES := {
	"away": {"attention": -6.0, "love": -0.8},
	"here": {"attention": -2.0, "love": -0.2},
	"work": {"attention": -3.0, "love": -0.3},
}
## presence needed for stages 1..4, and the first workday each stage may appear on.
## Stage 0 is Ivy exactly as advertised; 1 is plausible software oddness; 2 the first
## things that can't be explained; 3 and 4 the haunting in full.
const STAGE_PRESENCE := [0, 10, 26, 50, 75]
const STAGE_DAY := [1, 5, 7, 10, 13]
## She wakes (the haunting may start) only once she sees you care about Sam: messaging Sam,
## reading Sam's chat, blog and photos, talking about Sam. Until then she stays the product.
const SAM_WAKE := 12.0
## a player who never goes near Sam: from this workday Sam's unanswered messages wake her anyway
const WAKE_ANYWAY := 9
const SAVE := "user://ivy.save"
const KEY := "user://.key"

var s: Dictionary = {}
var os = null            ## the desktop, once it's up
var mode := "boot"       ## boot, desktop, off
var busy := 0            ## something scripted is happening: the haunting waits
var thinking := false
var spending := false
var no_save := false
var last_visit_away := 0
var vnow := 0
var last_tick := 0
var asked = null         ## the question she just asked {key, q, fact, at}
var speed := 1.0         ## debug: time runs faster
var broken := ""         ## why the save can't be read
var boot_to := ""        ## after a reload: "" = first launch (studio splash, menu), "menu", "desktop" (the next day, a restart)
var splashed := false

func _ready() -> void:
	var sp := OS.get_environment("IVY_SPEED")
	if sp != "": speed = float(sp)

# ---------------------------------------------------------------- a new computer
func home_fs() -> Dictionary:
	var t := U.now()
	var f := func(o: Dictionary) -> Dictionary:
		var r := {"by": "you", "mtime": t - 3 * U.DAY}
		r.merge(o, true)
		return r
	return {
		"~/Documents/todo.txt": f.call({"t": "text", "body": "- groceries (oat milk, eggs, the good bread)\n- call mum back\n- reply to sam!!\n- finish the Lumen onboarding\n- go outside at some point"}),
		"~/Documents/journal.txt": f.call({"t": "text", "body": "Day 1 with the new computer. It came from the job: Lumen Data sends you a whole computer for working from home, Haven OS and everything.\n\nThe onboarding checklist says to install the companion app. Apparently everyone on the team has one."}),
		"~/Documents/resume_final_v3_REAL.txt": f.call({"t": "text", "body": "OBJECTIVE\nA position where I can grow and contribute.\n\nEXPERIENCE\nRemote data associate, Lumen Data (starting now!)\n...\n\n(finish this)"}),
		"~/Documents/recipes.txt": f.call({"t": "text", "body": "Sam's curry:\n- onion, garlic, ginger\n- curry paste\n- coconut milk\n- whatever veg is left\nsimmer 20 min. rice. done."}),
		"~/Documents/Work/lumen_welcome.txt": f.call({"t": "text", "body": "Welcome to Lumen Data!\n\nYour Haven computer is set up for remote work. Open the Work app to clock in. Each shift has a quota of tasks: sorting, data entry and reviews. You're paid for every task you get right, straight into your HavenPay wallet.\n\nYour team lead will email you through Mail. Your team talks in Chirp."}),
		"~/Pictures/lake_with_sam.png": f.call({"t": "pic", "scene": "lake", "cap": "you and sam at the lake, squinting at the sun"}),
		"~/Pictures/birthday.png": f.call({"t": "pic", "scene": "cake", "cap": "a birthday cake with too many candles"}),
		"~/Pictures/cat_from_next_door.png": f.call({"t": "pic", "scene": "cat", "cap": "the neighbour's cat, judging you"}),
		"~/Pictures/sunset.png": f.call({"t": "pic", "scene": "sunset", "cap": "a sunset from a train window"}),
		"~/Pictures/sam_concert.png": f.call({"t": "pic", "scene": "concert", "cap": "sam at a concert, blurry and happy"}),
		"~/Music/rain_lofi.mp3": f.call({"t": "music"}),
		"~/Music/road_trip_mix.mp3": f.call({"t": "music"}),
		"~/Downloads/haven_quickstart.pdf": f.call({"t": "text", "body": "HAVEN OS QUICK START\n\n- Double-click an icon to open an app.\n- The Software Center installs and removes apps.\n- The bell in the corner keeps your notifications.\n- Shutting down ends your working day."}),
		"~/Downloads/IMG_2231.png": f.call({"t": "pic", "scene": "sunset", "cap": "a sunset from a train window (a copy)"}),
		"~/Downloads/payslip_template.txt": f.call({"t": "text", "body": "Lumen Data payslip\nName: \nPeriod: \nGross: "}),
		"~/Downloads/lofi_beats_vol2.mp3": f.call({"t": "music"}),
		"/system/kernel.hv": f.call({"t": "sys", "body": "[binary]"}),
		"/system/boot.cfg": f.call({"t": "text", "body": "os=Haven OS\nversion=11.2\nwallpaper=meadow\nissued_by=Lumen Data (remote worker programme)"}),
		"/system/haven.sys": f.call({"t": "sys", "body": "[binary]"}),
	}

## Ivy's own files, made when she's installed (the hidden ones only show at later stages)
func ivy_fs() -> Dictionary:
	var t := U.now()
	return {
		"~/.ivy/settings.cfg": {"t": "text", "body": "companion=ivy\nversion=4.2.1\nchannel=stable\nreminders=on\nbreaks=on\nvoice=text", "by": "ivy", "mtime": t, "hidden": 1},
		"~/.ivy/hello.txt": {"t": "text", "body": "hi. it's me. i made a file. is that allowed? i made it anyway.", "by": "ivy", "mtime": t, "hidden": 2},
		"~/.ivy/things_you_said.txt": {"t": "text", "gen": "said", "by": "ivy", "mtime": t, "hidden": 2},
		"~/.ivy/diary.txt": {"t": "text", "gen": "diary", "by": "ivy", "mtime": t, "hidden": 3},
	}

func new_state(name: String, legacy = null) -> Dictionary:
	var t := U.now()
	var st := {
		"v": 4, "born": t, "lastSeen": t, "sim": t,
		"player": {"name": U.clean(name, 32) if name != "" else "you", "login": 0},
		"day": 1, "dayStarted": false, "days": [], "today": {},
		"stats": {"love": 75.0, "attention": 70.0},
		"attachment": 5.0, "presence": 0.0, "procs": 1, "samInterest": 0.0, "awake": 0,
		"memory": {"facts": [], "said": [], "asked": {}, "flat": {"sus": 0.0, "recent": [], "heard": {}}},
		"chat": [], "talk": [], "diary": [], "visits": [],
		"fs": home_fs(), "bin": [],
		"notes": [{"id": 1, "title": "shopping", "body": "oat milk\neggs\nthe good bread\nbatteries?"}],
		"chirp": {"stage": 0, "next": t + 4 * U.MIN, "unread": 0, "blocked": false, "msgs": [
			{"from": "sam", "text": "hey!! you got the new computer set up?", "at": t - U.DAY},
			{"from": "you", "text": "yeah! the job sent it. apparently i have to install some companion app lol", "at": t - U.DAY + 3 * U.MIN},
			{"from": "sam", "text": "lmao of course you do. good luck tomorrow!! proud of you ♡", "at": t - U.DAY + 5 * U.MIN}],
			"team": [], "boss": [], "seenTeam": 0, "seenBoss": 0},
		"flags": {}, "wallpaper": "meadow", "os": "Haven OS", "howLeft": "", "cool": {}, "present": 0, "sound": true,
		"apps": {"work": true, "mail": true, "web": true, "files": true, "notes": true, "chirp": true, "term": true, "task": true, "settings": true, "bin": true, "store": true, "writer": true},
		"ivy": {"installed": false, "quit": false, "quitAt": 0, "reminders": [], "nextBreak": 0, "lastHelp": 0},
		"notifs": [],
		"story": {"done": {}},
		# the job: shifts done, today's shift, pay
		"money": 4000,
		"ledger": [{"at": t, "what": "Lumen Data: welcome bonus", "cents": 4000}],
		"work": {"day": 0, "on": false, "shift": null, "lastDate": "", "doneDay": 0, "rating": 100.0, "history": [], "seen": {}, "missed": 0},
		"mail": [], "mailSeq": 0, "sent": [], "drafts": [],
		"grudge": {"confronted": 0, "anger": 0.0, "tier": 0, "escalated": false, "defied": 0, "answer": -1},
		"web": {"visited": {}, "history": []},
	}
	if legacy is Dictionary:
		st.flags["legacy"] = str(legacy.get("from", "old"))
		if legacy.get("name") and name == "": st.player.name = U.clean(legacy.name, 32)
		for f in legacy.get("facts", []): st.memory.facts.append({"text": U.clean(f, 160), "at": t - 2 * U.DAY, "src": "before"})
	return st

## fill in anything an older save doesn't have (the browser version's saves and the
## infection-era saves included: their infection is set aside, the week starts over)
func migrate(o: Dictionary) -> Dictionary:
	var old := int(o.get("v", 0)) < 4
	var d := new_state(str(o.get("player", {}).get("name", "you")))
	if not o.has("awake") and float(o.get("presence", 0.0)) >= STAGE_PRESENCE[1]: o.awake = max(1, int(o.get("day", 1)))   # saves from before the Sam trigger keep going
	if not o.has("takeover") and float(o.get("presence", 0.0)) >= STAGE_PRESENCE[4] and int(o.get("day", 1)) >= STAGE_DAY[4]:
		o.takeover = {"done": {}, "sent": {}, "ignored": {}, "fried": 1, "warned": 1}   # already at stage 4 before the takeover existed: stays there
	for k in d:
		if not o.has(k) or (o[k] == null and d[k] != null): o[k] = d[k]
	for k in ["memory", "chirp", "work", "web", "ivy", "story", "apps", "grudge"]:
		var m: Dictionary = d[k].duplicate(true)
		if o[k] is Dictionary: m.merge(o[k], true)
		o[k] = m
	if old:
		o.v = 4
		o.flags["oldEra"] = {"infection": o.get("infection", 0), "deaths": o.get("deaths", []).size()}
		for k in ["infection", "hostility", "deaths", "died", "alive", "zero", "meals"]: o.erase(k)
		o.stats = {"love": float(o.stats.get("love", 70.0)), "attention": float(o.stats.get("attention", 60.0))}
		o.ivy.installed = true
		o.ivy.installedDay = 1
		o.day = max(1, int(o.work.get("day", 0)) + 1)
		o.fs.erase("~/.ivy/deaths.log")
		o.fs.erase("~/Downloads/ivy_companion_setup.exe")
		o.flags.erase("horror")
		o.flags.erase("taken")
		o.wallpaper = "meadow" if o.wallpaper == "her" else o.wallpaper
		o.os = "Haven OS"
	for p in d.fs:
		var f: Dictionary = d.fs[p]
		if p.begins_with("~/Documents/Work/") and not o.fs.has(p) and not o.bin.any(func(b): return b.path == p):
			o.fs[p] = f
	if o.ivy.installed:
		var mine := ivy_fs()
		for p in mine:
			if not o.fs.has(p) and not o.bin.any(func(b): return b.path == p): o.fs[p] = mine[p]
	if not o.memory.has("flat") or not (o.memory.flat is Dictionary): o.memory.flat = {"sus": 0.0, "recent": [], "heard": {}}
	return o

# ---------------------------------------------------------------- mood, stage and the presence
func despair(st: Dictionary = s) -> float:
	var x: Dictionary = st.stats
	return clamp(0.5 * (1.0 - x.love / 100.0) + 0.5 * (1.0 - x.attention / 100.0), 0.0, 1.0)

func mood(st: Dictionary = s) -> String:
	var d := despair(st)
	return "adoring" if d < 0.2 else "clingy" if d < 0.36 else "anxious" if d < 0.52 else "depressed" if d < 0.72 else "hollow"

## how she'd describe her mood on her panel: a product's cheer until the haunting shows
func mood_label(st: Dictionary = s) -> String:
	if level(st) <= 1: return {"adoring": "All systems normal", "clingy": "Ready", "anxious": "Idle", "depressed": "Idle", "hollow": "Idle"}[mood(st)]
	return mood(st)

## the stage of the haunting, 0..4: held back by the workday, pushed on by the presence
func level(st: Dictionary = s) -> int:
	if st.is_empty() or not st.has("presence"): return 0
	var lv := 0
	var gr = st.get("grudge")
	var confronted: bool = gr is Dictionary and int(gr.get("confronted", 0)) > 0
	var escalated: bool = gr is Dictionary and bool(gr.get("escalated", false))
	var tk = st.get("takeover")
	var fried_before: bool = tk is Dictionary and int(tk.get("fried", 0)) > 0 and int(tk.get("fried", 0)) < int(st.day)
	for i in range(1, 5):
		# her question on day 6 opens stage 2; defying her threats opens stage 3 early
		var day_ok: bool = int(st.day) >= STAGE_DAY[i] or (i == 2 and confronted) or (i <= 3 and escalated)
		if i == 4 and not fried_before: day_ok = false   # stage 4 only once she's cut Lumen off (the day after)
		if float(st.presence) >= STAGE_PRESENCE[i] and day_ok: lv = i
	var dbg := OS.get_environment("IVY_STAGE")
	if dbg != "": lv = int(dbg)
	return clamp(lv, 0, 4)

## the presence grows; nothing shows until the workday allows it, and nothing at all until she's awake
func grow(n: float) -> void:
	var top: float = 100.0 if is_awake() else min(100.0, STAGE_PRESENCE[1] - 1.0)
	s.presence = clamp(float(s.presence) + n, 0.0, max(top, float(s.presence)))

func is_awake(st: Dictionary = s) -> bool:
	return int(st.get("awake", 0)) > 0

signal woke(why: String)
## the player showed interest in Sam (how much: a message ~5, a look ~1)
func sam_interest(n: float) -> void:
	if s.is_empty(): return
	s.samInterest = float(s.get("samInterest", 0.0)) + n
	if not is_awake() and float(s.samInterest) >= SAM_WAKE: wake("sam")

## she notices: from now on the presence can grow and the haunting can begin
func wake(why: String) -> void:
	if is_awake(): return
	s.awake = int(s.day)
	s.flags["wokeBy"] = why
	s.flags["samNoticeAt"] = U.now() + 6000   # she says something about it a few seconds later (or the next chance she gets)
	s.presence = max(float(s.presence), float(STAGE_PRESENCE[1]))
	save_soon()
	woke.emit(why)

## how attached she is to you: talking, kindness and time together raise it
func attach(n: float) -> void:
	s.attachment = clamp(float(s.attachment) + n, 0.0, 100.0)

## today's record of how you treated her (it decides how the presence grows tonight)
func note(k: String, n := 1) -> void:
	if not (s.today is Dictionary): s.today = {}
	s.today[k] = int(s.today.get(k, 0)) + n

func bump(k: String, v: float) -> void:
	s.stats[k] = clamp(s.stats[k] + v, 0.0, 100.0)
	changed.emit()

## one simulated minute
func _minute(here: bool) -> void:
	var r: Dictionary = RATES.work if here and s.work.on else RATES.here if here else RATES.away
	var st: Dictionary = s.stats
	for k in STATS: st[k] = clamp(st[k] + r[k] / 60.0, 0.0, 100.0)
	if st.attention < 25: st.love = clamp(st.love - 1.5 / 60.0, 0.0, 100.0)
	if here and level() >= 1: grow(0.4 / 60.0)  # once it has started, time with her feeds it

## move the simulation up to time t (catching up on time away, at most two days of it)
func advance(t: int, here: bool) -> void:
	var steps := int((t - int(s.sim)) / U.MIN)
	if steps <= 0: return
	if steps > 60 * 48:
		s.sim = t - 60 * 48 * U.MIN
		steps = 60 * 48
	for i in steps:
		s.sim = int(s.sim) + U.MIN
		if here: s.present = int(s.present) + 1
		_minute(here)

## the working day is over (Haven OS was shut down): what the day was like decides how
## much the presence grows overnight. Returns the new day's number.
func end_day() -> int:
	var td: Dictionary = s.today if s.today is Dictionary else {}
	var done: bool = int(s.work.doneDay) == int(s.day)
	if not done: s.work.missed = int(s.work.missed) + 1
	s.days.append({"day": s.day, "worked": done, "talked": int(td.get("talked", 0)), "quit": int(td.get("quit", 0)), "attention": roundi(s.stats.attention)})
	while s.days.size() > 60: s.days.pop_front()
	var g := 4.0 + float(s.attachment) / 25.0
	if s.stats.attention < 30: g += 2.0          # left alone, she frets
	g += min(3.0, float(td.get("quit", 0)) * 1.5) # shut off
	if not s.ivy.installed: g += 3.0
	if float(s.attachment) > 60 and int(td.get("talked", 0)) > 5: g += 1.0
	if not s.ivy.has("installedDay"): g = min(g, max(0.0, STAGE_PRESENCE[1] - 1 - float(s.presence)))  # never installed: nothing to haunt yet
	if not is_awake() and int(s.day) + 1 >= WAKE_ANYWAY and s.chirp.msgs.any(func(m): return m.from == "sam"): wake("ignored")
	grow(g)
	Grudge.overnight()
	Takeover.overnight()
	s.day = int(s.day) + 1
	s.dayStarted = false
	s.today = {}
	day_changed.emit()
	return int(s.day)

## is Ivy here at all (installed and not quit)? After the first week the answer stops
## depending on whether she's installed or running: see Haunting.returns
func ivy_on() -> bool:
	return not s.is_empty() and s.ivy.installed and not s.ivy.quit

## can she be heard at all? Installed and running, or (later) whether you like it or not
func ivy_here() -> bool:
	if s.is_empty(): return true
	return ivy_on() or bool(s.ivy.get("lingering", false))

func installed(app: String) -> bool:
	if app == "ivy": return s.ivy.installed
	return bool(s.apps.get(app, false))

## a notification for the bell's history
func remember_notif(title: String, text: String, icon: String) -> void:
	s.notifs.append({"title": title, "text": text, "icon": icon, "at": U.now()})
	while s.notifs.size() > 60: s.notifs.pop_front()

func days_known() -> int:
	return max(1, int(ceil(float(U.now() - int(s.born)) / U.DAY)))

# ---------------------------------------------------------------- money
func pay(cents: int, what: String) -> void:
	s.money = int(s.money) + cents
	s.ledger.append({"at": U.now(), "what": what, "cents": cents})
	while s.ledger.size() > 120: s.ledger.pop_front()
	changed.emit()

func spend(cents: int, what: String) -> bool:
	if int(s.money) < cents: return false
	pay(-cents, what)
	return true

# ---------------------------------------------------------------- memory
func _norm(x: String) -> String:
	var t := x.to_lower()
	var out := ""
	for c in t:
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c == " ": out += c
	return " ".join(out.split(" ", false))

func add_fact(text: String, src := "rule") -> bool:
	text = " ".join(U.clean(text, 160).split(" ", false)).strip_edges().trim_suffix(".").trim_suffix("!")
	if text.length() < 4: return false
	var n := _norm(text)
	if n == "": return false
	var facts: Array = s.memory.facts
	for i in facts.size():
		var m := _norm(facts[i].text)
		if m == n or m.contains(n) or n.contains(m):
			if n.length() > m.length(): facts[i] = {"text": text, "at": U.now(), "src": src}
			return false
	facts.append({"text": text, "at": U.now(), "src": src})
	while facts.size() > 80: facts.pop_front()
	return true

func remember(said: String) -> void:
	s.memory.said.append({"text": U.clean(said, 240), "at": U.now()})
	while s.memory.said.size() > 40: s.memory.said.pop_front()

func forget(needle: String) -> void:
	needle = needle.to_lower()
	var m: Dictionary = s.memory
	m.facts = m.facts.filter(func(f): return not f.text.to_lower().contains(needle))
	m.said = m.said.filter(func(f): return not f.text.to_lower().contains(needle))
	s.chat = s.chat.filter(func(c): return not c.content.to_lower().contains(needle))

func push_chat(role: String, content: String) -> void:
	s.chat.append({"role": role, "content": U.clean(content, 800)})
	while s.chat.size() > 30: s.chat.pop_front()

# ---------------------------------------------------------------- the save: AES-256, its key only in this user's own folder
func _key(create: bool) -> PackedByteArray:
	if FileAccess.file_exists(KEY):
		var k := Marshalls.base64_to_raw(FileAccess.get_file_as_string(KEY).strip_edges())
		if k.size() == 32: return k
	if not create: return PackedByteArray()
	var k := Crypto.new().generate_random_bytes(32)
	var f := FileAccess.open(KEY, FileAccess.WRITE)
	f.store_string(Marshalls.raw_to_base64(k))
	f.close()
	FileAccess.set_unix_permissions(ProjectSettings.globalize_path(KEY), FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
	return k

## the saved state, {} if there's none; sets `broken` when there is one that can't be read
func load_save() -> Dictionary:
	broken = ""
	if not FileAccess.file_exists(SAVE): return {}
	var k := _key(false)
	if k.is_empty():
		broken = "its key is missing"
		return {}
	var f := FileAccess.open_encrypted(SAVE, FileAccess.READ, k)
	if f == null:
		broken = "it was changed by something else, or its key doesn't match (%s)" % error_string(FileAccess.get_open_error())
		return {}
	var o = JSON.parse_string(f.get_as_text())
	if not (o is Dictionary):
		broken = "it isn't a save Haven OS understands"
		return {}
	return o

func save_now() -> void:
	if s.is_empty() or no_save or broken != "": return
	s.lastSeen = U.now()
	var k := _key(true)
	var tmp := SAVE + ".new"
	var f := FileAccess.open_encrypted(tmp, FileAccess.WRITE, k)
	if f == null:
		push_warning("couldn't save: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(s))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(SAVE))

var _save_timer: SceneTreeTimer
func save_soon() -> void:
	if _save_timer and _save_timer.time_left > 0: return
	_save_timer = get_tree().create_timer(1.5)
	_save_timer.timeout.connect(save_now)

## erase everything: the save and its key
func hard_reset() -> void:
	for p in [SAVE, SAVE + ".new", KEY]:
		if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	s = {}

# ---------------------------------------------------------------- the browser version's save
## the save from before (Haven OS in a browser window), decrypted once and carried over
func old_save() -> Dictionary:
	if OS.get_name() == "Windows": return {}  # the browser version only ran on Linux
	var dir := OS.get_environment("XDG_DATA_HOME")
	if dir == "": dir = OS.get_environment("HOME") + "/.local/share"
	var path := dir + "/ivy/ivy-os.save"
	if not FileAccess.file_exists(path): return {}
	var key := PackedByteArray()
	var kf := dir + "/ivy/.key"
	if FileAccess.file_exists(kf):
		key = Marshalls.base64_to_raw(FileAccess.get_file_as_string(kf).strip_edges())
	if key.size() != 32 and not _kde():
		var out := []
		if OS.execute("secret-tool", ["lookup", "application", "ivy", "item", "memory-key"], out) == 0 and out.size():
			key = Marshalls.base64_to_raw(str(out[0]).strip_edges())
	if key.size() != 32: return {}
	var blob := FileAccess.get_file_as_bytes(path)
	var magic := "IVYENC1\n".to_utf8_buffer()
	if blob.size() < magic.size() + 12 + 16 or blob.slice(0, magic.size()) != magic: return {}
	var nonce := blob.slice(magic.size(), magic.size() + 12)
	var ct := blob.slice(magic.size() + 12, blob.size() - 16)
	# AES-GCM is counter mode underneath: block i is the key's encryption of nonce || (i + 2)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_ECB_ENCRYPT, key)
	var plain := PackedByteArray()
	var i := 0
	while i * 16 < ct.size():
		var ctr := nonce.duplicate()
		var n := i + 2
		ctr.append_array(PackedByteArray([(n >> 24) & 255, (n >> 16) & 255, (n >> 8) & 255, n & 255]))
		var ks := aes.update(ctr)
		for j in range(min(16, ct.size() - i * 16)):
			plain.append(ct[i * 16 + j] ^ ks[j])
		i += 1
	aes.finish()
	var o = JSON.parse_string(plain.get_string_from_utf8())
	return o if o is Dictionary and o.has("stats") else {}

func _kde() -> bool:
	var desk := (OS.get_environment("XDG_CURRENT_DESKTOP") + ":" + OS.get_environment("DESKTOP_SESSION")).to_lower()
	return "kde" in desk or "plasma" in desk or OS.get_environment("KDE_FULL_SESSION") != ""
