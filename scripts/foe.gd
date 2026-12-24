class_name Foe
extends CharacterBody3D
# Rift-spawn: "chipper" (geode on legs that leaps) and "urnback" (broken urn that spits shards).
signal beaten
var kind := "chipper"
var hp := 3
var home := Vector3.ZERO
var st := "idle"
var t := 0.0
var yaw := 0.0
var mat := Geo.new_cel(0., .3)
var body: Node3D
var legs: Array = []
var girth := .5
var clock := 0.0
var hit_done := false
var leap := Vector3.ZERO

func _ready() -> void:
	add_to_group("foe"); collision_layer = 4; collision_mask = 1 | 4
	var s := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = .42; c.height = 1.; s.shape = c; s.position.y = .5; add_child(s)
	home = global_position; clock = randf() * 5.; body = Node3D.new(); add_child(body); yaw = randf() * TAU
	if _proto.has(kind): _dress(); return
	var g := Geo.new(7); var rockc := Geo.hexc("5a5f7d"); var lime := Geo.hexc("b45cff", true); var ink := Geo.hexc("1c1d33")
	if kind == "chipper":
		g.rock(Vector3(0, .58, 0), Vector3(.44, .40, .42), rockc); g.rock(Vector3(0, .80, -.12), Vector3(.30, .22, .28), Geo.hexc("767ba0"))
		for i in 5: var a := -1. + i * .5; g.lathe(Transform3D(Basis(Vector3.FORWARD, -a * .55) * Basis(Vector3.RIGHT, -.35), Vector3(a * .22, .84, -.10)), [Vector2(.075, 0), Vector2(.085, .12), Vector2(.0, .42 - absf(a) * .14)], 5, lime)
		g.ball(Geo.at(Vector3(0, .56, .36)), Vector3(.24, .13, .10), ink, 10, 6, false)
		for q in [-1, 1]: g.ball(Transform3D(Basis(Vector3.BACK, .35 * q), Vector3(.10 * q, .58, .44)), Vector3(.062, .035, .03), lime, 8, 5, false)
	else:
		var clay := Geo.hexc("c9714e"); g.lathe(Transform3D(Basis(Vector3.RIGHT, .35), Vector3(0, .42, -.05)), [Vector2(.12, 0), Vector2(.34, .18), Vector2(.40, .42), Vector2(.30, .66), Vector2(.17, .74), Vector2(.24, .84), Vector2(.17, .84), Vector2(.13, .72)], 12, clay)
		g.lathe(Transform3D(Basis(Vector3.RIGHT, .35), Vector3(0, .42, -.05)), [Vector2(.385, .33), Vector2(.408, .36), Vector2(.41, .46), Vector2(.385, .49)], 12, Geo.hexc("f3d9a0"), false); g.ball(Transform3D(Basis(Vector3.RIGHT, .35), Vector3(0, 1.17, .24)), Vector3(.15, .05, .15), lime, 10, 5, false)
		for q in [-1, 1]: g.ball(Geo.at(Vector3(.12 * q, .80, .43)), Vector3(.05, .07, .03), lime, 8, 5, false)
	g.commit(body, mat, .011)
	for i in (2 if kind == "chipper" else 4):
		var l := Node3D.new(); var q := -1. if i % 2 else 1.; l.position = Vector3(.2 * q, .34, 0) if kind == "chipper" else Vector3(.24 * q, .44, .16 if i < 2 else -.2); add_child(l); legs.append(l); g = Geo.new(i)
		if kind == "chipper": g.tube([Vector3.ZERO, Vector3(.05 * q, -.18, .02), Vector3(.05 * q, -.32, .08)], [.10, .08, .11], 6, rockc)
		else: g.tube([Vector3.ZERO, Vector3(.28 * q, .12, 0), Vector3(.40 * q, -.43, 0)], [.05, .055, .02], 6, Geo.hexc("5a5f7d"))
		g.commit(l, mat, .009)
	_keep()

static var _proto := {}
func _dress() -> void:   # reuse the finished model, own material for hit flashes
	for m: MeshInstance3D in _proto[kind][0]: var c := m.duplicate(); c.material_override = mat; body.add_child(c); Geo.far(c, 40.)
	for q in _proto[kind][1]: var l := Node3D.new(); l.position = q[0]; add_child(l); legs.append(l); var c: MeshInstance3D = q[1].duplicate(); c.material_override = mat; l.add_child(c); Geo.far(c, 34.)
func _keep() -> void:
	var b := []; var l := []
	for m in body.get_children(): b.append(m.duplicate())
	for q in legs: l.append([q.position, q.get_child(0).duplicate()])
	_proto[kind] = [b, l]
