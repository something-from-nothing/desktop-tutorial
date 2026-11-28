extends Node
## Sounds made in code (no recordings to licence): whistle, kick, net,
## crowd murmur and a goal cheer. Mute and volume come from saved settings.

const RATE := 22050

var _players: Array[AudioStreamPlayer] = []
var _crowd: AudioStreamPlayer
var _cache := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_crowd = AudioStreamPlayer.new()
	add_child(_crowd)
	_cache.whistle = _make(_whistle, 0.55)
	_cache.kick = _make(_kick, 0.18)
	_cache.net = _make(_net, 0.5)
	_cache.cheer = _make(_cheer, 2.6)
	_cache.beep = _make(_beep, 0.12)
	_cache.buzz = _make(_buzz, 0.25)
	_cache.crowd = _make(_crowd_loop, 4.0, true)
	Game.settings_changed.connect(_apply)
	_apply()


func _apply() -> void:
	var db := linear_to_db(clamp(float(Game.data.get("volume", 0.8)), 0.001, 1.0))
	AudioServer.set_bus_mute(0, bool(Game.data.get("muted", false)))
	AudioServer.set_bus_volume_db(0, db)


func play(name: String, pitch: float = 1.0, vol_db: float = 0.0) -> void:
	if not _cache.has(name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _cache[name]
			p.pitch_scale = pitch
			p.volume_db = vol_db
			p.play()
			return


func crowd(on: bool) -> void:
	if on and not _crowd.playing:
		_crowd.stream = _cache.crowd
		_crowd.volume_db = -14.0
		_crowd.play()
	elif not on:
		_crowd.stop()


func _make(gen: Callable, seconds: float, loop: bool = false) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var state := {"lp": 0.0, "rng": rng}
	for i in n:
		var t := float(i) / RATE
		var s: float = clamp(gen.call(t, seconds, state), -1.0, 1.0)
		bytes.encode_s16(i * 2, int(s * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w


func _whistle(t: float, len: float, _s: Dictionary) -> float:
	var env: float = min(1.0, t * 30.0) * min(1.0, (len - t) * 12.0)
	var f := 2600.0 + 90.0 * sin(TAU * 38.0 * t)
	return 0.45 * env * sin(TAU * f * t)


func _kick(t: float, _len: float, s: Dictionary) -> float:
	var rng: RandomNumberGenerator = s.rng
	var env := exp(-t * 35.0)
	return env * (0.7 * sin(TAU * 110.0 * t) + 0.3 * rng.randf_range(-1, 1))


func _net(t: float, _len: float, s: Dictionary) -> float:
	var rng: RandomNumberGenerator = s.rng
	s.lp = s.lp * 0.8 + rng.randf_range(-1, 1) * 0.2
	return exp(-t * 7.0) * s.lp * 1.6


func _cheer(t: float, len: float, s: Dictionary) -> float:
	var rng: RandomNumberGenerator = s.rng
	s.lp = s.lp * 0.93 + rng.randf_range(-1, 1) * 0.07
	var env: float = min(1.0, t * 2.5) * min(1.0, (len - t) * 1.2)
	return env * s.lp * 5.0


func _crowd_loop(t: float, len: float, s: Dictionary) -> float:
	var rng: RandomNumberGenerator = s.rng
	s.lp = s.lp * 0.96 + rng.randf_range(-1, 1) * 0.04
	var edge: float = min(1.0, min(t, len - t) * 4.0)
	return s.lp * 3.0 * (0.8 + 0.2 * sin(TAU * 0.3 * t)) * (0.6 + 0.4 * edge)


func _beep(t: float, len: float, _s: Dictionary) -> float:
	return 0.35 * sin(TAU * 880.0 * t) * min(1.0, (len - t) * 40.0)


func _buzz(t: float, len: float, _s: Dictionary) -> float:
	return 0.3 * sign(sin(TAU * 140.0 * t)) * min(1.0, (len - t) * 20.0)
