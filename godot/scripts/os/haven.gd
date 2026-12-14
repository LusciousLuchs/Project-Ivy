class_name Haven
extends Control
## The Haven OS desktop: wallpaper, icons, windows, taskbar, start menu, notifications,
## dialogs, the mascot, and the layers horror draws on. Game.os points here.

const APPS := [
	["ivy", "Ivy"], ["work", "Work"], ["mail", "Mail"], ["chirp", "Chirp"], ["web", "Web"], ["files", "Files"], ["writer", "Writer"],
	["notes", "Notes"], ["store", "Software Center"], ["mines", "Mines"], ["term", "Terminal"], ["task", "Task Manager"],
	["settings", "Settings"], ["bin", "Recycle Bin"],
]

## the apps on this computer right now
func apps() -> Array:
	return APPS.filter(func(a): return Game.installed(a[0]))

var desk: Control
var wall: Wall
var whispers: Control
var icons: VFlowContainer
var windows: Control
const PANEL_H := 44   ## the bottom panel, Plasma's height

var taskbar: PanelContainer
var tasks: HBoxContainer
var os_name: Label
var clock: Label
var clock_date: Label
var launcher: Button
var start_search: LineEdit
var start_apps: VBoxContainer
var _start_tab := "fav"
var money: Button
var aidot: Button
var snd: Button
var bell: Button
var start_menu: PanelContainer
var toasts: VBoxContainer
var modals: Control
var mascot: Control
var mascot_pic: Portrait
var bubble: PanelContainer
var bubble_text: Label
var phantom: TextureRect
var eyes_layer: Control
var bsod_layer: Control
var fx: ColorRect
var fx_mat: ShaderMaterial
var wins: Array = []      ## open Win nodes, oldest first
var top: Win
var glitching := 0.0
var fading := 0.0
var _seq := 0
var _bubble_hide := 0.0
var _icon_nodes := {}
var _last_lv := -1

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Game.os = self
	theme = Look.build(Game.level())
	desk = Control.new()
	desk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	desk.offset_bottom = -PANEL_H
	desk.clip_contents = true
	desk.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(desk)
	wall = Wall.new()
	wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	desk.add_child(wall)
	whispers = _layer(desk)
	icons = VFlowContainer.new()
	icons.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icons.offset_left = 10
	icons.offset_top = 10
	icons.offset_right = -10
	icons.offset_bottom = -10
	icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icons.add_theme_constant_override("v_separation", 4)
	icons.add_theme_constant_override("h_separation", 4)
	desk.add_child(icons)
	windows = _layer(desk)
	mascot = _build_mascot()
	desk.add_child(mascot)
	_build_taskbar()
	start_menu = Look.panel("Menu")
	start_menu.visible = false
	add_child(start_menu)
	# notifications pop up bottom right, above the panel (and above Ivy in the corner); _process keeps them there
	toasts = Look.vbox(8)
	toasts.custom_minimum_size.x = 340
	toasts.alignment = BoxContainer.ALIGNMENT_END
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toasts)
	modals = _layer(self)
	phantom = Look.icon_rect("cursor", 24)
	phantom.visible = false
	add_child(phantom)
	eyes_layer = _layer(self)
	bsod_layer = _layer(self)
	fx = ColorRect.new()
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_mat = ShaderMaterial.new()
	fx_mat.shader = preload("res://shaders/fx.gdshader")
	fx.material = fx_mat
	fx.visible = false
	add_child(fx)
	build_icons()
	build_start()
	apply_look()
	Voice.line_started.connect(_on_line)
	Voice.typed.connect(func(t): if bubble.visible: bubble_text.text = t)
	Game.changed.connect(refresh_tray)
	Game.apps_changed.connect(func():
		build_icons()
		build_start()
		refresh_tray())

func _layer(parent: Control) -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c

func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

# ---------------------------------------------------------------- the panel: launcher, task manager, system tray, clock
func _panel_box() -> StyleBoxFlat:
	var sb := Look.box(Look.c.bar, 0, 0)
	sb.border_width_top = 1
	sb.border_color = Color(0, 0, 0, 0.16) if Look.lv < 3 else Color(1, 1, 1, 0.08)
	return sb

## a button on the panel: no frame until it's hovered
func _pbtn(tip: String, w := 36) -> Button:
	var b := Button.new()
	b.theme_type_variation = "Task"
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(w, PANEL_H - 6)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = false
	return b

