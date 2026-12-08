class_name AppNotes
## Notes: yours. She reads them, and later she writes in them too.

static var cur := -1
static var list: VBoxContainer
static var title: LineEdit
static var area: TextEdit
static var _quiet := false

static func os() -> Haven: return Game.os

static func open() -> Win:
	var ex := os().find("notes")
	if ex:
		ex.restore()
		os().focus(ex)
		return ex
	var s := Game.s
	if cur < 0 and not s.notes.is_empty(): cur = int(s.notes[0].id)
	var win := os().open({"app": "notes", "title": "Notes", "icon": "notes", "w": 620, "h": 440})
	var row := Look.hbox(0)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	win.body.add_child(row)
	var side := Look.panel("Side")
	side.custom_minimum_size.x = 170
	list = Look.vbox(2)
	side.add_child(Look.scroll(list))
	row.add_child(side)
	var ed := Look.vbox(8)
	title = Look.field("Title", 60)
	title.add_theme_font_override("font", Look.bold)
	title.add_theme_font_size_override("font_size", 17)
	ed.add_child(title)
	area = TextEdit.new()
	area.placeholder_text = "Write something..."
	area.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	Look.grow(area)
	ed.add_child(area)
	var del := Look.button("Delete note", func():
		s.notes = s.notes.filter(func(n): return int(n.id) != cur)
		cur = int(s.notes[0].id) if not s.notes.is_empty() else -1
		Game.save_soon()
		render())
	ed.add_child(Look.hbox(8, [del]))
	row.add_child(Look.grow(Look.margin(12, ed)))
	title.text_changed.connect(func(_t): _save())
	area.text_changed.connect(func(): _save())
	var r := func(): render()
	Game.notes_changed.connect(r)
	win.closed.connect(func(): Game.notes_changed.disconnect(r))
	render()
	return win

static func note():
	for n in Game.s.notes:
		if int(n.id) == cur: return n
	return null

static func render() -> void:
	if not is_instance_valid(list): return
	var s := Game.s
	Look.clear(list)
	for n in s.notes:
		var b := Look.button(str(n.title) if str(n.title) != "" else "untitled", func():
			cur = int(n.id)
			render(), "FlatOn" if int(n.id) == cur else "Flat")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if n.get("by") == "ivy": b.add_theme_color_override("font_color", Color("#d0326a"))
		list.add_child(b)
	list.add_child(Look.button("+ New note", func():
		var id := 1
		for n in s.notes: id = max(id, int(n.id) + 1)
		s.notes.append({"id": id, "title": "", "body": ""})
		cur = id
		render()
		title.grab_focus(), "Flat"))
	var n = note()
	_quiet = true
	title.text = str(n.title) if n else ""
	area.text = str(n.body) if n else ""
	_quiet = false
	title.editable = n != null
	area.editable = n != null

static func _save() -> void:
	if _quiet: return
	var n = note()
	if n == null: return
	n.title = U.clean(title.text, 60)
	n.body = U.clean(area.text, 6000)
	n.edited = U.now()
	n.read = false
	Game.save_soon()
	for b in list.get_children():
		if b is Button and b.theme_type_variation == "FlatOn": b.text = n.title if n.title != "" else "untitled"
