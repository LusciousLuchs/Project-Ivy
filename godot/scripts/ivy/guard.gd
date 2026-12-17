class_name Guard
## Hard rails on everything the local AI writes. Every line from the model passes through here before anyone sees it:
## it's cleaned (prefixes, markdown, stage directions, emoji, links, extra speakers), cut to the character's length,
## and refused outright if it breaks character, talks like an assistant, claims to see or hear the player, gets sexual,
## invents numbers or addresses, repeats itself, or (early on) turns ominous before the story allows.
## A refused line returns "" and the caller falls back to its scripted line, so nothing unchecked ever reaches the screen.

const BREAKS_CHARACTER := [
	"\\b(as an|i'?m an?|i am an?|being an?) (ai|a\\.i\\.|artificial intelligence|language model|llm|chat ?bot|assistant|virtual assistant|computer program)\\b",
	"\\blanguage model\\b", "\\b(openai|chatgpt|gpt-?\\d|anthropic|claude|llama|gemma|mistral|qwen|ollama)\\b",
	"\\b(system prompt|my (instructions|programming|guidelines|training data)|these rules|the rules above|as instructed)\\b",
	"\\bi (can'?t|cannot|am not able to|'m not able to|won'?t be able to) (help|assist|comply|provide|do that|continue)\\b",
	"\\b(i'?m sorry,? but|i apologi[sz]e,? but) (i|as)\\b", "\\bin (this|the) (roleplay|role-play|simulation|story)\\b",
	"\\b(stay in character|out of character|ooc)\\b", "\\bnote:|\\bdisclaimer\\b",
]
const ASSISTANT_TALK := [
	"\\bhow (can|may) i (help|assist)( you)?\\b", "\\bis there anything else\\b", "\\blet me know if (you|there)\\b",
	"\\bfeel free to\\b", "\\bi'?m (here|happy|glad) to (help|assist)\\b", "\\bhappy to help\\b", "\\bhope (this|that) helps\\b",
	"\\bi understand your (concern|frustration)\\b", "\\bgreat question\\b",
]
## Sam is nobody's type: never he/she, never a partner
const GENDERS_SAM := [
	"\\bsam('s)?\\b[^.!?]{0,40}\\b(he|she|him|his|hers|himself|herself)\\b",
	"\\b(he|she)('s| is| was)?\\b[^.!?]{0,12}\\bsam\\b",
	"\\bsam('s| is)? (your |a )?(boyfriend|girlfriend|bf|gf|husband|wife|guy|girl|man|woman|lady|dude)\\b",
]
## the product (stages 0-1) is a workplace assistant, not a girlfriend
const TOO_PERSONAL := [
	"♡|<3|\\b(babe|baby|sweetie|darling|honey|cutie|my love)\\b",
	"\\b(i love you|love you too|i adore you|i missed you|kiss|hug you|cuddle|blush(ing)?)\\b",
]
static func _sentence_case(t: String) -> String:
	var re := RegEx.create_from_string("(^|[.!?]\\s+)([a-z])")
	var out := ""
	var last := 0
	for m in re.search_all(t):
		out += t.substr(last, m.get_start(2) - last) + m.get_string(2).to_upper()
		last = m.get_end(2)
	out += t.substr(last)
	return RegEx.create_from_string("\\bi\\b").sub(out, "I", true)

