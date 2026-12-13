class_name Updater extends Node
## The Windows build keeps itself up to date: each start asks GitHub for the newest build, and if there is one,
## downloads it next to the game (Ivy.pck.new, and Ivy.exe.new when the engine changed), quits, and a small hidden
## PowerShell helper swaps the files in once the game has closed and starts it again.
## Builds made by the release workflow carry res://data/build.json; any other build (the editor, a local export) never updates.
## Test env: IVY_UPDATE_FORCE=1 (any system), IVY_UPDATE_API (another releases URL), IVY_UPDATE_DIR (another folder),
## IVY_UPDATE_BUILD (pretend to be this build), IVY_NO_UPDATE=1 (never).

const API := "https://api.github.com/repos/LusciousLuchs/Project-Ivy/releases/latest"
const TRIED := "user://update_tried.json"
const UNINST_KEY := "HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\Ivy"

var state := "idle"      # idle, checking, none, found, failed, downloading, ready
var found_build := 0
var progress := 0.0      # 0..1 while downloading
var _assets := {}        # name -> {url, size}
var _remote := {}        # the release's build.json
var _http: HTTPRequest

static func mine() -> Dictionary:
	var t := FileAccess.get_file_as_string("res://data/build.json")
	var d = JSON.parse_string(t) if t != "" else null
	var out: Dictionary = d if d is Dictionary else {}
	if OS.get_environment("IVY_UPDATE_BUILD") != "": out.build = int(OS.get_environment("IVY_UPDATE_BUILD"))
	return out

static func folder() -> String:
	var d := OS.get_environment("IVY_UPDATE_DIR")
	return d if d != "" else OS.get_executable_path().get_base_dir()

static func exe_name() -> String:
	return "Ivy.exe" if OS.get_environment("IVY_UPDATE_DIR") != "" else OS.get_executable_path().get_file()

static func pck_name() -> String:
	return exe_name().get_basename() + ".pck"

static func wanted() -> bool:
	if OS.get_environment("IVY_NO_UPDATE") != "" or OS.get_environment("IVY_TEST") != "": return false
	if OS.get_environment("IVY_UPDATE_FORCE") != "1":
		if OS.get_name() != "Windows" or OS.has_feature("editor"): return false
	if int(mine().get("build", 0)) <= 0: return false
	var probe := folder().path_join(".ivy-write-test")
	var f := FileAccess.open(probe, FileAccess.WRITE)   # installed somewhere we can't write (Program Files): leave it
	if f == null: return false
	f.close()
	DirAccess.remove_absolute(probe)
	return true

func check() -> void:
	if not wanted():
		state = "none"
		return
	state = "checking"
	for n in [exe_name() + ".new", pck_name() + ".new"]:   # left by an update that didn't finish
		if FileAccess.file_exists(folder().path_join(n)): DirAccess.remove_absolute(folder().path_join(n))
	var api := OS.get_environment("IVY_UPDATE_API")
	var rel = await _json(api if api != "" else API)
	if not rel is Dictionary:
		state = "failed"
		return
	found_build = int(str(rel.get("tag_name", "")).trim_prefix("build-"))
	for a in rel.get("assets", []):
		_assets[str(a.get("name", ""))] = {"url": str(a.get("browser_download_url", "")), "size": int(a.get("size", 0))}
	if found_build <= int(mine().get("build", 0)) or not _assets.has("Ivy.pck") or not _assets.has("build.json"):
		state = "none"
		return
	# this build was installed a few minutes ago and we're still on the old one: the files couldn't be swapped
	# (another copy of the game running, antivirus holding them). Don't go round again: play this one.
	var tried = JSON.parse_string(FileAccess.get_file_as_string(TRIED)) if FileAccess.file_exists(TRIED) else null
	if tried is Dictionary and int(tried.get("build", 0)) == found_build and U.now() - int(tried.get("at", 0)) < 15 * U.MIN:
		state = "none"
		return
	var b = await _json(_assets["build.json"].url)
	if not b is Dictionary:
		state = "failed"
		return
	_remote = b
	state = "found"

## Waits until the check has an answer, at most `sec` seconds.
func settled(sec: float) -> void:
	var until := Time.get_ticks_msec() + int(sec * 1000)
	while state == "checking" and Time.get_ticks_msec() < until:
		await get_tree().process_frame

