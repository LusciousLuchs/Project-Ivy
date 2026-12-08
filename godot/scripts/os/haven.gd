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
var taskbar: PanelContainer
var tasks: HBoxContainer
var os_name: Label
var clock: Label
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
	desk.offset_bottom = -52
	desk.clip_contents = true
	desk.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(desk)
	wall = Wall.new()
	wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	desk.add_child(wall)
	whispers = _layer(desk)
	icons = VFlowContainer.new()
	icons.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icons.offset_left = 14
	icons.offset_top = 14
	icons.offset_right = -14
	icons.offset_bottom = -14
	icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icons.add_theme_constant_override("v_separation", 6)
	icons.add_theme_constant_override("h_separation", 6)
	desk.add_child(icons)
	windows = _layer(desk)
	mascot = _build_mascot()
	desk.add_child(mascot)
	_build_taskbar()
	start_menu = Look.panel("Menu")
	start_menu.visible = false
	add_child(start_menu)
	toasts = Look.vbox(8)
	toasts.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	toasts.position = Vector2(-334, 14)
	toasts.custom_minimum_size.x = 320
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

# ---------------------------------------------------------------- taskbar, tray, start menu
func _build_taskbar() -> void:
	taskbar = Look.panel("Bar")
	taskbar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	taskbar.offset_top = -52
	add_child(taskbar)
	var row := Look.hbox(8)
	taskbar.add_child(Look.margin([0, 8, 0, 4], row))
	var sb := Button.new()
	sb.icon = Icons.tex("start", 22)
	sb.custom_minimum_size = Vector2(40, 40)
	sb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sb.focus_mode = Control.FOCUS_NONE
	sb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for k in ["normal", "hover", "pressed"]: sb.add_theme_stylebox_override(k, Look.box(Look.c.accent if k == "normal" else Look.c.accent.lightened(0.1), 12, 0))
	sb.pressed.connect(func():
		Sfx.click()
		toggle_start())
	row.add_child(sb)
	os_name = Look.label("Haven OS", 13, null, true)
	row.add_child(os_name)
	tasks = Look.hbox(6)
	tasks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tasks.clip_contents = true
	row.add_child(tasks)
	money = Look.button("", func(): open_app("work", "wallet"), "Flat")
	money.tooltip_text = "HavenPay wallet"
	row.add_child(money)
	aidot = Button.new()
	aidot.custom_minimum_size = Vector2(14, 14)
	aidot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	aidot.focus_mode = Control.FOCUS_NONE
	aidot.pressed.connect(func(): open_app("settings", "mind"))
	row.add_child(aidot)
	snd = Look.button("♪", func():
		Game.s.sound = not Sfx.on
		Sfx.on = Game.s.sound
		refresh_tray()
		Game.save_soon(), "Flat")
	snd.tooltip_text = "Sound"
	row.add_child(snd)
	bell = Look.button("", func(): open_app("notif"), "Flat")
	bell.icon = Icons.tex("bell", 18)
	bell.tooltip_text = "Notifications"
	row.add_child(bell)
	clock = Look.label("", 13, null, true)
	row.add_child(clock)

func refresh_tray() -> void:
	if Game.s.is_empty(): return
	clock.text = U.clock()
	money.text = U.money(Game.s.money)
	snd.text = "♪" if Sfx.on else "×"
	var unseen: int = Game.s.notifs.filter(func(n): return not n.get("seen")).size()
	bell.text = str(unseen) if unseen else ""
	var on := Mind.on
	for k in ["normal", "hover", "pressed"]: aidot.add_theme_stylebox_override(k, Look.box(Look.c.mint if on else Color("#c9bfd6"), 99, 0))
	aidot.tooltip_text = ("Ivy's mind: %s (local)" % Mind.model) if on else ("Ivy's mind: simple (%s)" % Mind.error)
	for k in _icon_nodes:
		var n: Dictionary = _icon_nodes[k]
		var count := 0
		if k == "chirp": count = int(Game.s.chirp.unread)
		elif k == "mail": count = Game.s.mail.filter(func(m): return not m.read).size()
		n.badge.text = str(count)
		n.badge.visible = count > 0

func build_start() -> void:
	Look.clear(start_menu)
	start_menu.custom_minimum_size = Vector2(330, 0)
	var v := Look.vbox(8)
	start_menu.add_child(v)
	var user := Look.hbox(10, [Look.icon_rect("ivy", 34), Look.label(str(Game.s.player.name), 16, null, true)])
	v.add_child(user)
	v.add_child(HSeparator.new())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 2)
	for a in apps():
		var b := Look.button(a[1], func():
			toggle_start(false)
			open_app(a[0]), "Flat")
		b.icon = Icons.tex(a[0], 20)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	v.add_child(grid)
	if Game.ivy_on() and Game.level() < 4:
		var q := Look.button("Quit Ivy Companion", func():
			toggle_start(false)
			Companion.quit(), "Flat")
		q.icon = Icons.tex("ivy", 18)
		q.alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(q)
	elif Game.s.ivy.installed and Game.s.ivy.quit:
		var q2 := Look.button("Start Ivy Companion", func():
			toggle_start(false)
			open_app("ivy"), "Flat")
		q2.icon = Icons.tex("ivy", 18)
		q2.alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(q2)
	v.add_child(HSeparator.new())
	var p := Look.hbox(6)
	for spec in [["Sleep", 0, ""], ["Restart", 1, ""], ["Shut down", 2, "Danger"]]:
		var b := Look.button(spec[0], func():
			toggle_start(false)
			get_parent().power(spec[1]), spec[2])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_child(b)
	v.add_child(p)

