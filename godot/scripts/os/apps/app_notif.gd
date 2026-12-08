class_name AppNotif
## The notification centre: everything that popped up, kept until you clear it.

static var list: VBoxContainer

static func os() -> Haven: return Game.os

static func open() -> Win:
	var ex := os().find("notif")
	if ex:
		ex.restore()
		os().focus(ex)
		render()
		return ex
	var D: Vector2 = os().desk.size
	var win := os().open({"app": "notif", "title": "Notifications", "icon": "bell", "w": 360, "h": 480, "x": D.x - 370, "y": D.y - 490})
	list = Look.vbox(6)
	win.body.add_child(Look.grow(Look.scroll(Look.margin(10, list))))
	win.body.add_child(Look.margin([4, 10, 8, 10], Look.hbox(8, [Look.button("Clear all", func():
		Game.s.notifs.clear()
		Game.save_soon()
		os().refresh_tray()
		render())])))
	render()
	return win

static func render() -> void:
	if not is_instance_valid(list): return
	var s := Game.s
	Look.clear(list)
	for n in s.notifs: n.seen = true
	os().refresh_tray()
	if s.notifs.is_empty():
		list.add_child(Look.label("You're all caught up.", 14, Look.c.dim))
		return
	var items: Array = s.notifs.duplicate()
	items.reverse()
	for n in items:
		var col := Look.vbox(2, [Look.label(str(n.title), 13, null, true), Look.wrap(str(n.text), 13, Look.c.dim), Look.label(U.ago(U.now() - int(n.at)) + " ago", 11, Look.c.dim)])
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(Look.panel("Box", Look.hbox(10, [Look.icon_rect(str(n.icon), 26), col])))
