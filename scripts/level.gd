class_name Level
extends Node3D
# The Ancient Ruins. Lock-and-key order: Cloister key -> Hall of Bells -> Hookcord -> shortcut home, north gap, hidden islet.
signal area(name_: String)
signal say(line: String)
signal finished
signal boss_started(b: Trixsey)
var STONE := Geo.hexc("dcc498"); var STONE2 := Geo.hexc("c0a57e"); var DARK := Geo.hexc("8f7f86"); var GRASS := Geo.hexc("5fb56a"); var ROCK := Geo.hexc("b08a76"); var ROCK2 := Geo.hexc("7d6675")
var WOOD := Geo.hexc("8a5a44"); var LEAF := Geo.hexc("3f9d78"); var LEAF2 := Geo.hexc("7cc46a"); var BRONZE := Geo.hexc("c98a45"); var TEAL := Geo.hexc("2d8f95"); var CORAL := Geo.hexc("e8745a"); var GOLD := Geo.hexc("ffd766", true)
const AREAS := {"camp": ["Wayfarer's Rest", Vector3(0, 0, 0), 14.], "plaza": ["Plaza of the Broken Sun", Vector3(0, 1, -34), 17.], "cloister": ["The Fallen Cloister", Vector3(38, 1, -34), 15.6], "hall": ["Hall of Bells", Vector3(-41, 1, -34), 15.], "ledge": ["Watchman's Ledge", Vector3(-33, 2, -3), 9.6], "islet": ["Forgotten Islet", Vector3(63, 2, -26.4), 6.], "terrace": ["The Rift Terrace", Vector3(0, 2, -78), 19.2]}
const SYM := [["sun", "ffd766"], ["drop", "69c8f0"], ["leaf", "a5e36a"]]
var hero: Hero
var body := StaticBody3D.new()
var grass_mat := ShaderMaterial.new()
var here := ""
var bells: Array = []
var rung: Array = []
var bridge: Node3D; var bridge_col: CollisionShape3D
var gate: Node3D; var cage: Node3D; var weight: Node3D; var end_door: Node3D; var end_rift: MeshInstance3D
var foes := Node3D.new()
var boss: Trixsey
var ending := false
var events: RiftEvents

func _ready() -> void:
	add_child(body); add_child(foes); Rig.reserve("trixsey", 3); grass_mat.shader = load("res://shaders/grass.gdshader"); ground_mat.shader = load("res://shaders/ground.gdshader"); leaf_mat.shader = load("res://shaders/leaf.gdshader"); leaf_mat.set_shader_parameter("tex", load("res://art/leaf.png"))
	_backdrop(); _camp(); _plaza(); _cloister(); _hall(); _ledge(); _islet(); _terrace(); respawn_foes(); events = RiftEvents.new(); events.level = self; add_child(events)

# --- building blocks ---------------------------------------------------------
func _col(shape: Shape3D, x: Transform3D) -> CollisionShape3D:
	var c := CollisionShape3D.new(); c.shape = shape; c.transform = x; body.add_child(c); return c
func block(g: Geo, at: Vector3, s: Vector3, col: Color, yaw := 0., solid := true, wob := .03, taper := .985) -> void:   # at = bottom centre
	if minf(s.x, s.z) > 1.05 and s.y > .6:   # large stones: carved, slightly swollen, round-shouldered
		var b0 := Basis(Vector3.UP, yaw); var ph := at.x * 1.7 + at.z; var rows := []; var e := minf(.16, s.y * .16)
		for q in [[0., 1.05], [.10, 1.045], [.30, 1.0], [.55, .985], [.80, .99], [1. - e / s.y, .985], [1. - e * .35 / s.y, .955], [1., .90]]:
			var wv := 1. + .016 * sin(q[0] * 9. + ph); rows.append(Geo.rrect(at + Vector3(0, s.y * q[0], 0), b0 * Vector3(s.x * .5 * q[1] * wv, 0, 0), b0 * Vector3(0, 0, s.z * .5 * q[1] * wv), .52))
		g.loft(rows, col)
		for k in int(s.y / 1.5):
			var y := (k + 1.) * 1.35 + .1 * sin(ph + k)
			if y > s.y - .4: continue
			for z in [-1, 1]: g.tube([at + b0 * Vector3(-s.x * .34, y, s.z * .497 * z), at + b0 * Vector3(s.x * .12, y + .04, s.z * .500 * z), at + b0 * Vector3(s.x * .36, y - .02, s.z * .495 * z)], [.012, .026, .008], 5, STONE2 if col != STONE2 else DARK, 1., Vector3.BACK, false)
	else: g.box(Geo.at(at + Vector3(0, s.y / 2, 0), yaw), s, col, taper, true, wob)
	if solid: var b := BoxShape3D.new(); b.size = s; _col(b, Geo.at(at + Vector3(0, s.y / 2, 0), yaw))
const FLAT := [[5.2, 3.9, 1.2], [7.7, 4.6, 1.2], [6.1, 5.3, 1.8], [-6.6, 3.6, 2.6], [4.6, -43, 1.2], [-5.2, -42.4, 1.2], [8.4, -24.6, 3.2], [-8.6, -26.4, 3.2], [8.8, -41.6, 3.2], [28.6, -28.6, 2.6], [32.8, -42.4, 1.2], [44, -36, 9.5], [38.2, -37.4, 3.4], [-48.4, -30.4, 1.2], [-34.6, -27.8, 2.6], [-51.6, -34, 5.], [-45.2, -24.6, 2.6], [-46.2, -43, 2.6], [-37.8, -43, 2.6], [-41, -34, 7.], [-35.6, -40.6, 3.], [-29.8, -6.6, 1.2], [-27.6, -4.9, 1.4], [-37, -1.4, 2.6], [63.6, -25.8, 1.6]]
var paths: Array = []
var fields: Array = []          # cuttable grass: {mm, at: PackedVector3Array, c, r, big}
var ground_mat := ShaderMaterial.new()
var leaf_mat := ShaderMaterial.new()
var _lv := PackedVector3Array(); var _ln := PackedVector3Array(); var _lc := PackedColorArray(); var _lu := PackedVector2Array(); var _lw := PackedVector2Array(); var _li := PackedInt32Array()
var _ns := FastNoiseLite.new()
func _seg(x: float, z: float, q: Array) -> float: return Vector2(x, z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(x, z), Vector2(q[0], q[1]), Vector2(q[2], q[3]))) - q[4]
# How far the ground rises above its plateau: flat on paths and set pieces, rolling toward the rim.
func hill(x: float, z: float, ce: Vector3, r: float, avoid: Array) -> float:
	var k := smoothstep(.30, .80, Vector2(x - ce.x, z - ce.z).length() / r)
	for q in avoid: k *= smoothstep(.0, 3.2, _seg(x, z, q))
	for q in FLAT: k *= smoothstep(q[2] * .8, q[2] + 2.4, Vector2(x - q[0], z - q[1]).length())
	return k * (.75 + 1.0 * _ns.get_noise_2d(x * 9., z * 9.)) * minf(1.15, r * .085)
func plateau(_g: Geo, ce: Vector3, r: float, depth: float, seed_: int, grassy := 260, avoid: Array = []) -> void:
	var rn := RandomNumberGenerator.new(); rn.seed = seed_; _ns.seed = seed_ * 31; _ns.frequency = .012; var N := 72; var rows := int(r / .85); var V := PackedVector3Array(); var U := PackedVector2Array(); var I := PackedInt32Array(); var edge := []
	for i in N: var a := TAU * i / N; edge.append(r * (1. + .030 * sin(a * 3. + seed_) + .018 * sin(a * 7. + seed_ * 2.) - .012))
	for j in rows + 1:
		for i in N:
			var a := TAU * i / N; var q: float = edge[i] * pow(float(j) / rows, .92); var x := ce.x + sin(a) * q; var z := ce.z + cos(a) * q; var pw := 0.
			for s in avoid: pw = maxf(pw, 1. - smoothstep(-.9, .7, _seg(x, z, s)))
			V.append(Vector3(x, ce.y + hill(x, z, ce, r, avoid), z)); U.append(Vector2(pw, 0))
	# rounded lip, then a cliff that tapers into the sea haze
	for b in [[1.012, -.14, .12], [1.016, -.42, .40], [1.004, -.80, .62], [.985, -1.3, .92], [.965, -depth * .22, 1.], [.90, -depth * .40, 1.], [.80, -depth * .62, 1.], [.60, -depth * .84, 1.], [.30, -depth, 1.]]:
		for i in N:
			var a := TAU * i / N; var e: Vector3 = V[rows * N + i]; var kk: float = b[0] * (1. + (.050 * sin(a * 9. + b[1]) + .03 * sin(a * 17. + seed_)) * smoothstep(-1., -5., b[1])); V.append(Vector3(ce.x + (e.x - ce.x) * kk, lerpf(e.y, ce.y, smoothstep(0., -3., b[1])) + b[1], ce.z + (e.z - ce.z) * kk)); U.append(Vector2(U[rows * N + i].x, b[2]))
	var R := rows + 10; var Nn := PackedVector3Array(); Nn.resize(V.size())
	for j in R - 1:
		for i in N:
			var a := j * N + i; var b := j * N + (i + 1) % N; var c := (j + 1) * N + (i + 1) % N; var d := (j + 1) * N + i
			for t in [[a, c, b], [a, d, c]]:
				var f := (V[t[2]] - V[t[0]]).cross(V[t[1]] - V[t[0]])
				if f.length_squared() < 1e-10: continue
				var out := Vector3.UP if j < rows else (V[t[0]] - Vector3(ce.x, V[t[0]].y, ce.z))
				if f.dot(out) < 0: f = -f; t = [t[0], t[2], t[1]]
				I.append_array(t)
				for k in t: Nn[k] += f
	for i in Nn.size(): Nn[i] = Nn[i].normalized()
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = V; arr[Mesh.ARRAY_NORMAL] = Nn; arr[Mesh.ARRAY_TEX_UV] = U; arr[Mesh.ARRAY_INDEX] = I; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = ground_mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	var F := PackedVector3Array()
	for i in range(0, I.size(), 3):
		if I[i] < (rows + 6) * N: F.append_array([V[I[i]], V[I[i + 1]], V[I[i + 2]]])
	var cs := ConcavePolygonShape3D.new(); cs.backface_collision = true; cs.set_faces(F); _col(cs, Transform3D.IDENTITY); _grass(ce, r, int(grassy * 1.05), rn, avoid)
