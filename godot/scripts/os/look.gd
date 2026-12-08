class_name Look
## Haven OS's look: soft pastel at first. It doesn't stay that way.
## Colours per horror level, the theme every control uses, fonts and the icons.

const BASE := {
	"ink": Color("#3b3150"), "dim": Color("#8a80a3"), "panel": Color("#fdfbff"), "panel2": Color("#f7f2fd"), "line": Color("#e5daf5"),
	"accent": Color("#ff7fb0"), "accent2": Color("#b79cf2"), "mint": Color("#5fd39a"), "bad": Color("#e0365b"),
	"title1": Color("#ffd6e8"), "title2": Color("#e3d6ff"), "btn": Color("#efe7fb"), "btn_hover": Color("#e4d8fa"), "field": Color("#ffffff"),
	"paper": Color("#fffdf9"), "bar": Color("#ffffffd8"), "hover": Color("#f1e9fc"),
}
const LV2 := {"title1": Color("#f1d1e0"), "title2": Color("#d9cdec")}
const DARK := {
	"panel": Color("#2a1d33"), "panel2": Color("#23182b"), "ink": Color("#eadcf2"), "dim": Color("#a38db5"), "line": Color("#4a3558"),
	"title1": Color("#5a1838"), "title2": Color("#2d1a3d"), "accent": Color("#ff3c6e"), "btn": Color("#3b2848"), "btn_hover": Color("#4a3358"),
	"field": Color("#2a1d33"), "paper": Color("#241a2d"), "bar": Color("#1a1020e0"), "hover": Color("#3b2848"),
}
const LV4 := {"panel": Color("#1a0b14"), "panel2": Color("#14080f"), "accent": Color("#ff1f55"), "title1": Color("#6d0b2a"), "title2": Color("#200712")}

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

static func fonts() -> void:
	if font: return
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Quicksand", "Nunito", "Varela Round", "Comfortaa", "M PLUS Rounded 1c", "Noto Sans", "DejaVu Sans", "sans-serif"])
	sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	font = sf
	var fb := FontVariation.new()
	fb.base_font = sf
	fb.variation_embolden = 0.6
	bold = fb
	var sm := SystemFont.new()
	sm.font_names = PackedStringArray(["JetBrains Mono", "Fira Code", "DejaVu Sans Mono", "Noto Sans Mono", "monospace"])
	mono = sm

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

static func shadowed(b: StyleBoxFlat, size := 14, col := Color(0.23, 0.19, 0.31, 0.22), off := Vector2(0, 6)) -> StyleBoxFlat:
	b.shadow_size = size
	b.shadow_color = col
	b.shadow_offset = off
	return b

