extends Node
## 音效管理器（单例）。所有音效经此处统一播放。
## 若 res://assets/sfx/ 和 res://assets/music/ 中没有对应的音频文件，
## 会自动合成基础波形音效作为占位，无需额外资源即可测试。


const SFX_DIR := "res://assets/sfx/"
const MUSIC_DIR := "res://assets/music/"
const SAMPLE_RATE := 44100

var _sfx_cache: Dictionary = {}
var _music_cache: Dictionary = {}
var _sfx_bus: StringName = &"SFX"
var _music_bus: StringName = &"Music"

var _music_player: AudioStreamPlayer
@warning_ignore("unused_private_class_variable")
var _last_sfx_time: float = 0.0


static func ref() -> BattleAudio:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("BattleAudio")


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = _music_bus
	add_child(_music_player)


@warning_ignore("shadowed_variable_base_class")
func _load_sfx(name: String) -> AudioStream:
	if _sfx_cache.has(name):
		return _sfx_cache[name]
	var path := SFX_DIR + name + ".ogg"
	if not ResourceLoader.exists(path):
		path = SFX_DIR + name + ".wav"
	if not ResourceLoader.exists(path):
		path = SFX_DIR + name + ".mp3"
	if not ResourceLoader.exists(path):
		var generated := _generate_sfx(name)
		if generated:
			_sfx_cache[name] = generated
			return generated
		return null
	var stream := load(path) as AudioStream
	if stream:
		_sfx_cache[name] = stream
	return stream


@warning_ignore("shadowed_variable_base_class")
func _load_music(name: String) -> AudioStream:
	if _music_cache.has(name):
		return _music_cache[name]
	var path := MUSIC_DIR + name + ".ogg"
	if not ResourceLoader.exists(path):
		path = MUSIC_DIR + name + ".mp3"
	if not ResourceLoader.exists(path):
		var generated := _generate_bgm(name)
		if generated:
			_music_cache[name] = generated
			return generated
		return null
	var stream := load(path) as AudioStream
	if stream:
		_music_cache[name] = stream
	return stream


@warning_ignore("shadowed_variable_base_class")
func _generate_sfx(name: String) -> AudioStream:
	match name:
		"click":
			return _make_tone(0.06, 800, 0.3, 1)
		"card_draw":
			return _make_sweep(0.12, 400, 1200, 0.35)
		"card_play":
			return _make_card_snap(0.15, 0.4)
		"counter":
			return _make_sparkle(0.18, 1400, 0.45)
		"hit":
			return _make_thud(0.14, 160, 0.5)
		"heal":
			return _make_rising(0.2, 440, 880, 0.35)
		"block":
			return _make_ping(0.12, 1200, 0.35)
		"buff":
			return _make_sparkle(0.15, 1000, 0.3)
		"settle":
			return _make_chime(0.3, 660, 0.4)
		"victory":
			return _make_arpeggio(0.7, [523, 659, 784, 1047], 0.5)
		"defeat":
			return _make_descending(0.5, [400, 350, 300, 250], 0.45)
	return null


@warning_ignore("shadowed_variable_base_class")
func _generate_bgm(name: String) -> AudioStream:
	match name:
		"music_menu":
			return _make_ambient_loop(4.0, [261, 329, 392, 349], 0.18)
		"music_battle":
			return _make_ambient_loop(3.0, [220, 277, 330, 294], 0.2)
	return null


func _make_audio_stream(length_sec: float) -> AudioStreamGenerator:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = ceili(length_sec * SAMPLE_RATE) / float(SAMPLE_RATE) + 0.1
	return gen


func _fill_generator(player: AudioStreamPlayer, stream: AudioStream) -> void:
	if not stream is AudioStreamGenerator:
		return
	var gen: AudioStreamGenerator = stream as AudioStreamGenerator
	if not gen.has_meta(&"fill"):
		return
	var fill_func: Callable = gen.get_meta(&"fill")
	var playback: AudioStreamGeneratorPlayback = player.get_stream_playback() as AudioStreamGeneratorPlayback
	var total_frames: int = int(gen.buffer_length * SAMPLE_RATE)
	for i in range(total_frames):
		var t: float = float(i) / SAMPLE_RATE
		var v: float = fill_func.call(t, total_frames) as float
		playback.push_frame(Vector2(v, v))


