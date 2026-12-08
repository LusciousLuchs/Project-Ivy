class_name Win
extends Control
## One Haven OS window: a title bar you drag, minimise/maximise/close dots, a body, a resize grip.

signal closed

var app := ""
var title := ""
var icon := ""
var ivy := false
var no_close := false
var flee := false
var fled := 0
var minimised := false
var maxed := false
var resizable := true
var before_close: Callable   ## returns false (or awaits to false) to keep the window open
var on_blocked: Callable
var on_resize: Callable
var body: VBoxContainer
var task: Button
var title_label: Label
var tb: TitleBar
var panel: PanelContainer
var _drag := Vector2.INF
var _resize := Vector2.INF
var _restore := Rect2()
var b_close: Button

class TitleBar extends Control:
	var win: Win
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var r := 16.0
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var c1: Color = Look.c.title1
		var c2: Color = Look.c.title2
		if win.app == "term":
			c1 = Color("#5a1838") if win.ivy else Color("#3a3150")
			c2 = Color("#2a0f22") if win.ivy else Color("#2a2438")
		if win.maxed:
			draw_polygon(PackedVector2Array([Vector2(0, h), Vector2(0, 0), Vector2(w, 0), Vector2(w, h)]), PackedColorArray([c1, c1, c2, c2]))
			return
		var steps := 6
		var raw: Array[Vector2] = [Vector2(0, h)]
		for i in range(steps + 1):
			var a := PI + PI / 2 * i / steps
			raw.append(Vector2(r + cos(a) * r, r + sin(a) * r))
		for i in range(steps + 1):
			var a := -PI / 2 + PI / 2 * i / steps
			raw.append(Vector2(w - r + cos(a) * r, r + sin(a) * r))
		raw.append(Vector2(w, h))
		for p in raw:
			pts.append(p)
			cols.append(c1.lerp(c2, clamp(p.x / max(w, 1.0), 0.0, 1.0)))
		draw_polygon(pts, cols)

func _init(o: Dictionary) -> void:
	app = o.get("app", "")
	title = o.get("title", "")
	icon = o.get("icon", app)
	ivy = o.get("ivy", false)
	resizable = o.get("resizable", true)
	no_close = o.get("no_close", false)
	mouse_filter = Control.MOUSE_FILTER_STOP
	panel = PanelContainer.new()
	var sb := Look.shadowed(Look.box(Look.c.panel, 16, 0, Color(1, 1, 1, 0.9) if Look.lv < 3 else Color(1, 1, 1, 0.06), 1), 18, Color(0.23, 0.19, 0.31, 0.22), Vector2(0, 10))
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.clip_contents = true
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	panel.add_child(v)
	tb = TitleBar.new()
	tb.win = self
	tb.custom_minimum_size.y = 38
	tb.mouse_filter = Control.MOUSE_FILTER_STOP
	tb.mouse_default_cursor_shape = Control.CURSOR_DRAG
	v.add_child(tb)
	var row := Look.hbox(8)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 12
	row.offset_right = -10
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tb.add_child(row)
	row.add_child(Look.icon_rect(icon, 18))
	title_label = Look.label(title, 14, Color("#e8e0ff") if app == "term" else null, true)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.clip_text = true
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(title_label)
	for spec in [["#ffd47f", "Minimise", minimise], ["#8fe0b0", "Maximise", toggle_max], ["#ff8fa8", "Close", try_close]]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(16, 16)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.tooltip_text = spec[1]
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, Look.box(Color(spec[0]).darkened(0.1 if k != "normal" else 0.0), 99, 0))
		var cb: Callable = spec[2]
		b.pressed.connect(func():
			Sfx.click()
			cb.call())
		row.add_child(b)
		if spec[1] == "Close":
			b_close = b
			b.mouse_entered.connect(func(): if flee: Game.os.flee(self))
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 0)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.clip_contents = true
	v.add_child(body)
	tb.gui_input.connect(_tb_input)

func _ready() -> void:
	pivot_offset = size / 2
	scale = Vector2(0.92, 0.92)
	modulate.a = 0.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.24)
	tw.tween_property(self, "modulate:a", 1.0, 0.16)

func set_title(t: String) -> void:
	title = t
	title_label.text = t
	if task: task.text = t

func _tb_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.double_click and e.pressed:
			toggle_max()
			return
		_drag = e.global_position - position if e.pressed and not maxed else Vector2.INF
	elif e is InputEventMouseMotion and _drag != Vector2.INF:
		var area := get_parent_area_size()
		position = Vector2(clamp(e.global_position.x - _drag.x, -size.x + 80, area.x - 80), clamp(e.global_position.y - _drag.y, 0, area.y - 30))

func _gui_input(e: InputEvent) -> void:
	if not resizable or maxed: return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed and e.position.x > size.x - 16 and e.position.y > size.y - 16: _resize = e.global_position - size
		elif not e.pressed: _resize = Vector2.INF
	elif e is InputEventMouseMotion:
		if _resize != Vector2.INF:
			size = Vector2(max(300, e.global_position.x - _resize.x), max(200, e.global_position.y - _resize.y))
			if on_resize.is_valid(): on_resize.call()
		mouse_default_cursor_shape = Control.CURSOR_FDIAGSIZE if e.position.x > size.x - 16 and e.position.y > size.y - 16 else Control.CURSOR_ARROW

func toggle_max() -> void:
	if not resizable: return
	if maxed:
		position = _restore.position
		size = _restore.size
	else:
		_restore = Rect2(position, size)
		position = Vector2.ZERO
		size = get_parent_area_size()
	maxed = not maxed
	var sb: StyleBoxFlat = panel.get_theme_stylebox("panel")
	sb.set_corner_radius_all(0 if maxed else 16)
	tb.queue_redraw()
	if on_resize.is_valid(): on_resize.call()

func minimise() -> void:
	minimised = true
	visible = false
	Game.os.refresh_tasks()

func restore() -> void:
	minimised = false
	visible = true

func shake() -> void:
	var x := position.x
	var tw := create_tween()
	for d in [-10, 10, -10, 10, 0]: tw.tween_property(self, "position:x", x + d, 0.07)

func try_close() -> void:
	if no_close:
		shake()
		if on_blocked.is_valid(): on_blocked.call()
		return
	if before_close.is_valid():
		var ok = await before_close.call()
		if ok == false: return
	close()

func close() -> void:
	if is_queued_for_deletion() or not is_inside_tree(): return
	closed.emit()
	if task: task.queue_free()
	Game.os.forget_win(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "scale", Vector2(0.94, 0.94), 0.18)
	tw.tween_property(self, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(queue_free)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED: pivot_offset = size / 2
