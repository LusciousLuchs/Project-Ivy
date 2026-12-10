class_name Look
## Haven OS's look: a clean Breeze-like desktop at first. It doesn't stay that way.
## Colours per horror level, the theme every control uses, fonts and the small builders.

## Breeze Light: window #eff0f1, view #ffffff, text #232629, accent #3daee9
const BASE := {
	"ink": Color("#232629"), "dim": Color("#707d8a"), "panel": Color("#ffffff"), "panel2": Color("#eff0f1"), "line": Color("#dadde0"),
	"accent": Color("#3daee9"), "accent2": Color("#1d99f3"), "mint": Color("#27ae60"), "bad": Color("#da4453"),
	"title1": Color("#e3e5e7"), "title2": Color("#eff0f1"), "btn": Color("#fcfcfc"), "btn_hover": Color("#eaf6fc"), "field": Color("#ffffff"),
	"paper": Color("#ffffff"), "bar": Color("#eff0f1eb"), "hover": Color("#e2f2fb"),
	# extra keys, used here and by the desktop
	"border": Color("#bdc1c5"), "sel": Color("#c4e5f7"), "outline": Color(0, 0, 0, 0.2), "header": Color("#e3e5e7"),
	"shadow": Color(0, 0, 0, 0.26), "link": Color("#2980b9"), "track": Color("#d3d6d9"),
}
## something is slightly off: the same, with a faint warm, pink cast
const LV2 := {
	"ink": Color("#2b2427"), "dim": Color("#7f7278"), "panel": Color("#fffbfc"), "panel2": Color("#f3edef"), "line": Color("#e6dade"),
	"accent": Color("#5aa5e2"), "title1": Color("#e9e0e3"), "title2": Color("#f3edef"), "btn": Color("#fefafb"), "btn_hover": Color("#f7ebf1"),
	"field": Color("#fffbfc"), "paper": Color("#fffaf8"), "bar": Color("#f3edefeb"), "hover": Color("#f6e7ef"),
	"border": Color("#c9bcc1"), "sel": Color("#efd3e2"), "header": Color("#e9e0e3"), "track": Color("#dccfd4"),
}
## she is taking over the theme: Breeze Dark with her colour
const DARK := {
	"ink": Color("#fcfcfc"), "dim": Color("#a1a9b1"), "panel": Color("#141618"), "panel2": Color("#202326"), "line": Color("#33373b"),
	"accent": Color("#e93d6e"), "accent2": Color("#c2305b"), "title1": Color("#2a2e32"), "title2": Color("#202326"),
	"btn": Color("#292c30"), "btn_hover": Color("#3a2a32"), "field": Color("#141618"), "paper": Color("#1b1e20"), "bar": Color("#202326eb"),
	"hover": Color("#3b2531"), "border": Color("#4d5257"), "sel": Color("#5c2a3e"), "outline": Color(1, 1, 1, 0.1), "header": Color("#2a2e32"),
	"shadow": Color(0, 0, 0, 0.55), "link": Color("#ff6f97"), "track": Color("#3a3e43"),
}
## near-black red
const LV4 := {
	"ink": Color("#f3dde1"), "dim": Color("#a3747d"), "panel": Color("#0c0506"), "panel2": Color("#16080b"), "line": Color("#2e0f15"),
	"accent": Color("#ff1f4b"), "accent2": Color("#b3123b"), "title1": Color("#260a10"), "title2": Color("#16080b"),
	"btn": Color("#1e0a0e"), "btn_hover": Color("#351018"), "field": Color("#0c0506"), "paper": Color("#120709"), "bar": Color("#0d0406ef"),
	"hover": Color("#34101a"), "border": Color("#4a1622"), "sel": Color("#5a1424"), "outline": Color(1, 0.2, 0.3, 0.14), "header": Color("#260a10"),
	"shadow": Color(0, 0, 0, 0.7), "link": Color("#ff5a7a"), "track": Color("#3a1119"),
}

