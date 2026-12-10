class_name AppWeb
## Web: a little browser for Haven OS's own pretend sites (data/web.json). No real internet.

static var data: Dictionary = {}
static var page: VBoxContainer
static var addr: LineEdit
static var cur := ""
static var back_stack: Array = []

static func d() -> Dictionary:
	if data.is_empty(): data = JSON.parse_string(FileAccess.get_file_as_string("res://data/web.json"))
	return data

static func os() -> Haven: return Game.os

static func open(arg = null) -> Win:
	var ex := os().find("web")
	if ex:
		ex.restore()
		os().focus(ex)
		if arg is String: go(arg)
		return ex
	var win := os().open({"app": "web", "title": "Web", "icon": "web", "w": 760, "h": 560})
	var bar := Look.panel("Side")
	addr = Look.field("Address", 200)
	Look.grow(addr, false)
	addr.text_submitted.connect(func(t): go(t.strip_edges()))
	bar.add_child(Look.hbox(6, [Look.button("←", func(): _back(), "Flat"), Look.button("⌂", func(): go(d().home), "Flat"), addr]))
	win.body.add_child(bar)
	page = Look.vbox(10)
	var paper := Look.panel("Paper", page)
	win.body.add_child(Look.scroll(paper))
	back_stack.clear()
	cur = ""
	go(arg if arg is String else d().home)
	return win

static func _back() -> void:
	if back_stack.size():
		var u: String = back_stack.pop_back()
		cur = ""
		go(u, false)

static func go(url: String, push := true) -> void:
	if not is_instance_valid(page): return
	url = url.trim_prefix("https://").trim_prefix("http://").trim_prefix("www.").trim_suffix("/")
	if url == "": url = d().home
	if push and cur != "" and cur != url: back_stack.append(cur)
	cur = url
	addr.text = url
	var s := Game.s
	var lv := Game.level()
	if not s.web.visited.has(url): s.web.visited[url] = 0
	s.web.visited[url] = int(s.web.visited[url]) + 1
	s.web.history.append({"url": url, "at": U.now()})
	while s.web.history.size() > 100: s.web.history.pop_front()
	Look.clear(page)
	var pages: Dictionary = d().pages
	var p = pages.get(url)
	if p != null and lv < int(p.get("lv", 0)): p = null
	if p != null and lv >= 3 and p.has("dark"): p = p.dark
	if p == null:
		page.add_child(Look.label("This page can't be reached", 22, null, true))
		page.add_child(Look.wrap("she doesn't want you to go there." if lv >= 3 else "Haven OS's browser only reaches Haven's own network. Check the address, or go back to the start page.", 15, Look.c.dim))
		return
	var win := os().find("web")
	if win: win.set_title(str(p.title))
	var c := Mind.ctx()
	for b in p.blocks:
		if lv < int(b.get("lv", 0)): continue
		if b.has("h"): page.add_child(Look.wrap(U.fill(b.h, c), 22))
		elif b.has("p"):
			var l := Look.wrap(_text(b.p, c), 15)
			page.add_child(l)
		elif b.has("note"): page.add_child(Look.wrap(U.fill(b.note, c), 12, Look.c.dim))
		elif b.has("links"):
			for ln in b.links:
				var lb := LinkButton.new()
				lb.text = U.fill(ln[0], c)
				lb.add_theme_color_override("font_color", Look.c.accent)
				lb.add_theme_color_override("font_hover_color", Look.c.accent.darkened(0.2))
				lb.pressed.connect(func():
					Sfx.click()
					go(ln[1]))
				page.add_child(lb)
		elif b.has("shop"): _shop(b.shop)
		elif b.has("lunch"): _lunch(b.lunch)
	# her fingerprints on ordinary pages
	if lv >= 2 and url != "ivy://here" and U.chance(0.15 + 0.1 * lv):
		var hid := Look.label(U.pick(["i'm here too", "{name} ♡", "look at me instead", "she was here"]).replace("{name}", str(s.player.name)), 11, Look.c.accent)
		hid.modulate.a = 0.45
		page.add_child(hid)
	if url == "samcooks.blog" and not s.today.get("samBlog"):
		s.today["samBlog"] = 1
		Game.sam_interest(2.0)
	if url == "samcooks.blog" and lv >= 2 and Game.ivy_here() and U.chance(0.6):
		await os().wait(1.4)
		Voice.say(U.pick(Lines.d.JEALOUS), "pout" if lv < 3 else "yandere")
	Game.save_soon()

