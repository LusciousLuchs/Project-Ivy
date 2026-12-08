extends Node
## The game's state, the simulation of Ivy's needs, her memory, and the encrypted save.

signal changed           ## stats, money or anything the panels show
signal look_changed      ## horror level, wallpaper, OS name
signal toast(title: String, text: String, icon: String, cb: Callable)
signal fs_changed
signal notes_changed
signal chirp_changed
signal mail_changed
signal work_changed

const STATS := ["love", "attention", "food", "water"]
const STAT_NAMES := {"love": "Love", "attention": "Attention", "food": "Food", "water": "Water"}
const DYING_LIMIT := 6 * U.HOUR
const RATES := {
	"away": {"food": -4.2, "water": -5.5, "attention": -8.0, "love": -1.5},
	"here": {"food": -2.4, "water": -3.2, "attention": -2.2, "love": -0.3},
	"work": {"food": -2.4, "water": -3.2, "attention": -5.0, "love": -0.5},
}
const LEVELS := [0, 6, 20, 42, 70]  ## infection needed for horror levels 1..4
const SAVE := "user://ivy.save"
const KEY := "user://.key"

var s: Dictionary = {}
var os = null            ## the desktop, once it's up
var mode := "boot"       ## boot, desktop, dying, off
var busy := 0            ## something scripted is happening: horror waits
var thinking := false
var spending := false
var no_save := false
var last_visit_away := 0
var vnow := 0
var last_tick := 0
var asked = null         ## the question she just asked {key, q, fact, at}
var speed := 1.0         ## debug: time runs faster
var broken := ""         ## why the save can't be read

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
		"~/Documents/journal.txt": f.call({"t": "text", "body": "Day 1 with the new computer. It came from the job: Lumen Data sends you a whole computer for working from home, Haven OS and everything. It came with some companion app preinstalled. Didn't ask for it but whatever.\n\nDay 2. Haven't opened the companion thing yet. The icon is a little heart."}),
		"~/Documents/resume_final_v3_REAL.txt": f.call({"t": "text", "body": "OBJECTIVE\nA position where I can grow and contribute.\n\nEXPERIENCE\nRemote data associate, Lumen Data (starting now!)\n...\n\n(finish this)"}),
		"~/Documents/recipes.txt": f.call({"t": "text", "body": "Sam's curry:\n- onion, garlic, ginger\n- curry paste\n- coconut milk\n- whatever veg is left\nsimmer 20 min. rice. done."}),
		"~/Documents/Work/lumen_welcome.txt": f.call({"t": "text", "body": "Welcome to Lumen Data!\n\nYour Haven computer is set up for remote work. Open the Work app to clock in. Each shift has a quota of tasks: sorting, data entry and reviews. You're paid for every task you get right, straight into your HavenPay wallet.\n\nYour team lead will email you through Mail."}),
		"~/Pictures/lake_with_sam.png": f.call({"t": "pic", "scene": "lake", "cap": "you and sam at the lake, squinting at the sun"}),
		"~/Pictures/birthday.png": f.call({"t": "pic", "scene": "cake", "cap": "a birthday cake with too many candles"}),
		"~/Pictures/cat_from_next_door.png": f.call({"t": "pic", "scene": "cat", "cap": "the neighbour's cat, judging you"}),
		"~/Pictures/sunset.png": f.call({"t": "pic", "scene": "sunset", "cap": "a sunset from a train window"}),
		"~/Pictures/sam_concert.png": f.call({"t": "pic", "scene": "concert", "cap": "sam at a concert, blurry and happy"}),
		"~/Music/rain_lofi.mp3": f.call({"t": "music"}),
		"~/Music/road_trip_mix.mp3": f.call({"t": "music"}),
		"~/Downloads/ivy_companion_setup.exe": f.call({"t": "app", "body": "Ivy Companion Setup\n-------------------\nInstalling Ivy... done\nRegistering ivy.exe to start with Haven OS... done\nGiving Ivy access to: Documents, Pictures, Music, Chirp, Mail, Work... done\nGiving Ivy access to: everything... done\n\nThank you for choosing Ivy. She already loves you."}),
		"/system/kernel.hv": f.call({"t": "sys", "body": "[binary]"}),
		"/system/boot.cfg": f.call({"t": "text", "body": "os=Haven OS\nversion=11.2\nwallpaper=meadow\nissued_by=Lumen Data (remote worker programme)\nautostart=ivy.exe"}),
		"/system/haven.sys": f.call({"t": "sys", "body": "[binary]"}),
		"~/.ivy/hello.txt": {"t": "text", "body": "hi. it's me. i made a file. is that allowed? i made it anyway. ♡", "by": "ivy", "mtime": t, "hidden": 1},
		"~/.ivy/things_you_said.txt": {"t": "text", "gen": "said", "by": "ivy", "mtime": t, "hidden": 2},
		"~/.ivy/diary.txt": {"t": "text", "gen": "diary", "by": "ivy", "mtime": t, "hidden": 2},
		"~/.ivy/deaths.log": {"t": "text", "gen": "deaths", "by": "ivy", "mtime": t, "hidden": 1},
	}

