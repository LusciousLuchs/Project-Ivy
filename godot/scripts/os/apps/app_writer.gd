class_name AppWriter
## Writer: a plain document editor. Documents are files ("doc") in ~/Documents.

static var path := ""
static var title: LineEdit
static var area: TextEdit
static var info: Label
static var _quiet := false

static func os() -> Haven: return Game.os

static func open(p = null) -> Win:
	var s := Game.s
	var ex := os().find("writer")
	if ex:
		ex.restore()
		os().focus(ex)
		if p is String: load_doc(p)
		return ex
	var win := os().open({"app": "writer", "title": "Writer", "icon": "writer", "w": 700, "h": 520})
	var bar := Look.panel("Side")
	title = Look.field("Untitled document", 60)
	title.add_theme_font_override("font", Look.bold)
	Look.grow(title, false)
	bar.add_child(Look.hbox(6, [Look.button("New", func(): load_doc(""), "Flat"), Look.button("Open...", func(): _open_menu(), "Flat"), title]))
	win.body.add_child(bar)
	area = TextEdit.new()
	area.placeholder_text = "Start writing..."
	area.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	area.add_theme_font_size_override("font_size", 16)
	var paper := Look.box(Look.c.paper, 0, 28)
	for st in ["normal", "focus", "read_only"]: area.add_theme_stylebox_override(st, paper)
	Look.grow(area)
	win.body.add_child(area)
	info = Look.label("", 12, Look.c.dim)
	win.body.add_child(Look.margin([4, 12, 6, 12], info))
	area.text_changed.connect(func(): _save())
	title.text_submitted.connect(func(_t): _rename())
	title.focus_exited.connect(func(): _rename())
	load_doc(p if p is String else "")
	return win

static func docs() -> Array:
	var fs: Dictionary = Game.s.fs
	var out := fs.keys().filter(func(k): return str(k).begins_with("~/Documents/") and fs[k].t in ["doc", "text"] and AppFiles.visible_(fs[k]))
	out.sort_custom(func(a, b): return int(fs[a].get("mtime", 0)) > int(fs[b].get("mtime", 0)))
	return out

static func _open_menu() -> void:
	var list := docs()
	if list.is_empty():
		os().dialog("Writer", "No documents yet.", ["OK"], {"icon": "writer"})
		return
	var names := list.slice(0, 5).map(func(p): return str(p).get_file())
	var r = await os().dialog("Open a document", "Recent documents in Documents:", ["Cancel"] + names, {"icon": "writer"})
	if r is int and r > 0: load_doc(list[r - 1])

static func load_doc(p: String) -> void:
	if not is_instance_valid(area): return
	_quiet = true
	path = p
	var f = Game.s.fs.get(p)
	if f == null:
		path = ""
		title.text = ""
		area.text = ""
	else:
		title.text = p.get_file().get_basename()
		area.text = AppFiles.file_text(p, f)
		area.editable = f.get("by", "you") == "you" or f.t == "doc"
	_quiet = false
	_info()

static func _name_for(t: String) -> String:
	var n := U.clean(t, 40).strip_edges()
	n = RegEx.create_from_string("[^\\w \\-']").sub(n, "", true).strip_edges()
	return n if n != "" else "Untitled document"

static func _save() -> void:
	if _quiet: return
	var s := Game.s
	if path == "":
		if area.text.strip_edges() == "": return
		var base := _name_for(title.text)
		path = "~/Documents/%s.doc" % base
		var i := 2
		while s.fs.has(path):
			path = "~/Documents/%s %d.doc" % [base, i]
			i += 1
		title.text = path.get_file().get_basename()
		s.fs[path] = {"t": "doc", "body": "", "by": "you", "mtime": U.now()}
		Game.fs_changed.emit()
	var f: Dictionary = s.fs.get(path, {})
	if f.is_empty(): return
	f.body = U.clean(area.text, 20000)
	f.mtime = U.now()
	f.by = "you"
	Game.save_soon()
	_info()

static func _rename() -> void:
	var s := Game.s
	if path == "" or not s.fs.has(path): return
	var np := "%s/%s.%s" % [path.get_base_dir(), _name_for(title.text), path.get_extension()]
	if np == path or s.fs.has(np): return
	s.fs[np] = s.fs[path]
	s.fs.erase(path)
	path = np
	Game.fs_changed.emit()
	Game.save_soon()
	_info()

static func _info() -> void:
	if not is_instance_valid(info): return
	var words := area.text.split(" ", false).size() if area.text.strip_edges() != "" else 0
	info.text = "%d word%s · %s" % [words, "" if words == 1 else "s", ("saved in " + AppFiles.show_path(path.get_base_dir())) if path != "" else "not saved yet"]