static var c: Dictionary = BASE.duplicate()
static var lv := -1
static var theme: Theme
static var font: Font
static var bold: Font
static var mono: Font

static func pal(level: int) -> Dictionary:
	var p := BASE.duplicate()
	if level == 2: p.merge(LV2, true)
	if level >= 3: p.merge(DARK, true)
	if level >= 4: p.merge(LV4, true)
	return p

## Noto Sans (Plasma's font) and JetBrains Mono, bundled, with the system's fonts behind them for other scripts
static func fonts() -> void:
	if font: return
	var sys := SystemFont.new()
	sys.font_names = PackedStringArray(["Noto Sans", "Noto Sans CJK JP", "Noto Sans Symbols", "Noto Sans Symbols 2", "DejaVu Sans", "Segoe UI", "Segoe UI Symbol", "sans-serif"])
	sys.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	var emoji := SystemFont.new()
	emoji.font_names = PackedStringArray(["Noto Color Emoji", "Segoe UI Emoji", "Apple Color Emoji"])
	sys.fallbacks = [emoji]
	font = _bundled("res://fonts/noto-sans-latin-400-normal.woff2", sys)
	bold = _bundled("res://fonts/noto-sans-latin-600-normal.woff2", sys)
	var sm := SystemFont.new()
	sm.font_names = PackedStringArray(["JetBrains Mono", "Noto Sans Mono", "DejaVu Sans Mono", "Consolas", "monospace"])
	sm.fallbacks = [sys]
	mono = _bundled("res://fonts/JetBrainsMono-Regular.ttf", sm)

static func _bundled(path: String, fallback: Font) -> Font:
	var f = load(path) if ResourceLoader.exists(path) else null
	if not f is FontFile: return fallback
	var ff: FontFile = f
	ff.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	ff.hinting = TextServer.HINTING_LIGHT
	ff.fallbacks = [fallback]
	return ff