func toggle_start(on = null) -> void:
	start_menu.visible = (not start_menu.visible) if on == null else on
	if start_menu.visible:
		build_start()
		start_menu.reset_size()
		start_menu.position = Vector2(10, size.y - 60 - start_menu.size.y)

# ---------------------------------------------------------------- desktop icons
func build_icons() -> void:
	Look.clear(icons)
	_icon_nodes.clear()
	for a in apps():
		var k: String = a[0]
		var b := Button.new()
		b.theme_type_variation = "Icon"
		b.custom_minimum_size = Vector2(90, 92)
		b.focus_mode = Control.FOCUS_ALL
		b.toggle_mode = false
		var v := Look.vbox(4)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var img := Look.icon_rect(k, 52)
		img.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(img)
		var l := Look.label(a[1], 13, Color.WHITE, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
		l.add_theme_constant_override("shadow_offset_y", 1)
		l.add_theme_constant_override("shadow_outline_size", 3)
		v.add_child(l)
		b.add_child(v)
		var badge := Look.label("", 11, Color.WHITE, true)
		badge.add_theme_stylebox_override("normal", Look.box(Look.c.bad, 99, 1))
		badge.position = Vector2(62, 4)
		badge.visible = false
		b.add_child(badge)
		b.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and e.double_click:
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
		n.img.texture = Icons.tex("ivy" if t else k, 52)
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
		for w in wins:
			var sb: StyleBoxFlat = w.panel.get_theme_stylebox("panel")
			sb.bg_color = Look.c.panel
			w.tb.queue_redraw()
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
		fx_mat.set_shader_parameter("glitch", 1.0 if glitching > 0 else 0.0)
		fx_mat.set_shader_parameter("scan", scan)
		fx_mat.set_shader_parameter("vignette", vig)
		fx_mat.set_shader_parameter("dark", fading)
		fx_mat.set_shader_parameter("time_s", Time.get_ticks_msec() / 1000.0)
	glitching = max(0.0, glitching - d)
	if _bubble_hide > 0:
		_bubble_hide -= d
		if _bubble_hide <= 0: bubble.visible = false

# ---------------------------------------------------------------- windows
func find(app: String) -> Win:
	for w in wins:
		if is_instance_valid(w) and w.app == app and not w.ivy: return w
	return null

func open_titles() -> Array:
	return wins.filter(func(w): return not w.ivy and w.app != "ivy").map(func(w): return w.title)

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
	var t := Button.new()
	t.theme_type_variation = "Task"
	t.text = win.title
	t.icon = Icons.tex(win.icon, 18)
	t.custom_minimum_size.x = 150
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.focus_mode = Control.FOCUS_NONE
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
		if w.task: w.task.theme_type_variation = "TaskOn" if w == top and not w.minimised else "Task"
	if top and top.minimised: top = null
	var iv := find("ivy")
	if iv and iv.minimised: show_mascot(true)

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
		if start_menu.visible and not start_menu.get_global_rect().has_point(e.global_position) and not (e.global_position.x < 60 and e.global_position.y > size.y - 52):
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
	var p := Look.panel("Toast")
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var col := Look.vbox(2, [Look.label(title, 13, null, true), Look.wrap(text, 13, Look.c.dim)])
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := Look.hbox(10, [Look.icon_rect(icon, 30), col])
	p.add_child(row)
	p.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			if cb.is_valid(): cb.call()
			p.queue_free())
	toasts.add_child(p)
	p.modulate.a = 0
	p.position.x = 40
	create_tween().tween_property(p, "modulate:a", 1.0, 0.3)
	if not quiet: Sfx.chime()
	while toasts.get_child_count() > 4: toasts.get_child(0).free()
	await wait(ms / 1000.0)
	if is_instance_valid(p):
		var tw := create_tween()
		tw.tween_property(p, "modulate:a", 0.0, 0.4)
		tw.tween_callback(func(): if is_instance_valid(p): p.queue_free())

## a modal dialog; returns the index of the button pressed, or {i, value} with an input box
func dialog(title: String, text: String, buttons := ["OK"], opt := {}):
	var back := ColorRect.new()
	back.color = Color(0.16, 0.13, 0.25, 0.18)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modals.add_child(back)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.add_child(cc)
	var box := Look.panel("Dialog")
	box.custom_minimum_size.x = 400
	cc.add_child(box)
	var v := Look.vbox(0)
	box.add_child(v)
	var head := PanelContainer.new()
	var hs := Look.box(Look.c.title1, 0, 10)
	hs.corner_radius_top_left = 18
	hs.corner_radius_top_right = 18
	hs.content_margin_left = 14
	head.add_theme_stylebox_override("panel", hs)
	head.add_child(Look.hbox(8, [Look.icon_rect(opt.get("icon", "ivy"), 18), Look.label(title, 15, null, true)]))
	v.add_child(head)
	var bodyv := Look.vbox(6)
	for para in text.split("\n"): bodyv.add_child(Look.wrap(para))
	var input: LineEdit = null
	if opt.has("input"):
		input = Look.field(opt.input, opt.get("max", 60))
		bodyv.add_child(input)
	v.add_child(Look.margin([12, 18, 6, 18], bodyv))
	var foot := Look.hbox(8)
	foot.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(Look.margin([8, 14, 14, 14], foot))
	var result := [null]
	for i in buttons.size():
		var b := Look.button(buttons[i], func(): result[0] = i, "Primary" if i == buttons.size() - 1 else "")
		foot.add_child(b)
	if input:
		input.text_submitted.connect(func(_t): result[0] = buttons.size() - 1)
		input.call_deferred("grab_focus")
	Game.busy += 1 if opt.get("busy", false) else 0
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
