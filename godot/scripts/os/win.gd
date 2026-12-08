class_name Win
extends Control
## One Haven OS window, decorated the Breeze way: a title bar you drag (the title in the middle,
## minimise/maximise/close on the right), a body, and edges and corners you can resize it by.

signal closed

const TB_H := 32        ## the title bar's height
const RADIUS := 5       ## corner rounding
const GRAB_OUT := 5     ## resize handles reach this far outside the window's edge...
const GRAB_IN := 3      ## ...and this far inside it
const CORNER := 14      ## how far along an edge a corner handle reaches
const MIN := Vector2(320, 200)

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
var b_close: Button
var b_min: Button
var b_max: Button
var icon_r: TextureRect
var _frame: Control
var _grips: Array = []
var _drag := Vector2.INF     ## where in the window the title bar was pressed
var _press := Vector2.INF    ## where on the screen
var _restore := Rect2()

## the title bar: Breeze's header colour, a hairline under it
class TitleBar extends Control:
	var win: Win
	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = win.title_colour()
		var r := 0 if win.maxed else Win.RADIUS
		sb.corner_radius_top_left = r
		sb.corner_radius_top_right = r
		sb.anti_aliasing = true
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		draw_line(Vector2(0, size.y - 0.5), Vector2(size.x, size.y - 0.5), Color("#00000040") if win.ivy_term() else Look.c.line, 1.0)

## minimise (a chevron down), maximise (a chevron up, or a diamond to restore), close (an X in a circle that turns red)
class WinBtn extends Button:
	var win: Win
	var kind := 0
	func _init(w: Win, k: int) -> void:
		win = w
		kind = k
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(26, 26)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tooltip_text = ["Minimise", "Maximise", "Close"][k]
		for s in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)
	func _draw() -> void:
		var c := (size / 2).round()
		var hov := is_hovered()
		var down := get_draw_mode() == DRAW_PRESSED or get_draw_mode() == DRAW_HOVER_PRESSED
		var fg := win.glyph_colour()
		var r := 9.0
		if kind == 2:
			if hov or down:
				draw_circle(c, r, Color("#da4453").darkened(0.15 if down else 0.0), true, -1, true)
				fg = Color.WHITE
			else:
				draw_circle(c, r, Color(fg, 0.13 if win.active() else 0.08), true, -1, true)
		elif hov or down:
			draw_circle(c, r, Color(fg, 0.28 if down else 0.15), true, -1, true)
		var k := 3.6
		match kind:
			0: draw_polyline(PackedVector2Array([c + Vector2(-k, -1.8), c + Vector2(0, 1.8), c + Vector2(k, -1.8)]), fg, 1.4, true)
			1:
				if win.maxed:
					draw_polyline(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k, 0), c + Vector2(0, k), c + Vector2(-k, 0), c + Vector2(0, -k)]), fg, 1.3, true)
				else:
					draw_polyline(PackedVector2Array([c + Vector2(-k, 1.8), c + Vector2(0, -1.8), c + Vector2(k, 1.8)]), fg, 1.4, true)
			2:
				var x := 3.2
				draw_line(c + Vector2(-x, -x), c + Vector2(x, x), fg, 1.4, true)
				draw_line(c + Vector2(x, -x), c + Vector2(-x, x), fg, 1.4, true)

## an invisible strip straddling an edge (or a square on a corner) that resizes the window
class Grip extends Control:
	var win: Win
	var ex := 0   ## -1 left edge, 1 right edge
	var ey := 0   ## -1 top edge, 1 bottom edge
	var _at := Vector2.INF
	var _from := Rect2()
	func _init(w: Win, x: int, y: int) -> void:
		win = w
		ex = x
		ey = y
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_HSIZE if y == 0 else Control.CURSOR_VSIZE if x == 0 else Control.CURSOR_FDIAGSIZE if x == y else Control.CURSOR_BDIAGSIZE
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_at = e.global_position
				_from = Rect2(win.position, win.size)
				if Game.os: Game.os.focus(win)
			else: _at = Vector2.INF
			accept_event()
		elif e is InputEventMouseMotion and _at != Vector2.INF:
			win.resize_from(_from, e.global_position - _at, ex, ey)
			accept_event()

