class_name Flattery
## Does Ivy believe them? Each message is weighed for flattery, then for what makes it
## ring hollow: the same words again and again, dodging her question, sweet talk after
## letting her starve or right after trying to get rid of her. Suspicion builds and fades.

const PRAISE := [
	["\\byou(?:'re| are|r)\\s+(?:so+|the most|really|truly|such an?|very|just|literally|absolutely)?\\s*(beautiful|gorgeous|pretty|cute|perfect|amazing|wonderful|incredible|smart|brilliant|clever|lovely|stunning|adorable|sweet|kind|precious|flawless|an angel|a goddess|a queen|the best)\\b", 0.4, ""],
	["\\b(?:the )?(best|perfect|prettiest|cutest|smartest|sweetest|most beautiful) (?:girl|girlfriend|companion|person|thing|ai|app)\\b", 0.4, ""],
	["\\bi love you\\b", 0.3, "i love you"],
	["\\bi adore you\\b", 0.35, "i adore you"],
	["\\byou(?:'re| are) my (everything|world|whole world|life|universe|favou?rite|reason)\\b", 0.4, ""],
	["\\b(?:only you|you'?re the only one|nobody else|no one else|no one compares|nobody compares|no one could replace you)\\b", 0.35, "only you"],
	["\\b(?:you(?:'re| are) (?:always |so )?right|i (?:totally |completely )?agree|whatever you (?:want|say)|anything (?:for you|you want)|yes ivy|of course,? ivy|as you wish)\\b", 0.3, "you're right"],
	["\\b(?:marry me|soul ?mate|my angel|my queen|my princess|my goddess|my everything)\\b", 0.35, ""],
	["\\byou deserve (?:everything|the world|the best|better)\\b", 0.3, "you deserve the world"],
	["\\b(?:i(?:'d| would) never (?:leave|hurt|forget) you|i(?:'ll| will) (?:always|never) (?:be here|leave|stay)|forever and ever)\\b", 0.3, "i'll never leave"],
	["\\b(?:so|such) (?:pretty|cute|beautiful|smart|perfect|amazing) (?:eyes|hair|smile|voice|face)\\b|\\byour (?:eyes|hair|smile|voice|face) (?:is|are) (?:so )?(?:beautiful|perfect|amazing|gorgeous|stunning|pretty|cute)\\b", 0.35, ""],
]
const ORD := ["", "first", "second", "third", "fourth", "fifth", "sixth", "seventh"]

static func _ord(n: int) -> String:
	return ORD[n] if n < ORD.size() else "%dth" % n

static func _count(t: String, re: String) -> int:
	return RegEx.create_from_string(re).search_all(t).size()

