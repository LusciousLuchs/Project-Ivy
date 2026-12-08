class_name Scenes
## The pictures in ~/Pictures: drawn, not photos.

const IVY_FACE := "<g transform=\"translate(150 70) scale(.5)\"><circle cx=\"0\" cy=\"0\" r=\"46\" fill=\"#ffe9df\"/><path d=\"M -50 -6 C -52 -60 52 -60 50 -6 L 40 -20 L 30 0 L 16 -26 L 0 2 L -16 -26 L -30 0 L -40 -20 Z\" fill=\"#556a3d\"/><ellipse cx=\"-17\" cy=\"8\" rx=\"9\" ry=\"12\" fill=\"#4f6d99\"/><ellipse cx=\"17\" cy=\"8\" rx=\"9\" ry=\"12\" fill=\"#4f6d99\"/><circle cx=\"-17\" cy=\"10\" r=\"2\" fill=\"#000\"/><circle cx=\"17\" cy=\"10\" r=\"2\" fill=\"#000\"/><path d=\"M -16 28 Q 0 42 16 28\" stroke=\"#3b2330\" stroke-width=\"3\" fill=\"none\"/></g>"

static var _cache := {}

static func scribble(x: float, y: float) -> String:
	return "<path d=\"M %d %d l 40 10 l -38 8 l 42 10 l -40 6 l 36 12 l -38 4\" stroke=\"#d61f3d\" stroke-width=\"5\" fill=\"none\" stroke-linejoin=\"round\"/>" % [x - 22, y - 30]

static func person(x: float, y: float, c: String) -> String:
	return "<circle cx=\"%d\" cy=\"%d\" r=\"11\" fill=\"#2b2330\"/><path d=\"M %d %d Q %d %d %d %d Z\" fill=\"%s\"/>" % [x, y - 34, x - 15, y + 10, x, y - 40, x + 15, y + 10, c]

static func svg(kind: String, defaced: bool) -> String:
	var candles := ""
	for x in [100, 125, 150, 175, 200]: candles += "<rect x=\"%d\" y=\"76\" width=\"6\" height=\"24\" fill=\"#8fd3ff\"/><ellipse cx=\"%d\" cy=\"72\" rx=\"4\" ry=\"7\" fill=\"#ffb84d\"/>" % [x - 3, x]
	var beams := ""
	for x in [40, 110, 190, 260]: beams += "<path d=\"M %d 0 L %d 200 L %d 200 Z\" fill=\"#ffe17a\" opacity=\".2\"/>" % [x, x - 30, x + 30]
	var S := {
		"lake": "<rect width=\"300\" height=\"200\" fill=\"#bfe3ff\"/><circle cx=\"240\" cy=\"50\" r=\"22\" fill=\"#ffe27a\"/><path d=\"M 0 110 L 70 70 L 140 110 L 210 60 L 300 110 Z\" fill=\"#7bb69b\"/><rect y=\"110\" width=\"300\" height=\"90\" fill=\"#5aa3d6\"/><path d=\"M 20 140 h 50 M 120 160 h 70 M 210 135 h 40\" stroke=\"#bfe6ff\" stroke-width=\"3\"/>" + person(120, 120, "#ff9fc4") + (scribble(170, 116) if defaced else person(170, 120, "#f6c25d")),
		"cake": "<rect width=\"300\" height=\"200\" fill=\"#fff0e6\"/><rect x=\"80\" y=\"100\" width=\"140\" height=\"70\" rx=\"10\" fill=\"#ffb8d0\"/><rect x=\"80\" y=\"100\" width=\"140\" height=\"22\" rx=\"10\" fill=\"#fff\"/>" + candles + (scribble(150, 150) if defaced else ""),
		"cat": "<rect width=\"300\" height=\"200\" fill=\"#e9e1f7\"/><ellipse cx=\"150\" cy=\"140\" rx=\"60\" ry=\"45\" fill=\"#4a4048\"/><circle cx=\"150\" cy=\"88\" r=\"36\" fill=\"#4a4048\"/><path d=\"M 120 66 l 8 -26 l 14 22 M 180 66 l -8 -26 l -14 22\" fill=\"#4a4048\"/><ellipse cx=\"137\" cy=\"88\" rx=\"6\" ry=\"8\" fill=\"#ffd55a\"/><ellipse cx=\"163\" cy=\"88\" rx=\"6\" ry=\"8\" fill=\"#ffd55a\"/><path d=\"M 137 84 v 8 M 163 84 v 8\" stroke=\"#000\" stroke-width=\"3\"/>",
		"sunset": "<rect width=\"300\" height=\"200\" fill=\"#ffb37a\"/><rect y=\"0\" width=\"300\" height=\"70\" fill=\"#ff8f8f\"/><circle cx=\"150\" cy=\"120\" r=\"40\" fill=\"#fff0a0\"/><rect y=\"130\" width=\"300\" height=\"70\" fill=\"#6e4f7a\"/><rect x=\"0\" y=\"0\" width=\"300\" height=\"200\" fill=\"none\" stroke=\"#333\" stroke-width=\"16\"/>",
		"concert": "<rect width=\"300\" height=\"200\" fill=\"#20152e\"/>" + beams + (scribble(150, 120) if defaced else person(150, 140, "#f6c25d")) + person(60, 190, "#555") + person(240, 190, "#555"),
		"ivy": "<rect width=\"300\" height=\"200\" fill=\"#1a0d22\"/>" + IVY_FACE,
	}
	var body: String = S.get(kind, S.ivy)
	if defaced and kind != "ivy" and kind != "cake": body += IVY_FACE
	return "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 300 200\" width=\"300\" height=\"200\">" + body + "</svg>"

static func tex(kind: String, defaced: bool) -> Texture2D:
	var key := "%s:%s" % [kind, defaced]
	if _cache.has(key): return _cache[key]
	var img := Image.new()
	img.load_svg_from_string(svg(kind, defaced), 2.0)
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t