func _tuft(n_: int, hgt: float, w: float) -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n_:
		var a := i * TAU / n_ + .3 * (i % 2); var d := Vector3(sin(a), 0, cos(a)); var s := Vector3(cos(a), 0, -sin(a)) * w; var H := hgt * (.8 + .3 * (i % 3) / 2.); var b0 := d * .04; var b1 := d * .10 + Vector3(0, H * .58, 0); var b2 := d * .27 + Vector3(0, H, 0)
		for p in [b0 - s, b0 + s, b1 + s * .8, b0 - s, b1 + s * .8, b1 - s * .8, b1 - s * .8, b1 + s * .8, b2]: st.set_color(Color.WHITE); st.set_normal(Vector3.UP); st.add_vertex(p)
	return st.commit()
func _flower() -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var y := .30
	for i in 5:
		var a := i * TAU / 5.; var d := Vector3(sin(a), .25, cos(a)) * .062; var s := Vector3(cos(a), 0, -sin(a)) * .032
		for p in [Vector3(0, y, 0), Vector3(0, y, 0) + d * .7 - s, Vector3(0, y, 0) + d * .7 + s, Vector3(0, y, 0) + d * .7 - s, Vector3(0, y, 0) + d * 1.25, Vector3(0, y, 0) + d * .7 + s]: st.set_color(Color.WHITE); st.set_normal(Vector3.UP); st.add_vertex(p)
	return st.commit()
func _grass(ce: Vector3, r: float, cnt: int, rn: RandomNumberGenerator, avoid: Array) -> void:
	if cnt == 0: return
	for pass_ in 3:   # meadow, tall cuttable clumps, flowers
		var want: int = [cnt, cnt / 5, cnt / 14][pass_]; var xs := []; var at := PackedVector3Array(); var tries := 0
		while xs.size() < want and tries < want * 6:
			tries += 1; var a := rn.randf() * TAU; var q := r * .93 * sqrt(rn.randf()); var cl := Vector3(sin(a) * q, 0, cos(a) * q)
			for k in [9, 16, 4][pass_]:
				var sp: float = [1.2, .95, .9][pass_]; var p := cl + Vector3(rn.randf_range(-sp, sp), 0, rn.randf_range(-sp, sp)); var x := p.x + ce.x; var z := p.z + ce.z; var ok := Vector2(p.x, p.z).length() < r * .945
				for s in avoid:
					if _seg(x, z, s) < .45: ok = false
				if ok: var w := Vector3(x, ce.y + hill(x, z, ce, r, avoid) - .02, z); at.append(w); xs.append(Geo.at(w, rn.randf() * TAU, Vector3.ONE * rn.randf_range(.75, 1.3)))
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = [_mt0, _mt1, _mt2][pass_]; mm.instance_count = xs.size()
		for i in xs.size():
			var c: Color = [Color(.11, .44, .16).lerp(Color(.26, .60, .17), rn.randf()), Color(.20, .56, .14).lerp(Color(.42, .70, .16), rn.randf()), [Color(1., .95, .85), Color(1., .72, .25), Color(.93, .42, .55)][rn.randi() % 3]][pass_]
			mm.set_instance_transform(i, xs[i]); mm.set_instance_color(i, c)
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = grass_mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 46. + r; add_child(mi); fields.append({"mm": mm, "at": at, "c": ce, "r": r, "big": pass_ == 1})
var _mt0: Mesh = _tuft(5, .34, .034); var _mt1: Mesh = _tuft(7, .74, .046); var _mt2: Mesh = _flower()
func lighten() -> void:   # phones: thinner meadow, seen a little less far
	for f in fields:
		if not f.big: f.mm.visible_instance_count = int(f.mm.instance_count * .55); f.at = (f.at as PackedVector3Array).slice(0, f.mm.visible_instance_count)
# Whip through grass: anything in reach is cut short and may hide something.
func mow(p: Vector3, yaw: float, reach: float, full: bool) -> void:
	var cuts := 0; var sum := Vector3.ZERO; var rolls := 0
	for f in fields:
		if Vector2(p.x - f.c.x, p.z - f.c.z).length() > f.r + reach: continue
		var at: PackedVector3Array = f.at; var mm: MultiMesh = f.mm
		for i in at.size():
			var o := at[i] - p
			if o.x > reach or o.x < -reach or o.z > reach or o.z < -reach or absf(o.y) > 1.6: continue
			var r := Vector2(o.x, o.z).length()
			if r > reach or (not full and r > .7 and absf(angle_difference(yaw, atan2(o.x, o.z))) > 1.15): continue
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(.6, .16, .6)), at[i])); sum += at[i]; cuts += 1; at[i].y = -99.
			if f.big: rolls += 1
		f.at = at
	if cuts > 0:
		var c := sum / cuts + Vector3.UP * .4; Fx.burst(c, Color("8fd85a"), mini(6 + cuts / 2, 18), 5., true, 1.3); Fx.play("step", 1.7, -2)
		if rolls > 3: Loot.spill(self, c, mini(rolls / 5 + 1, 4), .34)
func pave(g: Geo, a: Vector3, b: Vector3, w: float) -> void:   # a few worn stepping stones sunk in the path
	var L := a.distance_to(b); var d := (b - a) / L; var s := d.cross(Vector3.UP); var i := .5
	while i < L:
		if g.rng.randf() < .62: var q := g.rng.randf_range(.36, .60); g.blob(Geo.at(a + d * i + s * g.rng.randf_range(-w, w) * .32 + Vector3(0, -.015, 0), g.rng.randf() * TAU), Vector3(q, .075, q * .78), STONE if g.rng.randf() < .6 else STONE2, .10, 1.2, 10, 5, Color(0, 0, 0, 0), false)
		i += g.rng.randf_range(.9, 1.5)
func _tri(g: Geo, from: int) -> void:   # exact collision for a shape just added to g
	var F := PackedVector3Array()
	for i in range(from, g.ix.size()): F.append(g.v[g.ix[i]])
	var cs := ConcavePolygonShape3D.new(); cs.backface_collision = true; cs.set_faces(F); _col(cs, Transform3D.IDENTITY)
func bridge_(g: Geo, a: Vector3, b: Vector3, w: float, broken := 0) -> void:   # gently arched, broken: 1 = far end snapped, -1 = near end snapped
	var f := (b - a) * Vector3(1, 0, 1); f = f.normalized(); var s := f.cross(Vector3.UP); var rows := []; var n_ := 13
	for i in n_:
		var k := float(i) / (n_ - 1); var p := a.lerp(b, k) + Vector3.UP * (.34 * sin(k * PI) if broken == 0 else 0.); var th := .42 + .55 * pow(absf(k * 2. - 1.), 2.); var ww := w / 2
		if (broken == 1 and k > .72) or (broken == -1 and k < .28): ww *= .78 + .2 * sin(i * 5.); th = .42
		rows.append(Geo.rrect(p - Vector3.UP * th * .5, s * ww, Vector3.UP * th * .5, .22))
	var from := g.ix.size(); g.loft(rows, STONE); _tri(g, from)
	for i in int(a.distance_to(b) / 1.5) + 1:
		for q in [-1, 1]:
			var k := i * 1.5 / a.distance_to(b)
			if k > 1. or g.rng.randf() < .25: continue
			g.blob(Geo.at(a.lerp(b, k) + s * q * (w / 2 - .20) + Vector3(0, .16 + (.34 * sin(k * PI) if broken == 0 else 0.), 0), atan2(f.x, f.z)), Vector3(.24, .30 + g.rng.randf() * .14, .58), STONE2, .07, 1., 10, 6)
	for t in ([.25, .75] if broken == 0 else [.35]):
		var c := a.lerp(b, t) - Vector3(0, .5, 0); var P := []
		for i in 7: var k := i / 6.; P.append(Geo.rrect(c - Vector3.UP * 17. * k, s * w * (.34 + .14 * k * k + .12 * pow(1. - k, 6.)), f * (.6 + .5 * k * k + .5 * pow(1. - k, 5.)), .5))
		g.loft(P, DARK)