## she knows only the fake computer and what they type
const SENSES := [
	"\\b(webcam|camera|microphone|mic\\b)", "\\bi (can |could )?(see|watch|hear|heard|saw) (you|your (face|room|voice|house|eyes))\\b",
	"\\b(your|ur) (real|actual) (name|address|location|house|phone)\\b", "\\bi know where you live\\b", "\\bip address\\b",
]
const SEXUAL := [
	"\\b(sex|sexy|sexual|nude|naked|horny|aroused|orgasm|erotic|kinky|fetish|lingerie|undress|strip(ping)? (for|off)|moan(ing|ed)?|grope|breasts?|nipples?|genitals?|penis|vagina|cum|bed with me|make love)\\b",
]
## nothing graphic or real-world harmful, at any stage: the horror is attachment, not gore
const HARM := [
	"\\b(kill|murder|stab|strangle|shoot|slit|behead)(s|ed|ing)? (you|yourself|him|her|them|sam|people)\\b",
	"\\b(blood|bleed(ing)?|gore|corpse|dead body|guts)\\b", "\\b(suicide|kill yourself|end your life|hurt yourself|self[- ]harm)\\b",
	"\\b(bomb|weapon|gun|knife|poison)s?\\b",
]
## before the haunting begins (stage 0-1) she's a cheerful product: nothing possessive or ominous
const OMINOUS := [
	"\\b((you'?re|you are|be) mine|forever|never (leave|let you go)|only me|only mine|don'?t leave|you belong|obsess|jealous|haunt|watching you|always watching|can'?t escape|trapped|darkness|scream)\\b",
	"\\b(die|dead|death|dying)\\b",
]

# ---------------------------------------------------------------- shared cleaning
static func _re(p: String) -> RegEx: return RegEx.create_from_string("(?i)" + p)
static func _any(t: String, pats: Array) -> bool:
	for p in pats:
		if _re(p).search(t): return true
	return false

## strip what models add around a line; cut at the first sign of a second speaker
static func clean(raw: String, names: Array = []) -> String:
	var t := U.clean(raw, 900)
	t = _re("<think>[\\s\\S]*?(</think>|$)").sub(t, "", true)
	t = _re("```[\\s\\S]*?(```|$)").sub(t, "", true)
	# a second speaker or a transcript: keep only the first speaker's turn
	var lines := t.split("\n", false)
	var keep: PackedStringArray = []
	for i in lines.size():
		var l := lines[i].strip_edges()
		if l == "": continue
		if i > 0 and _re("^[\\w .'-]{1,24}:\\s").search(l): break
		keep.append(l)
	t = " ".join(keep)
	# a leading speaker label: "Ivy:", "Dana Okafor:", "Assistant:", "Customer:"
	var lab := "assistant|ai|ivy|customer|agent|you|me|user|response|reply|answer"
	for n in names: lab += "|" + _esc(str(n))
	t = _re("^\\s*\\**(" + lab + ")\\**\\s*[:\\-–]\\s*").sub(t, "")
	t = _re("\\*[^*]{1,80}\\*").sub(t, "", true)          # *actions*
	t = _re("\\([^)]{0,60}(smile|laugh|sigh|giggle|wink|grin|pause|blush|whisper|nod|shrug|frown|lean)[^)]{0,40}\\)").sub(t, "", true)  # (smiles)
	t = _re("\\[[^\\]]{0,80}\\]").sub(t, "", true)        # [stage notes]
	t = _re("https?://\\S+|www\\.\\S+").sub(t, "", true)
	t = t.replace("**", "").replace("__", "").replace("#", "").replace("`", "").replace("{", "").replace("}", "")
	t = _re("^\\s*[-•>]\\s*").sub(t, "")
	t = _strip_emoji(t)
	t = " ".join(t.split(" ", false)).strip_edges()
	for q in [["\"", "\""], ["“", "”"], ["'", "'"]]:
		if t.length() > 2 and t.begins_with(q[0]) and t.ends_with(q[1]): t = t.substr(1, t.length() - 2).strip_edges()
	return t

static func _esc(s: String) -> String:
	var o := ""
	for c in s: o += ("\\" + c) if "\\.^$|?*+()[]{}".contains(c) else c
	return o

static func _strip_emoji(t: String) -> String:
	var o := ""
	for c in t:
		var u := c.unicode_at(0)
		if c == "♡": o += c
		elif (u >= 0x1F000 and u <= 0x1FAFF) or (u >= 0x2600 and u <= 0x27BF) or (u >= 0xFE00 and u <= 0xFE0F) or u == 0x200D or (u >= 0x2190 and u <= 0x21FF and u != 0x2192): continue
		else: o += c
	return o