static func box(bg: Color, r := 12, pad := 8, border := Color.TRANSPARENT, bw := 0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.set_corner_radius_all(r)
	b.set_content_margin_all(pad)
	b.corner_detail = 6
	b.anti_aliasing = true
	if bw > 0:
		b.border_color = border
		b.set_border_width_all(bw)
	return b

static func shadowed(b: StyleBoxFlat, size := 14, col := Color(0, 0, 0, 0.2), off := Vector2(0, 4)) -> StyleBoxFlat:
	b.shadow_size = size
	b.shadow_color = col
	b.shadow_offset = off
	return b

## a Breeze-sized box: small radius, padding left/right and top/bottom
static func _bx(bg: Color, r: int, ph: int, pv: int, border := Color.TRANSPARENT, bw := 0) -> StyleBoxFlat:
	var b := box(bg, r, 0, border, bw)
	b.content_margin_left = ph; b.content_margin_right = ph; b.content_margin_top = pv; b.content_margin_bottom = pv
	return b

static func _svg_tex(svg: String, px: int) -> ImageTexture:
	var img := Image.new()
	img.load_svg_from_string(svg, px / 16.0)
	return ImageTexture.create_from_image(img)

static func _hex(col: Color) -> String: return "#" + col.to_html(false)

## the theme for a horror level (built once per level)
static func build(level: int) -> Theme:
	fonts()
	lv = level
	c = pal(level)
	var dark := level >= 3
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 14
	var ink: Color = c.ink
	var acc: Color = c.accent
	for k in ["Label", "Button", "LineEdit", "TextEdit", "CheckBox", "CheckButton", "OptionButton", "ItemList", "Tree", "PopupMenu", "RichTextLabel", "TabBar", "MenuButton", "SpinBox"]:
		t.set_color("font_color", k, ink)
	t.set_color("font_color", "LinkButton", c.link)
	t.set_color("font_hover_color", "LinkButton", Color(c.link).lightened(0.15))
	t.set_color("font_pressed_color", "LinkButton", c.link)
	t.set_color("default_color", "RichTextLabel", ink)
	t.set_font("bold_font", "RichTextLabel", bold)
	t.set_font("mono_font", "RichTextLabel", mono)
	t.set_font("normal_font", "RichTextLabel", font)
	t.set_color("selection_color", "RichTextLabel", Color(acc, 0.35))
	# buttons: Breeze push buttons, small radius, a hairline frame; hover lights the frame in the accent
	var bshadow := func(b: StyleBoxFlat) -> StyleBoxFlat:
		return shadowed(b, 2, Color(0, 0, 0, 0.07 if not dark else 0.25), Vector2(0, 1))
	var pressed_bg: Color = Color(c.btn).lerp(acc, 0.22)
	t.set_stylebox("normal", "Button", bshadow.call(_bx(c.btn, 4, 12, 6, c.border, 1)))
	t.set_stylebox("hover", "Button", bshadow.call(_bx(c.btn_hover, 4, 12, 6, acc, 1)))
	t.set_stylebox("pressed", "Button", _bx(pressed_bg, 4, 12, 6, acc, 1))
	t.set_stylebox("hover_pressed", "Button", _bx(pressed_bg, 4, 12, 6, acc, 1))
	t.set_stylebox("disabled", "Button", _bx(Color(c.btn, 0.6), 4, 12, 6, Color(c.border, 0.5), 1))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for k in ["font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: t.set_color(k, "Button", ink)
	t.set_color("font_disabled_color", "Button", Color(c.dim, 0.7))
	t.set_font("font", "Button", font)
	t.set_constant("h_separation", "Button", 6)
	# variations
	_variant(t, "Primary", {"bg": acc, "hov": acc.lightened(0.1), "prs": acc.darkened(0.12), "bd": acc.darkened(0.15), "hbd": acc.darkened(0.1), "fg": Color.WHITE, "shadow": true})
	_variant(t, "Danger", {"bg": c.btn, "hov": c.bad, "prs": Color(c.bad).darkened(0.15), "bd": c.border, "hbd": Color(c.bad).darkened(0.1), "fg": c.bad if not dark else Color("#ff7a87"), "hfg": Color.WHITE, "shadow": true})
	_variant(t, "Flat", {"bg": Color.TRANSPARENT, "hov": c.hover, "prs": c.sel, "bd": Color.TRANSPARENT, "hbd": Color(acc, 0.7), "fg": ink, "ph": 10, "pv": 6})
	_variant(t, "FlatOn", {"bg": c.sel, "hov": c.sel, "prs": c.sel, "bd": Color(acc, 0.55), "hbd": acc, "fg": ink, "ph": 10, "pv": 6})
	_variant(t, "Chip", {"bg": c.field, "hov": c.hover, "prs": c.sel, "bd": c.border, "hbd": acc, "fg": ink, "ph": 11, "pv": 4})
	_variant(t, "ChipOn", {"bg": c.sel, "hov": c.sel, "prs": c.sel, "bd": acc, "hbd": acc, "fg": ink, "ph": 11, "pv": 4})
	_variant(t, "Act", {"bg": c.btn, "hov": c.btn_hover, "prs": pressed_bg, "bd": c.border, "hbd": acc, "fg": ink, "ph": 8, "pv": 8, "shadow": true})
	# desktop icons: a soft see-through highlight, the Plasma way; a picked (focused) one in the accent
	_variant(t, "Icon", {"bg": Color.TRANSPARENT, "hov": Color(1, 1, 1, 0.16), "prs": Color(1, 1, 1, 0.26), "bd": Color.TRANSPARENT, "hbd": Color(1, 1, 1, 0.3), "fg": Color.WHITE, "ph": 4, "pv": 4})
	t.set_stylebox("focus", "Icon", box(Color(acc, 0.28), 4, 4, Color(acc, 0.6), 1))
	# the panel's task manager: icons only, a light highlight; the line under each is drawn by the desktop
	_variant(t, "Task", {"bg": Color.TRANSPARENT, "hov": Color(acc, 0.16), "prs": Color(acc, 0.26), "bd": Color.TRANSPARENT, "hbd": Color(acc, 0.35), "fg": ink, "ph": 6, "pv": 4, "r": 3})
	_variant(t, "TaskOn", {"bg": Color(ink, 0.07), "hov": Color(acc, 0.2), "prs": Color(acc, 0.28), "bd": Color(ink, 0.08), "hbd": Color(acc, 0.4), "fg": ink, "ph": 6, "pv": 4, "r": 3})
	# fields
	var fld := _bx(c.field, 4, 8, 6, c.border, 1)
	var fldf := _bx(Color.TRANSPARENT, 4, 8, 6, Color(acc, 0.85), 2)
	fldf.draw_center = false
	for k in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", k, fld)
		t.set_stylebox("focus", k, fldf)
		t.set_stylebox("read_only", k, _bx(Color(c.field).lerp(c.panel2, 0.5), 4, 8, 6, c.border, 1))
		t.set_color("font_placeholder_color", k, Color(c.dim, 0.85))
		t.set_color("caret_color", k, ink)
		t.set_color("selection_color", k, Color(acc, 0.35))
		t.set_color("font_selected_color", k, ink)
	t.set_color("font_readonly_color", "TextEdit", ink)
	t.set_color("font_uneditable_color", "LineEdit", ink)
	t.set_color("clear_button_color", "LineEdit", c.dim)
	# panels
	t.set_stylebox("panel", "PanelContainer", box(c.panel, 0, 0))
	t.set_stylebox("panel", "Panel", box(c.panel, 0, 0))
	_panel(t, "Side", box(c.panel2, 0, 14))
	_panel(t, "Card", shadowed(box(c.panel, 8, 30, c.outline, 1), 28, c.shadow, Vector2(0, 8)))
	_panel(t, "Toast", shadowed(box(c.panel if not dark else c.panel2, 6, 12, c.outline, 1), 16, Color(c.shadow, c.shadow.a * 0.8), Vector2(0, 3)))
	_panel(t, "Dialog", shadowed(box(c.panel2, 6, 0, c.outline, 1), 32, c.shadow, Vector2(0, 8)))
	# Ivy's chat bubble and visual-novel box: the company's teal while she's a work assistant, pink once she's attached (level 2)
	var warm := level >= 2
	var rim := (Color("#ffd2e4") if not dark else Color("#5a1d36")) if warm else (Color("#c7e6ec") if not dark else Color("#1d4a55"))
	var rim2 := (Color("#ffd2e4") if not dark else Color("#6a1d3e")) if warm else (Color("#c7e6ec") if not dark else Color("#1d4a55"))
	_panel(t, "Bubble", shadowed(box(Color.WHITE if not dark else c.panel2, 14, 12, rim, 1), 12, Color(0, 0, 0, 0.14)))
	_panel(t, "VN", shadowed(box(Color("#fffffff0") if not dark else (Color("#1a1216f0") if warm else Color("#121a1cf0")), 12, 16, rim2, 2), 14, Color(0, 0, 0, 0.2)))
	var bar := box(c.panel2, 0, 6)
	bar.border_width_top = 1
	bar.border_color = c.line
	_panel(t, "Bar", bar)
	_panel(t, "Menu", shadowed(box(c.panel2, 6, 0, c.outline, 1), 26, c.shadow, Vector2(0, 4)))
	_panel(t, "Paper", box(c.paper, 0, 16))
	_panel(t, "Term", box(Color("#232627") if level < 3 else Color("#16161a") if level == 3 else Color("#0f0a0c"), 0, 10))
	_panel(t, "Box", box(c.panel2, 5, 12, c.line, 1))
	_panel(t, "Row", box(Color.TRANSPARENT, 4, 6))
	_panel(t, "RowOn", box(c.sel, 4, 6, Color(acc, 0.5), 1))
	# progress: a thin Breeze groove
	t.set_stylebox("background", "ProgressBar", box(c.track, 3, 0))
	t.set_stylebox("fill", "ProgressBar", box(acc, 3, 0))
	t.set_color("font_color", "ProgressBar", Color.TRANSPARENT)
	# scroll bars: slim and rounded, the accent while dragged
	for k in ["VScrollBar", "HScrollBar"]:
		var sbs: Array = [box(Color.TRANSPARENT, 4, 0), box(Color(ink, 0.28), 4, 0), box(Color(ink, 0.45), 4, 0), box(acc, 4, 0)]
		for g in sbs:
			if k == "VScrollBar":
				g.content_margin_left = 4; g.content_margin_right = 4
			else:
				g.content_margin_top = 4; g.content_margin_bottom = 4
		t.set_stylebox("scroll", k, sbs[0])
		t.set_stylebox("scroll_focus", k, sbs[0])
		t.set_stylebox("grabber", k, sbs[1])
		t.set_stylebox("grabber_highlight", k, sbs[2])
		t.set_stylebox("grabber_pressed", k, sbs[3])
	# lists, menus
	t.set_stylebox("panel", "ItemList", _bx(c.field, 4, 4, 4, c.border, 1))
	t.set_stylebox("selected", "ItemList", box(c.sel, 3, 4))
	t.set_stylebox("selected_focus", "ItemList", box(c.sel, 3, 4, Color(acc, 0.6), 1))
	t.set_stylebox("hovered", "ItemList", box(c.hover, 3, 4))
	t.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	t.set_color("font_selected_color", "ItemList", ink)
	t.set_color("font_hovered_color", "ItemList", ink)
	t.set_stylebox("panel", "PopupMenu", shadowed(_bx(c.panel if not dark else c.panel2, 5, 4, 4, c.outline, 1), 12, Color(c.shadow, c.shadow.a * 0.8), Vector2(0, 3)))
	t.set_stylebox("hover", "PopupMenu", box(c.hover, 3, 4, Color(acc, 0.6), 1))
	t.set_color("font_hover_color", "PopupMenu", ink)
	t.set_color("font_disabled_color", "PopupMenu", c.dim)
	var psep := StyleBoxLine.new()
	psep.color = c.line
	t.set_stylebox("separator", "PopupMenu", psep)
	t.set_constant("v_separation", "PopupMenu", 8)
	t.set_constant("item_start_padding", "PopupMenu", 10)
	t.set_constant("item_end_padding", "PopupMenu", 10)
	t.set_stylebox("normal", "OptionButton", bshadow.call(_bx(c.btn, 4, 10, 6, c.border, 1)))
	t.set_stylebox("hover", "OptionButton", _bx(c.btn_hover, 4, 10, 6, acc, 1))
	t.set_stylebox("pressed", "OptionButton", _bx(pressed_bg, 4, 10, 6, acc, 1))
	t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	t.set_color("font_hover_color", "OptionButton", ink)
	t.set_color("font_pressed_color", "OptionButton", ink)
	t.set_constant("arrow_margin", "OptionButton", 8)
	t.set_icon("arrow", "OptionButton", _svg_tex("<svg viewBox=\"0 0 16 16\"><path d=\"M4 6.5 L8 10.5 L12 6.5\" fill=\"none\" stroke=\"%s\" stroke-width=\"1.4\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>" % _hex(ink), 14))
	# check boxes, radio buttons and switches, drawn the Breeze way
	var bd := _hex(Color(c.border).darkened(0.12) if not dark else Color(c.border).lightened(0.1))
	var fl := _hex(c.field)
	var ac := _hex(acc)
	var box_off := "<svg viewBox=\"0 0 16 16\"><rect x=\"1.5\" y=\"1.5\" width=\"13\" height=\"13\" rx=\"2.5\" fill=\"%s\" stroke=\"%s\"/></svg>" % [fl, bd]
	var box_on := "<svg viewBox=\"0 0 16 16\"><rect x=\"1.5\" y=\"1.5\" width=\"13\" height=\"13\" rx=\"2.5\" fill=\"%s\" stroke=\"%s\"/><path d=\"M4.5 8.2 L7 10.7 L11.6 5.6\" fill=\"none\" stroke=\"#ffffff\" stroke-width=\"1.7\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>" % [ac, ac]
	var rad_off := "<svg viewBox=\"0 0 16 16\"><circle cx=\"8\" cy=\"8\" r=\"6.5\" fill=\"%s\" stroke=\"%s\"/></svg>" % [fl, bd]
	var rad_on := "<svg viewBox=\"0 0 16 16\"><circle cx=\"8\" cy=\"8\" r=\"6.5\" fill=\"%s\" stroke=\"%s\"/><circle cx=\"8\" cy=\"8\" r=\"2.8\" fill=\"#ffffff\"/></svg>" % [ac, ac]
	for k in ["unchecked", "unchecked_disabled"]: t.set_icon(k, "CheckBox", _svg_tex(box_off, 18))
	for k in ["checked", "checked_disabled"]: t.set_icon(k, "CheckBox", _svg_tex(box_on, 18))
	for k in ["radio_unchecked", "radio_unchecked_disabled"]: t.set_icon(k, "CheckBox", _svg_tex(rad_off, 18))
	for k in ["radio_checked", "radio_checked_disabled"]: t.set_icon(k, "CheckBox", _svg_tex(rad_on, 18))
	var sw_off := "<svg viewBox=\"0 0 32 16\"><rect x=\"1.5\" y=\"2.5\" width=\"29\" height=\"11\" rx=\"5.5\" fill=\"%s\" stroke=\"%s\"/><circle cx=\"8\" cy=\"8\" r=\"6.5\" fill=\"%s\" stroke=\"%s\"/></svg>" % [_hex(c.track), bd, fl, bd]
	var sw_on := "<svg viewBox=\"0 0 32 16\"><rect x=\"1.5\" y=\"2.5\" width=\"29\" height=\"11\" rx=\"5.5\" fill=\"%s\" stroke=\"%s\"/><circle cx=\"24\" cy=\"8\" r=\"6.5\" fill=\"#ffffff\" stroke=\"%s\"/></svg>" % [ac, ac, ac]
	for k in ["unchecked", "unchecked_disabled"]: t.set_icon(k, "CheckButton", _svg_tex(sw_off, 18))
	for k in ["checked", "checked_disabled"]: t.set_icon(k, "CheckButton", _svg_tex(sw_on, 18))
	for k in ["CheckBox", "CheckButton"]:
		for f in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]: t.set_color(f, k, ink)
		for s in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]: t.set_stylebox(s, k, _bx(Color.TRANSPARENT, 4, 4, 4))
		t.set_constant("h_separation", k, 8)
	# separators
	var sep := StyleBoxLine.new()
	sep.color = c.line
	sep.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", 12)
	var vsep := StyleBoxLine.new()
	vsep.color = c.line
	vsep.vertical = true
	t.set_stylebox("separator", "VSeparator", vsep)
	# tooltips: a small Breeze popup
	t.set_color("font_color", "TooltipLabel", ink)
	t.set_font_size("font_size", "TooltipLabel", 13)
	t.set_stylebox("panel", "TooltipPanel", shadowed(_bx(c.panel if not dark else c.panel2, 4, 8, 5, c.outline, 1), 6, Color(0, 0, 0, 0.15), Vector2(0, 2)))
	theme = t
	return t