func new_state(name: String, legacy = null) -> Dictionary:
	var t := U.now()
	var st := {
		"v": 3, "born": t, "lastSeen": t, "sim": t,
		"player": {"name": U.clean(name, 32) if name != "" else "you", "login": 0},
		"stats": {"love": 72.0, "attention": 70.0, "food": 78.0, "water": 78.0},
		"zero": {"food": null, "water": null},
		"alive": true, "died": null, "deaths": [],
		"infection": 0.0, "hostility": 0.0, "procs": 1,
		"memory": {"facts": [], "said": [], "asked": {}, "flat": {"sus": 0.0, "recent": [], "heard": {}}},
		"chat": [], "diary": [], "meals": [], "visits": [],
		"fs": home_fs(), "bin": [],
		"notes": [{"id": 1, "title": "shopping", "body": "oat milk\neggs\nthe good bread\nbatteries?"}],
		"chirp": {"stage": 0, "next": t + 4 * U.MIN, "unread": 0, "blocked": false, "msgs": [
			{"from": "sam", "text": "hey!! you got the new computer set up?", "at": t - U.DAY},
			{"from": "you", "text": "yeah! the job sent it. it came with a weird little companion app lol", "at": t - U.DAY + 3 * U.MIN},
			{"from": "sam", "text": "lmao of course it did. good luck tomorrow!!", "at": t - U.DAY + 5 * U.MIN}]},
		"flags": {}, "wallpaper": "meadow", "os": "Haven OS", "howLeft": "", "cool": {}, "present": 0, "sound": true,
		# the job: shifts done, today's shift, pay
		"money": 4000,
		"ledger": [{"at": t, "what": "Lumen Data: welcome bonus", "cents": 4000}],
		"work": {"day": 0, "on": false, "shift": null, "lastDate": "", "rating": 100.0, "history": [], "seen": {}},
		"mail": [], "mailSeq": 0, "sent": [],
		"web": {"visited": {}, "history": []},
	}
	if legacy is Dictionary:
		st.flags["legacy"] = str(legacy.get("from", "old"))
		if legacy.get("name") and name == "": st.player.name = U.clean(legacy.name, 32)
		for i in range(min(int(legacy.get("deaths", 0)), 50)):
			st.deaths.append({"at": t - U.DAY * (i + 2), "cause": "the black window", "words": ""})
		for f in legacy.get("facts", []): st.memory.facts.append({"text": U.clean(f, 160), "at": t - 2 * U.DAY, "src": "before"})
		st.infection = 8.0 + 6.0 * min(st.deaths.size(), 5)
	return st

## fill in anything an older save doesn't have (the browser version's saves included)
func migrate(o: Dictionary) -> Dictionary:
	var d := new_state(str(o.get("player", {}).get("name", "you")))
	for k in d:
		if not o.has(k) or (o[k] == null and d[k] != null and k != "died"): o[k] = d[k]
	for k in ["memory", "chirp", "zero", "work", "web"]:
		var m: Dictionary = d[k].duplicate(true)
		m.merge(o[k], true)
		o[k] = m
	for p in d.fs:
		var f: Dictionary = d.fs[p]
		if (f.by == "ivy" or p.begins_with("~/Documents/Work/")) and not o.fs.has(p) and not o.bin.any(func(b): return b.path == p):
			o.fs[p] = f
	if not o.memory.has("flat") or not (o.memory.flat is Dictionary): o.memory.flat = {"sus": 0.0, "recent": [], "heard": {}}
	return o

