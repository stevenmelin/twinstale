class_name RiftEvents
extends Node3D
# Every so often a Rift tears open nearby and starts swallowing the land until its monster is beaten.
const SPOTS := [[-8.6, 1, -26.4], [8.8, 1, -41.6], [38.2, 1, -37.4], [-35.6, 1, -40.6]]
const PULL := 7.5
var level: Level
var st := "calm"
var t := 0.0
var wait := 7.0
var power := 0.0
var pud: MeshInstance3D
var fire_: MeshInstance3D
var beast := Riftling.new()
var bits := MultiMeshInstance3D.new()
var seeds := []
var count := 0
func _ready() -> void:
	pud = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(6.4, 6.4); pud.mesh = q; var m := ShaderMaterial.new(); m.shader = load("res://shaders/rift.gdshader"); pud.material_override = m; pud.rotation.x = -PI / 2; add_child(pud); fire_ = Level.fire(3.); add_child(fire_); add_child(beast); beast.beaten.connect(func(): if st == "open": st = "close"; t = 0.; level.say.emit("The Rift let go."))
	var g := Geo.new(9); g.blob(Geo.at(Vector3.ZERO), Vector3(.17, .13, .15), Geo.hexc("cdb388"), .2, 1.6, 8, 6); var h := Node3D.new(); var src := g.commit(h, Geo.cel()); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = src.mesh; mm.instance_count = 34; h.free(); bits.multimesh = mm; var bm := StandardMaterial3D.new(); bm.vertex_color_use_as_albedo = true; bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bits.material_override = bm; bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(bits)
	for i in 34: seeds.append([randf(), randf() * TAU, randf_range(.5, 1.5), randf_range(1., 3.2)]); mm.set_instance_color(i, [Color("c9b083"), Color("6fbf5f"), Color("a47c66"), Color("8f6cc0")][i % 4])
	_show(0.)
func _show(k: float) -> void:
	power = k; var on := k > .01; pud.visible = on; fire_.visible = on; bits.visible = on; RenderingServer.global_shader_parameter_set("rift_pull", Vector4(pud.global_position.x, pud.global_position.y, pud.global_position.z, k if on else 0.)); (pud.material_override as ShaderMaterial).set_shader_parameter("open", k); (fire_.material_override as ShaderMaterial).set_shader_parameter("open", k)
func pull(p: Vector3) -> Vector3:   # tug on the player
	if st != "open": return Vector3.ZERO
	var o := (pud.global_position - p) * Vector3(1, 0, 1); var r := o.length()
	return o.normalized() * 2.1 * smoothstep(PULL, 3., r) if absf(p.y - pud.global_position.y) < 2. else Vector3.ZERO
func start_at(p: Vector3) -> void:
	pud.global_position = p + Vector3.UP * .14; fire_.global_position = pud.global_position; bits.global_position = pud.global_position; st = "tear"; t = 0.; count += 1; Fx.play("rumble"); Fx.play("stone", .6); Fx.shake = .5; level.say.emit("A Rift is tearing open!")
func stop() -> void:
	if st != "calm": beast.leave(); st = "calm"; t = 0.; wait = 25.; _show(0.)
func _physics_process(d: float) -> void:
	t += d; var h := level.hero
	if h == null: return
	match st:
		"calm":
			var busy := level.boss != null and level.boss.st != "wait"
			if G.playing and not busy and not h.frozen and h.st != "stone": wait -= d
			if wait <= 0.:
				var best = null; var bd := 17.
				for s in SPOTS:
					var p := Vector3(s[0], s[1], s[2]); var r := p.distance_to(h.global_position)
					if r > 6.5 and r < bd: bd = r; best = p
				if best == null: wait = 1.5
				else: start_at(best)
		"tear":
			_show(smoothstep(0., 1.6, t))
			if t > 1.7: st = "open"; t = 0.; beast.emerge(pud.global_position + Vector3.UP * .1)
		"open":
			_show(1. + .10 * sin(t * 3.))
			if fmod(t, 2.4) < d: Fx.play("rumble", .8, -9)
			var o := (h.global_position - pud.global_position) * Vector3(1, 0, 1)
			if o.length() < 1.75 and absf(h.global_position.y - pud.global_position.y) < .55 and h.is_on_floor(): h.turn_stone()
			if t > 45. or o.length() > 34.: st = "close"; t = 0.; beast.leave()
		"close":
			_show(1. - smoothstep(0., 1.3, t))
			if t > 1.4: _show(0.); st = "calm"; wait = randf_range(34., 52.); Fx.play("poof", .6)
	if bits.visible:   # loose ground spiralling in
		for i in seeds.size():
			var q: Array = seeds[i]; q[0] = fposmod(q[0] - d * .42 * q[2], 1.); var r: float = q[0] * 7.; var a: float = q[1] + (1. - q[0]) * 5.; var y: float = q[3] * sin(q[0] * PI) - .5 * float(q[0] < .08); var z: float = (.4 + q[2]) * smoothstep(0., .12, q[0]) * smoothstep(1., .8, q[0]) * power
			bits.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(a * 2., a * 3., 0)).scaled(Vector3.ONE * maxf(z, .001)), Vector3(sin(a) * r, y, cos(a) * r)))