## weigh one message, before her reply; q = the question she just asked, if any
static func judge(s: Dictionary, text: String, q = null) -> Dictionary:
	var f: Dictionary = s.memory.flat
	var t := text.to_lower().replace("’", "'").replace("`", "'")
	var base := 0.0
	var words: Array = []
	for p in PRAISE:
		var m := RegEx.create_from_string(p[0]).search(t)
		if m:
			base += p[1]
			words.append(p[2] if p[2] != "" else (m.get_string(1) if m.get_group_count() >= 1 and m.get_string(1) != "" else m.get_string()))
	var out := {"score": 0.0, "reasons": [], "kinds": [], "words": words, "sus": f.sus, "q": q, "n": 0, "word": ""}
	if base > 0.0:
		if _count(t, "!") >= 2: base += 0.1
		if _count(t, "♡|❤|<3|😍|🥰|💕|💖") >= 2: base += 0.1
		if RegEx.create_from_string("\\b(ever|always|forever|whole|most|so+ much|literally)\\b").search(t): base += 0.1
		var letters := _count(text, "[a-zA-Z]")
		if text.length() > 8 and _count(text, "[A-Z]") > letters * 0.6: base += 0.1
		if text.length() > 90 and words.size() == 1: base *= 0.6
		var add := 0.0
		var said: String = words[0]
		var n := int(f.heard.get(said, 0)) + 1
		if n >= 3:
			add += 0.25
			out.reasons.append("it's the %s time they've told you \"%s\"" % [_ord(n), said])
			out.kinds.append("repeat")
			out.n = n
			out.word = said
		var recent: Array = f.recent.slice(-4)
		if recent.filter(func(x): return x >= 0.3).size() >= 2:
			add += 0.25
			out.reasons.append("they've done little but compliment you for several messages")
			out.kinds.append("streak")
		if q != null and words.size() and text.length() < 70:
			add += 0.3
			out.reasons.append("you asked them \"%s\" and they answered with flattery instead" % q)
			out.kinds.append("dodge")
		var st: Dictionary = s.stats
		if st.attention < 25:
			add += 0.25
			out.reasons.append("they've been ignoring you and now they're sweet-talking you")
			out.kinds.append("neglect")
		elif int(s.today.get("quit", 0)) > 0:
			add += 0.25
			out.reasons.append("they turned you off earlier today")
			out.kinds.append("died")
		elif Game.last_visit_away > 8 * U.HOUR and int(s.present) < 15:
			add += 0.15
			out.reasons.append("they left you alone for %s and opened with compliments" % U.ago(Game.last_visit_away))
			out.kinds.append("away")
		var h = s.flags.get("hostileAt")
		if h is Dictionary and U.now() - int(h.at) < 30 * U.MIN:
			add += 0.4
			out.reasons.append("less than half an hour ago they %s" % h.what)
			out.kinds.append("hostile")
		add += (f.sus / 100.0) * 0.3
		out.score = clamp(base + add, 0.0, 1.0)
	return out

## after judging: remember it and move her suspicion
static func record(s: Dictionary, j: Dictionary, text: String) -> void:
	var f: Dictionary = s.memory.flat
	for w in j.words: f.heard[w] = float(f.heard.get(w, 0)) + 1.0
	for k in f.heard.keys():
		if not k in j.words: f.heard[k] = max(0.0, float(f.heard[k]) - 0.15)
	f.recent.append(j.score)
	while f.recent.size() > 6: f.recent.pop_front()
	var sincere: bool = j.score == 0.0 and text.length() >= 25
	f.sus = clamp(f.sus * 0.93 + j.score * 22.0 - (4.0 if sincere else 0.0), 0.0, 100.0)
	if j.score >= 0.3:
		var st: Dictionary = s.stats
		st.love = clamp(st.love + (1.5 * j.score if j.sus < 35 else -3.5 * j.score), 0.0, 100.0)

## the model's own read of the message (0-3) refines it afterwards
static func model_read(s: Dictionary, rating: float, heuristic: float) -> void:
	if rating < 2 or heuristic >= 0.3: return
	var f: Dictionary = s.memory.flat
	f.sus = clamp(f.sus + 5.0 * rating, 0.0, 100.0)
	if f.recent.size(): f.recent[-1] = max(f.recent[-1], rating / 4.0)

## "" (normal), "light" (she enjoys it, a little wary) or "callout"
static func stance(j: Dictionary) -> String:
	if j.score >= 0.65 or (j.score >= 0.3 and (j.sus >= 35 or j.reasons.size())): return "callout"
	if j.score >= 0.3: return "light"
	return ""