func _make_tone(duration: float, freq: float, volume: float, _shape: float = 1.0) -> AudioStream:
	var gen := _make_audio_stream(duration)
	@warning_ignore("unused_parameter")
	gen.set_meta(&"fill", func(t: float, total: int) -> float:
		var env: float = 1.0 - (t / duration)
		return sin(t * TAU * freq) * env * volume
	)
	return gen


func _make_sweep(duration: float, freq_start: float, freq_end: float, volume: float) -> AudioStream:
	var gen := _make_audio_stream(duration)
	@warning_ignore("unused_parameter")
	gen.set_meta(&"fill", func(t: float, total: int) -> float:
		var progress: float = t / duration
		var env: float = 1.0 - progress
		var freq: float = lerpf(freq_start, freq_end, progress)
		return sin(t * TAU * freq) * env * volume
	)
	return gen


func _make_thud(duration: float, freq: float, volume: float) -> AudioStream:
	var gen := _make_audio_stream(duration)
	@warning_ignore("unused_parameter")
	gen.set_meta(&"fill", func(t: float, total: int) -> float:
		var env: float = exp(-t * 30.0) * volume
		var noise: float = randf() * 0.5 + 0.5
		var tone: float = sin(t * TAU * freq) * 0.4
		return (noise * 0.6 + tone * 0.4) * env
	)
	return gen


func _make_card_snap(duration: float, volume: float) -> AudioStream:
	var gen := _make_audio_stream(duration)
	@warning_ignore("unused_parameter")
	gen.set_meta(&"fill", func(t: float, total: int) -> float:
		var env: float = exp(-t * 22.0) * volume
		var click: float = sin(t * TAU * 2200.0) * exp(-t * 100.0) * 0.5
		var body: float = sin(t * TAU * 180.0) * 0.35
		var noise: float = (randf() * 0.4 + 0.6) * 0.5
		var mid: float = sin(t * TAU * 550.0) * exp(-t * 15.0) * 0.3
		return (click + body + noise + mid) * env
	)
	return gen


func _make_sparkle(duration: float, freq: float, volume: float) -> AudioStream:
	var gen := _make_audio_stream(duration)
	@warning_ignore("unused_parameter")
	gen.set_meta(&"fill", func(t: float, total: int) -> float:
		var env: float = exp(-t * 20.0) * volume
		return sin(t * TAU * freq) * sin(t * TAU * freq * 1.5) * env
	)
	return gen


func _make_rising(duration: float, freq_start: float, freq_end: float, volume: float) -> AudioStream:
	var gen := _make_audio_stream(duration)
	@warning_ignore("unused_parameter")
	gen.set_meta(&"fill", func(t: float, total: int) -> float:
		var progress: float = t / duration
		var env: float = exp(-t * 8.0) * volume
		var freq: float = lerpf(freq_start, freq_end, progress)
		return sin(t * TAU * freq) * env
	)
	return gen


func _make_ping(duration: float, freq: float, volume: float) -> AudioStream:
	var gen := _make_audio_stream(duration)
	@warning_ignore("unused_parameter")
	gen.set_meta(&"fill", func(t: float, total: int) -> float:
		var env: float = exp(-t * 25.0) * volume
		var v: float = sin(t * TAU * freq) * env
		v += sin(t * TAU * freq * 2.0) * env * 0.5
		return v
	)
	return gen


func _make_chime(duration: float, freq: float, volume: float) -> AudioStream:
	var gen := _make_audio_stream(duration)
	@warning_ignore("unused_parameter")
	gen.set_meta(&"fill", func(t: float, total: int) -> float:
		var env: float = exp(-t * 12.0) * volume
		var v: float = sin(t * TAU * freq) * env
		v += sin(t * TAU * freq * 2.01) * env * 0.35
		v += sin(t * TAU * freq * 3.02) * env * 0.15
		return v
	)
	return gen