func _init(o: Dictionary) -> void:
	app = o.get("app", "")
	title = o.get("title", "")
	icon = o.get("icon", app)
	ivy = o.get("ivy", false)
	resizable = o.get("resizable", true)
	no_close = o.get("no_close", false)
	mouse_filter = Control.MOUSE_FILTER_STOP
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Look.box(Look.c.panel, RADIUS, 0))
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.clip_contents = true
	panel.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW   # the body follows the rounded corners
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	panel.add_child(v)
	tb = TitleBar.new()
	tb.win = self
	tb.custom_minimum_size.y = TB_H
	tb.mouse_filter = Control.MOUSE_FILTER_STOP
	v.add_child(tb)
	icon_r = Look.icon_rect(icon, 18)
	icon_r.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	icon_r.offset_left = 8
	icon_r.offset_right = 26
	icon_r.offset_top = -9
	icon_r.offset_bottom = 9
	tb.add_child(icon_r)
	title_label = Look.label(title, 14)
	title_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_label.offset_left = 92
	title_label.offset_right = -92
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.clip_text = true
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tb.add_child(title_label)
	var row := Look.hbox(2)
	row.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	row.offset_left = -88
	row.offset_right = -5
	row.alignment = BoxContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tb.add_child(row)
	b_min = WinBtn.new(self, 0)
	b_max = WinBtn.new(self, 1)
	b_close = WinBtn.new(self, 2)
	for spec in [[b_min, minimise], [b_max, toggle_max], [b_close, try_close]]:
		var b: Button = spec[0]
		var cb: Callable = spec[1]
		b.pressed.connect(func():
			Sfx.click()
			cb.call())
		row.add_child(b)
	b_max.visible = resizable
	b_close.mouse_entered.connect(func(): if flee: Game.os.flee(self))
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 0)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.clip_contents = true
	v.add_child(body)
	tb.gui_input.connect(_tb_input)
	# the hairline outline, over everything
	_frame = Control.new()
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.draw.connect(_draw_frame)
	add_child(_frame)
	# resize handles: four edges, four corners
	if resizable:
		for xy in [[-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [1, -1], [-1, 1], [1, 1]]:
			var g := Grip.new(self, xy[0], xy[1])
			add_child(g)
			_grips.append(g)
	relook()

func _ready() -> void:
	pivot_offset = size / 2
	scale = Vector2(0.95, 0.95)
	modulate.a = 0.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.18)
	tw.tween_property(self, "modulate:a", 1.0, 0.14)
	_place_grips()

# ---------------------------------------------------------------- looks
func ivy_term() -> bool:
	return app == "term" and ivy

func active() -> bool:
	return Game.os != null and Game.os.top == self

func title_colour() -> Color:
	if ivy_term(): return Color("#3a0d23") if active() else Color("#2a0a1a")
	return Look.c.title1 if active() else Look.c.title2

func glyph_colour() -> Color:
	var col: Color = Color("#ffd6e6") if ivy_term() else Look.c.ink
	return col if active() else Color(col, 0.55)

## the colours follow the horror level and whether this is the window in front
func relook() -> void:
	var sb: StyleBoxFlat = panel.get_theme_stylebox("panel")
	sb.bg_color = Look.c.panel
	sb.set_corner_radius_all(0 if maxed else RADIUS)
	title_label.add_theme_color_override("font_color", glyph_colour())
	icon_r.modulate.a = 1.0 if active() else 0.7
	queue_redraw()
	tb.queue_redraw()
	_frame.queue_redraw()
	for b in [b_min, b_max, b_close]: b.queue_redraw()

func _draw() -> void:
	if maxed: return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Look.c.panel
	sb.set_corner_radius_all(RADIUS)
	sb.anti_aliasing = true
	var sh: Color = Look.c.shadow
	var on := active()
	sb.shadow_color = sh if on else Color(sh, sh.a * 0.6)
	sb.shadow_size = 30 if on else 18
	sb.shadow_offset = Vector2(0, 5 if on else 3)
	draw_style_box(sb, Rect2(Vector2.ZERO, size))

func _draw_frame() -> void:
	if maxed: return
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.set_border_width_all(1)
	sb.border_color = Color("#00000066") if ivy_term() else Look.c.outline
	sb.set_corner_radius_all(RADIUS)
	sb.anti_aliasing = true
	_frame.draw_style_box(sb, Rect2(Vector2.ZERO, size))