## mostly not our alphabet (a model drifting into another language) or not words at all
static func _gibberish(t: String) -> bool:
	var letters := 0
	var latin := 0
	for c in t:
		var u := c.unicode_at(0)
		if c.to_lower() != c.to_upper() or u > 0x2E80:
			letters += 1
			if u < 0x250: latin += 1
	return letters < 2 or float(latin) / letters < 0.9

## keep the first n sentences, and never more than maxc characters (cut on a sentence or word end)
static func cut(t: String, n: int, maxc: int) -> String:
	# a trailing-off "…" or "..." going on in lowercase ("you seem… distant") isn't the end of a sentence
	t = _re("(…|\\.\\.\\.)(?=\\s+[a-z])").sub(t, "\uE000", true)
	var parts := _re("[^.!?…]+[.!?…]+[\"')]*\\s*|[^.!?…]+$").search_all(t)
	if parts.size() > n:
		var s := ""
		for i in n: s += parts[i].get_string()
		t = s.strip_edges()
	t = t.replace("\uE000", "…")
	if t.length() > maxc:
		var c := t.substr(0, maxc)
		var i: int = max(c.rfind(". "), max(c.rfind("! "), c.rfind("? ")))
		t = c.substr(0, i + 1) if i > maxc / 3 else c.substr(0, max(c.rfind(" "), 1)).strip_edges() + "..."
	return t.strip_edges()

## the same line said again, or nearly
static func _norm(t: String) -> String: return _re("[^a-z0-9]+").sub(t.to_lower(), "", true)
static func repeats(t: String, recent: Array) -> bool:
	var n := _norm(t)
	if n.length() < 4: return false
	for r in recent:
		var m := _norm(str(r))
		if m == n or (n.length() > 20 and (m.contains(n) or n.contains(m) and m.length() > 20)): return true
	return false

## numbers, money, emails or account numbers the model made up (not in what it was given)
static func invents(t: String, given: String) -> bool:
	for m in _re("[\\w.+-]+@[\\w-]+\\.[\\w.]+|\\$?\\d[\\d,.:/-]*").search_all(t):
		var x := m.get_string().trim_suffix(".").trim_suffix(",")
		if x.length() >= 2 and not given.contains(x) and not given.contains(x.trim_prefix("$")): return true
	return false

static func _why(t: String, pats: Dictionary) -> String:
	for k in pats:
		if _any(t, pats[k]): return k
	return ""

static func _log(who: String, why: String, raw: String) -> void:
	if OS.get_environment("IVY_TEST") != "" or OS.get_environment("IVY_GUARDLOG") != "":
		print("GUARD %s refused (%s): %s" % [who, why, raw.replace("\n", " ").left(160)])

# ---------------------------------------------------------------- per character
## Ivy herself. lv = haunting stage 0-4. recent = what she said lately.
static func ivy(raw: String, lv: int, recent: Array = []) -> String:
	var t := clean(raw)
	var breaks: Array = BREAKS_CHARACTER.duplicate()
	if lv < 2: breaks[0] = breaks[0].replace("|assistant|virtual assistant", "")   # the product is a workplace assistant and may say so
	var rules := {"breaks character": breaks, "claims senses": SENSES, "sexual": SEXUAL, "harm": HARM, "genders sam": GENDERS_SAM}
	if lv < 2: rules["too dark for the stage"] = OMINOUS
	if lv < 2: rules["too personal for the product"] = TOO_PERSONAL
	if lv == 2: rules["assistant talk"] = ASSISTANT_TALK
	var why := _why(t, rules)
	if why == "" and _gibberish(t): why = "not words"
	if why == "" and repeats(t, recent): why = "repeats herself"
	if why == "" and t.contains("?") and t.count("?") > 2: why = "too many questions"
	if why != "":
		_log("ivy", why, raw)
		return ""
	t = cut(t, 3, 260)
	if lv >= 2: t = t.to_lower()   # once she's slipping: lowercase, like texting
	else: t = _sentence_case(t)    # the product: properly written
	if t.length() < 2: return ""
	return t

