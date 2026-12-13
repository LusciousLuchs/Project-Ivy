extends Node
## Every sound is synthesised: little tones, her typing voice, glitches, a low drone.

const RATE := 22050.0
var on := true
var dark := 0
var _pb: AudioStreamGeneratorPlayback
var _voices: Array = []   ## {kind, f0, f1, dur, vol, t, delay, ph, hold, v}
var _drone := 0.0
var _ch := "fx"   # which volume a new sound follows (Prefs: voice, fx, eerie)
var _drone_want := 0.0
var _drone_ph := [0.0, 0.0, 0.0]
const DRONE_F := [55.0, 55.7, 82.4]

func _ready() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.15
	var p := AudioStreamPlayer.new()
	p.stream = gen
	add_child(p)
	p.play()
	_pb = p.get_stream_playback()

func _process(_d: float) -> void:
	if _pb == null: return
	var n := _pb.get_frames_available()
	if n <= 0: return
	if _voices.is_empty() and _drone < 0.0005 and _drone_want == 0.0:
		var z := PackedVector2Array()
		z.resize(n)
		_pb.push_buffer(z)
		return
	var buf := PackedVector2Array()
	buf.resize(n)
	var dt := 1.0 / RATE
	var gains := {"voice": Prefs.gain("voice"), "fx": Prefs.gain("fx"), "eerie": Prefs.gain("eerie")}
	var ge: float = gains.eerie
	for i in n:
		var v := 0.0
		for o in _voices:
			if o.delay > 0.0:
				o.delay -= dt
				continue
			var u: float = o.t / o.dur
			if u >= 1.0: continue
			var g: float = o.vol * pow(0.0001 / o.vol, u)
			if o.kind == "noise":
				o.hold -= 1
				if o.hold <= 0:
					o.v = randf() * 2.0 - 1.0
					o.hold = randi_range(20, 400) / 2
				v += o.v * o.vol * (1.0 - u) * gains[o.ch]
			else:
				var f: float = o.f0 if o.f1 == o.f0 else o.f0 * pow(o.f1 / o.f0, u)
				o.ph = fmod(o.ph + f * dt, 1.0)
				var ph: float = o.ph
				g *= gains[o.ch]
				match o.kind:
					"sine": v += sin(ph * TAU) * g
					"square": v += (1.0 if ph < 0.5 else -1.0) * g
					"triangle": v += (4.0 * abs(ph - 0.5) - 1.0) * g
					"sawtooth": v += (2.0 * ph - 1.0) * g
			o.t += dt
		if _drone > 0.0005 or _drone_want > 0.0:
			_drone += (_drone_want - _drone) * dt / 2.0
			for k in 3:
				_drone_ph[k] = fmod(_drone_ph[k] + DRONE_F[k] * dt, 1.0)
				v += sin(_drone_ph[k] * TAU) * _drone * ge
		buf[i] = Vector2(v, v) * 0.8
	_pb.push_buffer(buf)
	_voices = _voices.filter(func(o): return o.delay > 0.0 or o.t < o.dur)

func tone(freq: float, dur: float, kind := "square", vol := 0.04, slide := 0.0, delay := 0.0) -> void:
	if not on or _voices.size() > 24: return
	_voices.append({"kind": kind, "f0": freq, "f1": max(30.0, freq + slide) if slide != 0.0 else freq, "dur": dur, "vol": vol, "t": 0.0, "delay": delay, "ph": 0.0, "hold": 0, "v": 0.0, "ch": _ch})

func blip(ch: String) -> void:
	if ch == "" or not ch.to_lower().unicode_at(0) in range(48, 123): return
	var base := 610.0 - dark * 95.0 + (ch.to_lower().unicode_at(0) % 7) * 18.0
	_ch = "voice"
	tone(base * randf_range(0.96, 1.04), 0.045, "sawtooth" if dark >= 3 else "triangle", 0.05, -randf_range(50, 200) if dark >= 3 else 0.0)
	_ch = "fx"

func click() -> void: tone(900, 0.03, "square", 0.025)
func pop() -> void: tone(520, 0.08, "sine", 0.06, 340)
func chime() -> void:
	tone(880, 0.18, "sine", 0.05)
	tone(1320, 0.25, "sine", 0.04, 0.0, 0.11)
func coin() -> void:
	tone(988, 0.08, "square", 0.03)
	tone(1319, 0.2, "square", 0.03, 0.0, 0.08)
func wrong() -> void: tone(220, 0.18, "square", 0.035, -60)
func error() -> void:
	tone(180, 0.22, "square", 0.05)
	tone(140, 0.3, "square", 0.05, 0.0, 0.16)
func key() -> void: tone(randf_range(1800, 2400), 0.012, "square", 0.012)
func glitch(len := 0.35) -> void:
	if not on: return
	_voices.append({"kind": "noise", "f0": 0.0, "f1": 0.0, "dur": len, "vol": 0.09, "t": 0.0, "delay": 0.0, "ph": 0.0, "hold": 0, "v": 0.0, "ch": "eerie"})
func heartbeat() -> void:
	_ch = "eerie"
	tone(60, 0.18, "sine", 0.25, -20)
	tone(55, 0.2, "sine", 0.2, -20, 0.23)
	_ch = "fx"
func set_drone(level: int) -> void:
	_drone_want = (0.05 if level >= 4 else 0.03) if on and level >= 3 else 0.0