func engine_changed() -> bool:
	return str(_remote.get("engine", "")) != str(mine().get("engine", "")) and _assets.has("Ivy.exe")

## Downloads the new files next to the game. True when they're all there.
func download() -> bool:
	state = "downloading"
	var want := [["Ivy.pck", pck_name() + ".new"]]
	if engine_changed(): want.push_front(["Ivy.exe", exe_name() + ".new"])
	var total := 0
	for w in want: total += int(_assets[w[0]].size)
	var done := 0
	for w in want:
		var a: Dictionary = _assets[w[0]]
		var path := folder().path_join(w[1])
		if not await _file(a.url, path, done, max(total, 1)) or (a.size > 0 and _size(path) != a.size):
			for w2 in want: DirAccess.remove_absolute(folder().path_join(w2[1]))
			state = "failed"
			return false
		done += int(a.size)
	progress = 1.0
	state = "ready"
	var f := FileAccess.open(TRIED, FileAccess.WRITE)
	if f != null: f.store_string(JSON.stringify({"build": found_build, "at": U.now()}))
	return true

## Starts the helper that swaps the files in once the game has quit, then quits.
func apply() -> void:
	var dir := folder()
	if OS.get_name() != "Windows":   # tests on other systems: swap them here and stop
		for n in [exe_name(), pck_name()]:
			if FileAccess.file_exists(dir.path_join(n + ".new")): DirAccess.rename_absolute(dir.path_join(n + ".new"), dir.path_join(n))
		print("UPDATE applied build %d in %s" % [found_build, dir])
		get_tree().quit()
		return
	var q := func(s: String) -> String: return "'" + s.replace("'", "''") + "'"
	var ps := "$ErrorActionPreference='SilentlyContinue'\n"
	ps += "Wait-Process -Id %d -Timeout 60\n" % OS.get_process_id()
	ps += "$d=%s\n" % q.call(dir.replace("/", "\\"))
	ps += "foreach($f in @(%s,%s)){\n" % [q.call(exe_name()), q.call(pck_name())]
	ps += " $n=Join-Path $d ($f+'.new')\n"
	ps += " if(Test-Path -LiteralPath $n){ for($i=0;$i -lt 120;$i++){ try{ Move-Item -LiteralPath $n -Destination (Join-Path $d $f) -Force -ErrorAction Stop; break }catch{ Start-Sleep -Milliseconds 500 } } }\n"
	ps += "}\n"
	ps += "if(Test-Path %s){ Set-ItemProperty -Path %s -Name DisplayVersion -Value %s }\n" % [q.call(UNINST_KEY), q.call(UNINST_KEY), q.call("0.2.%d" % found_build)]
	ps += "Start-Process -FilePath (Join-Path $d %s) -WorkingDirectory $d\n" % q.call(exe_name())
	var enc := Marshalls.raw_to_base64(ps.to_utf16_buffer())
	OS.create_process("powershell.exe", ["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden", "-EncodedCommand", enc])
	get_tree().quit()

# ---------------------------------------------------------------- HTTP
func _client() -> HTTPRequest:
	if _http == null:
		_http = HTTPRequest.new()
		_http.timeout = 8.0
		_http.max_redirects = 8
		add_child(_http)
	return _http

func _json(url: String) -> Variant:
	var h := _client()
	h.download_file = ""
	h.timeout = 8.0
	if h.request(url, ["User-Agent: Ivy-updater", "Accept: application/vnd.github+json"]) != OK: return null
	var res: Array = await h.request_completed
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200: return null
	return JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())

func _file(url: String, path: String, before: int, total: int) -> bool:
	var h := _client()
	h.download_file = path
	h.timeout = 600.0
	if h.request(url, ["User-Agent: Ivy-updater"]) != OK: return false
	var res := []
	h.request_completed.connect(func(a, b, c, d): res.assign([a, b]), CONNECT_ONE_SHOT)
	while res.is_empty():
		progress = clampf(float(before + max(h.get_downloaded_bytes(), 0)) / total, 0.0, 1.0)
		await get_tree().process_frame
	return res[0] == HTTPRequest.RESULT_SUCCESS and res[1] == 200

func _size(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f != null else -1