func hurt(n: int, dir: Vector3) -> void:
	hp -= n; Fx.play("hit"); Fx.stop(.05); Fx.shake = .2; mat.set_shader_parameter("flash", .9); Fx.burst(global_position + Vector3.UP * .7, Color("c98bff"), 8, 5, true)
	velocity = dir * 7. + Vector3.UP * 3.; st = "hurt"; t = 0.
	if hp <= 0:
		Fx.play("shatter", 1., -4); Fx.play("crumble"); Fx.burst(global_position + Vector3.UP * .6, Color("767ba0"), 16, 6, true, 1.6); Fx.burst(global_position + Vector3.UP * .6, Color("c98bff"), 10, 3)
		Loot.spill(get_parent().get_parent(), global_position, 4, .7)
		beaten.emit(); queue_free()

func _physics_process(d: float) -> void:
	t += d; clock += d; velocity.y -= 24 * d
	var h: Hero = get_tree().get_first_node_in_group("hero"); var o := (h.global_position - global_position) * Vector3(1, 0, 1); var r := o.length(); var see := r < 9.5 and absf(h.global_position.y - global_position.y) < 3 and h.st != "stone"; var hv := Vector3.ZERO; var sq := 1.
	match st:
		"idle":
			if t > 2.4: t = 0.; yaw += randf_range(-1.5, 1.5)
			if t < 1.2: hv = Vector3(sin(yaw), 0, cos(yaw)) * 1.1
			if global_position.distance_to(home) > 3.5: var b := home - global_position; yaw = atan2(b.x, b.z)
			if see: st = "chase"; t = 0.
		"chase":
			yaw = lerp_angle(yaw, atan2(o.x, o.z), 1. - exp(-d * 6.))
			if not see: st = "idle"
			elif kind == "chipper":
				hv = o.normalized() * 3.1
				if r < 3.4 and t > .7: st = "wind"; t = 0.
			else:
				hv = o.normalized() * (-2.4 if r < 4.5 else (1.6 if r > 7.5 else 0.))
				if t > 1.9: st = "wind"; t = 0.
		"wind":
			yaw = lerp_angle(yaw, atan2(o.x, o.z), 1. - exp(-d * 8.)); sq = .72 + .05 * sin(t * 50.); mat.set_shader_parameter("flash", .35 * float(fmod(t, .16) < .08))
			if t > .52:
				st = "strike"; t = 0.; hit_done = false; mat.set_shader_parameter("flash", 0.)
				if kind == "chipper": leap = o.normalized() * clampf(r * 1.9, 4., 7.5); velocity.y = 5.5; Fx.play("jump", .7)
				else: _spit(o, r)
		"strike":
			if kind == "chipper":
				hv = leap; sq = 1.2
				if not hit_done and r < .95 and absf(h.global_position.y - global_position.y) < 1.2: hit_done = h.damage(1, global_position)
				if t > .3 and is_on_floor(): st = "rest"; t = 0.; Fx.play("step", .6)
			elif t > .3: st = "rest"; t = 0.
		"rest":
			sq = .85
			if t > .9: st = "chase"; t = 0.
		"hurt":
			hv = Vector3(velocity.x, 0, velocity.z).move_toward(Vector3.ZERO, d * 18); mat.set_shader_parameter("flash", maxf(0, .9 - t * 7.))
			if t > .42: st = "chase"; t = .2
	velocity.x = hv.x; velocity.z = hv.z
	if st in ["idle", "chase"] and is_on_floor() and hv.length() > .1:   # never walk off a ledge
		var q := PhysicsRayQueryParameters3D.create(global_position + hv.normalized() * .8 + Vector3.UP * .5, global_position + hv.normalized() * .8 + Vector3.DOWN * 1.2, 1)
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty(): velocity.x = 0; velocity.z = 0
	move_and_slide(); if global_position.y < home.y - 9: global_position = home; velocity = Vector3.ZERO
	rotation.y = yaw; body.scale = body.scale.lerp(Vector3(2. - sq, sq, 2. - sq).clamp(Vector3.ONE * .7, Vector3.ONE * 1.3), .3); body.position.y = absf(sin(clock * 9.)) * .05 * float(hv.length() > .2)
	for i in legs.size(): legs[i].rotation.x = sin(clock * 11. + i * PI) * .6 * float(hv.length() > .2)
func _spit(o: Vector3, r: float) -> void: Shot.launch(get_parent(), global_position + Vector3(0, 1.2, 0) + o.normalized() * .4, o.normalized() * clampf(r * 1.35, 5., 10.) + Vector3.UP * 4.2, "shard"); Fx.play("poof", 1.4)
