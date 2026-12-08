class_name U
## Small helpers shared by everything.

const MIN := 60000
const HOUR := 3600000
const DAY := 86400000

static func now() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)

static func rand(a: float, b: float) -> float:
	return randf_range(a, b)

static func randi_(a: int, b: int) -> int:
	return randi_range(a, b)

static func pick(a: Array):
	return a[randi() % a.size()] if a.size() else null

static func chance(p: float) -> bool:
	return randf() < p

static func cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1) if s != "" else s

## {word} placeholders, filled in one pass: nothing the player types is ever run as code.
static func fill(t: String, ctx: Dictionary) -> String:
	var re := RegEx.create_from_string("\\{(\\w+)\\}")
	var out := ""
	var last := 0
	for m in re.search_all(t):
		out += t.substr(last, m.get_start() - last)
		var k := m.get_string(1)
		var v = ctx.get(k)
		out += str(v) if v != null and str(v) != "" else m.get_string()
		last = m.get_end()
	return out + t.substr(last)

static func usable(t: String, ctx: Dictionary) -> bool:
	var re := RegEx.create_from_string("\\{(\\w+)\\}")
	for m in re.search_all(t):
		var v = ctx.get(m.get_string(1))
		if v == null or str(v) == "":
			return false
	return true

## a line whose placeholders can all be filled
static func line(pool: Array, ctx: Dictionary):
	var ok := pool.filter(func(t): return usable(str(t), ctx))
	return fill(str(pick(ok)), ctx) if ok.size() else null

## strip control characters (and bidi tricks) from anything shown or stored
static func clean(s, n: int = 600) -> String:
	var t := str(s if s != null else "")
	var out := ""
	for c in t:
		var u := c.unicode_at(0)
		if (u < 32 and u != 10 and u != 9) or (u >= 0x7f and u <= 0x9f) or (u >= 0x200b and u <= 0x200f) or (u >= 0x202a and u <= 0x202e) or (u >= 0x2066 and u <= 0x2069):
			continue
		out += c
	return out.substr(0, n)

static func ago(ms: float) -> String:
	var m := int(round(ms / MIN))
	if m < 1: return "a few seconds"
	if m < 60: return "a minute" if m == 1 else "%d minutes" % m
	var h := int(round(ms / HOUR))
	if h < 24: return "an hour" if h == 1 else "%d hours" % h
	var d := int(round(ms / DAY))
	return "a day" if d == 1 else "%d days" % d

static func local_dict(t: int = -1) -> Dictionary:
	if t < 0: t = now()
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))
	return Time.get_datetime_dict_from_unix_time(int(t / 1000) + bias * 60)

static func clock(t: int = -1) -> String:
	var d := local_dict(t)
	return "%02d:%02d" % [d.hour, d.minute]

static func date_key(t: int = -1) -> String:
	var d := local_dict(t)
	return "%04d-%02d-%02d" % [d.year, d.month, d.day]

const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const WEEKDAYS := ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
static func date_text(t: int = -1) -> String:
	var d := local_dict(t)
	return "%s %d %s %d" % [WEEKDAYS[d.weekday], d.day, MONTHS[d.month - 1], d.year]

static func day_part(t: int = -1) -> String:
	var h: int = local_dict(t).hour
	return "night" if h < 5 else "morning" if h < 12 else "afternoon" if h < 17 else "evening" if h < 22 else "night"

static func ordinal(n: int) -> String:
	var suf := "th"
	if not (n % 100 >= 11 and n % 100 <= 13):
		suf = ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][n % 10]
	return "%d%s" % [n, suf]

static func money(cents) -> String:
	var c := int(cents)
	return ("-" if c < 0 else "") + "$%d.%02d" % [abs(c) / 100, abs(c) % 100]

## a JavaScript-style pattern from the lines file ({re, flags}) as a Godot RegEx
static func regex(spec) -> RegEx:
	var src: String = spec.re if spec is Dictionary else str(spec)
	if spec is Dictionary and "i" in str(spec.get("flags", "")):
		src = "(?i)" + src
	return RegEx.create_from_string(src)

static func shuffled(a: Array) -> Array:
	var b := a.duplicate()
	b.shuffle()
	return b