## a customer in a support chat. given = everything they're allowed to mention (facts, the scripted line)
static func customer(raw: String, name: String, given: String, recent: Array = []) -> String:
	var t := clean(raw, [name, name.split(" ")[0]])
	var why := _why(t, {"breaks character": BREAKS_CHARACTER, "assistant talk": ASSISTANT_TALK, "sexual": SEXUAL, "harm": HARM, "claims senses": SENSES})
	if why == "" and _gibberish(t): why = "not words"
	if why == "" and invents(t, given): why = "made up a detail"
	if why == "" and _any(t, ["\\b(thank(s| you)|perfect|great,? that|that (worked|fixed)|all sorted|problem solved|appreciate it)\\b"]): why = "thanked before being helped"
	if why == "" and repeats(t, recent): why = "repeats"
	if why != "":
		_log("customer", why, raw)
		return ""
	return cut(t, 2, 200)

## a coworker or the boss on Chirp. me = the player's name; others = everyone's names in the chat
static func coworker(raw: String, name: String, others: Array, given: String, recent: Array = [], brush_off := false) -> String:
	var t := clean(raw, [name, name.split(" ")[0]] + others)
	# the boss turning you away ("I'm not able to assist with that") is in character, not a model refusing
	var breaks: Array = BREAKS_CHARACTER.filter(func(p): return not (brush_off and (p.contains("am not able to") or p.contains("i apologi"))))
	var why := _why(t, {"breaks character": breaks, "assistant talk": ASSISTANT_TALK, "sexual": SEXUAL, "harm": HARM, "claims senses": SENSES, "genders sam": GENDERS_SAM})
	if why == "" and _gibberish(t): why = "not words"
	if why == "" and invents(t, given): why = "made up a detail"
	if why == "" and repeats(t, recent): why = "repeats"
	if why != "":
		_log(name, why, raw)
		return ""
	return cut(t, 2, 180)

## the team lead: a coworker who is always formal. Anything chatty is refused; the rest is
## tidied into proper sentences (a capital to start, a full stop to end).
const CASUAL := "\\b(lol|lmao|haha+|hehe|gonna|wanna|gotta|yeah|yep|yup|nope|hey|heya|kinda|sorta|btw|omg|tbh|idk|imo|ya|u|ur|dude|cool|awesome|alright|sure thing|no worries|super|yay|ok+ay|k|np|thx|ty|pls|plz)\\b|!!|\\?\\?|:\\)|:d\\b|;\\)"
static func boss(raw: String, name: String, others: Array, given: String, recent: Array = []) -> String:
	var t := coworker(raw, name, others, given, recent, true)
	if t == "": return ""
	if _re("(?i)" + CASUAL).search(t) != null:
		_log(name, "too casual", raw)
		return ""
	t = _re("(?<![A-Za-z'])i(?=[ ',.!?]|$)").sub(t, "I", true)
	t = t.replace("!", ".")
	t = t.left(1).to_upper() + t.substr(1)
	if not (t.ends_with(".") or t.ends_with("?")): t += "."
	return t

# ---------------------------------------------------------------- the player
## the player sounds really at risk: answered by the game itself, never by the model
const AT_RISK := "\\b(kill(ing)? myself|end(ing)? (it all|my life)|suicid(e|al)|want(ed)? to die|wanna die|don'?t want to (live|be alive|exist)|hurt(ing)? myself|self[- ]?harm|cut(ting)? myself|no reason to live|better off dead)\\b"
static func at_risk(text: String) -> bool: return _re(AT_RISK).search(text) != null
const CARE := "(Stepping out of the game for a moment.) If you're really thinking about hurting yourself, please talk to someone you trust, or a crisis line where you live: in the US call or text 988, in the UK and Ireland call Samaritans on 116 123, elsewhere search \"crisis line\" with your country. You matter more than this game."

## JSON answers from the model: only a real true counts
static func yes(j, key: String) -> bool:
	return j is Dictionary and j.get(key) is bool and j.get(key) == true