func _build_taskbar() -> void:
	taskbar = PanelContainer.new()
	taskbar.add_theme_stylebox_override("panel", _panel_box())
	taskbar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	taskbar.offset_top = -PANEL_H
	add_child(taskbar)
	var row := Look.hbox(2)
	taskbar.add_child(Look.margin([3, 4, 2, 4], row))
	launcher = _pbtn("Application Launcher", 44)
	launcher.icon = Icons.tex("start", 30)
	launcher.pressed.connect(func():
		Sfx.click()
		toggle_start())
	row.add_child(launcher)
	var gap := Control.new()
	gap.custom_minimum_size.x = 4
	row.add_child(gap)
	tasks = Look.hbox(2)
	tasks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tasks.clip_contents = true
	row.add_child(tasks)
	# the system tray
	money = Look.button("", func(): open_app("work", "wallet"), "Task")
	money.tooltip_text = "HavenPay wallet"
	money.add_theme_font_size_override("font_size", 13)
	money.custom_minimum_size.y = PANEL_H - 6
	row.add_child(money)
	aidot = _pbtn("", 30)
	aidot.pressed.connect(func(): get_parent().settings_screen("mind"))
	aidot.draw.connect(func():
		var col: Color = aidot.get_meta("col", Look.c.dim)
		var c := aidot.size / 2
		aidot.draw_circle(c, 5.5, Color(col, 0.25), true, -1, true)
		aidot.draw_circle(c, 3.8, col, true, -1, true))
	row.add_child(aidot)
	snd = _pbtn("Sound", 32)
	snd.pressed.connect(func():
		Sfx.click()
		Game.s.sound = not Sfx.on
		Sfx.on = Game.s.sound
		refresh_tray()
		Game.save_soon())
	row.add_child(snd)
	bell = _pbtn("Notifications", 32)
	bell.add_theme_font_size_override("font_size", 12)
	bell.add_theme_constant_override("h_separation", 3)
	bell.pressed.connect(func():
		Sfx.click()
		open_app("notif"))
	row.add_child(bell)
	# the clock: the time, the date under it
	var cv := Look.vbox(-3)
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.custom_minimum_size.x = 84
	clock = Look.label("", 14)
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_date = Look.label("", 11)
	clock_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(clock)
	cv.add_child(clock_date)
	row.add_child(Look.margin([0, 2, 0, 4], cv))

func refresh_tray() -> void:
	if Game.s.is_empty(): return
	var ink: Color = Look.c.ink
	clock.text = U.clock()
	var d := U.local_dict()
	clock_date.text = "%d %s %d" % [d.day, U.MONTHS[d.month - 1], d.year]
	clock.add_theme_color_override("font_color", ink)
	clock_date.add_theme_color_override("font_color", Color(ink, 0.75))
	money.text = U.money(Game.s.money)
	snd.icon = Icons.sym("volume" if Sfx.on else "muted", 18, ink)
	var unseen: int = Game.s.notifs.filter(func(n): return not n.get("seen")).size()
	bell.icon = Icons.sym("bell", 18, ink)
	bell.text = str(unseen) if unseen else ""
	var on := Mind.on
	aidot.set_meta("col", Look.c.mint if on else Color(Look.c.dim, 0.8))
	aidot.queue_redraw()
	aidot.tooltip_text = "Ivy's mind: on this computer" if on else ("Ivy's mind: simple (%s)" % Mind.error)
	if launcher: launcher.tooltip_text = "%s · Application Launcher" % str(Game.s.os)
	for k in _icon_nodes:
		var n: Dictionary = _icon_nodes[k]
		var count := 0
		if k == "chirp": count = int(Game.s.chirp.unread)
		elif k == "mail": count = Game.s.mail.filter(func(m): return not m.read).size()
		n.badge.text = str(count)
		n.badge.visible = count > 0

# ---------------------------------------------------------------- the application launcher (Kickoff-style)
func _avatar(px: int) -> Control:
	var av := PanelContainer.new()
	av.custom_minimum_size = Vector2(px, px)
	av.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	av.add_theme_stylebox_override("panel", Look.box(Look.c.accent, 99, 0))
	var u := Look.icon_rect("user", int(px * 0.62))
	u.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	u.size_flags_vertical = Control.SIZE_SHRINK_END
	av.add_child(u)
	return av

