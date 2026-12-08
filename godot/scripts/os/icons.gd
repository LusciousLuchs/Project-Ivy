class_name Icons
## Haven OS's icons, drawn from SVG at whatever size they're needed.

const SVG := {
	"ivy": "<svg viewBox=\"0 0 48 48\"><defs><linearGradient id=\"gi\" x1=\"0\" y1=\"0\" x2=\"0\" y2=\"1\"><stop offset=\"0\" stop-color=\"#ff9fc4\"/><stop offset=\"1\" stop-color=\"#e2558f\"/></linearGradient></defs><rect x=\"4\" y=\"4\" width=\"40\" height=\"40\" rx=\"12\" fill=\"url(#gi)\"/><path d=\"M24 36 C10 27 12 15 19 15 C22 15 24 18 24 18 C24 18 26 15 29 15 C36 15 38 27 24 36Z\" fill=\"#fff\"/><path d=\"M30 10 c3 -4 8 -4 9 -1 c-3 2 -7 3 -9 1z\" fill=\"#5fd39a\"/></svg>",
	"files": "<svg viewBox=\"0 0 48 48\"><path d=\"M5 12 h14 l4 4 h20 v22 a4 4 0 0 1 -4 4 h-30 a4 4 0 0 1 -4 -4z\" fill=\"#f7c35f\"/><path d=\"M5 18 h38 v20 a4 4 0 0 1 -4 4 h-30 a4 4 0 0 1 -4 -4z\" fill=\"#ffd77f\"/></svg>",
	"notes": "<svg viewBox=\"0 0 48 48\"><rect x=\"9\" y=\"5\" width=\"30\" height=\"38\" rx=\"5\" fill=\"#fff6a8\" stroke=\"#e3cf5a\" stroke-width=\"2\"/><path d=\"M15 16h18M15 23h18M15 30h12\" stroke=\"#c4a93b\" stroke-width=\"2.5\" stroke-linecap=\"round\"/></svg>",
	"chirp": "<svg viewBox=\"0 0 48 48\"><rect x=\"4\" y=\"4\" width=\"40\" height=\"40\" rx=\"12\" fill=\"#6cc4ff\"/><path d=\"M13 15 h22 a4 4 0 0 1 4 4 v9 a4 4 0 0 1 -4 4 h-12 l-7 6 v-6 h-3 a4 4 0 0 1 -4 -4 v-9 a4 4 0 0 1 4 -4z\" fill=\"#fff\"/></svg>",
	"term": "<svg viewBox=\"0 0 48 48\"><rect x=\"4\" y=\"7\" width=\"40\" height=\"34\" rx=\"7\" fill=\"#2a2438\"/><path d=\"M12 18 l7 6 -7 6\" fill=\"none\" stroke=\"#9cf5c0\" stroke-width=\"3\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/><path d=\"M23 31 h12\" stroke=\"#9cf5c0\" stroke-width=\"3\" stroke-linecap=\"round\"/></svg>",
	"task": "<svg viewBox=\"0 0 48 48\"><rect x=\"4\" y=\"6\" width=\"40\" height=\"36\" rx=\"8\" fill=\"#b6a4f2\"/><path d=\"M10 30 l7 -8 6 5 8 -11 7 6\" fill=\"none\" stroke=\"#fff\" stroke-width=\"3\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>",
	"settings": "<svg viewBox=\"0 0 48 48\"><circle cx=\"24\" cy=\"24\" r=\"17\" fill=\"#9fb3c8\"/><circle cx=\"24\" cy=\"24\" r=\"7\" fill=\"#fff\"/><g stroke=\"#9fb3c8\" stroke-width=\"7\" stroke-linecap=\"round\"><path d=\"M24 3v6M24 39v6M3 24h6M39 24h6M9 9l4 4M35 35l4 4M39 9l-4 4M13 35l-4 4\"/></g></svg>",
	"bin": "<svg viewBox=\"0 0 48 48\"><path d=\"M11 14 h26 l-2 26 a3 3 0 0 1 -3 3 h-16 a3 3 0 0 1 -3 -3z\" fill=\"#cfe3f2\" stroke=\"#8fb3cf\" stroke-width=\"2\"/><rect x=\"8\" y=\"9\" width=\"32\" height=\"5\" rx=\"2\" fill=\"#8fb3cf\"/><path d=\"M19 20v17M24 20v17M29 20v17\" stroke=\"#8fb3cf\" stroke-width=\"2\"/></svg>",
	"file": "<svg viewBox=\"0 0 48 48\"><path d=\"M11 4 h18 l10 10 v28 a2 2 0 0 1 -2 2 h-26 a2 2 0 0 1 -2 -2 v-36 a2 2 0 0 1 2 -2z\" fill=\"#fff\" stroke=\"#b7c3d6\" stroke-width=\"2\"/><path d=\"M29 4 v10 h10\" fill=\"#e6ecf5\" stroke=\"#b7c3d6\" stroke-width=\"2\"/></svg>",
	"pic": "<svg viewBox=\"0 0 48 48\"><rect x=\"5\" y=\"8\" width=\"38\" height=\"32\" rx=\"5\" fill=\"#bfe6ff\" stroke=\"#7fb8de\" stroke-width=\"2\"/><circle cx=\"33\" cy=\"17\" r=\"4\" fill=\"#ffd66b\"/><path d=\"M7 36 l11 -12 8 8 5 -5 10 9\" fill=\"#69c38f\"/></svg>",
	"music": "<svg viewBox=\"0 0 48 48\"><rect x=\"5\" y=\"5\" width=\"38\" height=\"38\" rx=\"9\" fill=\"#ffb8d6\"/><path d=\"M20 32 V14 l13 -3 v18\" fill=\"none\" stroke=\"#fff\" stroke-width=\"3\"/><circle cx=\"17\" cy=\"32\" r=\"4\" fill=\"#fff\"/><circle cx=\"30\" cy=\"29\" r=\"4\" fill=\"#fff\"/></svg>",
	"app": "<svg viewBox=\"0 0 48 48\"><rect x=\"6\" y=\"6\" width=\"36\" height=\"36\" rx=\"8\" fill=\"#ffd1e3\"/><path d=\"M24 34 C14 27 15 18 20 18 C22 18 24 20 24 20 C24 20 26 18 28 18 C33 18 34 27 24 34Z\" fill=\"#e2558f\"/></svg>",
	"sys": "<svg viewBox=\"0 0 48 48\"><rect x=\"8\" y=\"6\" width=\"32\" height=\"36\" rx=\"5\" fill=\"#d9d9e8\"/><path d=\"M14 16h20M14 22h20M14 28h20M14 34h10\" stroke=\"#9b9bb4\" stroke-width=\"2.5\"/></svg>",
	"power": "<svg viewBox=\"0 0 24 24\"><path d=\"M12 3v8\" stroke=\"#ffffff\" stroke-width=\"2.4\" stroke-linecap=\"round\"/><path d=\"M6.3 7a8 8 0 1 0 11.4 0\" fill=\"none\" stroke=\"#ffffff\" stroke-width=\"2.4\" stroke-linecap=\"round\"/></svg>",
	"start": "<svg viewBox=\"0 0 24 24\"><path d=\"M12 20 C3 14 4 6 8.5 6 C10.5 6 12 8 12 8 C12 8 13.5 6 15.5 6 C20 6 21 14 12 20Z\" fill=\"#ffffff\"/></svg>",
	"work": "<svg viewBox=\"0 0 48 48\"><rect x=\"5\" y=\"13\" width=\"38\" height=\"28\" rx=\"6\" fill=\"#7fb2e8\"/><path d=\"M17 13 v-4 a3 3 0 0 1 3 -3 h8 a3 3 0 0 1 3 3 v4\" fill=\"none\" stroke=\"#4f86c6\" stroke-width=\"3\"/><rect x=\"5\" y=\"22\" width=\"38\" height=\"5\" fill=\"#4f86c6\"/><rect x=\"20\" y=\"20\" width=\"8\" height=\"9\" rx=\"2\" fill=\"#ffd66b\"/></svg>",
	"mail": "<svg viewBox=\"0 0 48 48\"><rect x=\"4\" y=\"9\" width=\"40\" height=\"30\" rx=\"7\" fill=\"#ffffff\" stroke=\"#b7c3d6\" stroke-width=\"2\"/><path d=\"M7 13 l17 13 17 -13\" fill=\"none\" stroke=\"#ff7fb0\" stroke-width=\"3\" stroke-linejoin=\"round\"/></svg>",
	"web": "<svg viewBox=\"0 0 48 48\"><circle cx=\"24\" cy=\"24\" r=\"19\" fill=\"#8fd3c4\"/><path d=\"M5 24h38M24 5c-7 6 -7 32 0 38M24 5c7 6 7 32 0 38\" fill=\"none\" stroke=\"#fff\" stroke-width=\"2.5\"/><path d=\"M9 14h30M9 34h30\" stroke=\"#fff\" stroke-width=\"2\"/></svg>",
	"wallet": "<svg viewBox=\"0 0 48 48\"><rect x=\"5\" y=\"11\" width=\"38\" height=\"28\" rx=\"7\" fill=\"#5fd39a\"/><rect x=\"28\" y=\"19\" width=\"15\" height=\"12\" rx=\"4\" fill=\"#3fae78\"/><circle cx=\"34\" cy=\"25\" r=\"2.5\" fill=\"#fff\"/><path d=\"M9 11 l22 -5 2 5\" fill=\"#b6ecc8\"/></svg>",
	"cursor": "<svg viewBox=\"0 0 24 24\"><path d=\"M3 2 L3 19 L8 14.5 L11.5 22 L14.5 20.6 L11 13.3 L17.5 13.3 Z\" fill=\"#fff\" stroke=\"#000\" stroke-width=\"1.3\"/></svg>",
	"user": "<svg viewBox=\"0 0 48 48\"><circle cx=\"24\" cy=\"18\" r=\"9\" fill=\"#fff\"/><path d=\"M8 44c2-10 9-14 16-14s14 4 16 14z\" fill=\"#fff\"/></svg>",
	"store": "<svg viewBox=\"0 0 48 48\"><path d=\"M9 16 h30 l-2 24 a3 3 0 0 1 -3 3 h-20 a3 3 0 0 1 -3 -3z\" fill=\"#7ad6a8\"/><path d=\"M17 18 v-5 a7 7 0 0 1 14 0 v5\" fill=\"none\" stroke=\"#3f9e73\" stroke-width=\"3\" stroke-linecap=\"round\"/><circle cx=\"24\" cy=\"30\" r=\"5\" fill=\"#fff\"/></svg>",
	"writer": "<svg viewBox=\"0 0 48 48\"><rect x=\"8\" y=\"4\" width=\"32\" height=\"40\" rx=\"5\" fill=\"#fff\" stroke=\"#7aa7e8\" stroke-width=\"2\"/><rect x=\"8\" y=\"4\" width=\"32\" height=\"9\" rx=\"5\" fill=\"#7aa7e8\"/><path d=\"M14 20h20M14 26h20M14 32h13\" stroke=\"#9db4d6\" stroke-width=\"2.5\" stroke-linecap=\"round\"/></svg>",
	"doc": "<svg viewBox=\"0 0 48 48\"><path d=\"M11 4 h18 l10 10 v26 a4 4 0 0 1 -4 4 h-24 a4 4 0 0 1 -4 -4 v-32 a4 4 0 0 1 4 -4z\" fill=\"#eaf2ff\" stroke=\"#7aa7e8\" stroke-width=\"2\"/><path d=\"M15 20h18M15 26h18M15 32h12\" stroke=\"#7aa7e8\" stroke-width=\"2.5\" stroke-linecap=\"round\"/></svg>",
	"mines": "<svg viewBox=\"0 0 48 48\"><rect x=\"4\" y=\"4\" width=\"40\" height=\"40\" rx=\"9\" fill=\"#cfd8e6\"/><circle cx=\"24\" cy=\"25\" r=\"9\" fill=\"#3a3150\"/><path d=\"M24 11v6M24 33v6M10 25h6M32 25h6M14 15l4 4M30 31l4 4M34 15l-4 4M18 31l-4 4\" stroke=\"#3a3150\" stroke-width=\"3\" stroke-linecap=\"round\"/><circle cx=\"21\" cy=\"22\" r=\"2.5\" fill=\"#fff\"/></svg>",
	"bell": "<svg viewBox=\"0 0 24 24\"><path d=\"M6 17 v-6 a6 6 0 0 1 12 0 v6 l2 2 h-16z\" fill=\"#8a7fa8\"/><circle cx=\"12\" cy=\"21\" r=\"2\" fill=\"#8a7fa8\"/></svg>",
	"notif": "<svg viewBox=\"0 0 24 24\"><path d=\"M6 17 v-6 a6 6 0 0 1 12 0 v6 l2 2 h-16z\" fill=\"#8a7fa8\"/><circle cx=\"12\" cy=\"21\" r=\"2\" fill=\"#8a7fa8\"/></svg>",
}

static var _cache := {}

static func tex(name: String, px := 48) -> Texture2D:
	if name == "folder": name = "files"
	if not SVG.has(name): name = "app"
	var key := "%s@%d" % [name, px]
	if _cache.has(key): return _cache[key]
	var svg: String = SVG[name]
	var vb := 48.0 if svg.contains("0 0 48 48") else 24.0
	var img := Image.new()
	img.load_svg_from_string(svg, px / vb)
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t