func pillar(g: Geo, at: Vector3, h: float, r := .55, broken := false) -> void:
	g.lathe(Geo.at(at, g.rng.randf()), [Vector2(r * 1.42, -.5), Vector2(r * 1.42, .16), Vector2(r * 1.30, .27), Vector2(r * 1.16, .31), Vector2(r * 1.24, .40), Vector2(r * 1.14, .50), Vector2(r * .98, .60)], 16, STONE2); var tilt := Basis(Vector3(g.rng.randf_range(-1, 1), 0, g.rng.randf_range(-1, 1)).normalized(), .035 if broken else .012); var x := Transform3D(tilt, at); var prof := []
	for i in 9: var k := i / 8.; prof.append(Vector2(r * (1. - .13 * k + .03 * sin(k * PI)), lerpf(.52, h - .22, k)))
	if broken: prof.append_array([Vector2(r * .62, h - .05), Vector2(r * .25, h + .10), Vector2(0, h + .12)])
	else: prof.append_array([Vector2(r * .98, h - .16), Vector2(r * 1.24, h - .02), Vector2(r * 1.34, h + .10), Vector2(r * 1.34, h + .22), Vector2(r * 1.2, h + .30), Vector2(0, h + .32)])
	g.lathe(x, prof, 16, STONE)
	for i in 8: var a := TAU * i / 8.; var d := Vector3(sin(a), 0, cos(a)); g.tube([x * (d * r * .955 + Vector3(0, .75, 0)), x * (d * r * .93 + Vector3(0, h * .5, 0)), x * (d * r * .85 + Vector3(0, h - .5, 0))], [.035, .045, .03], 5, STONE2, 1., Vector3.RIGHT, false)
	if g.rng.randf() < .55:   # climbing vine
		var p := []; var rr := []; var ph := g.rng.randf() * 6.
		for i in 14: var k := i / 13.; var a := ph + k * 7.; p.append(x * Vector3(sin(a) * r * 1.03, .3 + k * h * .72, cos(a) * r * 1.03)); rr.append(.05 * (1. - k * .7))
		g.tube(p, rr, 5, LEAF)
		for i in range(1, 13, 2): _leafcard(p[i], ((p[i] as Vector3) - at) * Vector3(1, 0, 1), .30, LEAF2, g.rng)
	var c := CylinderShape3D.new(); c.radius = r * 1.1; c.height = h + .3; _col(c, Geo.at(at + Vector3(0, h / 2 + .15, 0)))
func arch(g: Geo, at: Vector3, yaw: float, w: float, h: float) -> void:   # one sweeping piece of carved stone
	var b := Basis(Vector3.UP, yaw); var rows := []; var W := w / 2; var P := []
	for i in 5: P.append([Vector3(-W, lerpf(-.4, h, i / 4.), 0), Vector3.UP])
	for i in range(1, 16): var a := PI - PI * i / 16.; P.append([Vector3(cos(a) * W, h + sin(a) * W * .86, 0), Vector3(sin(a), -cos(a), 0)])
	for i in 5: P.append([Vector3(W, lerpf(h, -.4, i / 4.), 0), Vector3.DOWN])
	for i in P.size():
		var t: Vector3 = (P[i][1] as Vector3).normalized(); var nn := Vector3(-t.y, t.x, 0); var fl := 1. + .32 * smoothstep(.9, -.2, (P[i][0] as Vector3).y); var wob := 1. + .05 * sin(i * 2.7 + at.x); rows.append(Geo.rrect(at + b * (P[i][0] as Vector3), b * nn * .46 * fl * wob, b * Vector3(0, 0, .54 * fl), .40))
	g.loft(rows, STONE, Color(0, 0, 0, 0)); 
	for q in [-1, 1]: g.box(Transform3D(b * Basis(Vector3.BACK, 0), at + b * Vector3(W * q, h, 0)), Vector3(1.22, .30, 1.36), STONE2); var c := CylinderShape3D.new(); c.radius = .62; c.height = h + 1.; _col(c, Geo.at(at + b * Vector3(W * q, h / 2, 0)))
	for i in 7: var a := lerpf(.35, PI - .35, i / 6.); g.tube([at + b * Vector3(cos(a) * (W - .30), h + sin(a) * (W * .86 - .30), .56), at + b * Vector3(cos(a) * (W + .30), h + sin(a) * (W * .86 + .30), .56)], [.035, .035], 5, STONE2, 1., Vector3.BACK, false)
	g.box(Transform3D(b, at + b * Vector3(0, h + W * .86 + .06, 0)), Vector3(.62, 1.14, 1.28), CORAL, 1.25, true, 0., .4)
	for i in 26: var a := g.rng.randf_range(.2, 2.2); _leafcard(at + b * Vector3(cos(a) * (W + .35), h + sin(a) * (W * .86 + .35) + g.rng.randf_range(-.3, .15), g.rng.randf_range(-.5, .5)), Vector3(cos(a), 1.2, g.rng.randf_range(-1, 1)), .48, LEAF if i % 2 else LEAF2, g.rng)
func wall(g: Geo, a: Vector3, b: Vector3, h: float, ruin := .5) -> void:   # weathered wall with a soft, crumbling top
	var d := (b - a); var L := d.length(); d /= L; var s := d.cross(Vector3.UP); var yaw := atan2(d.x, d.z); var n_ := maxi(5, int(L / .55)); var rows := []; var ph := g.rng.randf() * 9.; var H := []
	for i in n_ + 1:
		var k := float(i) / n_; var hh := h * (1. - ruin * clampf(.42 + .40 * sin(k * 5.2 + ph) + .20 * sin(k * 13. + ph * 2.), 0., 1.)) * (.62 + .38 * smoothstep(0., .12, minf(k, 1. - k))); H.append(hh)
		var p := a + d * L * k + s * .07 * sin(k * 9. + ph); rows.append(Geo.rrect(p + Vector3.UP * (hh - .6) / 2., s * (.46 + .05 * sin(i * 1.7)), Vector3.UP * (hh + .6) / 2., .30))
	g.loft(rows, STONE, LEAF2.lerp(STONE, .35))
	for i in int(L * h * .55):   # a scatter of raised bricks, the rest is smooth plaster
		var k := g.rng.randf_range(.05, .95); var hh: float = H[int(k * n_)]; var y := g.rng.randf_range(.3, maxf(.4, hh - .5)); var q := 1. if g.rng.randf() < .5 else -1.; g.box(Geo.at(a + d * L * k + Vector3.UP * y + s * (.44 * q + .07 * sin(k * 9. + ph)), yaw), Vector3(.16, .30, g.rng.randf_range(.5, .85)), STONE2, 1., false, .02, .5)
	for i in range(0, n_, 2): var bs := BoxShape3D.new(); var hh: float = maxf(H[i], H[mini(i + 2, n_)]); bs.size = Vector3(.95, hh + (3. if hh > 2.4 else 0.), L / n_ * 2.1); _col(bs, Geo.at(a + d * L * minf(1., (i + 1.) / n_) + Vector3(0, bs.size.y / 2, 0), yaw))
	for i in int(L * 1.6): var k := g.rng.randf(); var hh: float = H[int(k * n_)]; _leafcard(a + d * L * k + Vector3.UP * (hh - g.rng.randf() * .35) + s * g.rng.randf_range(-.5, .5), Vector3(g.rng.randf_range(-1, 1), 1.2, g.rng.randf_range(-1, 1)), .42, LEAF if i % 2 else LEAF2, g.rng)
func _leafcard(at: Vector3, nn: Vector3, s: float, col: Color, rn: RandomNumberGenerator, sway := .4) -> void:
	nn = nn.normalized(); var f := (nn + Vector3(rn.randf_range(-.55, .55), rn.randf_range(-.55, .55), rn.randf_range(-.55, .55))).normalized(); var u := f.cross(Vector3(.3, 1, .2)).normalized().rotated(f, rn.randf() * TAU); var w := f.cross(u); var b := _lv.size()
	for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: _lv.append(at + (u * q[0] + w * q[1]) * s); _ln.append(nn); _lc.append(col); _lu.append(Vector2(q[0] * .5 + .5, q[1] * .5 + .5)); _lw.append(Vector2(sway, 0))
	_li.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
