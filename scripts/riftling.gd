class_name Riftling
extends CharacterBody3D
# The monster that crawls out of Rifts, modelled from the family drawing: ringed horns, a tall diamond
# eye, a jagged grin and dripping limbs. One is built at load and reused, so it never causes a hitch.
signal beaten
const MAXHP := 7
var hp := MAXHP
var st := "gone"
var t := 0.0
var yaw := 0.0
var girth := .85
var m: Node3D
var home := Vector3.ZERO
var dir := Vector3.ZERO
var hits := false
var turn := 0
var clock := 0.0

static func model() -> Node3D:
	var r := Node3D.new(); var mat := Geo.new_cel(0., .45); mat.set_shader_parameter("wobble", .012); r.set_meta("mat", mat)
	var fur := Geo.hexc("cfc4e4"); var fur2 := Geo.hexc("a48fcf"); var deep := Geo.hexc("4b2f72"); var ink := Geo.hexc("1d1030"); var horn := Geo.hexc("f0dcc0"); var ringc := Geo.hexc("6d4a8e"); var glow := Geo.hexc("f3a6ff", true); var gold := Geo.hexc("ffd76a", true)
	var body := Node3D.new(); body.name = "body"; r.add_child(body); var g := Geo.new(5)
	g.blob(Geo.at(Vector3(0, 1.42, -.02)), Vector3(.62, .66, .50), fur, .10, 1.2, 18, 12)
	g.blob(Geo.at(Vector3(0, .98, -.05)), Vector3(.72, .46, .56), fur2, .14, 1.4, 16, 10)
	# shaggy mane: overlapping soft lobes, fuller on his right as drawn
	for q in [[-.62, 1.86, -.16, .34, .27], [-.80, 1.55, -.14, .36, .28], [-.70, 1.24, -.10, .34, .27], [.52, 1.88, -.20, .27, .32], [.62, 1.52, -.18, .27, .30], [.56, 1.20, -.12, .27, .24], [-.22, 2.02, -.26, .33, .25], [.22, 2.04, -.28, .28, .27], [0, 1.62, -.42, .52, .52], [0, 1.18, -.44, .54, .40]]:
		g.blob(Geo.at(Vector3(q[0], q[1], q[2])), Vector3(q[3], q[4], q[3] * .85), fur if q[2] > -.25 else fur2, .15, 1.5, 16, 11)
	# horns: curved, ridged with dark rings
	for s in [-1, 1]:
		var p := []; var rr := []; var cs := []
		for i in 15: var k := i / 14.; p.append(Vector3(s * (.24 + .30 * sin(k * 2.2) + .06 * k * k), 1.88 + k * 1.02, .08 - .10 * k + .16 * k * k)); rr.append(lerpf(.115, .006, pow(k, 1.15)) * (1.10 if i % 2 else .94)); cs.append(ringc if i % 3 == 2 else horn)
		g.tube(p, rr, 10, horn, 1., Vector3.RIGHT, true, cs)
	# carved face plate, crest line, sockets
	g.box(Transform3D(Basis(Vector3.RIGHT, -.05), Vector3(0, 1.84, .43)), Vector3(.055, .42, .05), ink, .35); g.box(Transform3D(Basis(Vector3.RIGHT, .05), Vector3(0, 1.20, .47)), Vector3(.045, .20, .05), ink, 1.)
	for s in [-1, 1]:
		g.blob(Transform3D(Basis(Vector3.BACK, .30 * s), Vector3(.30 * s, 1.50, .37)), Vector3(.19, .115, .10), ink, .10, 2., 14, 8, Color(0, 0, 0, 0), false)
		for q in [[.10, 1.64], [.13, 1.42]]:   # cracked rune lines either side of the eye
			g.box(Geo.at(Vector3((q[0] + .035) * s, q[1], .475)), Vector3(.08, .014, .02), ink, 1., false); g.box(Geo.at(Vector3((q[0] + .075) * s, q[1] + .03, .47)), Vector3(.014, .07, .02), ink, 1., false)
	var dia := func(at: Vector3, w: float, h: float, tilt: float, face: Vector3, core: Color) -> void:
		var x := Transform3D(Basis.looking_at(-face.normalized(), Vector3.UP) * Basis(Vector3.BACK, tilt), at)
		for L in [[1., ink, 0.], [.80, core, .014], [.26, ink, .026]]:
			var W: float = w * L[0] * (.55 if L[0] < .5 else 1.); var H: float = h * (L[0] if L[0] > .5 else .62); var z: float = L[2]
			var P := [x * Vector3(0, H, z), x * Vector3(W, 0, z), x * Vector3(0, -H, z), x * Vector3(-W, 0, z)]; var pk := x * Vector3(0, 0, z + .022 * float(L[0] > .9)); 
			for i in 4: g.tri(P[i], P[(i + 1) % 4], pk, x.basis.z, L[1])
	dia.call(Vector3(0, 1.52, .505), .115, .27, 0., Vector3(0, 0, 1), gold)
	for q in [[-.30, 1.50, .475, .05, .075, .5, 0, glow], [.30, 1.50, .475, .05, .075, -.5, 0, glow], [-.20, 1.80, .42, .035, .085, -.4, 0, glow], [.24, 1.76, .40, .035, .085, .5, 0, glow], [-.30, 1.24, .45, .035, .09, 1.35, 0, glow], [.33, 1.22, .43, .035, .09, -1.2, 0, glow], [-.80, 1.62, .15, .035, .08, .4, -.7, glow], [-.62, 1.92, .10, .03, .07, -.3, -.6, glow]]: dia.call(Vector3(q[0], q[1], q[2]), q[3], q[4], q[5], Vector3(q[6], .1, 1), q[7])
	# jagged grin with crossed teeth
	var mo := Vector3(0, .99, .50); var star := []
	for i in 16: var a := TAU * i / 16.; var R := 1.22 if i % 2 else .84; star.append(mo + Vector3(cos(a) * .27 * R, sin(a) * .155 * R, .0))
	for i in 16: g.tri(star[i], star[(i + 1) % 16], mo + Vector3(0, 0, .03), Vector3.BACK, ink)
	for i in 6:
		for s in [-1, 1]: var x0 := -.175 + i * .07; g.tri(mo + Vector3(x0 - .034, .092 * s, .045), mo + Vector3(x0 + .034, .092 * s, .045), mo + Vector3(x0 + .017 * s, -.035 * s, .05), Vector3.BACK, horn)
	# checkered strap, zig-zagging from horn to flank
	var zz := [Vector3(.02, 1.98, .40), Vector3(-.13, 1.90, .44), Vector3(-.08, 1.80, .47), Vector3(-.52, 1.62, .40), Vector3(-.58, 1.40, .42)]
	for i in 4:
		for k in 4:
			var a: Vector3 = zz[i].lerp(zz[i + 1], k / 4.); var b: Vector3 = zz[i].lerp(zz[i + 1], (k + 1.) / 4.); g.tube([a, b], [.030, .030], 6, ink if k % 2 else horn, .5, Vector3.BACK)
	g.commit(body, mat, .013)
	# limbs: each its own node so they can sway; banded wrists on his left pair, a dripping crescent tail
	var L := [[Vector3(-.50, .98, .10), Vector3(-.62, -.10, .10), Vector3(-.70, -.98, .20), .20, false], [Vector3(-.16, .86, .24), Vector3(-.05, -.30, .22), Vector3(-.14, -.82, .26), .21, false], [Vector3(.30, .92, .18), Vector3(.20, -.10, .16), Vector3(.30, -.94, .20), .21, true], [Vector3(.56, 1.04, -.02), Vector3(.52, .0, .0), Vector3(.72, -.98, -.02), .17, true], [Vector3(-.30, .92, -.30), Vector3(-.16, -.2, -.14), Vector3(-.34, -.90, -.16), .20, false], [Vector3(.30, .92, -.32), Vector3(.14, -.2, -.16), Vector3(.22, -.92, -.22), .20, false]]
	for i in L.size():
		var n := Node3D.new(); n.name = "limb%d" % i; n.position = L[i][0]; r.add_child(n); g = Geo.new(20 + i); var p := []; var rr := []; var cs := []
		for k in 11:
			var u := k / 10.; p.append((L[i][1] as Vector3) * 2. * u * (1. - u) + (L[i][2] as Vector3) * u * u); rr.append(L[i][3] * (1.0 - .32 * u + .10 * sin(u * 13. + i)) * (1. if k < 10 else .35)); cs.append(deep if L[i][4] and k == 8 else (fur2 if k < 3 else fur))
		g.tube(p, rr, 12, fur, .9, Vector3.RIGHT, true, cs)
		for q in 3: var a := q * 2.1 + i; g.blob(Geo.at((p[10] as Vector3) + Vector3(sin(a) * .10, -.02 - .05 * q, cos(a) * .10)), Vector3(.075, .10, .075), fur, .1, 2., 8, 6)
		g.commit(n, mat, .012)
	var tail := Node3D.new(); tail.name = "tail"; tail.position = Vector3(-.55, 1.02, -.18); r.add_child(tail); g = Geo.new(40); var tp := []; var tr := []; var tc := []
	for k in 16: var a := lerpf(1.35, 4.35, k / 15.); tp.append(Vector3(cos(a) * .62 - .42, sin(a) * .62 - .52, .06 * sin(a))); tr.append([.20, .22, .24, .25, .25, .25, .24, .23, .21, .19, .17, .14, .11, .07, .045, .02][k]); tc.append(deep if k % 5 == 4 else fur2)
	g.tube(tp, tr, 12, fur2, .8, Vector3.BACK, true, tc); var e: Vector3 = tp[15]; g.lathe(Geo.at(e + Vector3(.02, -.26, 0)), [Vector2(0, 0), Vector2(.05, .04), Vector2(.045, .09), Vector2(0, .18)], 8, fur); g.commit(tail, mat, .012)
	var pud := MeshInstance3D.new(); pud.name = "pud"; var qm := QuadMesh.new(); qm.size = Vector2(3.4, 3.4); pud.mesh = qm; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/rift.gdshader"); pud.material_override = sm; pud.rotation.x = -PI / 2; pud.position.y = .05; r.add_child(pud)
	return r