func _make_arpeggio(duration: float, freqs: Array, volume: float) -> AudioStream:
	var gen := _make_audio_stream(duration)
	var note_dur: float = duration / float(freqs.size())
	@warning_ignore("unused_parameter")
	gen.set_meta(&"fill", func(t: float, total: int) -> float:
		var idx: int = mini(freqs.size() - 1, int(t / note_dur))
		var local_t: float = fmod(t, note_dur)
		var env: float = exp(-local_t * 8.0) * volume
		var freq: float = freqs[idx]
		return sin(t * TAU * freq) * env
	)
	return gen


func _make_descending(duration: float, freqs: Array, volume: float) -> AudioStream:
	var gen := _make_audio_stream(duration)
	var note_dur: float = duration / float(freqs.size())
	@warning_ignore("unused_parameter")
	gen.set_meta(&"fill", func(t: float, total: int) -> float:
		var idx: int = mini(freqs.size() - 1, int(t / note_dur))
		var local_t: float = fmod(t, note_dur)
		var env: float = exp(-local_t * 6.0) * volume * (1.0 - t / duration * 0.3)
		var freq: float = freqs[idx]
		return sin(t * TAU * freq) * env
	)
	return gen


func _make_ambient_loop(duration: float, freqs: Array, volume: float) -> AudioStream:
	var gen := _make_audio_stream(duration)
	@warning_ignore("unused_parameter")
	gen.set_meta(&"fill", func(t: float, total: int) -> float:
		var note_len: float = duration / float(freqs.size())
		var pos: float = fmod(t, duration)
		var idx: int = mini(freqs.size() - 1, int(pos / note_len))
		var progress: float = fmod(pos, note_len) / note_len
		var env: float = 1.0 - abs(progress * 2.0 - 1.0)
		var freq: float = freqs[idx]
		var v: float = sin(t * TAU * freq) * env * 0.5
		v += sin(t * TAU * freq * 0.5) * env * 0.3
		v += sin(t * TAU * freq * 1.5) * env * 0.2
		return v * volume
	)
	return gen


@warning_ignore("shadowed_variable_base_class")
func _play_one_shot(name: String, vol_db: float = 0.0) -> void:
	var stream := _load_sfx(name)
	if stream == null:
		return
	var p := AudioStreamPlayer.new()
	p.bus = _sfx_bus
	p.stream = stream
	p.volume_db = vol_db
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()
	_fill_generator(p, stream)


func play_click() -> void:
	_play_one_shot("click", -6.0)


func play_card_draw() -> void:
	_play_one_shot("card_draw", -4.0)


func play_card_play() -> void:
	_play_one_shot("card_play", -4.0)


func play_counter_chain() -> void:
	_play_one_shot("counter", -2.0)


func play_hit() -> void:
	_play_one_shot("hit", -4.0)


func play_heal() -> void:
	_play_one_shot("heal", -4.0)


func play_block() -> void:
	_play_one_shot("block", -4.0)


func play_buff() -> void:
	_play_one_shot("buff", -6.0)


func play_settle() -> void:
	_play_one_shot("settle", -4.0)


func play_victory() -> void:
	_play_one_shot("victory", 0.0)


func play_defeat() -> void:
	_play_one_shot("defeat", 0.0)


@warning_ignore("shadowed_variable_base_class")
func play_music(name: String) -> void:
	if _music_player.playing:
		var tw := create_tween()
		tw.tween_property(_music_player, "volume_db", -30.0, 0.4)
		await tw.finished
		_music_player.stop()
	var stream := _load_music(name)
	if stream == null:
		return
	_music_player.stream = stream
	_music_player.volume_db = -8.0
	_music_player.play()
	_fill_generator(_music_player, stream)


func stop_music(fade: float = 0.5) -> void:
	if not _music_player.playing:
		return
	var tw := create_tween()
	tw.tween_property(_music_player, "volume_db", -40.0, fade)
	tw.tween_callback(_music_player.stop)