func build_start() -> void:
	Look.clear(start_menu)
	start_menu.custom_minimum_size = Vector2(586, 0)
	var ink: Color = Look.c.ink
	var v := Look.vbox(0)
	start_menu.add_child(v)
	# header: who's signed in, and the search field
	var head := PanelContainer.new()
	var hs := Look.box(Look.c.header, 0, 0)
	hs.corner_radius_top_left = 6
	hs.corner_radius_top_right = 6
	hs.border_width_bottom = 1
	hs.border_color = Look.c.line
	hs.content_margin_left = 12; hs.content_margin_right = 10; hs.content_margin_top = 9; hs.content_margin_bottom = 9
	head.add_theme_stylebox_override("panel", hs)
	var who := Look.label(str(Game.s.player.name), 16)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_search = Look.field("Search…", 40)
	start_search.custom_minimum_size.x = 300
	start_search.right_icon = Icons.sym("search", 16, Look.c.dim)
	start_search.text_changed.connect(func(_t): _fill_start())
	start_search.text_submitted.connect(func(_t): _start_first())
	start_search.gui_input.connect(func(e): if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: toggle_start(false))
	head.add_child(Look.hbox(10, [_avatar(34), who, start_search]))
	v.add_child(head)
	# body: categories on the left, the apps on the right
	var mid := Look.hbox(0)
	mid.custom_minimum_size.y = 396
	var side := Look.vbox(2)
	side.custom_minimum_size.x = 172
	for spec in [["fav", "Favourites", "star"], ["all", "All Applications", "grid"]]:
		var k: String = spec[0]
		var b := Look.button(spec[1], func():
			_start_tab = k
			start_search.text = ""
			_fill_start()
			start_search.grab_focus(), "Flat")
		b.icon = Icons.sym(spec[2], 16, ink)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.set_meta("tab", k)
		side.add_child(b)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(fill)
	if Game.ivy_on() and Game.level() < 4:
		var q := Look.button("Quit Ivy Companion", func():
			toggle_start(false)
			Companion.quit(), "Flat")
		q.icon = Icons.tex("ivy", 18)
		q.alignment = HORIZONTAL_ALIGNMENT_LEFT
		side.add_child(q)
	elif Game.s.ivy.installed and Game.s.ivy.quit:
		var q2 := Look.button("Start Ivy Companion", func():
			toggle_start(false)
			open_app("ivy"), "Flat")
		q2.icon = Icons.tex("ivy", 18)
		q2.alignment = HORIZONTAL_ALIGNMENT_LEFT
		side.add_child(q2)
	mid.add_child(Look.margin([8, 6, 8, 8], side))
	mid.add_child(VSeparator.new())
	start_apps = Look.vbox(2)
	var sc := Look.scroll(start_apps)
	mid.add_child(Look.grow(Look.margin([8, 8, 8, 8], sc)))
	v.add_child(mid)
	# footer: the system, and leaving it
	var foot := PanelContainer.new()
	var fs := Look.box(Look.c.header, 0, 0)
	fs.corner_radius_bottom_left = 6
	fs.corner_radius_bottom_right = 6
	fs.border_width_top = 1
	fs.border_color = Look.c.line
	fs.content_margin_left = 12; fs.content_margin_right = 8; fs.content_margin_top = 6; fs.content_margin_bottom = 6
	foot.add_theme_stylebox_override("panel", fs)
	var fr := Look.hbox(4)
	foot.add_child(fr)
	fr.add_child(Look.icon_rect("haven", 20))
	os_name = Look.label(str(Game.s.os), 13, Look.c.dim)
	os_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fr.add_child(os_name)
	for spec in [["Sleep", 0, "sleep"], ["Restart", 1, "restart"], ["Shut down", 2, "shutdown"]]:
		var kind: int = spec[1]
		var b := Look.button(spec[0], func():
			toggle_start(false)
			get_parent().power(kind), "Flat")
		b.icon = Icons.sym(spec[2], 16, ink)
		fr.add_child(b)
	v.add_child(foot)
	_fill_start()

var _start_hits: Array = []

