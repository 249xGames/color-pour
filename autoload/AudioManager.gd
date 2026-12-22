extends Node
## Procedurally generated SFX and a looping music pad (no audio assets).

const SAMPLE_RATE := 22050
const POOL_SIZE := 10

var _players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _click: AudioStreamWAV
var _pop: AudioStreamWAV
var _error_snd: AudioStreamWAV
var _coin: AudioStreamWAV
var _win: AudioStreamWAV
var _fail: AudioStreamWAV
var _pour: AudioStreamWAV
var _music: AudioStreamWAV


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = -14.0
	add_child(_music_player)
	_click = _make_wav(_gen_click(), false)
	_pop = _make_wav(_gen_pop(), false)
	_error_snd = _make_wav(_gen_error(), false)
	_coin = _make_wav(_gen_coin(), false)
	_win = _make_wav(_gen_win(), false)
	_fail = _make_wav(_gen_fail(), false)
	_pour = _make_wav(_gen_pour(), false)
	_music = _make_wav(_gen_music(), true)
	_music_player.stream = _music
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_signal("settings_changed"):
		sm.connect("settings_changed", Callable(self, "_on_settings_changed"))
	call_deferred("_sync_music")


func _on_settings_changed() -> void:
	_sync_music()


func _setting_enabled(key: String) -> bool:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		return bool(sm.call("get_setting", key, true))
	return true


func _sync_music() -> void:
	if _music_player == null:
		return
	if _setting_enabled("music"):
		if not _music_player.playing:
			_music_player.stream = _music
			_music_player.play()
	else:
		_music_player.stop()


func _play(stream: AudioStream, pitch: float = 1.0) -> void:
	if stream == null or not _setting_enabled("sfx"):
		return
	var target: AudioStreamPlayer = null
	for p in _players:
		if not p.playing:
			target = p
			break
	if target == null and not _players.is_empty():
		target = _players[0]
	if target == null:
		return
	target.stream = stream
	target.pitch_scale = pitch
	target.volume_db = -6.0
	target.play()


func play_click() -> void:
	_play(_click, 1.0)


func play_pop() -> void:
	_play(_pop, 1.0)


func play_error() -> void:
	_play(_error_snd, 1.0)


func play_coin() -> void:
	_play(_coin, 1.0)


func play_win() -> void:
	_play(_win, 1.0)


func play_fail() -> void:
	_play(_fail, 1.0)


func play_pour(amount: int, color_id: String) -> void:
	var pitch: float = 0.9 + 0.07 * float(clampi(amount, 1, 4)) + float(absi(color_id.hash() % 8)) * 0.03
	_play(_pour, pitch)


func _make_wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SAMPLE_RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


func _blank(dur: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(SAMPLE_RATE * dur))
	return s


func _gen_click() -> PackedFloat32Array:
	var dur: float = 0.06
	var s: PackedFloat32Array = _blank(dur)
	for i in range(s.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		s[i] = 0.5 * sin(TAU * 880.0 * t) * exp(-t * 40.0)
	return s


func _gen_pop() -> PackedFloat32Array:
	var dur: float = 0.12
	var s: PackedFloat32Array = _blank(dur)
	var phase: float = 0.0
	for i in range(s.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		var f: float = lerpf(300.0, 900.0, t / dur)
		phase += TAU * f / float(SAMPLE_RATE)
		var env: float = pow(1.0 - t / dur, 1.5)
		s[i] = 0.6 * sin(phase) * env
	return s


func _gen_error() -> PackedFloat32Array:
	var dur: float = 0.18
	var s: PackedFloat32Array = _blank(dur)
	for i in range(s.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		var ph: float = fmod(t * 160.0, 1.0)
		var sq: float = 1.0 if ph < 0.5 else -1.0
		var v: float = 0.7 * sin(TAU * 160.0 * t) + 0.3 * sq
		s[i] = 0.35 * v * exp(-t * 12.0)
	return s


func _gen_coin() -> PackedFloat32Array:
	var dur: float = 0.25
	var s: PackedFloat32Array = _blank(dur)
	var phase: float = 0.0
	for i in range(s.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		var f: float = 1320.0 if t < 0.09 else 1760.0
		phase += TAU * f / float(SAMPLE_RATE)
		s[i] = 0.45 * sin(phase) * exp(-t * 8.0)
	return s


func _gen_win() -> PackedFloat32Array:
	var dur: float = 0.7
	var s: PackedFloat32Array = _blank(dur)
	var notes: Array[float] = [523.25, 659.25, 783.99, 1046.5]
	for i in range(s.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		var idx: int = mini(3, int(t / 0.175))
		var lt: float = t - float(idx) * 0.175
		var f: float = notes[idx]
		var v: float = sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)
		s[i] = 0.4 * v * exp(-lt * 6.0)
	return s


func _gen_fail() -> PackedFloat32Array:
	var dur: float = 0.5
	var s: PackedFloat32Array = _blank(dur)
	var phase: float = 0.0
	for i in range(s.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		var f: float = lerpf(392.0, 196.0, t / dur)
		phase += TAU * f / float(SAMPLE_RATE)
		var v: float = sin(phase) + 0.3 * sin(phase * 2.0)
		s[i] = 0.45 * v * (1.0 - t / dur)
	return s


func _gen_pour() -> PackedFloat32Array:
	var dur: float = 0.35
	var s: PackedFloat32Array = _blank(dur)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var smooth: float = 0.0
	var phase: float = 0.0
	for i in range(s.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		smooth += 0.25 * (rng.randf_range(-1.0, 1.0) - smooth)
		var f: float = lerpf(200.0, 500.0, t / dur)
		phase += TAU * f / float(SAMPLE_RATE)
		var env: float = sin(PI * t / dur)
		s[i] = (smooth * 0.7 + sin(phase) * 0.35) * env
	return s


func _gen_music() -> PackedFloat32Array:
	var dur: float = 8.0
	var s: PackedFloat32Array = _blank(dur)
	var chords: Array = [
		[261.63, 329.63, 392.0],
		[174.61, 220.0, 261.63],
		[196.0, 246.94, 293.66],
		[220.0, 261.63, 329.63],
	]
	for i in range(s.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		var idx: int = int(t / 2.0) % 4
		var chord: Array = chords[idx]
		var seg_t: float = fmod(t, 2.0)
		var env: float = clampf(minf(seg_t, 2.0 - seg_t) / 0.3, 0.0, 1.0)
		var v: float = 0.0
		for k in range(3):
			v += sin(TAU * float(chord[k]) * t)
		# Gentle overall fade at loop seam.
		var seam: float = clampf(minf(t, dur - t) / 0.5, 0.0, 1.0)
		s[i] = 0.16 * v * env * seam
	return s