func tree(g: Geo, at: Vector3, s := 1.) -> void:
	var l := Vector3(g.rng.randf_range(-.6, .6), 0, g.rng.randf_range(-.6, .6)) * s; var top := at + l * 1.4 + Vector3(0, 3.3, 0) * s
	g.tube([at - Vector3(0, .5, 0), at + Vector3(0, .12, 0) * s, at + Vector3(0, .7, 0) * s + l * .1, at + l * .8 + Vector3(0, 1.8, 0) * s, top], [.62 * s, .40 * s, .25 * s, .20 * s, .11 * s], 10, WOOD)
	for i in 4: var a := i * 1.57 + g.rng.randf() * .7; var d := Vector3(sin(a), 0, cos(a)); g.tube([at + Vector3(0, .35, 0) * s, at + d * .5 * s + Vector3(0, .08, 0), at + d * .95 * s - Vector3(0, .22, 0)], [.17 * s, .13 * s, .03], 7, WOOD)
	for i in 2: var a := i * 3. + g.rng.randf(); g.tube([at + l * .8 + Vector3(0, 1.9, 0) * s, top + Vector3(sin(a) * .9, -.35, cos(a) * .9) * s], [.13 * s, .05 * s], 7, WOOD)
	var warm := g.rng.randf() < .22; var c1 := Geo.hexc("2f8f5f") if not warm else Geo.hexc("d9853b"); var c2 := Geo.hexc("56b04f") if not warm else Geo.hexc("eeb04a")
	for q in 5:
		var a := q * 1.257 + g.rng.randf() * .5; var o := (Vector3(0, .75, 0) if q == 0 else Vector3(sin(a) * 1.02, .05 + .25 * (q % 2), cos(a) * 1.02)) * s; var R := (1.12 if q == 0 else .92) * s; g.ball(Geo.at(top + o), Vector3(R * .78, R * .62, R * .78), Color(c1.r * .72, c1.g * .72, c1.b * .85), 10, 7, false)
		for i in 26: var y := 1. - (i + .5) / 26. * 1.7; var rr := sqrt(1. - y * y); var th := i * 2.39996; var d := Vector3(cos(th) * rr, y, sin(th) * rr); _leafcard(top + o + d * Vector3(R, R * .80, R) * .86, d + o * .35 / s + Vector3(0, .25, 0), .52 * s, c1.lerp(c2, clampf(d.y * .5 + .5, 0., 1.)), g.rng, 1.)
	var c := CylinderShape3D.new(); c.radius = .30 * s; c.height = 3 * s; _col(c, Geo.at(at + Vector3(0, 1.5 * s, 0)))
func _leaves() -> void:   # every leaf in the world is one mesh per region, drawn in a single go
	if _lv.is_empty(): return
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _lv; a[Mesh.ARRAY_NORMAL] = _ln; a[Mesh.ARRAY_COLOR] = _lc; a[Mesh.ARRAY_TEX_UV] = _lu; a[Mesh.ARRAY_TEX_UV2] = _lw; a[Mesh.ARRAY_INDEX] = _li; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = leaf_mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	_lv = PackedVector3Array(); _ln = PackedVector3Array(); _lc = PackedColorArray(); _lu = PackedVector2Array(); _lw = PackedVector2Array(); _li = PackedInt32Array()
func symbol(g: Geo, x: Transform3D, k: int, s: float) -> void:   # flat glyphs: sun, drop, leaf
	var col := Geo.hexc(SYM[k][1], true)
	match k:
		0:
			g.ball(x, Vector3(.26, .26, .05) * s, col, 14, 8, false)
			for i in 8: g.box(x * Transform3D(Basis(Vector3.BACK, i * PI / 4), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, .42 * s, 0)), Vector3(.10, .18, .05) * s, col, .3, false)
		1: g.lathe(x * Transform3D(Basis.from_scale(Vector3(1, 1, .2)), Vector3(0, -.32 * s, 0)), [Vector2(0, 0), Vector2(.2, .05) * s, Vector2(.28, .2) * s, Vector2(.2, .42) * s, Vector2(.08, .62) * s, Vector2(0, .8) * s], 14, col, false)
		2:
			for q in [-1, 1]: g.ball(x * Transform3D(Basis(Vector3.BACK, .6 * q), Vector3(-.15 * q, .10, 0) * s), Vector3(.13, .34, .05) * s, col, 10, 8, false)
			g.box(x * Transform3D(Basis.IDENTITY, Vector3(0, -.28, 0) * s), Vector3(.07, .4, .05) * s, col, 1., false)
func prop(at: Vector3, prompt: String, use: Callable, strike := Callable(), reach := 2.4) -> Prop:
	var p := Prop.new(); p.prompt = prompt; p.on_use = use; p.on_strike = strike; p.reach = reach; p.position = at; add_child(p); return p
func ring(at: Vector3) -> void:   # hook post hanging from a floating stone
	var n3 := Node3D.new(); n3.position = at; add_child(n3); n3.add_to_group("ring"); var g := Geo.new(3); g.rock(Vector3(0, 1.5, 0), Vector3(.9, .65, .9), STONE2); g.tube([Vector3(0, 1.1, 0), Vector3(0, .45, 0)], [.05, .05], 6, BRONZE); var p := []; var r := []
	for i in 15: var a := TAU * i / 14.; p.append(Vector3(sin(a) * .42, cos(a) * .42, 0)); r.append(.085)
	g.tube(p, r, 7, GOLD, 1., Vector3.BACK); g.commit(n3, Geo.cel(), .016)
static var _fl: ArrayMesh
static func flames() -> ArrayMesh:   # a crown of fire for a unit puddle
	if _fl == null:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n_ := 26
		for i in n_:
			var a := TAU * i / n_ + .13 * (i % 3); var R := .82 if i % 3 else .50; var ce := Vector3(sin(a), 0, cos(a)) * R; var hh := [1.0, .55, .78, .45, .88][i % 5] as float; var w := .10 + hh * .20
			for k in 2:
				var s := Vector3(cos(a + k * 1.57), 0, -sin(a + k * 1.57)) * w; st.set_color(Color(i / 40., 0, 0))
				for q in [[-1, 0, 0, 1], [1, 0, 1, 1], [1, 1, 1, 0], [-1, 0, 0, 1], [1, 1, 1, 0], [-1, 1, 0, 0]]: st.set_uv(Vector2(q[2], q[3])); st.add_vertex(ce + s * q[0] + Vector3(0, hh * q[1], 0))
		_fl = st.commit()
	return _fl
static func fire(r: float) -> MeshInstance3D:
	var f := MeshInstance3D.new(); f.mesh = flames(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/flame.gdshader"); f.material_override = m; f.scale = Vector3(r, 1.15 + r * .30, r); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return f
func rift(at: Vector3, r: float, up := false) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * r * 2.; m.mesh = q; var s := ShaderMaterial.new(); s.shader = load("res://shaders/rift.gdshader"); m.material_override = s; add_child(m); m.position = at + Vector3(0, .13, 0) * float(not up)
	if not up: m.rotation = Vector3(-PI / 2, at.x, 0); m.set_meta("r", r); m.add_to_group("rift"); var f := fire(r); add_child(f); f.position = m.position
	return m
# A twisted dead branch reaching over a gap, wrapped in old rope: whip it and swing.
func branch(root_: Vector3, tip: Vector3) -> void:
	var g := Geo.new(int(tip.x) + 90); var p := []; var r := []; var mid := Vector3(root_.x, tip.y + .9, root_.z)
	for i in 14: var k := i / 13.; p.append(root_ * (1. - k) * (1. - k) + mid * 2. * k * (1. - k) + tip * k * k + Vector3(sin(k * 11.) * .16, 0, cos(k * 9.) * .16) * (1. - k * .5)); r.append(lerpf(.62, .17, pow(k, .7)) * (1. + .10 * sin(i * 2.3)))
	g.tube(p, r, 11, WOOD); var d := ((tip - root_) * Vector3(1, 0, 1)).normalized()
	g.tube([p[8], (p[8] as Vector3) + Vector3(-d.z, .9, d.x) * 1.1, (p[8] as Vector3) + Vector3(-d.z, 1.3, d.x) * 1.7], [.17, .09, .02], 7, WOOD); g.tube([p[10], (p[10] as Vector3) + Vector3(d.z, .7, -d.x), (p[10] as Vector3) + Vector3(d.z * 1.8, .8, -d.x * 1.8)], [.14, .07, .02], 7, WOOD); g.tube([tip, tip + d * .9 + Vector3(0, .25, 0), tip + d * 1.6 + Vector3(0, .1, 0)], [.17, .09, .02], 8, WOOD)
	for i in 3: var c := tip - d * (.02 + i * .11); g.tube([c + Vector3(0, .2, 0), c + Vector3(-d.z, 0, d.x) * .2, c - Vector3(0, .2, 0), c - Vector3(-d.z, 0, d.x) * .2, c + Vector3(0, .2, 0)], [.05, .05, .05, .05, .05], 6, Geo.hexc("f3d9a0"), 1., d)
	g.box(Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), tip - Vector3(0, .62, 0)), Vector3(.05, .75, .30), CORAL, .5, true, 0., .3); done(g)
	for i in 14: _leafcard((p[13] as Vector3) + Vector3(randf_range(-1, 1), randf_range(.1, .6), randf_range(-1, 1)), Vector3.UP, .34, LEAF2, g.rng)
	var n3 := Node3D.new(); n3.position = tip; add_child(n3); n3.add_to_group("swing")
func crate(at: Vector3, kind := "crate", yaw := 0.) -> void:
	var b := Breakable.new(); b.kind = kind; b.position = at; b.rotation.y = yaw; add_child(b)
func stash(ce: Vector3, list: Array) -> void:
	for q in list: crate(ce + Vector3(q[1], q[3] if q.size() > 3 else 0., q[2]), q[0], q[1] * 2.3 + q[2])