## a button variation: bg/hov/prs fills, bd/hbd borders, fg (hfg while hovered or pressed) text, ph/pv padding, r radius
static func _variant(t: Theme, name: String, o: Dictionary) -> void:
	t.add_type(name)
	t.set_type_variation(name, "Button")
	var r: int = o.get("r", 4)
	var ph: int = o.get("ph", 12)
	var pv: int = o.get("pv", 6)
	var bg: Color = o.bg
	for k in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var fill: Color = bg if k == "normal" else o.hov if k == "hover" else o.prs if k != "disabled" else Color(bg, bg.a * 0.5)
		var border: Color = o.bd if k == "normal" or k == "disabled" else o.hbd
		var b := _bx(fill, r, ph, pv, border, 1 if border.a > 0 else 0)
		if o.get("shadow", false) and k != "pressed" and k != "hover_pressed": shadowed(b, 2, Color(0, 0, 0, 0.08 if lv < 3 else 0.25), Vector2(0, 1))
		t.set_stylebox(k, name, b)
	var fg: Color = o.fg
	var hfg: Color = o.get("hfg", fg)
	t.set_color("font_color", name, fg)
	t.set_color("font_focus_color", name, fg)
	for k in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]: t.set_color(k, name, hfg)
	t.set_color("font_disabled_color", name, Color(fg, 0.5))