func _ready() -> void:
	collision_layer = 4; collision_mask = 1; var s := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = .6; c.height = 2.; s.shape = c; s.position.y = 1.; add_child(s); m = model(); add_child(m); visible = false; set_physics_process(false)
func flash(f: float) -> void: (m.get_meta("mat") as ShaderMaterial).set_shader_parameter("flash", f)
func go(s: String) -> void: st = s; t = 0.; hits = false
func emerge(at: Vector3) -> void:
	hp = MAXHP; global_position = at; home = at; reset_physics_interpolation(); visible = true; set_physics_process(true); add_to_group("foe"); go("rise"); flash(0.); collision_layer = 4; turn = 0; Fx.play("rumble", 1.3, -4)
func leave() -> void:
	if st == "gone" or st == "sinkaway": return
	remove_from_group("foe"); collision_layer = 0; go("sinkaway")
func hurt(n: int, d: Vector3) -> void:
	if st in ["rise", "dive", "slide", "gone", "sinkaway"]: return
	hp -= n; Fx.play("hit"); Fx.play("poof", 1.5, -8); Fx.stop(.05); Fx.shake = .22; flash(.9); Fx.burst(global_position + Vector3.UP * 1.3, Color("c98bff"), 9, 5.); velocity = d * 4.
	if hp <= 0: Loot.spill(get_parent(), global_position, 9, .9); Fx.play("shatter", .7); Fx.burst(global_position + Vector3.UP, Color("b26bff"), 22, 6., false, 2.); leave(); beaten.emit()
	elif st != "wind": go("flinch")
