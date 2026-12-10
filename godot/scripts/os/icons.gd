class_name Icons
## Haven OS's icons, drawn from SVG at whatever size they're needed.

const SVG := {
	"ivy": "<svg viewBox=\"0 0 64 64\"> <defs><linearGradient id=\"gi\" x1=\"0\" y1=\"0\" x2=\"1\" y2=\"1\"><stop offset=\"0\" stop-color=\"#1fa8bb\"/><stop offset=\"1\" stop-color=\"#14396b\"/></linearGradient></defs> <rect x=\"4\" y=\"4\" width=\"56\" height=\"56\" rx=\"13\" fill=\"url(#gi)\"/> <path d=\"M41.5 48.45 A19 19 0 1 1 49.85 38.5\" fill=\"none\" stroke=\"#ffffff\" stroke-opacity=\"0.35\" stroke-width=\"2.6\" stroke-linecap=\"round\"/> <circle cx=\"46.6\" cy=\"44.2\" r=\"2.1\" fill=\"#7fe8f0\"/> <circle cx=\"32\" cy=\"22\" r=\"4.4\" fill=\"#ffffff\"/> <rect x=\"28\" y=\"29.5\" width=\"8\" height=\"16.5\" rx=\"4\" fill=\"#ffffff\"/> </svg>",
	"files": "<svg viewBox=\"0 0 48 48\"><path d=\"M4 10 a2 2 0 0 1 2 -2 h12.5 l4 4 h19.5 a2 2 0 0 1 2 2 v24 a2 2 0 0 1 -2 2 h-36 a2 2 0 0 1 -2 -2z\" fill=\"#1b7fc4\"/><path d=\"M4 16.5 a1.5 1.5 0 0 1 1.5 -1.5 h37 a1.5 1.5 0 0 1 1.5 1.5 v21.5 a2 2 0 0 1 -2 2 h-36 a2 2 0 0 1 -2 -2z\" fill=\"#3daee9\"/><rect x=\"4\" y=\"15\" width=\"40\" height=\"1.5\" fill=\"#fff\" opacity=\".35\"/><rect x=\"4\" y=\"38\" width=\"40\" height=\"2\" rx=\"1\" fill=\"#000\" opacity=\".1\"/></svg>",
	"notes": "<svg viewBox=\"0 0 48 48\"><rect x=\"9\" y=\"5\" width=\"30\" height=\"38\" rx=\"5\" fill=\"#fff6a8\" stroke=\"#e3cf5a\" stroke-width=\"2\"/><path d=\"M15 16h18M15 23h18M15 30h12\" stroke=\"#c4a93b\" stroke-width=\"2.5\" stroke-linecap=\"round\"/></svg>",
	"chirp": "<svg viewBox=\"0 0 48 48\"><rect x=\"4\" y=\"4\" width=\"40\" height=\"40\" rx=\"9\" fill=\"#1abc9c\"/><path d=\"M13 14 h22 a4 4 0 0 1 4 4 v10 a4 4 0 0 1 -4 4 h-12 l-7 6 v-6 h-3 a4 4 0 0 1 -4 -4 v-10 a4 4 0 0 1 4 -4z\" fill=\"#fff\"/><circle cx=\"17.5\" cy=\"23\" r=\"2\" fill=\"#1abc9c\"/><circle cx=\"24\" cy=\"23\" r=\"2\" fill=\"#1abc9c\"/><circle cx=\"30.5\" cy=\"23\" r=\"2\" fill=\"#1abc9c\"/></svg>",
	"term": "<svg viewBox=\"0 0 48 48\"><rect x=\"4\" y=\"7\" width=\"40\" height=\"34\" rx=\"3\" fill=\"#31363b\"/><rect x=\"4\" y=\"7\" width=\"40\" height=\"6\" rx=\"3\" fill=\"#4d5359\"/><rect x=\"4\" y=\"11\" width=\"40\" height=\"2\" fill=\"#4d5359\"/><path d=\"M11 20 l7 5 -7 5\" fill=\"none\" stroke=\"#fcfcfc\" stroke-width=\"2.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M21 32 h11\" stroke=\"#3daee9\" stroke-width=\"2.6\" stroke-linecap=\"round\"/></svg>",
	"task": "<svg viewBox=\"0 0 48 48\"><rect x=\"4\" y=\"6\" width=\"40\" height=\"36\" rx=\"3\" fill=\"#31363b\"/><path d=\"M8 34 l7 -9 6 5 8 -12 6 7 5 -4 v15 h-32z\" fill=\"#3daee9\" opacity=\".3\"/><path d=\"M8 34 l7 -9 6 5 8 -12 6 7 5 -4\" fill=\"none\" stroke=\"#3daee9\" stroke-width=\"2.4\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M8 38 h32\" stroke=\"#fcfcfc\" stroke-width=\"1\" opacity=\".3\"/></svg>",
	"settings": "<svg viewBox=\"0 0 48 48\"><circle cx=\"24\" cy=\"24\" r=\"15.5\" fill=\"#566069\"/><g stroke=\"#566069\" stroke-width=\"6.5\" stroke-linecap=\"square\"><path d=\"M24 5v6M24 37v6M5 24h6M37 24h6M10.6 10.6l4.2 4.2M33.2 33.2l4.2 4.2M37.4 10.6l-4.2 4.2M14.8 33.2l-4.2 4.2\"/></g><circle cx=\"24\" cy=\"24\" r=\"8\" fill=\"#3daee9\"/><circle cx=\"24\" cy=\"24\" r=\"4\" fill=\"#eff0f1\"/></svg>",
	"bin": "<svg viewBox=\"0 0 48 48\"><path d=\"M11 15 h26 l-2 25 a3 3 0 0 1 -3 3 h-16 a3 3 0 0 1 -3 -3z\" fill=\"#bdc3c7\"/><rect x=\"8\" y=\"9\" width=\"32\" height=\"6\" rx=\"1.5\" fill=\"#7f8c8d\"/><rect x=\"19\" y=\"6\" width=\"10\" height=\"4\" rx=\"1\" fill=\"#7f8c8d\"/><path d=\"M19 20v18M24 20v18M29 20v18\" stroke=\"#7f8c8d\" stroke-width=\"2\" stroke-linecap=\"round\"/></svg>",
	"file": "<svg viewBox=\"0 0 48 48\"><path d=\"M11 4 h18 l10 10 v28 a2 2 0 0 1 -2 2 h-26 a2 2 0 0 1 -2 -2 v-36 a2 2 0 0 1 2 -2z\" fill=\"#fff\" stroke=\"#b7c3d6\" stroke-width=\"2\"/><path d=\"M29 4 v10 h10\" fill=\"#e6ecf5\" stroke=\"#b7c3d6\" stroke-width=\"2\"/></svg>",
	"pic": "<svg viewBox=\"0 0 48 48\"><rect x=\"5\" y=\"8\" width=\"38\" height=\"32\" rx=\"5\" fill=\"#bfe6ff\" stroke=\"#7fb8de\" stroke-width=\"2\"/><circle cx=\"33\" cy=\"17\" r=\"4\" fill=\"#ffd66b\"/><path d=\"M7 36 l11 -12 8 8 5 -5 10 9\" fill=\"#69c38f\"/></svg>",
	"music": "<svg viewBox=\"0 0 48 48\"><rect x=\"5\" y=\"5\" width=\"38\" height=\"38\" rx=\"9\" fill=\"#ffb8d6\"/><path d=\"M20 32 V14 l13 -3 v18\" fill=\"none\" stroke=\"#fff\" stroke-width=\"3\"/><circle cx=\"17\" cy=\"32\" r=\"4\" fill=\"#fff\"/><circle cx=\"30\" cy=\"29\" r=\"4\" fill=\"#fff\"/></svg>",
	"app": "<svg viewBox=\"0 0 48 48\"><rect x=\"6\" y=\"6\" width=\"36\" height=\"36\" rx=\"8\" fill=\"#7f8c8d\"/><rect x=\"14\" y=\"14\" width=\"8\" height=\"8\" rx=\"2\" fill=\"#fff\"/><rect x=\"26\" y=\"14\" width=\"8\" height=\"8\" rx=\"2\" fill=\"#fff\"/><rect x=\"14\" y=\"26\" width=\"8\" height=\"8\" rx=\"2\" fill=\"#fff\"/><rect x=\"26\" y=\"26\" width=\"8\" height=\"8\" rx=\"2\" fill=\"#fff\" opacity=\".6\"/></svg>",
	"sys": "<svg viewBox=\"0 0 48 48\"><rect x=\"8\" y=\"6\" width=\"32\" height=\"36\" rx=\"5\" fill=\"#d9d9e8\"/><path d=\"M14 16h20M14 22h20M14 28h20M14 34h10\" stroke=\"#9b9bb4\" stroke-width=\"2.5\"/></svg>",
	"power": "<svg viewBox=\"0 0 24 24\"><path d=\"M12 3v8\" stroke=\"#ffffff\" stroke-width=\"2.4\" stroke-linecap=\"round\"/><path d=\"M6.3 7a8 8 0 1 0 11.4 0\" fill=\"none\" stroke=\"#ffffff\" stroke-width=\"2.4\" stroke-linecap=\"round\"/></svg>",
	## Haven OS: an H whose crossbar is a roof, in a hexagon
	"start": "<svg viewBox=\"0 0 64 64\"><defs><linearGradient id=\"hg\" x1=\"0\" y1=\"0\" x2=\"1\" y2=\"1\"><stop offset=\"0\" stop-color=\"#3daee9\"/><stop offset=\"1\" stop-color=\"#1d6fb5\"/></linearGradient></defs><path d=\"M32 5 L55.4 18.5 L55.4 45.5 L32 59 L8.6 45.5 L8.6 18.5 Z\" fill=\"url(#hg)\" stroke=\"url(#hg)\" stroke-width=\"6\" stroke-linejoin=\"round\"/><path d=\"M18.5 19.5 L25.5 15.5 V29 L32 23.6 L38.5 29 V15.5 L45.5 19.5 V49 H38.5 V37.8 L32 32.4 L25.5 37.8 V49 H18.5 Z\" fill=\"#fff\"/></svg>",
	"haven": "<svg viewBox=\"0 0 64 64\"><defs><linearGradient id=\"hg\" x1=\"0\" y1=\"0\" x2=\"1\" y2=\"1\"><stop offset=\"0\" stop-color=\"#3daee9\"/><stop offset=\"1\" stop-color=\"#1d6fb5\"/></linearGradient></defs><path d=\"M32 5 L55.4 18.5 L55.4 45.5 L32 59 L8.6 45.5 L8.6 18.5 Z\" fill=\"url(#hg)\" stroke=\"url(#hg)\" stroke-width=\"6\" stroke-linejoin=\"round\"/><path d=\"M18.5 19.5 L25.5 15.5 V29 L32 23.6 L38.5 29 V15.5 L45.5 19.5 V49 H38.5 V37.8 L32 32.4 L25.5 37.8 V49 H18.5 Z\" fill=\"#fff\"/></svg>",
	"work": "<svg viewBox=\"0 0 48 48\"><rect x=\"5\" y=\"13\" width=\"38\" height=\"28\" rx=\"3\" fill=\"#da8f3b\"/><path d=\"M17 13 v-4 a3 3 0 0 1 3 -3 h8 a3 3 0 0 1 3 3 v4\" fill=\"none\" stroke=\"#8e5a1f\" stroke-width=\"2.6\"/><rect x=\"5\" y=\"22\" width=\"38\" height=\"4\" fill=\"#b8722a\"/><rect x=\"20\" y=\"20\" width=\"8\" height=\"8\" rx=\"1.5\" fill=\"#fcfcfc\"/></svg>",
	"mail": "<svg viewBox=\"0 0 48 48\"><rect x=\"4\" y=\"10\" width=\"40\" height=\"28\" rx=\"3\" fill=\"#3daee9\"/><path d=\"M4.8 12 l19.2 15 19.2 -15\" fill=\"none\" stroke=\"#fff\" stroke-width=\"2.4\" stroke-linejoin=\"round\"/><path d=\"M5 36.5 l14 -11 M43 36.5 l-14 -11\" stroke=\"#1b7fc4\" stroke-width=\"2\"/></svg>",
	"web": "<svg viewBox=\"0 0 48 48\"><circle cx=\"24\" cy=\"24\" r=\"19\" fill=\"#3daee9\"/><path d=\"M14 13 c5 1 6 5 3 7 c-3 2 -1 5 2 5 c4 0 4 5 1 8 c-2 2 -2 5 -1 8 c-7 -2 -13 -9 -13 -17 c0 -4 3 -9 8 -11z M30 9 c-1 3 2 5 5 5 c2 0 4 2 3 4 c-1 3 2 5 5 4 c0 6 -3 12 -8 15 c-1 -4 -4 -5 -6 -7 c-2 -2 0 -5 2 -6 c3 -2 0 -6 -3 -6 c-3 0 -4 -4 -2 -6 z\" fill=\"#27ae60\" opacity=\".85\"/><circle cx=\"24\" cy=\"24\" r=\"19\" fill=\"none\" stroke=\"#1b7fc4\" stroke-width=\"1.5\"/></svg>",
	"wallet": "<svg viewBox=\"0 0 48 48\"><rect x=\"5\" y=\"11\" width=\"38\" height=\"28\" rx=\"7\" fill=\"#5fd39a\"/><rect x=\"28\" y=\"19\" width=\"15\" height=\"12\" rx=\"4\" fill=\"#3fae78\"/><circle cx=\"34\" cy=\"25\" r=\"2.5\" fill=\"#fff\"/><path d=\"M9 11 l22 -5 2 5\" fill=\"#b6ecc8\"/></svg>",
	"cursor": "<svg viewBox=\"0 0 24 24\"><path d=\"M3 2 L3 19 L8 14.5 L11.5 22 L14.5 20.6 L11 13.3 L17.5 13.3 Z\" fill=\"#fff\" stroke=\"#000\" stroke-width=\"1.3\"/></svg>",
	"user": "<svg viewBox=\"0 0 48 48\"><circle cx=\"24\" cy=\"18\" r=\"9\" fill=\"#fff\"/><path d=\"M8 44c2-10 9-14 16-14s14 4 16 14z\" fill=\"#fff\"/></svg>",
	"store": "<svg viewBox=\"0 0 48 48\"><path d=\"M9 16 h30 l-1.6 24 a3 3 0 0 1 -3 2.8 h-20.8 a3 3 0 0 1 -3 -2.8z\" fill=\"#3daee9\"/><path d=\"M9 16 h30 l-0.3 4.5 h-29.4z\" fill=\"#1b7fc4\"/><path d=\"M17 18 v-5 a7 7 0 0 1 14 0 v5\" fill=\"none\" stroke=\"#31363b\" stroke-width=\"2.6\" stroke-linecap=\"round\"/><path d=\"M19 30 l4 4 7 -8\" fill=\"none\" stroke=\"#fff\" stroke-width=\"2.8\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"writer": "<svg viewBox=\"0 0 48 48\"><path d=\"M11 4 h19 l9 9 v29 a2 2 0 0 1 -2 2 h-26 a2 2 0 0 1 -2 -2 v-36 a2 2 0 0 1 2 -2z\" fill=\"#fcfcfc\" stroke=\"#bdc3c7\" stroke-width=\"1.5\"/><path d=\"M30 4 v9 h9\" fill=\"#dfe3e6\"/><rect x=\"9\" y=\"31\" width=\"30\" height=\"11\" fill=\"#2980b9\"/><path d=\"M15 15h11M15 20h18M15 25h18\" stroke=\"#7f8c8d\" stroke-width=\"2\" stroke-linecap=\"round\"/><path d=\"M15 36.5 h18\" stroke=\"#fff\" stroke-width=\"2\" stroke-linecap=\"round\"/></svg>",
	"doc": "<svg viewBox=\"0 0 48 48\"><path d=\"M11 4 h18 l10 10 v26 a4 4 0 0 1 -4 4 h-24 a4 4 0 0 1 -4 -4 v-32 a4 4 0 0 1 4 -4z\" fill=\"#eaf2ff\" stroke=\"#7aa7e8\" stroke-width=\"2\"/><path d=\"M15 20h18M15 26h18M15 32h12\" stroke=\"#7aa7e8\" stroke-width=\"2.5\" stroke-linecap=\"round\"/></svg>",
	"mines": "<svg viewBox=\"0 0 48 48\"><rect x=\"4\" y=\"4\" width=\"40\" height=\"40\" rx=\"4\" fill=\"#cfd8dc\"/><path d=\"M4 24 h40 M24 4 v40\" stroke=\"#b0bec5\" stroke-width=\"1.5\"/><circle cx=\"24\" cy=\"25\" r=\"9\" fill=\"#31363b\"/><path d=\"M24 11v6M24 33v6M10 25h6M32 25h6M14 15l4 4M30 31l4 4M34 15l-4 4M18 31l-4 4\" stroke=\"#31363b\" stroke-width=\"3\" stroke-linecap=\"round\"/><circle cx=\"21\" cy=\"22\" r=\"2.5\" fill=\"#fff\"/></svg>",
	"bell": "<svg viewBox=\"0 0 24 24\"><path d=\"M6 17 v-6 a6 6 0 0 1 12 0 v6 l2 2 h-16z\" fill=\"#8a7fa8\"/><circle cx=\"12\" cy=\"21\" r=\"2\" fill=\"#8a7fa8\"/></svg>",
	"notif": "<svg viewBox=\"0 0 24 24\"><path d=\"M6 17 v-6 a6 6 0 0 1 12 0 v6 l2 2 h-16z\" fill=\"#8a7fa8\"/><circle cx=\"12\" cy=\"21\" r=\"2\" fill=\"#8a7fa8\"/></svg>",
}