static func _panel(t: Theme, name: String, b: StyleBox) -> void:
	t.add_type(name)
	t.set_type_variation(name, "PanelContainer")
	t.set_stylebox("panel", name, b)

# ---------------------------------------------------------------- small builders
## text sizes are the game's own scale; Noto Sans runs large, so the body sizes come out a pixel smaller
static func px(size: int) -> int:
	return size - 1 if size >= 13 and size <= 16 else size

static func label(text: String, size := 15, col = null, b := false) -> Label:
	var l := Label.new()
	l.text = text
	var s := px(size)
	if s != 14: l.add_theme_font_size_override("font_size", s)
	if col != null: l.add_theme_color_override("font_color", col)
	if b: l.add_theme_font_override("font", bold)
	return l

static func wrap(text: String, size := 15, col = null) -> Label:
	var l := label(text, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 40
	return l

## wrapped text that's as wide as it needs to be, up to maxw (a chat bubble's text: a plain wrapped label in a
## container that shrinks it gets squeezed to one letter a line)
static func fit(text: String, maxw: float, size := 15, col = null) -> Label:
	var l: Label = Look.wrap(text, size, col)
	var w := 0.0
	var f: Font = ThemeDB.fallback_font
	if font != null: f = font
	for line in text.split("\n"): w = max(w, f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px(size)).x)
	l.custom_minimum_size.x = clampf(ceil(w) + 4, 24.0, maxw)
	return l