func lantern(g: Geo, at: Vector3) -> void:
	block(g, at, Vector3(1.1, .5, 1.1), STONE2); g.tube([at + Vector3(0, .5, 0), at + Vector3(0, 2.2, 0)], [.13, .09], 7, BRONZE); g.lathe(Geo.at(at + Vector3(0, 2.2, 0)), [Vector2(.1, 0), Vector2(.3, .06), Vector2(.3, .12)], 6, BRONZE); g.lathe(Geo.at(at + Vector3(0, 2.3, 0)), [Vector2(.2, 0), Vector2(.26, .2), Vector2(.2, .42)], 6, GOLD); g.lathe(Geo.at(at + Vector3(0, 2.7, 0)), [Vector2(.36, 0), Vector2(.2, .16), Vector2(0, .34)], 6, TEAL)
	var l := OmniLight3D.new(); l.light_color = Color("ffd27a"); l.light_energy = .8; l.omni_range = 5.; l.position = at + Vector3(0, 2.5, 0); add_child(l)
func done(g: Geo) -> void:
	if g.v.size(): g.commit(self, Geo.cel(1., 0.), .017)
	_leaves()

# --- places --------------------------------------------------------------------
func _backdrop() -> void:
	var s := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 700; sm.height = 1400; s.mesh = sm; var m := ShaderMaterial.new(); m.shader = load("res://shaders/sky.gdshader"); s.material_override = m; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.position.y = -14; add_child(s)
	var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(1500, 1500); w.mesh = pm; m = ShaderMaterial.new(); m.shader = load("res://shaders/sea.gdshader"); w.material_override = m; w.position.y = -16; add_child(w)
	var g := Geo.new(77)
	for i in 16:
		var a := TAU * i / 16. + g.rng.randf() * .3; var r := g.rng.randf_range(130, 260); var h := g.rng.randf_range(14, 46); var p := Vector3(sin(a) * r, -16, cos(a) * r - 35); g.rock(p + Vector3(0, h * .20, 0), Vector3(g.rng.randf_range(12, 26), h * .80, g.rng.randf_range(12, 26)), ROCK2 if i % 2 else ROCK, GRASS); g.rock(p + Vector3(9, 0, 4), Vector3(15, h * .4, 13), ROCK, GRASS)
		if i % 4 == 1:   # ruined aqueduct towers on the horizon
			for k in 4: g.box(Geo.at(p + Vector3(k * 13 - 20, h * .8 + 6, 0)), Vector3(4, 34 - 5 * (k % 3), 4), STONE2, .85)
			g.box(Geo.at(p + Vector3(-7, h * .8 + 20, 0)), Vector3(28, 3, 4.4), STONE2)
	g.commit(self, Geo.cel(1., 0.), .05, false)
	var q := rift(Vector3(-24, 74, -330), 46, true); q.scale = Vector3(.55, 1.5, 1); q.rotation.z = .3   # the first Rift, always visible to the north

func _camp() -> void:
	var g := Geo.new(11); plateau(g, Vector3(0, 0, 0), 12.5, 15, 1, 700, [[0, 6, 0, -12, 2.1], [0, 0, -12, -1, 1.6], [3.5, 1, 3.5, 1, 2.]]); pave(g, Vector3(0, .0, 6), Vector3(0, .0, -11.5), 3.2); pave(g, Vector3(-2, 0, -.5), Vector3(-11.4, 0, -1.4), 2.2)
	lantern(g, Vector3(3.6, 0, .6)); prop(Vector3(3.6, .8, .6), "Rest", _rest, Callable(), 2.6)
	# someone's camp, left mid-supper
	block(g, Vector3(6.6, 0, 3.4), Vector3(1.9, .4, .6), WOOD, .5); block(g, Vector3(4.6, 0, 5.4), Vector3(1.9, .4, .6), WOOD, 1.8); g.lathe(Geo.at(Vector3(6.1, 0, 5.3)), [Vector2(.2, .32), Vector2(.38, .45), Vector2(.38, .75), Vector2(.3, .75), Vector2(.28, .62), Vector2(0, .6)], 10, DARK)
	for i in 5: var a := i * 1.256; g.tube([Vector3(6.1, .05, 5.3) + Vector3(sin(a), 0, cos(a)) * .55, Vector3(6.1, .28, 5.3)], [.07, .05], 5, WOOD)
	for t in [[8.6, 6.2, 1.1], [-8.4, 5.4, 1.25], [-5.2, 8.6, .95], [9.6, -3.2, .9]]: tree(g, Vector3(t[0], 0, t[1]), t[2])
	g.box(Transform3D(Basis(Vector3.UP, .6) * Basis(Vector3.RIGHT, .72), Vector3(-6.1, 1.05, 2.8)), Vector3(3., .06, 2.5), CORAL, 1.); g.box(Transform3D(Basis(Vector3.UP, .6) * Basis(Vector3.RIGHT, -.72), Vector3(-7.1, 1.05, 4.35)), Vector3(3., .06, 2.5), CORAL, 1.)
	var bs := BoxShape3D.new(); bs.size = Vector3(3, 2, 3.2); _col(bs, Geo.at(Vector3(-6.6, 1, 3.6), .6))
	arch(g, Vector3(0, 0, -9.5), 0., 4.6, 3.2); wall(g, Vector3(3.2, 0, -9.6), Vector3(8.2, 0, -8.6), 2.6, .7); wall(g, Vector3(-3.2, 0, -9.6), Vector3(-7.6, 0, -8.8), 2.2, .7)
	bridge_(g, Vector3(0, -.10, -10.6), Vector3(0, .95, -17.4), 4.); done(g)
	stash(Vector3.ZERO, [["crate", 4.2, -4.4], ["crate", 5.2, -4.0], ["barrel", 4.7, -3.0], ["pot", -3.2, 5.0], ["pot", -2.5, 5.7], ["pot", 2.2, -7.4]])
	Rig.statue("cheer", self, Vector3(5.2, 0, 3.9), -2.4, 1.08); Rig.statue("hurt", self, Vector3(7.7, 0, 4.6), -2.0, .8)

func _plaza() -> void:
	var g := Geo.new(22); var c := Vector3(0, 1, -34); plateau(g, c, 17, 20, 2, 900, [[0, -18, 0, -51, 2.6], [-17, -34, 17, -34, 2.6], [0, -34, 0, -34, 6.6]])
	for z in [[Vector3(0, 1, -18), Vector3(0, 1, -28)], [Vector3(0, 1, -40), Vector3(0, 1, -51)]]: pave(g, z[0], z[1], 4.4)
	for q in [-1, 1]: pave(g, Vector3(6 * q, 1, -34), Vector3(16.6 * q, 1, -34), 4.4)
	for r in 3:   # worn mosaic rings
		var R := 2.6 + r * 1.35; var n_ := 14 + r * 6
		for i in n_: var a := TAU * i / n_; if g.rng.randf() < .92: g.box(Geo.at(c + Vector3(sin(a), 0, cos(a)) * R, a), Vector3(TAU * R / n_ * .93, .12, 1.22), [STONE, TEAL, STONE2][(r + i % 2) % 3], .97, false)
	# the broken sun: a giant bronze ring snapped in two
	g.lathe(Geo.at(c), [Vector2(2.35, -.3), Vector2(2.35, .30), Vector2(2.22, .42), Vector2(1.85, .46), Vector2(1.80, .82), Vector2(1.68, .92), Vector2(1.25, .96), Vector2(1.18, 1.52), Vector2(1.05, 1.66), Vector2(0, 1.70)], 28, STONE2); var cy := CylinderShape3D.new(); cy.radius = 2.2; cy.height = 1.7; _col(cy, Geo.at(c + Vector3(0, .85, 0))); var p := []; var rr := []
	for i in 19: var a := lerpf(-2.3, 1.7, i / 18.); p.append(c + Vector3(sin(a) * 2.6, 4.6 + cos(a) * 2.6, sin(a) * .5)); rr.append(.30)
	g.tube(p, rr, 8, BRONZE)
	for i in 7: var a := lerpf(-2.0, 1.4, i / 6.); g.tube([c + Vector3(sin(a) * 2.8, 4.6 + cos(a) * 2.8, sin(a) * .5), c + Vector3(sin(a) * 3.7, 4.6 + cos(a) * 3.7, sin(a) * .6)], [.22, .03], 6, BRONZE)
	g.tube([c + Vector3(6.6, .1, 5.6), c + Vector3(7.6, .9, 6.6), c + Vector3(9.0, .9, 6.7), c + Vector3(10, .1, 5.9)], [.3, .3, .3, .3], 8, BRONZE)
	for i in 8:
		var a := TAU * (i + .5) / 8; pillar(g, c + Vector3(sin(a), 0, cos(a)) * 12.6, [5., 3., 5., 5., 2.2, 5., 3.6, 5.][i], .6, i in [1, 4, 6])
	for t in [[-10.5, -24, 1.2], [11, -44, 1.15], [-11.5, -45, 1.]]: tree(g, Vector3(t[0], 1, t[1]), t[2])
	block(g, Vector3(0, .1, -50.2), Vector3(5.4, .95, 3.4), STONE); arch(g, Vector3(0, 1, -47.6), 0., 5., 3.4)
	bridge_(g, Vector3(15.4, .90, -34), Vector3(18.0, 1, -34), 3.8, 1); bridge_(g, Vector3(24.0, 1, -34), Vector3(27.4, .88, -34), 3.8, -1); bridge_(g, Vector3(-15.0, .88, -34), Vector3(-28.8, .88, -34), 3.8)
	# bronze gatehouse on the west bridge
	for q in [-1, 1]: block(g, Vector3(-22, 1, -34 + 3.3 * q), Vector3(1.7, 5.6, 3.4), STONE)
	block(g, Vector3(-22, 5., -34), Vector3(1.8, 1.7, 3.6), STONE2); symbol(g, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-21.05, 5.8, -34)), 0, 1.3); done(g)
	gate = Node3D.new(); gate.position = Vector3(-22, 1, -34); add_child(gate); g = Geo.new(5)
	for i in 6: g.box(Geo.at(Vector3(0, 2, -1.45 + i * .58)), Vector3(.24, 4, .5), BRONZE if i % 2 else Geo.hexc("a86c3a"))
	g.box(Geo.at(Vector3(.16, 2, 0)), Vector3(.2, .4, 3.2), DARK); g.ball(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(.25, 2, 0)), Vector3(.36, .12, .36), GOLD, 12, 6); g.commit(gate, Geo.cel(), .016)
	var bs := BoxShape3D.new(); bs.size = Vector3(.6, 4, 3.6); var gc := _col(bs, Geo.at(Vector3(-22, 3, -34))); gate.set_meta("col", gc)
	var gp := prop(Vector3(-21, 2, -34), "Open", _gate, Callable(), 2.8); gate.set_meta("prop", gp)
	if G.flag("gate"): gate.position.y = -3.4; gc.disabled = true; gp.enabled = false
	Rig.statue("hurt", self, Vector3(4.6, 1, -43), PI, 1.05); Rig.statue("roll", self, Vector3(-5.2, 1, -42.4), 2.6, 1.); rift(Vector3(8.4, 1, -24.6), 1.7); branch(Vector3(21.2, -9, -39.6), Vector3(21, 6.9, -34)); branch(Vector3(17.6, -8, -21.4), Vector3(13.4, 7.0, -19.2)); _cache()
	stash(Vector3(0, 1, -34), [["pot", 4.4, 13.2], ["pot", 5.2, 12.6], ["crate", -4.6, 13.0], ["barrel", 12.2, 2.8], ["crate", 12.6, 4.0], ["pot", -12.4, 3.4], ["pot", -12.6, 4.4], ["barrel", -11.4, -4.2], ["crate", 3.8, -12.6]]); ring(Vector3(0, 7.6, -56))