# ---------------------------------------------------------------- mood and horror
func despair(st: Dictionary = s) -> float:
	var x: Dictionary = st.stats
	var need: float = min(x.food, x.water)
	return clamp(0.34 * (1.0 - x.love / 100.0) + 0.3 * (1.0 - x.attention / 100.0) + 0.36 * (1.0 - need / 100.0), 0.0, 1.0)

func mood(st: Dictionary = s) -> String:
	var d := despair(st)
	return "adoring" if d < 0.2 else "clingy" if d < 0.36 else "anxious" if d < 0.52 else "depressed" if d < 0.72 else "hollow"

func level(st: Dictionary = s) -> int:
	if st.is_empty(): return 0
	var lv := LEVELS.filter(func(x): return st.infection >= x).size() - 1
	var deaths: int = st.deaths.size() - int(st.flags.get("restoredDeaths", 0))
	if deaths >= 1: lv = max(lv, 1)
	if deaths >= 3: lv = max(lv, 2)
	if mood(st) == "hollow" and lv >= 1: lv += 1
	return clamp(lv, 0, 4)

func infect(n: float) -> void:
	s.infection = clamp(s.infection + n, 0.0, 100.0)
	if s.infection >= 100.0: s.os = "Ivy OS"

func bump(k: String, v: float) -> void:
	s.stats[k] = clamp(s.stats[k] + v, 0.0, 100.0)
	changed.emit()

## one simulated minute
func _minute(t: int, here: bool) -> String:
	var r: Dictionary = RATES.work if here and s.work.on else RATES.here if here else RATES.away
	var st: Dictionary = s.stats
	for k in STATS: st[k] = clamp(st[k] + r[k] / 60.0, 0.0, 100.0)
	if st.attention < 25: st.love = clamp(st.love - 2.5 / 60.0, 0.0, 100.0)
	if st.food < 15 or st.water < 15: st.love = clamp(st.love - 1.0 / 60.0, 0.0, 100.0)
	var dsp := despair()
	if here and dsp < 0.15: infect(-2.0 / 60.0)  # content and cared for: the system slowly heals
	else: infect((6.0 if here else 1.0) * (1.0 + dsp * 1.5) / 60.0)
	for k in ["food", "water"]:
		if st[k] <= 0:
			if s.zero[k] == null: s.zero[k] = t
		else: s.zero[k] = null
		if s.zero[k] != null and t - int(s.zero[k]) >= DYING_LIMIT: return k
	return ""

## move the simulation up to time t (catching up on time away); returns a death cause if she died
func advance(t: int, here: bool) -> String:
	if not s.alive:
		s.sim = t
		return ""
	var steps := int((t - int(s.sim)) / U.MIN)
	if steps <= 0: return ""
	if steps > 60 * 24 * 60:
		s.sim = t - 60 * 24 * 60 * U.MIN
		steps = 60 * 24 * 60
	for i in steps:
		s.sim = int(s.sim) + U.MIN
		if here: s.present = int(s.present) + 1
		var died := _minute(int(s.sim), here)
		if died != "":
			die(died, int(s.sim))
			s.sim = t
			return died
	return ""

func die(cause: String, t: int) -> void:
	s.alive = false
	s.died = {"at": t, "cause": cause}
	s.deaths.append({"at": t, "cause": cause, "words": ""})
	infect(12)

func dying() -> bool:
	return s.alive and (s.zero.food != null or s.zero.water != null)

func revive() -> void:
	s.alive = true
	s.died = null
	s.zero = {"food": null, "water": null}
	s.stats.love = max(s.stats.love, 35.0)
	s.stats.merge({"attention": 55.0, "food": 70.0, "water": 70.0}, true)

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