## the theme for a horror level (built once per level)
static func build(level: int) -> Theme:
	fonts()
	lv = level
	c = pal(level)
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 15
	var ink: Color = c.ink
	for k in ["Label", "Button", "LineEdit", "TextEdit", "CheckBox", "CheckButton", "OptionButton", "ItemList", "Tree", "PopupMenu", "RichTextLabel", "TabBar", "LinkButton", "MenuButton", "SpinBox"]:
		t.set_color("font_color", k, ink)
	t.set_color("default_color", "RichTextLabel", ink)
	t.set_font("bold_font", "RichTextLabel", bold)
	t.set_font("mono_font", "RichTextLabel", mono)
	t.set_font("normal_font", "RichTextLabel", font)
	# buttons: pills
	var pad := func(b: StyleBoxFlat) -> StyleBoxFlat:
		b.content_margin_left = 16; b.content_margin_right = 16; b.content_margin_top = 7; b.content_margin_bottom = 7
		return b
	t.set_stylebox("normal", "Button", pad.call(box(c.btn, 99)))
	t.set_stylebox("hover", "Button", pad.call(box(c.btn_hover, 99)))
	t.set_stylebox("pressed", "Button", pad.call(box(c.btn_hover.darkened(0.05), 99)))
	t.set_stylebox("disabled", "Button", pad.call(box(Color(c.btn, 0.5), 99)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_hover_color", "Button", ink)
	t.set_color("font_pressed_color", "Button", ink)
	t.set_color("font_focus_color", "Button", ink)
	t.set_color("font_disabled_color", "Button", c.dim)
	t.set_font("font", "Button", bold)
	# variations
	_variant(t, "Primary", c.accent, c.accent.lightened(0.08), Color.WHITE, 99)
	_variant(t, "Danger", Color("#ffe0e6") if level < 3 else Color("#5a1830"), Color("#ffd0da") if level < 3 else Color("#6a2038"), Color("#b3123b") if level < 3 else Color("#ffb0c4"), 99)
	_variant(t, "Flat", Color.TRANSPARENT, c.hover, ink, 10, 10, 7)
	_variant(t, "FlatOn", c.hover.darkened(0.03), c.hover.darkened(0.06), ink, 10, 10, 7)
	_variant(t, "Chip", c.field, c.field, ink, 99, 11, 5, c.line, 2)
	_variant(t, "ChipOn", Color("#fff0f6") if level < 3 else Color("#4a1830"), Color("#fff0f6") if level < 3 else Color("#4a1830"), ink, 99, 11, 5, c.accent, 2)
	_variant(t, "Act", c.field if level < 3 else c.btn, Color("#fff5fa") if level < 3 else c.btn_hover, ink, 12, 6, 9)
	_variant(t, "Icon", Color.TRANSPARENT, Color(1, 1, 1, 0.33), Color.WHITE, 14, 4, 4)
	_variant(t, "Task", c.btn, c.btn_hover, ink, 10, 10, 5)
	_variant(t, "TaskOn", c.btn_hover, c.btn_hover, ink, 10, 10, 5, c.accent, 0)
	# fields
	var fld := box(c.field, 12, 9, c.line, 2)
	fld.content_margin_left = 12
	var fldf := fld.duplicate()
	fldf.border_color = c.accent2
	for k in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", k, fld)
		t.set_stylebox("focus", k, fldf)
		t.set_stylebox("read_only", k, fld)
		t.set_color("font_placeholder_color", k, c.dim)
		t.set_color("caret_color", k, c.accent)
		t.set_color("selection_color", k, Color(c.accent2, 0.4))
		t.set_color("font_selected_color", k, ink)
	t.set_color("font_readonly_color", "TextEdit", ink)
	t.set_color("font_uneditable_color", "LineEdit", ink)
	# panels
	t.set_stylebox("panel", "PanelContainer", box(c.panel, 16, 0))
	t.set_stylebox("panel", "Panel", box(c.panel, 16, 0))
	_panel(t, "Side", box(c.panel2, 0, 14))
	_panel(t, "Card", shadowed(box(Color.WHITE if level < 3 else c.panel2, 24, 30), 30, Color(0.42, 0.31, 0.6, 0.2), Vector2(0, 14)))
	_panel(t, "Toast", shadowed(box(c.panel, 14, 10), 14, Color(0, 0, 0, 0.14)))
	_panel(t, "Dialog", shadowed(box(Color.WHITE if level < 3 else c.panel2, 18, 0), 40, Color(0, 0, 0, 0.27), Vector2(0, 16)))
	_panel(t, "Bubble", shadowed(box(Color.WHITE if level < 3 else c.panel2, 16, 12), 12, Color(0, 0, 0, 0.13)))
	_panel(t, "VN", shadowed(box(Color("#fffffff0") if level < 3 else Color("#1d1224f0"), 16, 16, Color("#ffd2e4") if level < 3 else Color("#6a1d3e"), 2), 16, Color(0.23, 0.19, 0.31, 0.2)))
	_panel(t, "Bar", box(c.bar, 0, 6))
	_panel(t, "Menu", shadowed(box(c.panel, 18, 14), 28, Color(0, 0, 0, 0.2)))
	_panel(t, "Paper", box(c.paper, 0, 16))
	_panel(t, "Term", box(Color("#1d1828"), 0, 10))
	_panel(t, "Box", box(c.panel2, 12, 12, c.line, 1))
	_panel(t, "Row", box(Color.TRANSPARENT, 8, 6))
	_panel(t, "RowOn", box(c.hover, 8, 6))
	# progress
	t.set_stylebox("background", "ProgressBar", box(c.btn, 99, 0))
	t.set_stylebox("fill", "ProgressBar", box(c.accent, 99, 0))
	t.set_color("font_color", "ProgressBar", Color.TRANSPARENT)
	# scroll bars
	var sb := box(Color.TRANSPARENT, 8, 0)
	var grab := box(Color("#d9c9f3") if level < 3 else Color("#4a3558"), 8, 0)
	grab.content_margin_left = 5; grab.content_margin_right = 5
	for k in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", k, sb)
		t.set_stylebox("grabber", k, grab)
		t.set_stylebox("grabber_highlight", k, grab)
		t.set_stylebox("grabber_pressed", k, grab)
	# lists, menus
	t.set_stylebox("panel", "ItemList", box(c.field, 10, 6, c.line, 1))
	t.set_stylebox("selected", "ItemList", box(c.hover.darkened(0.04), 8, 4))
	t.set_stylebox("selected_focus", "ItemList", box(c.hover.darkened(0.04), 8, 4))
	t.set_stylebox("hovered", "ItemList", box(c.hover, 8, 4))
	t.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	t.set_color("font_selected_color", "ItemList", ink)
	t.set_color("font_hovered_color", "ItemList", ink)
	t.set_stylebox("panel", "PopupMenu", shadowed(box(c.panel if level < 3 else c.panel2, 12, 6), 10, Color(0, 0, 0, 0.2)))
	t.set_stylebox("hover", "PopupMenu", box(c.hover, 8, 4))
	t.set_color("font_hover_color", "PopupMenu", ink)
	t.set_stylebox("normal", "OptionButton", pad.call(box(c.field, 12, 6, c.line, 2)))
	t.set_stylebox("hover", "OptionButton", pad.call(box(c.field, 12, 6, c.accent2, 2)))
	t.set_stylebox("pressed", "OptionButton", pad.call(box(c.field, 12, 6, c.accent2, 2)))
	t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	t.set_color("font_hover_color", "OptionButton", ink)
	t.set_color("font_hover_color", "CheckBox", ink)
	t.set_color("font_pressed_color", "CheckBox", ink)
	t.set_color("font_hover_pressed_color", "CheckBox", ink)
	t.set_color("font_focus_color", "CheckBox", ink)
	for k in ["normal", "hover", "pressed", "hover_pressed", "focus"]: t.set_stylebox(k, "CheckBox", box(Color.TRANSPARENT, 6, 4))
	# separators
	var sep := StyleBoxLine.new()
	sep.color = c.line
	sep.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", 12)
	t.set_color("font_color", "TooltipLabel", ink)
	t.set_stylebox("panel", "TooltipPanel", box(c.panel2, 8, 6, c.line, 1))
	theme = t
	return t

static func _variant(t: Theme, name: String, bg: Color, hov: Color, fg: Color, r: int, ph := 16, pv := 7, border := Color.TRANSPARENT, bw := 0) -> void:
	t.add_type(name)
	t.set_type_variation(name, "Button")
	for k in ["normal", "hover", "pressed", "disabled"]:
		var b := box(hov if k != "normal" else bg, r, 0, border, bw)
		if k == "disabled": b.bg_color = Color(bg, bg.a * 0.5)
		b.content_margin_left = ph; b.content_margin_right = ph; b.content_margin_top = pv; b.content_margin_bottom = pv
		t.set_stylebox(k, name, b)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: t.set_color(k, name, fg)

static func _panel(t: Theme, name: String, b: StyleBox) -> void:
	t.add_type(name)
	t.set_type_variation(name, "PanelContainer")
	t.set_stylebox("panel", name, b)

# ---------------------------------------------------------------- small builders
static func label(text: String, size := 15, col = null, b := false) -> Label:
	var l := Label.new()
	l.text = text
	if size != 15: l.add_theme_font_size_override("font_size", size)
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
	for line in text.split("\n"): w = max(w, f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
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

static func icon_rect(name: String, px := 18) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Icons.tex(name, px)
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