func _physics_process(d: float) -> void:
	t += d; clock += d; velocity.y -= 24. * d; var h: Hero = get_tree().get_first_node_in_group("hero"); var o := (h.global_position - global_position) * Vector3(1, 0, 1); var r := o.length(); var hv := Vector3(velocity.x, 0, velocity.z).move_toward(Vector3.ZERO, d * 14.); var rise := 1.; var lash := 0.; var same := absf(h.global_position.y - global_position.y) < 1.4
	match st:
		"rise":
			rise = smoothstep(0., 1., t / .9); yaw = atan2(o.x, o.z)
			if t > 1.: go("roam"); Fx.play("taunt", .45)
		"roam":
			yaw = lerp_angle(yaw, atan2(o.x, o.z), 1. - exp(-d * 5.)); hv = o.normalized() * (2.5 if r > 2.4 else 0.)
			if h.st == "stone": hv = Vector3.ZERO
			elif t > .7 and r < 3.0 and same: go("wind")
			elif t > 2.2 and same: go("dive"); Fx.play("poof", .7)
		"wind":
			flash(.35 * float(fmod(t, .18) < .09)); lash = -smoothstep(0., .5, t); yaw = lerp_angle(yaw, atan2(o.x, o.z), 1. - exp(-d * 6.))
			if t > .6: go("lash"); flash(0.); Fx.play("whip", .6)
		"lash":
			lash = lerpf(-1., 1.6, smoothstep(0., .2, t)) * smoothstep(.75, .3, t); hv = Vector3(sin(yaw), 0, cos(yaw)) * 4. * smoothstep(.3, 0., t)
			if not hits and t > .06 and t < .32 and r < 2.7 and same and absf(angle_difference(yaw, atan2(o.x, o.z))) < 1.2: hits = h.damage(1, global_position)
			if t > .8: go("rest")
		"dive":
			rise = 1. - smoothstep(0., .5, t)
			if t > .5: go("slide")
		"slide":   # only the puddle shows, hunting along the ground
			rise = 0.; hv = o.normalized() * minf(7.5, r * 6.)
			if t > 1.1 or r < .35: go("burst"); velocity = Vector3.ZERO; hv = Vector3.ZERO
		"burst":   # a beat of warning, then he erupts
			hv = Vector3.ZERO; rise = 0. if t < .42 else smoothstep(.42, .58, t)
			if t > .42 and not hits:
				if r < 1.7 and same: h.damage(1, global_position)
				hits = true; Fx.burst(global_position, Color("9b4dff"), 16, 6.5, false, 1.6); Fx.play("rumble", 1.7, -4); Fx.shake = .3
			if t > .9: go("rest")
		"rest":
			if t > 1.0: go("roam")
		"flinch":
			flash(maxf(0., .9 - t * 6.))
			if t > .3: flash(0.); go("roam"); t = .35
		"sinkaway":
			rise = 1. - smoothstep(0., .6, t); hv = Vector3.ZERO
			if t > .7: visible = false; set_physics_process(false); st = "gone"; return
	velocity.x = hv.x; velocity.z = hv.z
	if hv.length() > .2 and is_on_floor():
		var q := PhysicsRayQueryParameters3D.create(global_position + hv.normalized() * 1.1 + Vector3.UP, global_position + hv.normalized() * 1.1 + Vector3.DOWN * 1.6, 1)
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty(): velocity.x = 0.; velocity.z = 0.
	move_and_slide()
	if global_position.y < home.y - 5.: global_position = home; velocity = Vector3.ZERO
	m.rotation.y = yaw; var b := m.get_node("body") as Node3D; var bob := sin(clock * 3.) * .04
	for n in m.get_children():
		if n.name == "pud": n.scale = Vector3.ONE * (1. if st != "sinkaway" else maxf(.01, rise)); continue
		var base: Vector3 = n.get_meta("p") if n.has_meta("p") else n.position
		if not n.has_meta("p"): n.set_meta("p", base)
		n.visible = rise > .02; n.position = base - Vector3.UP * (1. - rise) * 2.6 + Vector3.UP * bob; n.scale = Vector3(1., lerpf(1.25, 1., rise), 1.)
		if n != b:
			var i := n.get_index(); n.rotation = Vector3(sin(clock * 2.6 + i * 1.3) * .14 - (lash * 1.25 if i in [2, 3] else 0.), 0, cos(clock * 2.1 + i) * .10 + (.25 * lash if i == 1 else 0.))
	b.rotation = Vector3(-.16 * lash + sin(clock * 2.) * .03, 0, sin(clock * 1.6) * .05)