static func button(text: String, cb: Callable, variant := "") -> Button:
	var b := Button.new()
	b.text = text
	if variant != "": b.theme_type_variation = variant
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(func():
		Sfx.click()
		cb.call())
	return b

static func vbox(sep := 8, kids := []) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	for k in kids: v.add_child(k)
	return v

static func hbox(sep := 8, kids := []) -> HBoxContainer:
	var v := HBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	for k in kids: v.add_child(k)
	return v

static func margin(n, kid: Control = null) -> MarginContainer:
	var m := MarginContainer.new()
	var a: Array = n if n is Array else [n, n, n, n]
	m.add_theme_constant_override("margin_top", a[0])
	m.add_theme_constant_override("margin_right", a[1])
	m.add_theme_constant_override("margin_bottom", a[2])
	m.add_theme_constant_override("margin_left", a[3])
	if kid: m.add_child(kid)
	return m

static func panel(variant: String, kid: Control = null) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = variant
	if kid: p.add_child(kid)
	return p

static func scroll(kid: Control, h := false) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if h else ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(kid)
	return s

static func grow(c_: Control, v := true, h := true) -> Control:
	if h: c_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if v: c_.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c_

static func field(placeholder: String, max := 60) -> LineEdit:
	var f := LineEdit.new()
	f.placeholder_text = placeholder
	f.max_length = max
	f.caret_blink = true
	return f

static func clear(n: Node) -> void:
	for k in n.get_children():
		n.remove_child(k)
		k.queue_free()

static func icon_rect(name: String, px_ := 18) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Icons.tex(name, px_)
	r.custom_minimum_size = Vector2(px_, px_)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