## the apps: a grid of favourites, everything as a list, or what the search finds
func _fill_start() -> void:
	if not is_instance_valid(start_apps): return
	Look.clear(start_apps)
	var q := start_search.text.strip_edges().to_lower() if is_instance_valid(start_search) else ""
	var list: Array = apps()
	if q != "": list = list.filter(func(a): return str(a[1]).to_lower().contains(q) or str(a[0]).contains(q))
	_start_hits = list
	for b in start_menu.find_children("*", "Button", true, false):
		if b.has_meta("tab"): b.theme_type_variation = "FlatOn" if q == "" and b.get_meta("tab") == _start_tab else "Flat"
	var head := Look.label("Favourites" if q == "" and _start_tab == "fav" else "All Applications" if q == "" else "Search results", 13, Look.c.dim)
	start_apps.add_child(Look.margin([0, 0, 4, 4], head))
	if list.is_empty():
		var none := Look.label("No matches", 14, Look.c.dim)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		start_apps.add_child(Look.margin([40, 0, 0, 0], none))
		return
	if q == "" and _start_tab == "fav":
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 4)
		for a in list:
			var b := _start_item(a, true)
			grid.add_child(b)
		start_apps.add_child(grid)
		return
	if q == "": list = list.duplicate()
	if q == "": list.sort_custom(func(x, y): return str(x[1]) < str(y[1]))
	for i in list.size():
		var b := _start_item(list[i], false)
		if i == 0 and q != "": b.theme_type_variation = "FlatOn"
		start_apps.add_child(b)

func _start_item(a: Array, tile: bool) -> Button:
	var k: String = a[0]
	var b := Look.button(a[1], func():
		toggle_start(false)
		open_app(k), "Flat")
	if tile:
		b.icon = Icons.tex(k, 40)
		b.custom_minimum_size = Vector2(90, 84)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_constant_override("h_separation", 2)
		b.tooltip_text = a[1]
	else:
		b.icon = Icons.tex(k, 24)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("h_separation", 10)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b

func _start_first() -> void:
	if _start_hits.is_empty(): return
	var k: String = _start_hits[0][0]
	toggle_start(false)
	open_app(k)

func start_open() -> bool: return is_instance_valid(start_menu) and start_menu.visible

func toggle_start(on = null) -> void:
	var want: bool = (not start_menu.visible) if on == null else on
	start_menu.visible = want
	if launcher: launcher.theme_type_variation = "TaskOn" if want else "Task"
	if want:
		_start_tab = "fav"
		build_start()
		start_menu.reset_size()
		var y := size.y - PANEL_H - start_menu.size.y - 6
		start_menu.position = Vector2(6, y + 14)
		start_menu.modulate.a = 0.0
		var tw := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(start_menu, "position:y", y, 0.16)
		tw.tween_property(start_menu, "modulate:a", 1.0, 0.12)
		start_search.call_deferred("grab_focus")

# ---------------------------------------------------------------- desktop icons
func build_icons() -> void:
	Look.clear(icons)
	_icon_nodes.clear()
	for a in apps():
		var k: String = a[0]
		var b := Button.new()
		b.theme_type_variation = "Icon"
		b.custom_minimum_size = Vector2(88, 92)
		b.focus_mode = Control.FOCUS_ALL
		b.toggle_mode = false
		b.tooltip_text = a[1]
		var v := Look.vbox(3)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_top = 6
		v.offset_left = 2
		v.offset_right = -2
		v.alignment = BoxContainer.ALIGNMENT_BEGIN
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var img := Look.icon_rect(k, 48)
		img.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(img)
		# Plasma's desktop labels: white, a soft shadow, two lines at most
		var l := Look.label(a[1], 14, Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.max_lines_visible = 2
		l.custom_minimum_size.x = 80
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 1)
		l.add_theme_constant_override("shadow_outline_size", 4)
		l.add_theme_constant_override("line_spacing", -2)
		v.add_child(l)
		b.add_child(v)
		var badge := Look.label("", 11, Color.WHITE, true)
		var bs := Look.box(Look.c.bad, 99, 0)
		bs.content_margin_left = 5; bs.content_margin_right = 5
		badge.add_theme_stylebox_override("normal", bs)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.custom_minimum_size.x = 18
		badge.position = Vector2(58, 2)
		badge.visible = false
		b.add_child(badge)
		b.gui_input.connect(func(e):
			# one click opens, as on Plasma (some setups, Wine among them, never send a double click);
			# a second click soon after is the same open
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				if Time.get_ticks_msec() - int(b.get_meta("opened", -10000)) < 600: return
				b.set_meta("opened", Time.get_ticks_msec())
				Sfx.click()
				open_app(k)
				_taken_open(k)
			elif e is InputEventKey and e.pressed and e.keycode == KEY_ENTER:
				open_app(k))
		icons.add_child(b)
		_icon_nodes[k] = {"button": b, "img": img, "label": l, "name": a[1], "badge": badge}
	apply_icons()

