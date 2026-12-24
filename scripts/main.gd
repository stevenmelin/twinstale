class_name Main
extends Node3D
static var testing := false
static var next := ""      # what to do after a reload: "", "play", "boss"
var level: Level
var hero: Hero
var cam := Cam.new()
var hud := Hud.new()
var dead_t := -1.0
var phone := false
var slow := 0.0
var warm := 14

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args(); testing = testing or args.size() > 0
	get_tree().paused = false; Engine.time_scale = 1.; G.playing = false
	var is_phone := OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("mobile")
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("9fd3d6"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("a7b4ea"); e.ambient_light_energy = .74; e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_light_color = Color("a9d9d6"); e.fog_depth_begin = 55; e.fog_depth_end = 330; e.fog_depth_curve = .8; e.fog_density = .80; e.fog_sky_affect = 0
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var sun := DirectionalLight3D.new(); sun.light_color = Color("fff0cf"); sun.light_energy = .37; sun.look_at_from_position(Vector3(55, 62, 35), Vector3.ZERO); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if is_phone else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance = 26 if is_phone else 60; sun.shadow_bias = .06; sun.shadow_normal_bias = 1.6; add_child(sun)
	self.phone = is_phone
	if is_phone: get_viewport().scaling_3d_scale = .75; get_viewport().msaa_3d = Viewport.MSAA_2X; RenderingServer.directional_shadow_atlas_set_size(1024, true)
	if next == "" and not testing: G.load_save()
	level = Level.new(); level.process_mode = Node.PROCESS_MODE_PAUSABLE; hero = Hero.new(); add_child(level)
	hero.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(hero); level.hero = hero; _place(level.spot_pos(), PI)
	cam.hero = hero; add_child(cam); cam.current = true; cam.snap()
	var cl := CanvasLayer.new(); add_child(cl); hud.main = self; cl.add_child(hud); hud.chosen.connect(_menu)
	level.area.connect(hud.show_area); level.say.connect(hud.show_line); level.finished.connect(_end); level.boss_started.connect(func(b): hud.boss = b); hero.died.connect(func(_s): dead_t = 0.)
	hero.frozen = true; Fx.prime()
	if is_phone: level.lighten()
	if next == "": _title()
	else: _begin(next)
	next = ""
	for a in args:
		if a == "--count": var q: Node = load("res://tests/count.gd").new(); q.main = self; add_child(q); break
		if a == "--bot" or a.begins_with("--shot"): var b: Node = load("res://tests/bot.gd").new(); b.main = self; add_child(b); break

func _place(p: Vector3, yaw: float) -> void: hero.global_position = p; hero.safe = p; hero.yaw = yaw; hero.reset_physics_interpolation()
func _title() -> void:
	Fx.music("camp")
	cam.cine = {"from": Vector3(-3.6, 2.0, 8.4), "look": Vector3(1.2, 2.6, -8)}; cam.global_position = cam.cine.from
	var it := [["Continue", "continue"]] if G.has_save() else []
	it.append_array([["New game" if it.size() else "Play", "new"], ["Fight Trixsey", "boss"]]); hud.set_menu("title", it)
func _begin(how: String) -> void:
	hud.cover = 0.
	G.playing = true; cam.cine = {}; hero.frozen = false; hero.hp = G.me().max; Fx.wind(); hud.set_menu("play", [])
	if how == "boss":
		G.me().up["hookcord"] = true; _place(Vector3(0, 2.2, -63.4), PI); cam.yaw = 0; cam.snap()
	elif not G.flag("key"): hud.show_line({"touch": "Left thumb moves. Drag on the right to look around.", "pad": "X whips, A jumps, B dodges", "kb": "WASD moves, click whips, Space jumps, Shift dodges, right-drag looks"}[Pad.device])
	if Pad.device == "kb" and not OS.has_feature("web") and not testing: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _reload(how: String) -> void: next = how; get_tree().paused = false; get_tree().reload_current_scene.call_deferred()
func _menu(w: String) -> void:
	match w:
		"continue": _begin("play")
		"new":
			if G.has_save(): G.reset(); G.save(); _reload("play")
			else: _begin("play")
		"boss":
			if hud.mode == "title" and not G.flag("boss"): _begin("boss")
			else: G.reset(); G.playing = true; _reload("boss")
		"resume": _pause(false)
		"title": G.reset(); _reload("")
		"look": Pad.sens = {1.0: 1.4, 1.4: .7, .7: 1.0}[Pad.sens]; _pause(true)
		"music": Fx.toggle_music(); _pause(true)
		"quit": get_tree().quit()
func _pause(on: bool) -> void:
	get_tree().paused = on; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not on and Pad.device == "kb" and not OS.has_feature("web") else Input.MOUSE_MODE_VISIBLE
	if not on: hud.set_menu("play", []); return
	var it := [["Resume", "resume"], ["Camera speed: " + {1.0: "medium", 1.4: "fast", .7: "slow"}[Pad.sens], "look"], ["Music: " + ("on" if Fx.music_on else "off"), "music"], ["Fight Trixsey", "boss"], ["Main menu", "title"]]
	if not OS.has_feature("web"): it.append(["Quit", "quit"])
	hud.set_menu("pause", it)
func _end() -> void: Fx.music("camp"); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; G.playing = false; hud.set_menu("end", [["Main menu", "title"], ["Fight Trixsey again", "boss"]])
func _notification(w: int) -> void:
	if w in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and G.playing and not testing and is_inside_tree() and hud.mode == "play": _pause(true)

# First moments happen behind a curtain: everything that will ever be drawn is drawn once here, so nothing
# has to be prepared in the middle of play.
var _props := []
func _process(d: float) -> void:
	if warm > 0:
		warm -= 1; hud.cover = 1.; var c := cam.global_position - cam.global_basis.z * 5.
		if warm == 13:
			for k in ["glint", "glint5", "heart", "tonic"]: var m := Loot.mesh(k); add_child(m); m.global_position = c; _props.append(m)
			for k in ["chipper", "urnback"]: var f := Foe.new(); f.kind = k; f.process_mode = Node.PROCESS_MODE_DISABLED; add_child(f); f.global_position = c; _props.append(f)
			for k in 2: var s := Shot.new(); s.kind = "shard"; s.process_mode = Node.PROCESS_MODE_DISABLED; add_child(s); s.global_position = c; _props.append(s)
			var r := Rig.make("trixsey"); add_child(r); r.global_position = c; _props.append(r); level.events._show(1.); level.events.pud.global_position = c; level.events.fire_.global_position = c; level.events.bits.global_position = c; level.events.beast.visible = true; level.events.beast.global_position = c
		Fx.burst(c, Color.WHITE, 6, 1., warm % 2 == 0); hero.whip.swing(c, 0., .4, 2., 1., false)
		if warm == 0:
			for p in _props:
				if p is Rig: p.get_parent().remove_child(p); Rig.spare["trixsey"].append(p)
				else: p.queue_free()
			_props = []; level.events._show(0.); level.events.beast.visible = false; hero.whip.hide_rope()
		return
	if hud.cover > 0.: hud.cover = maxf(0., hud.cover - d * 2.5)
	if phone and G.playing:   # keep the frame rate up by easing 3D sharpness, in small rare steps
		slow = lerpf(slow, 1. if d > .0205 else 0., .02); var v := get_viewport()
		if slow > .45 and v.scaling_3d_scale > .5: v.scaling_3d_scale -= .09; slow = 0.
func _physics_process(d: float) -> void:
	if Pad.hit("pause"):
		if hud.mode == "play": _pause(true)
		elif hud.mode == "pause": _pause(false)
	if dead_t >= 0:
		dead_t += d; hud.fade = smoothstep(1.3, 2.1, dead_t)
		if dead_t > 2.3:
			dead_t = -1.; level.events.stop(); var arena := level.boss != null and level.here == "terrace"; hero.rig.set_stone(0.); hero.hp = G.me().max; hero.inv = 1.; hero.velocity = Vector3.ZERO; hero.go("move"); G.changed.emit()
			if arena: _place(Vector3(0, 2.2, -63.4), PI); cam.yaw = 0; _reset_boss()
			else: _place(level.spot_pos(), PI); cam.yaw = 0; level.respawn_foes()
			cam.snap(); level.here = ""
			if arena: Fx.music("trixsey")
	elif hud.fade > 0: hud.fade = maxf(0, hud.fade - d * 1.6)
func _reset_boss() -> void:
	var o := level.boss; o._clear(); o.queue_free(); o.remove_from_group("foe"); hud.boss = null; var b := Trixsey.new(); level.add_child(b); b.global_position = Vector3(0, 2.1, -82); b.home = Vector3(0, 2.1, -78); b.says.connect(func(l): level.say.emit("Trixsey: " + l)); b.beaten.connect(level._boss_down); level.boss = b; b.reset_physics_interpolation()