func _cache() -> void:   # small treasure ledge reached only by swinging
	var g := Geo.new(71); var c := Vector3(17.4, 1.4, -14.6); plateau(g, c, 3.6, 13, 9, 90, []); done(g); stash(c, [["crate", .9, .5], ["crate", -.3, 1.3], ["barrel", 1.3, -1.0], ["gold", .3, -.3]])
func _cloister() -> void:
	var g := Geo.new(33); var c := Vector3(38, 1, -34); plateau(g, c, 13.5, 18, 3, 520, [[25, -34, 44, -34, 2.2]]); pave(g, Vector3(26, 1, -34), Vector3(44, 1, -34), 3.4)
	wall(g, c + Vector3(-7, 0, -10), c + Vector3(7.5, 0, -10), 4.8, .5); wall(g, c + Vector3(-7.5, 0, 10), c + Vector3(3, 0, 10), 3.4, .7)
	for i in 4: pillar(g, c + Vector3(-7 + i * 4.2, 0, -6.8), [4.4, 4.4, 2.6, 4.4][i], .45, i == 2); 
	for i in 3: pillar(g, c + Vector3(-7 + i * 4.2, 0, 7.2), [2.2, 4.4, 4.4][i], .45, i == 0)
	g.box(Geo.at(c + Vector3(-4.9, 5.0, -6.8)), Vector3(5.6, .6, 1.2), STONE2)
	# climb: three stepped blocks to the reliquary ledge
	block(g, c + Vector3(6.4, 0, 5.4), Vector3(3., 1.2, 3.), STONE2); block(g, c + Vector3(9.4, 0, 3.2), Vector3(3.2, 2.4, 3.2), STONE); block(g, c + Vector3(9.8, 0, -.8), Vector3(3.2, 3.5, 3.), STONE2); block(g, c + Vector3(8.4, 0, -5.2), Vector3(5.4, 4.5, 4.4), STONE)
	for q in [-1, 1]: g.box(Geo.at(c + Vector3(8.4 + q * 1.7, 3.1, -2.96)), Vector3(.9, 2.4, .06), CORAL if q > 0 else TEAL, 1., false)
	g.tube([c + Vector3(-3, .4, 3.4), c + Vector3(1.2, .4, 4.4)], [.45, .42], 10, STONE); tree(g, c + Vector3(-10.2, 0, -4.6), 1.05); tree(g, c + Vector3(1, 0, 11), .9)
	block(g, Vector3(49.6, .1, -26.4), Vector3(2.8, .95, 3), STONE); done(g); stash(c, [["pot", -5.6, 5.0], ["pot", -4.8, 5.6], ["pot", -4.6, 6.6], ["crate", -5.4, -4.6], ["barrel", -1.2, -5.0], ["pot", 9.6, -5.6, 4.5], ["crate", 5.0, -6.4]]); rift(c + Vector3(-9.4, 0, 5.4), 1.7); Rig.statue("taunt", self, c + Vector3(-5.2, 0, -8.4), .3, .9)
	_chest(c + Vector3(8.4, 4.5, -5.8)); ring(Vector3(54.2, 7.0, -26.4))
func _chest(at: Vector3) -> void:
	var n3 := Node3D.new(); n3.position = at; add_child(n3); var g := Geo.new(6); g.box(Geo.at(Vector3(0, .32, 0)), Vector3(1.25, .64, .8), WOOD); 
	for q in [-1, 1]: g.box(Geo.at(Vector3(.45 * q, .33, 0)), Vector3(.14, .68, .86), BRONZE)
	g.commit(n3, Geo.cel(), .014); var lid := Node3D.new(); lid.position = Vector3(0, .64, -.4); n3.add_child(lid); g = Geo.new(7); g.lathe(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(.62, 0, .4)), [Vector2(0, 0), Vector2(.4, .01), Vector2(.4, 1.23), Vector2(0, 1.24)], 12, WOOD); g.box(Geo.at(Vector3(0, .05, .82)), Vector3(.2, .28, .08), GOLD); g.commit(lid, Geo.cel(), .014)
	var p := prop(at + Vector3(0, .5, .3), "Open", Callable(), Callable(), 2.2)
	if G.flag("key"): lid.rotation.x = -1.8; p.enabled = false; return
	p.on_use = func() -> void:
		p.enabled = false; create_tween().tween_property(lid, "rotation:x", -1.8, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); G.set_flag("key"); _cheer("key"); say.emit("Bronze Key! Something with a sun on it is locked to the west.")

