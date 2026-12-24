extends Node
# Sounds, particles, hit-stop, camera shake.
var _snd := {}
var _pool: Array[AudioStreamPlayer] = []
var _i := 0
var shake := 0.0
var _stop := 0.0
var _puff: Mesh
var _shard: Mesh

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["whip","hit","shatter","hurt","jump","step","roll","hook","stone","bell0","bell1","bell2","key","upgrade","heart","wrong","ui","taunt","poof","rumble","crumble"]:
		_snd[n] = load("res://sfx/%s.wav" % n)
	for i in 14:
		var p := AudioStreamPlayer.new(); add_child(p); _pool.append(p)
	var w := AudioStreamPlayer.new()
	var s: AudioStreamWAV = load("res://sfx/wind.wav")
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate)
	w.stream = s; w.volume_db = -20; add_child(w); w.name = "Wind"
	var sm := SphereMesh.new(); sm.radius = .12; sm.height = .24; sm.radial_segments = 8; sm.rings = 4; _puff = sm
	var pm := PrismMesh.new(); pm.size = Vector3(.1, .2, .05); _shard = pm; _make_bursts()

# Steven's tracks, levelled to sit together. Each remembers its place when you leave an area.
const MUSIC := {"camp": -7., "ruins": -6., "bells": -2., "trixsey": -11., "battle": -14., "victory": -9.}
var music_on := true
var now := ""
var _tracks := {}
var _tw := {}
func music(n: String, fade := 1.4) -> void:
	assert(n == "" or MUSIC.has(n), "unknown track " + n)
	if n == now: return
	if web_audio:   # the browser streams and loops music itself, off the game's thread
		now = n; JavaScriptBridge.eval("window.gameMusic&&gameMusic('%s',%f,%f)" % [n, db_to_linear(_level(n)) if n != "" else 0., fade], true); return
	var old := now
	now = n
	if old != "": _fade(old, -60., fade)
	if n == "": return
	if not _tracks.has(n):
		var s: AudioStreamOggVorbis = load("res://music/%s.ogg" % n); s.loop = n != "victory"
		var p := AudioStreamPlayer.new(); p.stream = s; p.volume_db = -60.; add_child(p); _tracks[n] = p
	var q: AudioStreamPlayer = _tracks[n]
	if n == "victory": q.volume_db = _level(n); q.play()
	else:
		if not q.playing: q.play(q.get_meta("at", 0.))
		_fade(n, _level(n), fade)
func _level(n: String) -> float: return MUSIC[n] if music_on else -80.
func _fade(n: String, db: float, t: float) -> void:
	var p: AudioStreamPlayer = _tracks[n]
	if _tw.has(n): _tw[n].kill()
	var tw := create_tween().set_ignore_time_scale(true); _tw[n] = tw; tw.tween_property(p, "volume_db", db, t)
	if db <= -60. and n != now: tw.tween_callback(func(): p.set_meta("at", p.get_playback_position()); p.stop())
func toggle_music() -> void:
	music_on = not music_on
	if web_audio: JavaScriptBridge.eval("window.gameMusic&&gameMusic('%s',%f,.2)" % [now, db_to_linear(_level(now)) if music_on else 0.], true)
	elif now != "": _tracks[now].volume_db = _level(now)

func prime() -> void:   # decode every short sound now, not in the middle of a fight
	if web_audio:
		for n in _snd: AudioServer.register_stream_as_sample(_snd[n])
var web_audio := OS.has_feature("web")
func wind() -> void: ($Wind as AudioStreamPlayer).play()
func play(n: String, pitch := 1.0, db := 0.0) -> void:
	assert(_snd.has(n), "unknown sound " + n)
	var p := _pool[_i]; _i = (_i + 1) % _pool.size()
	p.stream = _snd[n]; p.pitch_scale = pitch * randf_range(.96, 1.04); p.volume_db = db; p.play()

func stop(t: float) -> void: _stop = t; Engine.time_scale = .08
func _process(_d: float) -> void:
	shake = maxf(0, shake - .03)
	if _stop > 0:
		_stop -= 1. / 60.
		if _stop <= 0: Engine.time_scale = 1.

var _burst: Array[CPUParticles3D] = []
var _bi := 0
func _make_bursts() -> void:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true
	var c := Curve.new(); c.add_point(Vector2(0, 1)); c.add_point(Vector2(1, 0))
	for i in 16:
		var p := CPUParticles3D.new(); p.material_override = m; p.one_shot = true; p.emitting = false; p.explosiveness = 1; p.lifetime = .55; p.direction = Vector3.UP; p.spread = 85; p.damping_min = 3; p.damping_max = 5; p.angular_velocity_max = 400; p.scale_amount_curve = c; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.amount = 14; p.mesh = _puff; add_child(p); _burst.append(p)
func burst(at: Vector3, col: Color, n := 10, speed := 4., shard := false, size := 1.) -> void:
	var p := _burst[_bi]; _bi = (_bi + 1) % _burst.size()
	p.mesh = _shard if shard else _puff; p.color = col.srgb_to_linear() if false else col; p.initial_velocity_min = speed * .4; p.initial_velocity_max = speed; p.gravity = Vector3(0, -9 if shard else 1, 0); p.scale_amount_min = .6 * size; p.scale_amount_max = 1.5 * size
	if n > 14 and p.amount != 22: p.amount = 22
	elif n <= 14 and p.amount != 14: p.amount = 14
	p.global_position = at; p.restart(); p.emitting = true
