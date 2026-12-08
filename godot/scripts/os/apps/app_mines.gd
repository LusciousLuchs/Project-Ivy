class_name AppMines
## Mines: the classic, for breaks.

const SIZES := {"Small": [9, 9, 10], "Medium": [14, 12, 28], "Large": [20, 14, 55]}
static var size_k := "Small"
static var grid: GridContainer
static var status: Label
static var cells: Array = []     ## {mine, open, flag, n, b}
static var W := 9
static var H := 9
static var N := 10
static var started := 0
static var over := false
static var first := true

static func os() -> Haven: return Game.os

static func open() -> Win:
	var ex := os().find("mines")
	if ex:
		ex.restore()
		os().focus(ex)
		return ex
	var win := os().open({"app": "mines", "title": "Mines", "icon": "mines", "w": 560, "h": 520})
	var bar := Look.panel("Side")
	status = Look.label("", 14, null, true)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := Look.hbox(6, [status])
	for k in SIZES:
		row.add_child(Look.button(k, func():
			size_k = k
			new_game(), "Flat"))
	bar.add_child(row)
	win.body.add_child(bar)
	grid = GridContainer.new()
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	var cc := CenterContainer.new()
	cc.add_child(grid)
	win.body.add_child(Look.grow(Look.margin(10, cc)))
	new_game()
	if Game.s.work.on and Game.level() < 2 and Game.ivy_on() and U.chance(0.5):
		Voice.say_later(1.0, U.pick(["on a break? good! you've earned it.", "mines! i'm terrible at mines. good luck!"]), "playful")
	return win

static func new_game() -> void:
	var sz: Array = SIZES[size_k]
	W = sz[0]
	H = sz[1]
	N = sz[2]
	over = false
	first = true
	started = 0
	Look.clear(grid)
	grid.columns = W
	cells = []
	var px: int = 34 if W <= 9 else 28 if W <= 14 else 24
	for i in W * H:
		var b := Button.new()
		b.custom_minimum_size = Vector2(px, px)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", Look.bold)
		b.add_theme_font_size_override("font_size", 14)
		var c := {"mine": false, "open": false, "flag": false, "n": 0, "b": b}
		cells.append(c)
		var idx := i
		b.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed:
				if e.button_index == MOUSE_BUTTON_LEFT: reveal(idx)
				elif e.button_index == MOUSE_BUTTON_RIGHT: flag(idx))
		grid.add_child(b)
	_paint()

static func _around(i: int) -> Array:
	var out := []
	var x := i % W
	var y := i / W
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if dx == 0 and dy == 0: continue
			var nx: int = x + dx
			var ny: int = y + dy
			if nx >= 0 and ny >= 0 and nx < W and ny < H: out.append(ny * W + nx)
	return out

static func _lay(safe: int) -> void:
	var keep := _around(safe) + [safe]
	var spots := range(W * H).filter(func(i): return not keep.has(i))
	spots.shuffle()
	for i in spots.slice(0, N): cells[i].mine = true
	for i in cells.size():
		cells[i].n = _around(i).filter(func(j): return cells[j].mine).size()
	started = U.now()

static func reveal(i: int) -> void:
	if over or cells[i].flag or cells[i].open: return
	if first:
		first = false
		_lay(i)
	if cells[i].mine:
		over = true
		Sfx.wrong()
		for c in cells:
			if c.mine: c.open = true
		_paint("Boom. Try again?")
		return
	var stack := [i]
	while stack.size():
		var k: int = stack.pop_back()
		if cells[k].open or cells[k].flag: continue
		cells[k].open = true
		if cells[k].n == 0:
			for j in _around(k): if not cells[j].open: stack.append(j)
	Sfx.click()
	if cells.filter(func(c): return not c.mine and not c.open).is_empty():
		over = true
		Sfx.coin()
		var secs := (U.now() - started) / 1000
		var best: Dictionary = Game.s.flags.get("mines", {})
		var won := not best.has(size_k) or secs < int(best[size_k])
		if won:
			best[size_k] = secs
			Game.s.flags.mines = best
			Game.save_soon()
		_paint("Cleared in %ds%s" % [secs, " · best!" if won else ""])
		if Game.ivy_on() and Game.level() < 2: Voice.say_later(0.6, U.pick(["you did it! nice.", "woo! cleared!"]), "happy")
		return
	_paint()

static func flag(i: int) -> void:
	if over or cells[i].open: return
	cells[i].flag = not cells[i].flag
	Sfx.click()
	_paint()

const NUM_COL := ["", "#3f7fd6", "#3a9e5f", "#d04a4a", "#5a3fa8", "#a0522d", "#2a9d9d", "#333", "#777"]

static func _paint(msg := "") -> void:
	var flags := cells.filter(func(c): return c.flag).size()
	status.text = msg if msg != "" else "Mines: %d   ·   %s" % [N - flags, "left click opens, right click flags"]
	for c in cells:
		var b: Button = c.b
		var open: bool = c.open
		var col := Color("#f4f1f8") if open else Color("#c9c1dc")
		if open and c.mine: col = Color("#f3a0a0")
		for st in ["normal", "hover", "pressed", "disabled"]: b.add_theme_stylebox_override(st, Look.box(col if st != "hover" or open else col.lightened(0.15), 5, 0))
		b.text = "✹" if open and c.mine else (str(c.n) if open and c.n > 0 else ("⚑" if c.flag else ""))
		var fc := Color("#3a3150")
		if open and c.n > 0 and not c.mine: fc = Color(NUM_COL[c.n])
		if c.flag: fc = Color("#d0326a")
		b.add_theme_color_override("font_color", fc)
		b.add_theme_color_override("font_hover_color", fc)