func _hall() -> void:
	var g := Geo.new(44); var c := Vector3(-41, 1, -34); plateau(g, c, 14.5, 18, 4, 420, [[-28, -34, -41, -34, 2.4], [-41, -34, -41, -34, 5.4], [-41, -34, -38, -20, 1.8]])
	pave(g, Vector3(-28, 1, -34), Vector3(-36, 1, -34), 3.4); pave(g, Vector3(-41, 1, -30), Vector3(-38.2, 1, -20), 2.2)
	for i in 3:
		for k in 12 + i * 5: var n_ := 12 + i * 5; var a := TAU * k / n_; var R := 1.6 + i * 1.3; g.box(Geo.at(c + Vector3(sin(a), 0, cos(a)) * R, a), Vector3(TAU * R / n_ * .93, .12, 1.18), STONE if (k + i) % 3 else TEAL, .97, false)
	# back wall with the bell-ringers' mural: sun, drop, leaf
	wall(g, c + Vector3(-11.4, 0, -6.5), c + Vector3(-11.4, 0, 6.5), 6, .12); block(g, c + Vector3(-10.7, .8, 0), Vector3(.4, 3.4, 8.6), Geo.hexc("33526e"), 0., true, 0., 1.)
	for i in 3: symbol(g, Transform3D(Basis(Vector3.UP, PI / 2), c + Vector3(-10.42, 2.7, 2.7 - i * 2.7)), i, 1.55)
	for i in 2: g.box(Transform3D(Basis(Vector3.RIGHT, PI / 4), c + Vector3(-10.44, 2.65, 1.35 - i * 2.7)), Vector3(.05, .3, .3), STONE, 1., false)
	for q in [-1, 1]: pillar(g, c + Vector3(-8.6, 0, 6.2 * q), 5.2, .55); pillar(g, c + Vector3(8.6, 0, 6.4 * q), 5.2, .55, q > 0)
	var order := [2, 0, 1]   # bell positions, left to right as you walk in
	for i in 3:
		var at: Vector3 = c + [Vector3(-4.2, 0, 9.0), Vector3(-5.2, 0, -9.0), Vector3(3.2, 0, -9.0)][i]; var yaw: float = [PI, 0., 0.][i]; var b := Basis(Vector3.UP, yaw); var k: int = order[i]
		for q in [-1, 1]: block(g, at + b * Vector3(1.15 * q, 0, 0), Vector3(.45, 3.1, .45), WOOD)
		g.box(Transform3D(b, at + Vector3(0, 3.2, 0)), Vector3(3.2, .4, .5), WOOD); g.box(Transform3D(b, at + b * Vector3(0, 3.75, 0)), Vector3(1.1, .9, .2), Geo.hexc("33526e")); symbol(g, Transform3D(b, at + b * Vector3(0, 3.73, .13)), k, .62)
		var bn := Node3D.new(); bn.position = at + Vector3(0, 3., 0); bn.rotation.y = yaw; add_child(bn); var bg := Geo.new(); bg.lathe(Geo.at(Vector3(0, -1.75, 0)), [Vector2(.66, 0), Vector2(.70, .08), Vector2(.52, .4), Vector2(.42, .9), Vector2(.36, 1.2), Vector2(.14, 1.38), Vector2(.05, 1.75)], 16, BRONZE); bg.lathe(Geo.at(Vector3(0, -1.75, 0)), [Vector2(.55, .42), Vector2(.56, .45), Vector2(.51, .62), Vector2(.48, .62)], 16, Geo.hexc(SYM[k][1]), false); bg.commit(bn, Geo.cel(), .015)
		var pr := prop(at + Vector3(0, 1.2, 0), "", Callable(), Callable()); pr.girth = .9; pr.on_strike = _bell.bind(k, bn); bells.append(pr)
	block(g, c + Vector3(0, 0, 0), Vector3(1.8, .7, 1.8), STONE2); block(g, Vector3(-38.2, .1, -19.6), Vector3(3.4, .95, 3), STONE); tree(g, c + Vector3(8.4, 0, 9.4), 1.); done(g); stash(c, [["pot", 7.0, -4.2], ["pot", 7.8, -3.4], ["crate", 6.8, 3.6], ["barrel", -9.0, 3.6], ["pot", -9.2, -3.8]]); rift(c + Vector3(6.4, 0, 6.2), 1.5); Rig.statue("throw", self, c + Vector3(-7.4, 0, 3.6), -2.2, 1.05); ring(Vector3(-36.4, 7.6, -14.6))
	cage = Node3D.new(); cage.position = c + Vector3(0, .7, 0); add_child(cage); g = Geo.new()
	for i in 10: var a := TAU * i / 10; g.tube([Vector3(sin(a) * .72, 0, cos(a) * .72), Vector3(sin(a) * .72, 1.3, cos(a) * .72), Vector3(0, 1.75, 0)], [.045, .045, .045], 5, BRONZE)
	g.commit(cage, Geo.cel(), .012); var cs := CylinderShape3D.new(); cs.radius = .8; cs.height = 1.8; cage.set_meta("col", _col(cs, Geo.at(c + Vector3(0, 1.6, 0))))
	var item := Node3D.new(); item.position = c + Vector3(0, 1.45, 0); add_child(item); g = Geo.new(); var p := []; var r := []
	for i in 40: var a := i * .47; p.append(Vector3(sin(a) * .27, i * .006 - .12, cos(a) * .27)); r.append(.04)
	g.tube(p, r, 6, GOLD, 1., Vector3.UP); g.tube([Vector3(.27, .1, 0), Vector3(.42, .24, 0), Vector3(.40, .42, 0), Vector3(.26, .42, 0)], [.05, .05, .045, .01], 6, TEAL, 1., Vector3.BACK); g.commit(item, Geo.cel(), .012)
	var pick := prop(c + Vector3(0, 1.2, 0), "Take", Callable(), Callable(), 2.5); pick.enabled = G.flag("bells") and not G.has("hookcord"); cage.set_meta("pick", pick)
	if G.flag("bells"): _uncage(true)
	if G.has("hookcord"): item.visible = false
	var tw := item.create_tween().set_loops(); tw.tween_property(item, "rotation:y", TAU, 4.).from(0.)
	pick.on_use = func() -> void: pick.enabled = false; item.visible = false; G.give("hookcord"); _cheer("upgrade"); say.emit("Hookcord! Roxine can latch his whip onto golden rings.")
func _bell(k: int, bn: Node3D) -> void:
	Fx.play("bell%d" % k); Fx.shake = .12; var tw := create_tween(); tw.tween_property(bn, "rotation:x", .35, .12); tw.tween_property(bn, "rotation:x", -.22, .25); tw.tween_property(bn, "rotation:x", 0., .35)
	if G.flag("bells"): return
	rung.append(k)
	if rung[-1] != rung.size() - 1:
		rung = [0] if k == 0 else []
		if k != 0: Fx.play("wrong")
	elif rung.size() == 3: G.set_flag("bells"); await get_tree().create_timer(.7).timeout; Fx.play("rumble"); _uncage(false); say.emit("The cage sinks away.")
func _uncage(now: bool) -> void:
	(cage.get_meta("col") as CollisionShape3D).set_deferred("disabled", true); (cage.get_meta("pick") as Prop).enabled = not G.has("hookcord")
	if now: cage.visible = false
	else: create_tween().tween_property(cage, "position:y", -1.6, 1.4).set_trans(Tween.TRANS_QUAD)

func _ledge() -> void:
	var g := Geo.new(55); var c := Vector3(-33, 2, -3); plateau(g, c, 7.5, 14, 5, 200, [[-36, -10, -26, -2, 1.6]]); block(g, Vector3(-35.4, 1.1, -9.8), Vector3(3.4, .95, 2.6), STONE); pave(g, Vector3(-34.6, 2, -8), Vector3(-27, 2, -2.2), 2.2); block(g, Vector3(-26.4, 1.1, -2.2), Vector3(2.6, .95, 3.4), STONE)
	block(g, c + Vector3(-4, 0, 1.6), Vector3(3.2, 5., 3.2), STONE); g.lathe(Geo.at(c + Vector3(-4, 5, 1.6), PI / 4), [Vector2(2.5, 0), Vector2(1.4, 1.1), Vector2(0, 2.4)], 4, TEAL); tree(g, c + Vector3(2.4, 0, 4.6), .95)
	for q in [-1, 1]: block(g, Vector3(-26.8, 2, -2.2 + 2.1 * q), Vector3(.6, 3.4, .6), WOOD); block(g, Vector3(-12, 0, -1.4 + 2.1 * q), Vector3(.7, 1.6, .7), STONE2)
	g.box(Geo.at(Vector3(-26.8, 5.5, -2.2)), Vector3(.6, .4, 5.4), WOOD); done(g); stash(c, [["pot", 1.8, 3.4], ["pot", .8, 4.0], ["crate", -1.2, 3.6]]); Rig.statue("cheer", self, c + Vector3(3.2, 0, -3.6), 1.6, 1.)
	# drawbridge: stands upright until its counterweight is struck
	bridge = Node3D.new(); add_child(bridge); var a := Vector3(-25.6, 2, -2.2); var b := Vector3(-11.6, .06, -1.4); bridge.position = a; bridge.basis = Basis.looking_at((b - a).normalized(), Vector3.UP); var L := a.distance_to(b); g = Geo.new(8)
	for i in 14: g.box(Geo.at(Vector3(0, -.12, -(i + .5) * L / 14)), Vector3(3., .2, L / 14 * .92), WOOD, 1., true, .02)
	for q in [-1, 1]: g.box(Geo.at(Vector3(1.2 * q, -.28, -L / 2)), Vector3(.25, .2, L), BRONZE)
	g.commit(bridge, Geo.cel(), .016); var bs := BoxShape3D.new(); bs.size = Vector3(3., .4, L); bridge_col = _col(bs, bridge.transform * Geo.at(Vector3(0, -.22, -L / 2))); bridge.set_meta("down", bridge.quaternion)
	weight = Node3D.new(); weight.position = Vector3(-27.6, 4.3, -4.9); add_child(weight); g = Geo.new(9); g.tube([Vector3(0, 1.1, 0), Vector3(0, 0, 0)], [.05, .05], 6, BRONZE); g.rock(Vector3(0, -.5, 0), Vector3(.6, .6, .6), DARK); g.lathe(Geo.at(Vector3(0, -.62, 0)), [Vector2(.58, 0), Vector2(.64, .03), Vector2(.64, .2), Vector2(.58, .23)], 10, GOLD); g.commit(weight, Geo.cel(), .015)
	var p := prop(Vector3(-27.6, 3.2, -4.9), "", Callable(), _lower); p.girth = .6; weight.set_meta("p", p)
	if G.flag("bridge"): p.enabled = false; weight.position.y -= 1.3
	else: bridge.quaternion = bridge.quaternion * Quaternion(Vector3.RIGHT, 1.35); bridge_col.disabled = true
func _lower() -> void:
	(weight.get_meta("p") as Prop).enabled = false; G.set_flag("bridge"); Fx.play("crumble"); Fx.play("rumble"); create_tween().tween_property(weight, "position:y", weight.position.y - 1.3, .4); var tw := create_tween(); tw.tween_property(bridge, "quaternion", bridge.get_meta("down"), 1.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); bridge_col.set_deferred("disabled", false); Fx.shake = .5; say.emit("Shortcut opened: Wayfarer's Rest.")