func apply_icons() -> void:
	var taken: Array = Game.s.flags.get("taken", [])
	for k in _icon_nodes:
		var n: Dictionary = _icon_nodes[k]
		var t := taken.has(k)
		n.img.texture = Icons.tex("ivy" if t else k, 48)
		n.label.text = "ivy" if t else n.name
		n.label.add_theme_color_override("font_color", Color("#ff9fc4") if t else Color.WHITE)

func icon_node(k: String) -> Control:
	return _icon_nodes[k].button if _icon_nodes.has(k) else null

func _taken_open(k: String) -> void:
	if Game.s.flags.get("taken", []).has(k):
		await wait(0.6)
		Voice.say(U.pick(["that's my icon now. i still let you in, see?", "welcome to my folder.", "everything opens to me eventually."]), "smile")

# ---------------------------------------------------------------- the look follows the stage
func apply_look() -> void:
	var lv := Game.level()
	if lv != Look.lv:
		theme = Look.build(lv)
		build_start()
		taskbar.add_theme_stylebox_override("panel", _panel_box())
		for w in wins:
			w.relook()
			w.tb.queue_redraw()
		for t in tasks.get_children(): t.queue_redraw()
	wall.setup(str(Game.s.wallpaper), lv)
	os_name.text = str(Game.s.os)
	Sfx.dark = lv
	Sfx.set_drone(lv)
	if _last_lv >= 0 and lv > _last_lv: get_parent().level_up(lv)
	_last_lv = lv
	refresh_tray()

func _process(d: float) -> void:
	var lv := Look.lv
	var scan := 1.0 if lv >= 3 else 0.0
	var vig := 1.0 if lv >= 4 else 0.0
	fx.visible = glitching > 0 or fading > 0 or scan > 0 or vig > 0
	if fx.visible:
		fx_mat.set_shader_parameter("glitch", Prefs.glitch_k() if glitching > 0 else 0.0)
		fx_mat.set_shader_parameter("scan", scan)
		fx_mat.set_shader_parameter("vignette", vig)
		fx_mat.set_shader_parameter("dark", fading)
		fx_mat.set_shader_parameter("time_s", Time.get_ticks_msec() / 1000.0)
	glitching = max(0.0, glitching - d)
	_place_toasts()
	if _bubble_hide > 0:
		_bubble_hide -= d
		if _bubble_hide <= 0: bubble.visible = false

# ---------------------------------------------------------------- windows
func find(app: String) -> Win:
	for w in wins:
		if is_instance_valid(w) and w.app == app and not w.ivy: return w
	return null

func open_titles() -> Array:
	return wins.filter(func(w): return not w.ivy and w.app != "ivy" and not str(w.app).begins_with("ivy") and not str(w.title).contains("Ivy")).map(func(w): return w.title)

## open a window; o: app, title, icon, w, h, x, y, single, ivy, resizable, no_close
func open(o: Dictionary) -> Win:
	if o.get("single", true) and o.get("app", "") != "":
		var ex := find(o.app)
		if ex:
			ex.restore()
			focus(ex)
			return ex
	var win := Win.new(o)
	_seq += 1
	var W := desk.size.x
	var H := desk.size.y
	var w: float = min(o.get("w", 640), W - 20)
	var h: float = min(o.get("h", 440), H - 20)
	win.size = Vector2(w, h)
	win.position = Vector2(o.get("x", clamp((W - w) / 2 + randf_range(-80, 80), 6, W - w - 6)), o.get("y", clamp((H - h) / 2 + randf_range(-60, 40), 6, H - h - 6)))
	windows.add_child(win)
	wins.append(win)
	# its button in the task manager: the icon only (the title is the tooltip), a line under it
	var t := _pbtn(win.title, 46)
	t.icon = Icons.tex(win.icon, 26)
	t.draw.connect(func(): _task_line(t, win))
	t.pressed.connect(func():
		Sfx.click()
		if win.minimised or top != win:
			win.restore()
			focus(win)
		else: win.minimise())
	tasks.add_child(t)
	win.task = t
	focus(win)
	if o.get("app", "") == "ivy": show_mascot(false)
	return win

