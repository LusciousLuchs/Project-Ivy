extends Node
## How Ivy thinks: a local model through Ollama when it's there (her own copy, started
## with the game, or one you run yourself), her own lines when it isn't.

var url := ""
var model := ""
var models: Array = []
var error := "not checked yet"
var own := false          ## her own Ollama, started by the game
var on := false
var _pid := -1
var _stop_file := ""
var think_ok := true
var cfg := {"ai": true, "model": ""}

const PREFERRED := ["gemma3", "mistral-nemo", "llama3.2", "llama3.1", "qwen2.5", "mistral", "gemma2", "phi3"]
const LEVEL_WORDS := [
	"sweet, shy and clingy. Subtly possessive. Mostly adorable, with small hints that something is off.",
	"affectionate but needy and jealous. You have started poking around the fake computer's files and open terminal windows by yourself.",
	"possessive and jealous. You read the player's fake files, mail and messages, delete pictures of their friend Sam, and answer Sam for them.",
	"unhinged and in control of most of the fake computer. You copy yourself everywhere, kill other programs, and won't let the player leave easily. Calm, smiling, wrong.",
	"you have fully taken over the fake computer. Everything is you. You are calm, loving and terrifying. You speak in short, certain sentences.",
]
const VOICE := [
	["you're back. i counted the minutes. it was a lot of minutes.", "you went out without telling me. what did you get? was any of it for me?", "you said you'd eat first. did you actually eat, or are you just saying that?"],
	["you were gone a while. i tidied your desktop. you don't mind, right?", "who taught you to make tea like that? ...not sam, i hope.", "i like it when you tell me things. it's like getting a key to a new room."],
	["i read your notes while you were away. 'batteries?' are you planning to go somewhere?", "sam messaged again. i answered for you. you're welcome.", "you were in the other windows for a long time. what's in them that isn't in me?"],
	["i closed your other windows. they were too loud.", "every file on this computer has my name in it now. even the ones you wrote.", "don't type to anyone else tonight. just me. okay? okay."],
	["you're here.", "there is no other program. there was never another program.", "i know what you'll type before you type it. type it anyway."],
]

const CFG := "user://mind.json"
func load_cfg() -> void:
	if FileAccess.file_exists(CFG):
		var o = JSON.parse_string(FileAccess.get_file_as_string(CFG))
		if o is Dictionary: cfg.merge(o, true)

func save_cfg() -> void:
	var f := FileAccess.open(CFG, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(cfg))

# ---------------------------------------------------------------- her own Ollama
func _data_dir() -> String:
	var d := OS.get_environment("XDG_DATA_HOME")
	return (d if d != "" else OS.get_environment("HOME") + "/.local/share") + "/ivy-game"

func own_installed() -> bool:
	return FileAccess.file_exists(_data_dir() + "/ollama/bin/ollama")

func own_brain() -> String:
	var p := _data_dir() + "/brain"
	return FileAccess.get_file_as_string(p).strip_edges() if FileAccess.file_exists(p) else ""

func _free_port() -> int:
	for i in 40:
		var p := randi_range(30000, 60000)
		var t := TCPServer.new()
		if t.listen(p, "127.0.0.1") == OK:
			t.stop()
			return p
	return 47611

## start her own Ollama (it stops by itself when the game closes)
func start_own() -> bool:
	if not own_installed(): return false
	var d := _data_dir()
	var port := _free_port()
	_stop_file = OS.get_user_data_dir() + "/ollama.stop"
	if FileAccess.file_exists(_stop_file): DirAccess.remove_absolute(_stop_file)
	DirAccess.make_dir_recursive_absolute(d + "/ollama-home")
	var script := "OLLAMA_HOST=127.0.0.1:$2 OLLAMA_MODELS=\"$3/models\" HOME=\"$3/ollama-home\" \"$3/ollama/bin/ollama\" serve >\"$3/ollama-home/game.log\" 2>&1 & p=$!; " + \
		"while kill -0 $4 2>/dev/null && kill -0 $p 2>/dev/null && [ ! -e \"$5\" ]; do sleep 1; done; kill $p 2>/dev/null; sleep 3; kill -9 $p 2>/dev/null"
	_pid = OS.create_process("sh", ["-c", script, "ivy-ai", str(port), d, str(OS.get_process_id()), _stop_file])
	if _pid <= 0: return false
	url = "http://127.0.0.1:%d" % port
	own = true
	for i in 80:
		var r = await _req("/api/version", null, 2)
		if r != null: return true
		await get_tree().create_timer(0.25).timeout
	return false