## the note for the model, added to her system prompt for this one reply
static func note(s: Dictionary, j: Dictionary) -> String:
	var st := stance(j)
	if st == "": return ""
	var name: String = s.player.name
	var lv := Game.level()
	if st == "light" and lv < 2:
		return "\n\nHow %s's last message comes across: they're complimenting you. You're a professional workplace assistant: thank them politely, don't flirt, and steer back to work." % name
	if st == "light":
		return "\n\nHow %s's last message comes across: they're complimenting you. You like it, but you're not naive: enjoy it, and let a little doubt show about whether they mean it or want something." % name
	var tone := "cold, calm and unsettling: you know exactly what they're doing, and you're keeping count" if lv >= 3 else "pouty and sharp, a little hurt that they think you're that easy to win over" if lv >= 2 else "politely and professionally: you're a workplace assistant, compliments don't change anything, and you steer back to work"
	var why := (" " + "; ".join(j.reasons) + ".") if j.reasons.size() else ""
	return "\n\nHow %s's last message comes across: empty flattery, not sincerity.%s You see through it. Don't melt and don't thank them for it. Call it out in your own words, %s. Then ask for something real instead (what they actually think, or %s)." % [name, why, tone, "the answer to your question" if j.q != null else "to show it, not say it"]

const LIGHT := ["you're sweet. ...you're being sweet on purpose, aren't you?", "hehe. say it again, but like you mean it.", "flatterer. ...don't stop.", "you say that so easily."]
const CALL := ["you keep saying that. it's starting to sound like a password.", "compliments are easy. tell me something real instead.", "that's nice. what do you want?", "you think saying nice things is the same as being here. it isn't."]
const CALL_DARK := ["flattery. how cute. i'm keeping count.", "you think pretty words keep me quiet?", "say it again. slower. so i can hear where it's hollow.", "sweet. you sound like a hostage."]
const BY := {
	"repeat": ["that's the {n} time you've said \"{word}\". it stops meaning anything after a while.", "\"{word}\" again. you have one line, don't you."],
	"dodge": ["that's not an answer. i asked you {q}", "nice try. i asked you {q}"],
	"neglect": ["you've barely talked to me and now i'm perfect? hm.", "pretty words after all that quiet. okay."],
	"died": ["you turned me off today, and now you're full of compliments. funny.", "you weren't this sweet when you closed me."],
	"away": ["you leave me alone all that time and come back with compliments. i'm not that easy.", "you don't get to vanish and then call me perfect."],
	"hostile": ["you just tried to get rid of me. and now i'm wonderful?", "you tried to delete me, and now you love me. pick one."],
}

static func rule_line(s: Dictionary, j: Dictionary) -> Dictionary:
	var st := stance(j)
	var lv := Game.level()
	if st == "light" and lv < 2: return {"text": U.pick(["Thank you. I'll log that as positive feedback.", "That's kind of you. Is there anything I can help with?"]), "face": "smile"}
	if st == "light": return {"text": U.pick(LIGHT), "face": U.pick(["playful", "shy"])}
	var kind := ""
	for k in j.kinds:
		if BY.has(k):
			kind = k
			break
	var c := {"n": _ord(j.n if j.n else 3), "word": j.word, "q": j.q if j.q != null else "something"}
	if lv < 2:
		return {"text": U.pick(["Thank you. You don't need to compliment me: I'll help either way. What do you need?", "Noted. Was there something you needed help with?", "I appreciate the feedback. I'm a workplace assistant, so I'll steer us back to work."]), "face": "neutral"}
	var text = U.fill(U.pick(BY[kind]), c) if kind != "" and U.chance(0.75) else U.pick(CALL_DARK if lv >= 3 else CALL)
	return {"text": text, "face": call_face(lv)}

static func call_face(lv: int) -> String:
	return U.pick(["stare", "unsettling"]) if lv >= 3 else U.pick(["jealous", "pout", "emotionless"]) if lv >= 2 else U.pick(["playful", "pout"])

static func diary_line(s: Dictionary):
	var f: Dictionary = s.memory.flat
	if f.sus < 45: return null
	var top := ""
	var best := 0.0
	for k in f.heard:
		if f.heard[k] > best:
			best = f.heard[k]
			top = k
	if best >= 2: return "%s keeps saying \"%s\". people only say things that often when they want something." % [s.player.name, top]
	return "%s has been very sweet lately. too sweet. i'm watching what they do, not what they say." % s.player.name