func set_title(t: String) -> void:
	title = t
	title_label.text = t
	if task: task.tooltip_text = t

# ---------------------------------------------------------------- moving
func _tb_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.double_click and e.pressed:
			_drag = Vector2.INF
			toggle_max()
			return
		if e.pressed:
			_drag = e.global_position - position
			_press = e.global_position
		else:
			_drag = Vector2.INF
	elif e is InputEventMouseMotion and _drag != Vector2.INF:
		if maxed:
			# dragging a maximised window restores it under the cursor, as KDE does
			if not resizable or e.global_position.distance_to(_press) < 6: return
			var frac := clampf(_drag.x / max(1.0, size.x), 0.0, 1.0)
			var rs := _restore.size
			_set_max(false)
			size = rs
			position = Vector2(e.global_position.x - frac * rs.x, 0)
			_drag = Vector2(frac * rs.x, _drag.y)
			if on_resize.is_valid(): on_resize.call()
		var area := get_parent_area_size()
		position = Vector2(clamp(e.global_position.x - _drag.x, -size.x + 80, area.x - 80), clamp(e.global_position.y - _drag.y, 0, area.y - TB_H))

# ---------------------------------------------------------------- resizing
## the smallest it goes: 320x200, or what its content needs if that's still well inside the desktop
func min_size() -> Vector2:
	var area := get_parent_area_size()
	var cm := panel.get_combined_minimum_size()
	var m := MIN
	if cm.x < area.x * 0.9: m.x = max(m.x, cm.x)
	if cm.y < area.y * 0.9: m.y = max(m.y, cm.y)
	return m

func resize_from(from: Rect2, d: Vector2, ex: int, ey: int) -> void:
	if maxed or not resizable: return
	var mn := min_size()
	var r := from
	if ex > 0: r.size.x = max(mn.x, from.size.x + d.x)
	elif ex < 0:
		r.size.x = max(mn.x, from.size.x - d.x)
		r.position.x = from.end.x - r.size.x
	if ey > 0: r.size.y = max(mn.y, from.size.y + d.y)
	elif ey < 0:
		var top: float = max(0.0, from.position.y + d.y)
		r.size.y = max(mn.y, from.end.y - top)
		r.position.y = from.end.y - r.size.y
	position = r.position
	size = r.size
	if on_resize.is_valid(): on_resize.call()

func _place_grips() -> void:
	for g in _grips:
		var gr: Grip = g
		gr.visible = resizable and not maxed
		var t := GRAB_OUT + GRAB_IN
		var x := 0.0
		var y := 0.0
		var w := 0.0
		var h := 0.0
		if gr.ex == 0:
			x = CORNER; w = size.x - CORNER * 2
		else:
			w = t if gr.ey == 0 else GRAB_OUT + CORNER
			x = -GRAB_OUT if gr.ex < 0 else size.x - (GRAB_IN if gr.ey == 0 else CORNER)
		if gr.ey == 0:
			y = CORNER; h = size.y - CORNER * 2
		else:
			h = t if gr.ex == 0 else GRAB_OUT + CORNER
			y = -GRAB_OUT if gr.ey < 0 else size.y - (GRAB_IN if gr.ex == 0 else CORNER)
		# a corner reaches CORNER along both edges but only GRAB_IN into the title bar's buttons
		if gr.ex != 0 and gr.ey < 0: h = GRAB_OUT + GRAB_IN + 2
		gr.position = Vector2(x, y)
		gr.size = Vector2(max(0.0, w), max(0.0, h))

func toggle_max() -> void:
	if not resizable: return
	if maxed:
		position = _restore.position
		size = _restore.size
		_set_max(false)
	else:
		_restore = Rect2(position, size)
		position = Vector2.ZERO
		size = get_parent_area_size()
		_set_max(true)
	if on_resize.is_valid(): on_resize.call()

func _set_max(on: bool) -> void:
	maxed = on
	relook()
	_place_grips()

# ---------------------------------------------------------------- the rest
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
	for g in _grips: g.visible = false
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "scale", Vector2(0.95, 0.95), 0.16)
	tw.tween_property(self, "modulate:a", 0.0, 0.16)
	tw.chain().tween_callback(queue_free)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		pivot_offset = size / 2
		if _grips.size(): _place_grips()
		if _frame: _frame.queue_redraw()