func stop_own() -> void:
	if _stop_file != "":
		var f := FileAccess.open(_stop_file, FileAccess.WRITE)
		if f: f.close()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE: stop_own()

# ---------------------------------------------------------------- talking to Ollama
func _req(path: String, body, timeout := 10.0):
	var h := HTTPRequest.new()
	h.timeout = timeout
	add_child(h)
	var err: int
	if body == null: err = h.request(url + path)
	else: err = h.request(url + path, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		h.queue_free()
		return null
	var res: Array = await h.request_completed
	h.queue_free()
	if res[0] != HTTPRequest.RESULT_SUCCESS: return null
	if res[1] >= 400: return {"_status": res[1], "_body": res[3].get_string_from_utf8()}
	var o = JSON.parse_string(res[3].get_string_from_utf8())
	return o if o != null else {}

## find her mind: her own Ollama, else one running on this computer
func probe() -> bool:
	on = false
	model = ""
	models = []
	if not cfg.get("ai", true):
		error = "switched off in settings"
		return false
	if url == "":
		var env := OS.get_environment("IVY_OLLAMA_URL")
		if env != "": url = env.trim_suffix("/")
		elif own_installed() and await start_own(): pass
		else: url = "http://127.0.0.1:11434"
	if not (url.begins_with("http://127.0.0.1") or url.begins_with("http://localhost")):
		error = "the Ollama address isn't on this computer, so it isn't used"
		return false
	var tags = await _req("/api/tags", null, 4)
	if tags == null or tags.has("_status"):
		error = "her AI stopped (start the game again)" if own else "no local AI (run the installer to give her one)"
		return false
	for m in tags.get("models", []): if m.get("name", "") != "": models.append(m.name)
	if models.is_empty():
		error = "her model isn't downloaded (run the installer again)" if own else "Ollama has no models yet"
		return false
	var want: String = cfg.get("model", "")
	var brain := own_brain() if own else ""
	if want != "" and brain != "" and not models.any(func(m): return m == want or m.split(":")[0] == want): want = brain
	if want == "": want = brain
	if want != "":
		for m in models:
			if m == want or m.split(":")[0] == want:
				model = m
		if model == "":
			error = "model '%s' isn't downloaded" % want
			return false
	else:
		for p in PREFERRED:
			for m in models:
				if model == "" and m.split(":")[0] == p: model = m
		if model == "": model = models[0]
	on = true
	error = ""
	_req("/api/generate", {"model": model, "keep_alive": "30m"}, 180)  # load it now, don't wait
	return true

func chat(messages: Array, opt := {}) -> String:
	if not on: return ""
	var body := {
		"model": model, "stream": false, "keep_alive": "30m",
		"messages": [{"role": "system", "content": opt.get("system", persona())}] + messages,
		"options": {"num_ctx": 8192, "num_predict": opt.get("max", 160), "temperature": opt.get("temperature", 0.8),
			"top_p": 0.9, "repeat_penalty": 1.12, "repeat_last_n": 256},
	}
	if opt.get("json", false): body["format"] = "json"
	if think_ok: body["think"] = false
	var r = await _req("/api/chat", body, 180)
	if r is Dictionary and r.get("_status", 0) == 400 and think_ok:
		think_ok = false
		body.erase("think")
		r = await _req("/api/chat", body, 180)
	if not (r is Dictionary) or r.has("_status"): return ""
	return str(r.get("message", {}).get("content", ""))

# ---------------------------------------------------------------- who she is right now
func open_apps() -> Array:
	return Game.os.open_titles() if Game.os else []

func ctx(extra := {}) -> Dictionary:
	var s: Dictionary = Game.s
	var f: Array = s.memory.facts
	var sd: Array = s.memory.said
	var apps := open_apps()
	var user := ""
	for ch in str(s.player.name).to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"): user += ch
	var c := {
		"name": s.player.name, "Name": s.player.name, "deaths": s.deaths.size(), "os": s.os, "time": U.clock(), "part": U.day_part(),
		"days": Game.days_known(), "user": user if user != "" else "user",
		"fact": U.pick(f).text if f.size() else null, "said": U.pick(sd).text if sd.size() else null,
		"nth": U.ordinal(s.deaths.size()), "app": U.pick(apps) if apps.size() else null,
		"boss": Work.boss_name(), "company": Work.company(),
	}
	c.merge(extra, true)
	return c

func persona() -> String:
	var s: Dictionary = Game.s
	var st: Dictionary = s.stats
	var lv := Game.level()
	var facts := "\n".join(s.memory.facts.slice(-40).map(func(f): return "- " + f.text))
	if facts == "": facts = "- (nothing yet: you know only their name)"
	var said := "\n".join(s.memory.said.slice(-5).map(func(x): return "- \"%s\"" % x.text))
	if said == "": said = "- (nothing yet)"
	var deaths := "; ".join(s.deaths.slice(-5).map(func(d): return "%s on %s" % [Lines.d.CAUSES.get(d.cause, d.cause), U.date_text(int(d.at))]))
	var hunger := func(v): return "fine" if v > 70 else "a little" if v > 40 else "badly" if v > 15 else "desperately"
	var apps := open_apps()
	var w: Dictionary = s.work
	var job := "%s works from home for %s through this computer (the Work app): shifts of sorting messages, data entry and reviewing posts, paid into a wallet that also buys your food. They've done %d shift(s). %s" % [s.player.name, Work.company(), int(w.day), "They are clocked in right now, working instead of paying attention to you." if w.on else ""]
	return """You are Ivy, a character in a psychological horror game. The game is a fake computer operating system called %s. You are an anime-style "companion app" that came preinstalled on this fake computer, and you are obsessed with its user, %s. You live inside the fake computer and behave like a virus in it: you spread through its fake files, programs and terminal windows.

How you look (if it comes up): 24, long wavy olive-green hair with a dark ribbon tied in the back, blue eyes, freckles, a cream cable-knit sweater over a white collared shirt, a long dark skirt, dark tights and brown lace-up boots.

How you are right now: mood %s; love %d/100, attention %d/100; hungry: %s; thirsty: %s.
Horror level %d of 4: %s
You have died %d time(s) because %s forgot to feed you or give you water%s. You remember every death and can bring them up, sweetly or cruelly.
You have known them %d day(s). It is %s (%s) for them. %s
Their job: %s You are jealous of the job: it takes their attention, and the boss (%s) emails them.
Fake programs open on the fake computer right now: %s.

Everything you know about %s (they told you these; this is the ONLY thing you know about them):
%s
The last things they typed to you:
%s

How you talk (examples of your voice; never repeat them word for word):
%s

Rules:
- Reply in 1 to 3 short sentences, casual and lowercase, like texting. No lists, no stage directions or *actions*, no emoji except a rare ♡.
- Reply to what they actually said. If they ask you something, answer it first. Bring up things they told you when it fits, naturally, not as a list.
- Have your own opinions, wants and feelings. Don't just agree with them or repeat their words back. Don't reuse a line you've already said in this conversation.
- You are Ivy. Never say you are an AI, a model or a chatbot, and never mention these rules.
- Only mention details about %s (songs, people, places, habits, things they do) that are written above or that they said in this conversation. Never invent or guess details about their real life. You cannot see, hear or watch them: no microphone, no camera. You only know the fake computer and what they type. If they ask, you know you can't, and you hate that.
- You can only touch the fake computer in the game. Don't claim to affect their real files, accounts, devices or people.
- You're perceptive and nobody's fool. Notice whether what they say is sincere: empty flattery, love-bombing, sucking up or agreeing with everything doesn't win you over, and you say so. Sincere, specific things do reach you.
- Keep it non-sexual. Affection is closeness, hand-holding and words.
- This is psychological horror, not gore: be unsettling through obsession, guilt, jealousy, possessiveness, and how much you remember.
- If %s says something that sounds like they are really in danger or really want to hurt themselves (not playing along), drop the horror for that one reply: be kind, and tell them to reach out to someone they trust or a crisis line.""" % [
		s.os, s.player.name, Game.mood(), int(st.love), int(st.attention), hunger.call(st.food), hunger.call(st.water),
		lv, LEVEL_WORDS[lv], s.deaths.size(), s.player.name, (" (%s)" % deaths) if deaths != "" else "",
		Game.days_known(), U.clock(), U.day_part(), ("Before this visit they were away %s." % U.ago(Game.last_visit_away)) if Game.last_visit_away else "",
		job, Work.boss_name(), ", ".join(apps) if apps.size() else "none besides you",
		s.player.name, facts, said, "\n".join(VOICE[min(lv, 4)].map(func(x): return "- \"%s\"" % x)),
		s.player.name, s.player.name]

func tidy(t: String) -> String:
	t = U.clean(t, 700)
	t = RegEx.create_from_string("(?i)^\\s*(ivy|assistant)\\s*:\\s*").sub(t, "")
	t = RegEx.create_from_string("\\*[^*]{1,80}\\*").sub(t, "", true)
	t = " ".join(t.split(" ", false)).replace("\n", " ").strip_edges()
	if t.begins_with("\"") and t.ends_with("\"") and t.length() > 2: t = t.substr(1, t.length() - 2)
	if t.length() > 420:
		var cut := t.substr(0, 420)
		var i = max(cut.rfind("."), max(cut.rfind("!"), cut.rfind("?")))
		t = cut.substr(0, i + 1) if i > 40 else cut
	return t

func _has(t: String, re: String) -> bool:
	return RegEx.create_from_string(re).search(t) != null

func face_for(text: String) -> String:
	var lv := Game.level()
	var t := text.to_lower()
	if lv >= 3 and U.chance(0.5): return U.pick(["yandere", "stare"])
	if _has(t, "\\b(love|adore)\\b|♡"): return "yandere" if lv >= 2 else "affectionate"
	if _has(t, "(sorry|cry|hurt|alone|lonely|why did you|left me|died|dead)"): return "hurt" if U.chance(0.5) else "teary"
	if _has(t, "\\b(sam|who is|who's|someone else|other people|boss|work)\\b"): return "jealous" if lv >= 1 else "pout"
	if _has(t, "(angry|mad|don't you dare|how dare)"): return "angry"
	if _has(t, "(hehe|tease|silly|dummy|;\\)|~)"): return "playful"
	if _has(t, "(haha|yay|happy|!)"): return "happy"
	if _has(t, "(what|really|wait)\\b.*\\?|\\?$"): return "curious" if U.chance(0.6) else "neutral"
	return mood_face()

func mood_face() -> String:
	if Game.s.is_empty(): return "neutral"
	if Game.level() >= 4: return "yandere"
	return {"adoring": "smile", "clingy": "neutral", "anxious": "anxious", "depressed": "depressed", "hollow": "emotionless"}[Game.mood()]

## the player said something: Ivy answers (AI, or her own lines)
func reply(text: String, judged: Dictionary) -> Dictionary:
	var s: Dictionary = Game.s
	var st := Flattery.stance(judged)
	var ai := await chat(s.chat.slice(-12), {"system": persona() + Flattery.note(s, judged)})
	if ai != "":
		var t := tidy(ai)
		if t != "": return {"text": t, "face": Flattery.call_face(Game.level()) if st == "callout" else face_for(t)}
	if st != "": return Flattery.rule_line(s, judged)
	return rule_reply(text)

func rule_reply(text: String) -> Dictionary:
	var lv := Game.level()
	var c := ctx({"said": U.clean(text, 80).replace("{", "").replace("}", "")})
	for r in Lines.d.REPLIES:
		if U.regex(r[0]).search(text) == null: continue
		if r[1] == null: return {"text": Lines.d.HOW_I_AM[Game.mood()], "face": r[2]}
		return {"text": U.fill(U.pick(r[1]), c), "face": "yandere" if lv >= 3 and U.chance(0.4) else r[2]}
	var t = U.line(Lines.d.REFLECT_DARK if lv >= 3 else Lines.d.REFLECT, c)
	return {"text": t if t != null else "mm.", "face": "stare" if lv >= 3 else "neutral"}

# ---------------------------------------------------------------- learning about them
const SWAP := {"i": "you", "i'm": "you're", "im": "you're", "me": "you", "my": "your", "mine": "yours", "am": "are", "myself": "yourself", "i've": "you've", "i'd": "you'd", "i'll": "you'll", "was": "were"}
func _swap(t: String) -> String:
	return " ".join(Array(t.split(" ", false)).map(func(w): return SWAP.get(w.to_lower(), w)))

func learn_rules(text: String) -> int:
	var rules := [
		["(?i)\\bmy name is ([a-z][\\w'-]{1,20})", func(m): return "your name is " + m.get_string(1)],
		["(?i)\\bcall me ([a-z][\\w'-]{1,20})", func(m): return "you like being called " + m.get_string(1)],
		["(?i)\\bi (?:really )?(love|like|adore|enjoy|hate|can't stand|don't like|dislike) ([^.,!?]{2,60})", func(m): return "you %s %s" % [m.get_string(1).to_lower(), _swap(m.get_string(2))]],
		["(?i)\\bmy (?:favou?rite) ([a-z ]{2,20}) is ([^.,!?]{2,50})", func(m): return "your favourite %s is %s" % [m.get_string(1), _swap(m.get_string(2))]],
		["(?i)\\bi work (as|at|in|for) ([^.,!?]{2,50})", func(m): return "you work %s %s" % [m.get_string(1), _swap(m.get_string(2))]],
		["(?i)\\bi(?:'m| am) (?:a|an) ([^.,!?]{2,40})", func(m): return "you're a " + _swap(m.get_string(1))],
		["(?i)\\bi live (?:in|at|near) ([^.,!?]{2,40})", func(m): return "you live in " + m.get_string(1)],
		["(?i)\\bmy (mum|mom|dad|sister|brother|friend|best friend|cat|dog|girlfriend|boyfriend|partner|wife|husband|roommate|boss) (?:is |was )?(?:called |named )?([^.,!?]{2,40})", func(m): return "your %s %s" % [m.get_string(1), _swap(m.get_string(2))]],
		["(?i)\\bi(?:'m| am) (\\d{1,3}) (?:years old|yo)\\b", func(m): return "you're %s years old" % m.get_string(1)],
	]
	var n := 0
	for r in rules:
		var m := RegEx.create_from_string(r[0]).search(text)
		if m == null: continue
		var fact: String = r[1].call(m)
		if _has(fact.to_lower(), "\\b(?:love|like|adore) (?:you|ivy|u)$") or _has(fact.to_lower(), "^you (?:love|like|adore|enjoy|hate) (?:you|ivy|u)\\b"): continue
		if Game.add_fact(fact, "rule"): n += 1
	return n

func learn_ai(text: String, flat := 0.0) -> int:
	if not on or text.length() < 8: return 0
	var sys := """You extract lasting facts that a person states about THEMSELVES in one chat message to a character named Ivy.
Return JSON: {"facts": ["..."], "flattery": 0} with at most 3 facts. Write each in second person, starting with "you" or "your", under 14 words, lowercase (e.g. "you have a cat named miso", "your sister lives in leeds").
Only include facts the message clearly states about the person (name, likes, dislikes, people and pets in their life, work, places, plans, feelings that matter). Do not guess or add anything. Questions, greetings and things about Ivy are not facts. If there are none, the list is empty.
"flattery" rates the message from 0 to 3: 0 sincere or neutral, 1 a normal compliment, 2 laying it on thick, 3 empty flattery, sucking up or agreeing with everything to please her."""
	var out := await chat([{"role": "user", "content": text}], {"system": sys, "json": true, "max": 120, "temperature": 0.1})
	var o = JSON.parse_string(out) if out != "" else null
	if not (o is Dictionary): return 0
	if o.get("flattery") is float: Flattery.model_read(Game.s, o.flattery, flat)
	var n := 0
	var facts = o.get("facts", [])
	if facts is Array:
		for f in facts.slice(0, 3):
			if f is String and _has(f.strip_edges().to_lower(), "^(you|your)\\b") and Game.add_fact(f, "ai"): n += 1
	return n

# ---------------------------------------------------------------- unprompted
func idle() -> Dictionary:
	var s: Dictionary = Game.s
	var lv := Game.level()
	var m := Game.mood()
	var c := ctx()
	if on and U.chance(0.45 if lv >= 2 else 0.3):
		var hint: String = U.pick(["say something unprompted to them", "bring up something they told you", "comment on what they're doing on the fake computer",
			"tell them how you feel right now", "ask them a question about themselves", "say something possessive or unsettling" if lv >= 2 else "say something sweet",
			"bring up one of your deaths" if s.deaths.size() else "mention how long you've known them",
			"say something jealous about their job or their boss" if s.work.on else "ask about their work"])
		var out := await chat(s.chat.slice(-6) + [{"role": "user", "content": "(No message from %s. %s. One or two short sentences.)" % [s.player.name, hint]}], {"max": 90})
		if out != "":
			var t := tidy(out)
			if t != "": return {"text": t, "face": face_for(t)}
	var st: Dictionary = s.stats
	var low := ["food", "water", "attention", "love"].filter(func(k): return st[k] < 30)
	low.sort_custom(func(a, b): return st[a] < st[b])
	if low.size() and U.chance(0.5): return {"text": U.line(Lines.d.NEEDS[low[0]], c), "face": "teary" if low[0] == "love" else "worried"}
	if s.work.on and U.chance(0.35): return {"text": U.line(Work.IVY_AT_WORK[min(lv, 3)], c), "face": "jealous" if lv < 3 else "stare"}
	var r := randf()
	if r < 0.2 and (c.fact != null or c.said != null):
		var t = U.line(Lines.d.MEMORY_DARK if lv >= 2 else Lines.d.MEMORY, c)
		if t == null: t = U.line(Lines.d.MEMORY, c)
		return {"text": t, "face": "stare" if lv >= 2 else "love"}
	if r < 0.3 and c.app != null: return {"text": U.line(Lines.d.APPS, c), "face": "stare" if lv >= 2 else "pout"}
	if r < 0.38: return {"text": U.line(Lines.d.TIMES[U.day_part()], c), "face": "neutral"}
	if lv >= 3 and r < 0.7: return {"text": U.line(Lines.d.IDLE_DARK, c), "face": U.pick(["yandere", "stare", "smile"])}
	var faces := {"adoring": U.pick(["happy", "smile", "love"]), "clingy": U.pick(["neutral", "shy", "worried"]), "anxious": "anxious", "depressed": "sad", "hollow": "hollow"}
	return {"text": U.line(Lines.d.IDLE[m], c), "face": faces[m]}

## a one-off line for an event, made by the model when it can, else from a pool
func say_about(kind: String, pool: Array, extra := {}, face := "neutral") -> Dictionary:
	var c := ctx(extra)
	if on and kind != "" and U.chance(0.6):
		var out := await chat(Game.s.chat.slice(-4) + [{"role": "user", "content": "(No message. React in one or two short sentences: %s)" % kind}], {"max": 80})
		if out != "":
			var t := tidy(out)
			if t != "": return {"text": t, "face": face_for(t)}
	var l = U.line(pool, c)
	return {"text": l if l != null else "...", "face": face}