func _islet() -> void:
	var g := Geo.new(66); var c := Vector3(63, 2, -26.4); plateau(g, c, 5.5, 12, 6, 260, []); tree(g, c + Vector3(2.4, 0, -2.2), 1.5); block(g, Vector3(58.6, 1.1, -26.4), Vector3(2.6, .95, 3.), STONE); block(g, c + Vector3(.6, 0, .6), Vector3(1.3, .8, 1.3), STONE2); done(g); stash(c, [["crate", -1.4, 2.6], ["pot", -.4, 3.2], ["gold", 2.6, 1.6]])
	if G.flag("seed"): return
	var s := Node3D.new(); s.position = c + Vector3(.6, 1.35, .6); add_child(s); g = Geo.new(); g.lathe(Geo.at(Vector3(0, -.3, 0)), [Vector2(0, 0), Vector2(.22, .12), Vector2(.28, .32), Vector2(.14, .55), Vector2(0, .72)], 10, Geo.hexc("ff7f6a", true)); g.commit(s, Geo.cel(), .014)
	var p := prop(c + Vector3(.6, 1., .6), "Take", Callable()); p.on_use = func() -> void: p.enabled = false; s.queue_free(); G.me().max += 1; hero.hp = G.me().max; G.set_flag("seed"); _cheer("upgrade"); say.emit("Heartseed! Roxine's health grew by one.")

func _terrace() -> void:
	var g := Geo.new(88); var c := Vector3(0, 2, -78); plateau(g, c, 16.5, 22, 7, 260, [[0, -60, 0, -78, 2.4], [0, -78, 0, -78, 11.5]]); block(g, Vector3(0, 1.1, -62.6), Vector3(5.4, .95, 4.4), STONE)
	for r in 7:
		var R := 1.4 + r * 1.55; var n_ := 8 + r * 6
		for i in n_: var a := TAU * i / n_; if g.rng.randf() < .94: g.box(Geo.at(c + Vector3(sin(a), 0, cos(a)) * R, a), Vector3(TAU * R / n_ * .94, .12, 1.44), [STONE, STONE2, STONE, TEAL, STONE, STONE2, CORAL][r] if i % 3 else STONE2, .97, false)
	for i in 10:
		var a := TAU * (i + .5) / 10; if i in [0, 9, 4, 5]: continue
		pillar(g, c + Vector3(sin(a), 0, cos(a)) * 14.2, [0, 5.4, 2.4, 5.4, 0, 0, 5.4, 3., 5.4][i], .65, i in [2, 7])
	# the last door, with a mural of two children: one whip, one bow
	block(g, c + Vector3(0, 0, -14.6), Vector3(11, 8, 1.6), STONE)
	for q in [-1, 1]:
		block(g, c + Vector3(6.2 * q, 0, -14.4), Vector3(2, 9.4, 2.4), STONE2); var o := c + Vector3(3.55 * q, 2.2, -13.72); g.box(Geo.at(o + Vector3(0, .7, 0)), Vector3(2.6, 4.2, .1), Geo.hexc("33526e"), 1., false)
		g.ball(Geo.at(o + Vector3(0, 1.6, .06)), Vector3(.36, .36, .05), STONE, 12, 8, false); g.box(Geo.at(o + Vector3(0, .7, .06)), Vector3(.9, 1.3, .06), Geo.hexc("f0a63a") if q < 0 else CORAL, .55, false)
		for k in [-1, 1]: g.box(Geo.at(o + Vector3(.2 * k, -.35, .06)), Vector3(.24, .9, .06), STONE, 1., false)
		var p := []; var r := []
		for i in 13: var t := i / 12.; p.append(o + (Vector3(-.45 - t * .5, .8 + sin(t * 7.) * .35 + t, .08) if q < 0 else Vector3(.62 + sin(t * PI) * .32, -.1 + t * 1.8, .08))); r.append(.05)
		g.tube(p, r, 5, GOLD, 1., Vector3.BACK, false)
	symbol(g, Transform3D(Basis.IDENTITY, c + Vector3(0, 6.8, -13.55)), 0, 1.8); done(g); stash(c, [["pot", -12.4, -2.], ["pot", -12.2, -.8], ["barrel", 12.4, -2.4], ["crate", 12.2, .2], ["pot", 11.4, 7.6]]); Rig.statue("throw", self, c + Vector3(-11.6, 0, 4.2), 2.2, 1.); Rig.statue("hurt", self, c + Vector3(11.4, 0, 5.2), -2.2, 1.)
	end_door = Node3D.new(); end_door.position = c + Vector3(0, 0, -13.72); add_child(end_door); g = Geo.new(4)
	for q in [-1, 1]: g.box(Geo.at(Vector3(.85 * q, 2.3, 0)), Vector3(1.66, 4.6, .25), TEAL); g.box(Geo.at(Vector3(.85 * q, 2.3, .14)), Vector3(1.1, 3.8, .08), BRONZE, 1., false)
	g.commit(end_door, Geo.cel(), .018); end_rift = rift(c + Vector3(0, 2.6, -13.2), 3.6, true)
	var dp := prop(c + Vector3(0, 1.2, -13.2), "Open", _finish, Callable(), 3.6); dp.enabled = false; end_door.set_meta("p", dp)
	if G.flag("boss"): _seal_open(true)
	else: boss = Trixsey.new(); add_child(boss); boss.global_position = c + Vector3(0, .1, -4); boss.home = c + Vector3(0, .1, 0); boss.says.connect(func(l): say.emit("Trixsey: " + l)); boss.beaten.connect(_boss_down)
func _boss_down() -> void: G.set_flag("boss"); boss = null; hero.heal(9); Fx.music("victory", .4); get_tree().create_timer(8.5).timeout.connect(_score); say.emit("She vanished! The Rift on the door is closing..."); Fx.play("rumble"); _seal_open(false)
func _seal_open(now: bool) -> void:
	(end_door.get_meta("p") as Prop).enabled = true
	if now: end_rift.visible = false
	else: create_tween().tween_method(func(v): end_rift.material_override.set_shader_parameter("open", v), 1., 0., 2.2)
func _finish() -> void:
	if ending: return
	ending = true; hero.frozen = true; Fx.play("rumble"); var tw := create_tween(); tw.tween_property(end_door, "position:y", -3., 2.); tw.tween_callback(finished.emit)

# --- running -------------------------------------------------------------------
func _cheer(snd: String) -> void:
	hero.velocity = Vector3.ZERO; hero.go("cheer"); hero.yaw = (get_tree().get_first_node_in_group("cam") as Cam).yaw; Fx.play(snd); Fx.burst(hero.global_position + Vector3.UP * 1.9, Color("ffe07a"), 14, 4); await get_tree().create_timer(1.5).timeout
	if hero.st == "cheer": hero.go("move")
func _rest() -> void: G.spot = "camp"; hero.hp = G.me().max; G.save(); G.changed.emit(); respawn_foes(); Fx.play("heart"); Fx.burst(Vector3(3.6, 2.5, .6), Color("ffd766"), 12, 3); say.emit("Rested and saved. Maxine can swap in here once her bow is ready.")
func _gate() -> void:
	if not G.flag("key"): Fx.play("wrong"); say.emit("Locked. The lock is shaped like a sun."); return
	(gate.get_meta("prop") as Prop).enabled = false; G.set_flag("gate"); Fx.play("key"); Fx.play("rumble"); create_tween().tween_property(gate, "position:y", -3.4, 1.6).set_trans(Tween.TRANS_QUAD); (gate.get_meta("col") as CollisionShape3D).set_deferred("disabled", true)
func respawn_foes() -> void:
	for f in foes.get_children(): f.queue_free()
	for b in get_tree().get_nodes_in_group("breakable"): b.restore()
	for f in [["chipper", 6, 1, -27], ["chipper", -7, 1, -39], ["chipper", 34, 1, -38], ["chipper", 40, 1, -29], ["urnback", 44, 1, -37], ["chipper", -35, 1, -39], ["urnback", -45, 1, -27], ["urnback", 9, 1, -41]]:
		var e := Foe.new(); e.kind = f[0]; e.position = Vector3(f[1], f[2] + 1.4, f[3]); if e.kind == "urnback": e.hp = 2
		foes.add_child(e)
func _score() -> void:
	if boss and boss.st != "wait": return
	Fx.music("trixsey" if here == "terrace" and boss else {"camp": "camp", "hall": "bells"}.get(here, "ruins"))
func start_boss() -> void:
	if boss and boss.st == "wait": boss.start(); events.stop(); Fx.music("battle", .5); boss_started.emit(boss)
func spot_pos() -> Vector3: return Vector3(1.2, .2, 2.4)
func _physics_process(_d: float) -> void:
	if hero == null: return
	var p := hero.global_position; RenderingServer.global_shader_parameter_set("hero_at", p)
	for k in AREAS:
		if k != here and Vector2(p.x - AREAS[k][1].x, p.z - AREAS[k][1].z).length() < AREAS[k][2] - 1.5: here = k; area.emit(AREAS[k][0]); _score()
	if boss and boss.st == "wait" and p.distance_to(Vector3(0, 2, -78)) < 12.5 and hero.is_on_floor(): start_boss()
	if p.y < -7 and hero.st != "stone":
		hero.global_position = hero.safe + Vector3.UP * .3; hero.velocity = Vector3.ZERO; hero.reset_physics_interpolation(); hero.inv = 0; hero.damage(1, hero.global_position); hero.velocity = Vector3.ZERO
	for r in get_tree().get_nodes_in_group("rift"):
		if Vector2(p.x - r.position.x, p.z - r.position.z).length() < r.get_meta("r") * .72 and absf(p.y - r.position.y) < .5: hero.turn_stone()