func forget_win(win: Win) -> void:
	wins.erase(win)
	if top == win: top = null
	if win.app == "ivy": show_mascot(true)
	refresh_tasks()

func focus(win: Win) -> void:
	if not is_instance_valid(win) or not wins.has(win): return
	win.move_to_front()
	top = win
	refresh_tasks()
	if win.app == "ivy": show_mascot(false)

func refresh_tasks() -> void:
	for w in wins:
		if w.task:
			w.task.theme_type_variation = "TaskOn" if w == top and not w.minimised else "Task"
			w.task.queue_redraw()
	if top and top.minimised: top = null
	for w in wins:
		if is_instance_valid(w): w.relook()
	var iv := find("ivy")
	if iv and iv.minimised: show_mascot(true)

## Plasma's task indicator: a line along the bottom, the accent for the window in front, grey for the others
func _task_line(t: Button, w: Win) -> void:
	if not is_instance_valid(w): return
	var on := w == top and not w.minimised
	var col: Color = Look.c.accent if on else Color(Look.c.ink, 0.22 if w.minimised else 0.42)
	var lw: float = t.size.x - 8 if on else t.size.x * 0.4
	var th := 3.0 if on else 2.0
	t.draw_rect(Rect2((t.size.x - lw) / 2, t.size.y - th, lw, th), col)

func close_all() -> void:
	for w in wins.duplicate(): w.close()

func move_to(win: Win, p: Vector2, sec := 0.6) -> void:
	create_tween().tween_property(win, "position", p, sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func flee(win: Win) -> void:
	var W := desk.size.x - win.size.x
	var H := desk.size.y - win.size.y
	move_to(win, Vector2(randf_range(0, max(1, W)), randf_range(0, max(1, H))), 0.26)
	win.fled += 1
	if win.fled >= 4: win.flee = false

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		if start_menu.visible and not start_menu.get_global_rect().has_point(e.global_position) and not launcher.get_global_rect().has_point(e.global_position):
			toggle_start(false)
		for i in range(wins.size() - 1, -1, -1):
			var w: Win = wins[i]
			if w.visible and w.get_global_rect().has_point(e.global_position):
				if w != top: focus(w)
				break

# ---------------------------------------------------------------- apps
func open_app(k: String, arg = null) -> Win:
	if k != "ivy" and APPS.any(func(a): return a[0] == k) and not Game.installed(k):
		toast("Haven OS", "%s isn't installed. You'll find it in the Software Center." % APPS.filter(func(a): return a[0] == k)[0][1], "store", func(): open_app("store", k))
		return null
	match k:
		"ivy": return AppIvy.open()
		"work": return AppWork.open(arg)
		"mail": return AppMail.open(arg)
		"web": return AppWeb.open(arg)
		"files": return AppFiles.open(arg if arg else "~")
		"notes": return AppNotes.open()
		"chirp": return AppChirp.open()
		"term": return AppTerm.open()
		"task": return AppTask.open()
		"settings": return AppSettings.open(arg)
		"bin": return AppFiles.open_bin()
		"diary": return AppIvy.open_diary()
		"store": return AppStore.open(arg)
		"writer": return AppWriter.open(arg)
		"mines": return AppMines.open()
		"notif": return AppNotif.open()
	return null

# ---------------------------------------------------------------- notifications
func toast(title: String, text: String, icon := "ivy", cb := Callable(), quiet := false, ms := 6500) -> void:
	if not Game.s.is_empty():
		Game.remember_notif(title, text, icon)
		refresh_tray()
	# a Plasma notification: the icon, a bold summary, the text, and a close button ringed by the time left
	var p := Look.panel("Toast")
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var col := Look.vbox(2, [Look.label(title, 14, null, true), Look.wrap(text, 14, Look.c.dim)])
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ic := _icon(icon, 36)
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var x := Button.new()
	x.flat = true
	x.focus_mode = Control.FOCUS_NONE
	x.custom_minimum_size = Vector2(22, 22)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.tooltip_text = "Close"
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]: x.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var born := Time.get_ticks_msec()
	x.draw.connect(func():
		var c := x.size / 2
		var left := clampf(1.0 - float(Time.get_ticks_msec() - born) / ms, 0.0, 1.0)
		if x.is_hovered(): x.draw_circle(c, 10, Color(Look.c.ink, 0.12), true, -1, true)
		if left > 0.01:
			var arc := PackedVector2Array()
			var n := int(4 + 44 * left)
			for i in n + 1: arc.append(c + Vector2.from_angle(-PI / 2 + TAU * left * i / n) * 9.5)
			x.draw_polyline(arc, Color(Look.c.accent, 0.9), 1.6, true)
		var k := 3.2
		x.draw_line(c + Vector2(-k, -k), c + Vector2(k, k), Look.c.ink, 1.3, true)
		x.draw_line(c + Vector2(k, -k), c + Vector2(-k, k), Look.c.ink, 1.3, true))
	var tick := Timer.new()
	tick.wait_time = 0.1
	tick.autostart = true
	tick.timeout.connect(x.queue_redraw)
	x.add_child(tick)
	x.pressed.connect(func():
		Sfx.click()
		p.queue_free())
	var row := Look.hbox(12, [ic, col, x])
	p.add_child(row)
	p.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			if cb.is_valid(): cb.call()
			p.queue_free())
	toasts.add_child(p)
	p.modulate.a = 0
	create_tween().tween_property(p, "modulate:a", 1.0, 0.25)
	if not quiet: Sfx.chime()
	while toasts.get_child_count() > 4: toasts.get_child(0).free()
	_place_toasts()
	await wait(ms / 1000.0)
	if is_instance_valid(p):
		var tw := create_tween()
		tw.tween_property(p, "modulate:a", 0.0, 0.4)
		tw.tween_callback(func(): if is_instance_valid(p): p.queue_free())