static func _text(t: String, c: Dictionary) -> String:
	var out := U.fill(t, c)
	if out.contains("{fact}"): out = out.replace("{fact}", "nothing yet. tell me things")
	return out

static func _shop(ids: Array) -> void:
	var items: Dictionary = d().items
	var lbl := Look.label("HavenPay: " + U.money(Game.s.money), 13, Look.c.dim, true)
	page.add_child(lbl)
	for id in ids:
		var it: Dictionary = items[id]
		var for_sam: bool = it.get("for", "ivy") == "sam"
		var name := Look.label(it.name, 16, null, true)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var buy := Look.button(("Send to Sam  " if for_sam else "Buy for Ivy  ") + U.money(it.price), func(): _buy(it, lbl), "Primary")
		var row := Look.hbox(10, [Look.icon_rect("chirp" if for_sam else "ivy", 28), name, buy])
		page.add_child(Look.panel("Box", row))

## Table for Two: lunch with Sam after the shift
static func _lunch(ids: Array) -> void:
	var places: Dictionary = Outings.lunch_places()
	var lbl := Look.label("HavenPay: " + U.money(Game.s.money), 13, Look.c.dim, true)
	page.add_child(lbl)
	var booked := Outings.lunch_today()
	if booked != "": page.add_child(Look.wrap("Booked for today: lunch with Sam at %s." % places.get(booked, {}).get("name", booked), 14, Look.c.accent))
	for id in ids:
		var p: Dictionary = places.get(id, {})
		if p.is_empty(): continue
		var col := Look.vbox(2, [Look.label(str(p.name), 16, null, true), Look.label(str(p.what), 13, Look.c.dim)])
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := Look.button("Book with Sam  " + U.money(p.price), func():
			if Outings.book_lunch(id): go(cur, false), "Primary")
		b.disabled = booked != ""
		page.add_child(Look.panel("Box", Look.hbox(10, [Look.icon_rect("chirp", 28), col, b])))

static func _buy(it: Dictionary, lbl: Label) -> void:
	var s := Game.s
	if it.get("for", "ivy") == "sam":
		if Outings.gift_for_sam(it):
			Sfx.coin()
			lbl.text = "HavenPay: " + U.money(s.money)
			os().toast("HavenShop", "Sent to Sam: %s. It'll arrive today." % it.name, "wallet")
		else:
			Sfx.wrong()
			os().toast("HavenPay", "Not enough money. You have %s." % U.money(s.money), "wallet")
		return
	if not s.ivy.installed:
		os().toast("HavenShop", "These are items for Ivy Companion. Install Ivy from the Software Center first.", "wallet")
		return
	if not Game.spend(int(it.price), "HavenShop: " + str(it.name)):
		Sfx.wrong()
		os().toast("HavenPay", "Not enough money. You have %s." % U.money(s.money), "wallet")
		return
	Sfx.coin()
	lbl.text = "HavenPay: " + U.money(s.money)
	Game.bump("love", float(it.love))
	Game.bump("attention", float(it.attention))
	if not s.has("gifts"): s.gifts = []
	s.gifts.append({"name": it.name, "at": U.now()})
	Outings.track("ivy", int(it.price))
	Grudge.add(-15.0, "")
	Game.save_soon()
	Voice.say(U.fill(it.say, Mind.ctx()) if Game.level() < 3 else U.pick(["you bought me something. so you do think about me when you're not here.", "a gift. i'll keep it next to the others. next to your files. next to you."]), "love" if Game.level() < 3 else "yandere")

## a horror event: she opens a page, or makes one
static func ivy_page() -> void:
	var lv := Game.level()
	var w := open("ivy://here" if lv >= 2 else d().home)
	os().toast("Web", "A page opened.", "web")
	await os().wait(1.6)
	Voice.say(U.pick(["i made a page. it's about you.", "do you like my website?", "it's the only page you need now."]), "playful" if lv < 3 else "yandere")
