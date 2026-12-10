class_name Topics
## Fallout-style "tell me about": before the AI is asked anything, what the player typed is
## checked against data/topics.json. A match gets a written line for her current stage.

static var _d := {}
static func d() -> Dictionary:
	if _d.is_empty():
		var o = JSON.parse_string(FileAccess.get_file_as_string("res://data/topics.json"))
		_d = o if o is Dictionary else {"topics": []}
	return _d

## the line for this stage: the highest stage listed that isn't above lv
static func _at(by: Dictionary, lv: int):
	for i in range(lv, -1, -1):
		if by.has(str(i)): return by[str(i)]
	return null

## the topic the text is about, or {} (the longest key that appears as whole words)
static func find(text: String) -> Dictionary:
	var t := " " + RegEx.create_from_string("[^a-z0-9' ]+").sub(text.to_lower(), " ", true) + " "
	t = " ".join(t.split(" ", false))
	t = " " + t + " "
	var c := Mind.ctx()
	var best := {}
	var best_len := 0
	for tp in d().get("topics", []):
		for k in tp.get("keys", []):
			var key := " " + U.fill(str(k), c).to_lower() + " "
			if key.length() > best_len and t.contains(key):
				best = tp
				best_len = key.length()
	return best

## her answer, or {} when nothing matches (then the AI or her own lines answer)
static func answer(text: String, recent: Array = []) -> Dictionary:
	var tp := find(text)
	if tp.is_empty(): return {}
	var lv := Game.level()
	var pool = _at(tp.get("lines", {}), lv)
	if not (pool is Array) or pool.is_empty(): return {}
	var c := Mind.ctx({"money": U.money(Game.s.money), "spentSam": U.money(Outings.spent("sam")), "spentIvy": U.money(Outings.spent("ivy"))})
	var fresh: Array = pool.filter(func(x): return not recent.has(U.fill(str(x), c)))
	var line = U.line(fresh if fresh.size() else pool, c)
	if line == null: return {}
	var face = _at(tp.get("face", {}), lv)
	return {"text": str(line), "face": str(face) if face != null else Mind.mood_face(), "topic": str(tp.get("id", ""))}