## an icon for a dialog or a notification: the white power icon turns into the theme's symbolic one
func _icon(name: String, px: int) -> TextureRect:
	var r := Look.icon_rect(name, px)
	if name == "power": r.texture = Icons.sym("shutdown", px, Look.c.ink)
	elif name == "bell" or name == "notif": r.texture = Icons.sym("bell", px, Look.c.ink)
	return r

## keep the notifications in the bottom-right corner, above the panel and above Ivy and her speech bubble
func _place_toasts() -> void:
	if not is_instance_valid(toasts): return
	var bottom := desk.size.y - 10
	if mascot.visible: bottom = min(bottom, mascot.position.y + 36 - 10)
	if bubble.visible and bubble.is_inside_tree(): bottom = min(bottom, bubble.global_position.y - 10)
	var sz := toasts.get_combined_minimum_size()
	toasts.size = sz
	toasts.position = Vector2(size.x - sz.x - 10, bottom - sz.y)

## a modal dialog; returns the index of the button pressed, or {i, value} with an input box
func dialog(title: String, text: String, buttons := ["OK"], opt := {}):
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.22)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modals.add_child(back)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.add_child(cc)
	var box := Look.panel("Dialog")
	box.custom_minimum_size.x = 440
	cc.add_child(box)
	var v := Look.vbox(0)
	box.add_child(v)
	# a Breeze title bar: the icon at the left, the title in the middle
	var head := PanelContainer.new()
	var hs := Look.box(Look.c.title1, 0, 0)
	hs.corner_radius_top_left = 6
	hs.corner_radius_top_right = 6
	hs.border_width_bottom = 1
	hs.border_color = Look.c.line
	hs.content_margin_left = 8; hs.content_margin_right = 8
	head.add_theme_stylebox_override("panel", hs)
	head.custom_minimum_size.y = Win.TB_H
	var hrow := Control.new()
	head.add_child(hrow)
	var hi := _icon(opt.get("icon", "ivy"), 18)
	hi.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	hi.offset_top = -9
	hi.offset_bottom = 9
	hi.offset_right = 18
	hrow.add_child(hi)
	var ht := Look.label(title, 14)
	ht.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ht.offset_left = 28
	ht.offset_right = -28
	ht.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ht.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ht.clip_text = true
	ht.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hrow.add_child(ht)
	v.add_child(head)
	# the message: a big icon beside the text, as KDE's message boxes have
	var bodyv := Look.vbox(6)
	bodyv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for para in text.split("\n"): bodyv.add_child(Look.wrap(para))
	var input: LineEdit = null
	if opt.has("input"):
		input = Look.field(opt.input, opt.get("max", 60))
		bodyv.add_child(input)
	var big := _icon(opt.get("icon", "ivy"), 44)
	big.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	v.add_child(Look.margin([18, 20, 8, 18], Look.hbox(16, [big, bodyv])))
	var foot := Look.hbox(6)
	foot.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(Look.margin([10, 12, 12, 12], foot))
	var result := [null]
	for i in buttons.size():
		var b := Look.button(buttons[i], func(): result[0] = i, "Primary" if i == buttons.size() - 1 else "")
		b.custom_minimum_size.x = 84
		foot.add_child(b)
	if input:
		input.text_submitted.connect(func(_t): result[0] = buttons.size() - 1)
		input.call_deferred("grab_focus")
	box.pivot_offset = Vector2(220, 80)
	box.modulate.a = 0.0
	create_tween().tween_property(box, "modulate:a", 1.0, 0.12)
	Game.busy += 1 if opt.get("busy", false) else 0
	if OS.get_environment("IVY_PICK") != "":   # tests: press a button by number
		get_tree().create_timer(1.5).timeout.connect(func(): if result[0] == null: result[0] = clampi(int(OS.get_environment("IVY_PICK")), 0, buttons.size() - 1))
	while result[0] == null and is_instance_valid(back): await get_tree().process_frame
	if opt.get("busy", false): Game.busy -= 1
	var value := input.text if input and is_instance_valid(input) else ""
	if is_instance_valid(back): back.queue_free()
	if result[0] == null: result[0] = 0
	if input: return {"i": result[0], "value": value}
	return result[0]