## Breeze-style symbolic icons: one colour, drawn in whatever colour the theme needs (#C is replaced)
const SYM := {
	"search": "<svg viewBox=\"0 0 16 16\"><circle cx=\"6.5\" cy=\"6.5\" r=\"4.5\" fill=\"none\" stroke=\"#C\" stroke-width=\"1.3\"/><path d=\"M10 10 L14 14\" stroke=\"#C\" stroke-width=\"1.4\" stroke-linecap=\"round\"/></svg>",
	"sleep": "<svg viewBox=\"0 0 16 16\"><path d=\"M10.5 2.2 A6 6 0 1 0 13.8 10.5 A5 5 0 0 1 10.5 2.2 Z\" fill=\"none\" stroke=\"#C\" stroke-width=\"1.3\" stroke-linejoin=\"round\"/></svg>",
	"restart": "<svg viewBox=\"0 0 16 16\"><path d=\"M13 8 A5 5 0 1 1 11.2 4.2\" fill=\"none\" stroke=\"#C\" stroke-width=\"1.3\" stroke-linecap=\"round\"/><path d=\"M11.8 1.6 V4.8 H8.6\" fill=\"none\" stroke=\"#C\" stroke-width=\"1.3\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"shutdown": "<svg viewBox=\"0 0 16 16\"><path d=\"M8 1.8 V7.5\" stroke=\"#C\" stroke-width=\"1.4\" stroke-linecap=\"round\"/><path d=\"M4.6 3.9 A5.3 5.3 0 1 0 11.4 3.9\" fill=\"none\" stroke=\"#C\" stroke-width=\"1.3\" stroke-linecap=\"round\"/></svg>",
	"bell": "<svg viewBox=\"0 0 16 16\"><path d=\"M4 11.5 V7.5 A4 4 0 0 1 12 7.5 V11.5 L13.2 12.6 H2.8 Z\" fill=\"none\" stroke=\"#C\" stroke-width=\"1.25\" stroke-linejoin=\"round\"/><path d=\"M6.5 14 H9.5\" stroke=\"#C\" stroke-width=\"1.3\" stroke-linecap=\"round\"/></svg>",
	"volume": "<svg viewBox=\"0 0 16 16\"><path d=\"M2 6 H4.6 L8 3 V13 L4.6 10 H2 Z\" fill=\"#C\"/><path d=\"M10.4 5.6 A3.4 3.4 0 0 1 10.4 10.4 M12.2 3.8 A6 6 0 0 1 12.2 12.2\" fill=\"none\" stroke=\"#C\" stroke-width=\"1.2\" stroke-linecap=\"round\"/></svg>",
	"muted": "<svg viewBox=\"0 0 16 16\"><path d=\"M2 6 H4.6 L8 3 V13 L4.6 10 H2 Z\" fill=\"#C\"/><path d=\"M10.5 6 L14 9.5 M14 6 L10.5 9.5\" stroke=\"#C\" stroke-width=\"1.3\" stroke-linecap=\"round\"/></svg>",
	"go": "<svg viewBox=\"0 0 16 16\"><path d=\"M3 8 H12.5 M8.8 4.2 L12.6 8 L8.8 11.8\" fill=\"none\" stroke=\"#C\" stroke-width=\"1.5\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"close": "<svg viewBox=\"0 0 16 16\"><path d=\"M4.5 4.5 L11.5 11.5 M11.5 4.5 L4.5 11.5\" stroke=\"#C\" stroke-width=\"1.3\" stroke-linecap=\"round\"/></svg>",
	"star": "<svg viewBox=\"0 0 16 16\"><path d=\"M8 1.8 L9.9 5.9 L14.2 6.3 L10.9 9.2 L11.9 13.5 L8 11.2 L4.1 13.5 L5.1 9.2 L1.8 6.3 L6.1 5.9 Z\" fill=\"none\" stroke=\"#C\" stroke-width=\"1.2\" stroke-linejoin=\"round\"/></svg>",
	"grid": "<svg viewBox=\"0 0 16 16\"><g fill=\"none\" stroke=\"#C\" stroke-width=\"1.2\"><rect x=\"2\" y=\"2\" width=\"4.5\" height=\"4.5\" rx=\"1\"/><rect x=\"9.5\" y=\"2\" width=\"4.5\" height=\"4.5\" rx=\"1\"/><rect x=\"2\" y=\"9.5\" width=\"4.5\" height=\"4.5\" rx=\"1\"/><rect x=\"9.5\" y=\"9.5\" width=\"4.5\" height=\"4.5\" rx=\"1\"/></g></svg>",
	"places": "<svg viewBox=\"0 0 16 16\"><path d=\"M1.8 4 A1 1 0 0 1 2.8 3 H6.2 L7.6 4.6 H13.2 A1 1 0 0 1 14.2 5.6 V12 A1 1 0 0 1 13.2 13 H2.8 A1 1 0 0 1 1.8 12 Z\" fill=\"none\" stroke=\"#C\" stroke-width=\"1.2\" stroke-linejoin=\"round\"/></svg>",
	"lock": "<svg viewBox=\"0 0 16 16\"><rect x=\"3\" y=\"7\" width=\"10\" height=\"7\" rx=\"1.5\" fill=\"none\" stroke=\"#C\" stroke-width=\"1.2\"/><path d=\"M5.3 7 V5 A2.7 2.7 0 0 1 10.7 5 V7\" fill=\"none\" stroke=\"#C\" stroke-width=\"1.2\"/></svg>",
	"keyboard": "<svg viewBox=\"0 0 16 16\"><rect x=\"1.5\" y=\"4\" width=\"13\" height=\"8\" rx=\"1.5\" fill=\"none\" stroke=\"#C\" stroke-width=\"1.1\"/><path d=\"M4 6.5 h1 M7.5 6.5 h1 M11 6.5 h1 M5 9.5 h6\" stroke=\"#C\" stroke-width=\"1.1\" stroke-linecap=\"round\"/></svg>",
	"menu": "<svg viewBox=\"0 0 16 16\"><circle cx=\"8\" cy=\"3.5\" r=\"1.2\" fill=\"#C\"/><circle cx=\"8\" cy=\"8\" r=\"1.2\" fill=\"#C\"/><circle cx=\"8\" cy=\"12.5\" r=\"1.2\" fill=\"#C\"/></svg>",
}

static var _cache := {}

static func tex(name: String, px := 48) -> Texture2D:
	if name == "folder": name = "files"
	if not SVG.has(name): name = "app"
	var key := "%s@%d" % [name, px]
	if _cache.has(key): return _cache[key]
	var t := _render(SVG[name], px)
	_cache[key] = t
	return t

## a symbolic icon in a colour (the tray, the start menu, the login screen)
static func sym(name: String, px := 16, col := Color.WHITE) -> Texture2D:
	var key := "sym:%s@%d#%s" % [name, px, col.to_html()]
	if _cache.has(key): return _cache[key]
	var svg: String = SYM.get(name, SYM.menu)
	svg = svg.replace("#C", "#" + col.to_html(false))   # opaque: fade it with modulate
	var t := _render(svg, px)
	_cache[key] = t
	return t

static func _render(svg: String, px: int) -> ImageTexture:
	var vb := 24.0
	var at := svg.find("viewBox=\"")
	if at >= 0:
		var parts := svg.substr(at + 9, 40).get_slice("\"", 0).split(" ", false)
		if parts.size() == 4: vb = float(parts[2])
	var img := Image.new()
	img.load_svg_from_string(svg, px / vb)
	return ImageTexture.create_from_image(img)