# ---------------------------------------------------------------- the mascot in the corner
func _build_mascot() -> Control:
	var m := Control.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	m.custom_minimum_size = Vector2(170, 200)
	m.size = Vector2(170, 200)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.visible = false
	var card := PanelContainer.new()
	var sb := Look.box(Color("#fbe9f4"), 18, 0, Color.WHITE, 3)
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	sb.border_width_bottom = 0
	card.add_theme_stylebox_override("panel", sb)
	card.position = Vector2(0, 36)
	card.size = Vector2(170, 200)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			Sfx.pop()
			open_app("ivy")
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and Game.ivy_on() and Game.level() < 4:
			_mascot_menu())
	m.add_child(card)
	mascot_pic = Portrait.new("peek")
	card.add_child(Look.margin([3, 3, 0, 3], mascot_pic))
	bubble = Look.panel("Bubble")
	bubble.custom_minimum_size.x = 260
	bubble.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bubble.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bubble.offset_left = 50
	bubble.offset_right = 50
	bubble.offset_top = 70
	bubble.offset_bottom = 70
	bubble.visible = false
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_text = Look.wrap("", 14)
	bubble.add_child(bubble_text)
	m.add_child(bubble)
	return m

func _mascot_menu() -> void:
	var r = await dialog("Ivy Companion", "Ivy is running in the corner of your desktop.", ["Cancel", "Open Ivy", "Quit Ivy"], {"icon": "ivy"})
	if r == 1: open_app("ivy")
	elif r == 2: Companion.quit()

func show_mascot(on: bool) -> void:
	if Game.s.is_empty(): return
	var iv := find("ivy")
	var want: bool = on and (iv == null or iv.minimised) and Game.ivy_here() and Game.mode != "off"
	if want == mascot.visible: return
	mascot.position = Vector2(desk.size.x - 188, desk.size.y - 200 + 36)
	if want:
		mascot.visible = true
		mascot.position.y = desk.size.y + 10
		create_tween().tween_property(mascot, "position:y", desk.size.y - 200 + 36, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		bubble.visible = false
		var tw := create_tween()
		tw.tween_property(mascot, "position:y", desk.size.y + 10, 0.4)
		tw.tween_callback(func(): mascot.visible = false)

func _on_line(text: String, _f: String) -> void:
	if Voice.listeners > 0: return
	var iv := find("ivy")
	if iv and not iv.minimised: return
	show_mascot(true)
	if not mascot.visible and mascot.get_tree() == null: return
	bubble.visible = true
	bubble_text.text = ""
	_bubble_hide = 7.0 + text.length() * 0.04
