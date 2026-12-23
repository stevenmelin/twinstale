class_name Level
extends Node3D
# The Ancient Ruins. Lock-and-key order: Cloister key -> Hall of Bells -> Hookcord -> shortcut home, north gap, hidden islet.
signal area(name_: String)
signal say(line: String)
signal finished
signal boss_started(b: Trixsey)
var STONE := Geo.hexc("e9d3a4"); var STONE2 := Geo.hexc("cdb388"); var DARK := Geo.hexc("8f7f86"); var GRASS := Geo.hexc("5fb56a"); var ROCK := Geo.hexc("b08a76"); var ROCK2 := Geo.hexc("7d6675")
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

func _ready() -> void:
	add_child(body); add_child(foes); grass_mat.shader = load("res://shaders/grass.gdshader")
	_backdrop(); _camp(); _plaza(); _cloister(); _hall(); _ledge(); _islet(); _terrace(); respawn_foes()

# --- building blocks ---------------------------------------------------------
func _col(shape: Shape3D, x: Transform3D) -> CollisionShape3D:
	var c := CollisionShape3D.new(); c.shape = shape; c.transform = x; body.add_child(c); return c
func block(g: Geo, at: Vector3, s: Vector3, col: Color, yaw := 0., solid := true, wob := .03, taper := .985) -> void:   # at = bottom centre
	g.box(Geo.at(at + Vector3(0, s.y / 2, 0), yaw), s, col, taper, true, wob)
	if solid: var b := BoxShape3D.new(); b.size = s; _col(b, Geo.at(at + Vector3(0, s.y / 2, 0), yaw))
func plateau(g: Geo, ce: Vector3, r: float, depth: float, seed_: int, grassy := 260, avoid: Array = []) -> void:
	var rn := RandomNumberGenerator.new(); rn.seed = seed_; var N := 22; var ring := []; var tris := PackedVector3Array(); var smooth_ := []
	for i in N: smooth_.append(rn.randf_range(.955, 1.035))
	for i in N:
		var a := TAU * i / N; var d := Vector3(sin(a), 0, cos(a)); ring.append([ce + d * r * smooth_[i], d])
	var bands := [[1., 0.], [1.018, -.16], [1.012, -.62], [.955, -.70], [.93, -depth * .32], [.80, -depth * .36], [.70, -depth * .72], [.34, -depth]]
	var cols := [GRASS, GRASS, ROCK, ROCK, ROCK, ROCK2, ROCK2]
	for i in N:
		var p: Vector3 = ring[i][0]; var q: Vector3 = ring[(i + 1) % N][0]; g.tri(ce, p, q, Vector3.UP, GRASS); tris.append_array([ce, p, q])
		var out: Vector3 = (ring[i][1] + ring[(i + 1) % N][1]).normalized()
		for b in bands.size() - 1:
			var j1 := 1. + (.05 * sin(i * 2.4 + b) if b > 2 else 0.); var j2 := 1. + (.05 * sin((i + 1) % N * 2.4 + b) if b > 2 else 0.); var k1 := 1. + (.05 * sin(i * 2.4 + b + 1) if b > 1 else 0.); var k2 := 1. + (.05 * sin((i + 1) % N * 2.4 + b + 1) if b > 1 else 0.)
			var A: Vector3 = ce + (p - ce) * bands[b][0] * j1 + Vector3(0, bands[b][1], 0); var B: Vector3 = ce + (q - ce) * bands[b][0] * j2 + Vector3(0, bands[b][1], 0); var C: Vector3 = ce + (q - ce) * bands[b + 1][0] * k2 + Vector3(0, bands[b + 1][1], 0); var D: Vector3 = ce + (p - ce) * bands[b + 1][0] * k1 + Vector3(0, bands[b + 1][1], 0)
			g.quad(A, B, C, D, out + Vector3.DOWN * .4, cols[b])
			if b < 5: tris.append_array([A, B, C, A, C, D])
		# grass fringe hanging over the lip
		if i % 1 == 0:
			var m := (p + q) * .5; g.tri(p + out * .05 + Vector3(0, -.5, 0), q + out * .05 + Vector3(0, -.5, 0), m + out * .10 + Vector3(0, -1.15 - .4 * (i % 3), 0), out, GRASS)
	var cs := ConcavePolygonShape3D.new(); cs.backface_collision = true; cs.set_faces(tris); _col(cs, Transform3D.IDENTITY)
	_grass(ce, r * .94, grassy, rn, avoid)
func _grass(ce: Vector3, r: float, cnt: int, rn: RandomNumberGenerator, avoid: Array) -> void:
	if cnt == 0: return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var a := i * 1.26; var d := Vector3(sin(a), 0, cos(a)); var s := Vector3(cos(a), 0, -sin(a)) * .055; st.set_color(Color.WHITE)
		for p in [d * .05 - s, d * .05 + s, d * (.20 + .04 * (i % 2)) + Vector3(0, .30 + .07 * (i % 3), 0)]: st.set_normal(Vector3.UP); st.add_vertex(p)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = st.commit(); var xs := []
	var tries := 0
	while xs.size() < cnt and tries < cnt * 6:
		tries += 1; var clump := Vector3(rn.randf_range(-1, 1), 0, rn.randf_range(-1, 1)) * r
		for k in 7:
			var p := clump + Vector3(rn.randf_range(-.8, .8), 0, rn.randf_range(-.8, .8)); var ok := p.length() < r
			for q in avoid:
				if Vector2(p.x + ce.x, p.z + ce.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(p.x + ce.x, p.z + ce.z), Vector2(q[0], q[1]), Vector2(q[2], q[3]))) < q[4]: ok = false
			if ok: xs.append(Geo.at(ce + p, rn.randf() * TAU, Vector3.ONE * rn.randf_range(.75, 1.35)))
	mm.instance_count = xs.size()
	for i in xs.size(): mm.set_instance_transform(i, xs[i]); mm.set_instance_color(i, GRASS.lerp(LEAF2, rn.randf() * .5)); mm.set_instance_custom_data(i, Color(rn.randf(), 0, 0, 0))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = grass_mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 48.; mi.visibility_range_end_margin = 6.; add_child(mi)
func pave(g: Geo, a: Vector3, b: Vector3, w: float) -> void:
	var L := a.distance_to(b); var d := (b - a) / L; var s := d.cross(Vector3.UP); var yaw := atan2(d.x, d.z); var i := 0.
	while i < L:
		for k in int(w / 1.1):
			if g.rng.randf() < .82: g.box(Geo.at(a + d * i + s * ((k + .5) * 1.1 - w / 2) + Vector3(0, .0, 0), yaw + g.rng.randf_range(-.06, .06)), Vector3(1.0, .11, 1.0), STONE if g.rng.randf() < .7 else STONE2, .95, false, .02)
		i += 1.1
func bridge_(g: Geo, a: Vector3, b: Vector3, w: float) -> void:
	var d := b - a; var f := Vector3(d.x, 0, d.z).normalized(); var L := d.length(); var bs := Basis.looking_at(d.normalized(), Vector3.UP); var x := Transform3D(bs, (a + b) / 2 - Vector3(0, .30, 0))
	g.box(x, Vector3(w, .6, L), STONE, 1.); var sh := BoxShape3D.new(); sh.size = Vector3(w, .6, L); _col(sh, x); var s := f.cross(Vector3.UP); var nn := int(L / 1.6)
	for i in nn + 1:
		for q in [-1, 1]:
			if g.rng.randf() < .8: g.box(Geo.at(a.lerp(b, float(i) / nn) + s * q * (w / 2 - .18) + Vector3(0, .22, 0), atan2(f.x, f.z)), Vector3(.36, .5 + g.rng.randf() * .3, 1.2), STONE2, .92, true, .03)
	for t in [.25, .75]:   # tapering piers down to the sea
		g.box(Geo.at(a.lerp(b, t) - Vector3(0, 9, 0), atan2(f.x, f.z)), Vector3(w * .8, 17, 1.6), DARK, .8)
func pillar(g: Geo, at: Vector3, h: float, r := .55, broken := false) -> void:
	block(g, at, Vector3(r * 2.7, .45, r * 2.7), STONE2); var prof := [Vector2(r * 1.15, .45), Vector2(r * 1.15, .62), Vector2(r, .7), Vector2(r * .94, h * .5), Vector2(r * .88, h - .3)]
	if not broken: prof.append_array([Vector2(r * 1.05, h - .25), Vector2(r * 1.2, h)])
	prof.append(Vector2(0, h + (.0 if not broken else .1))); g.lathe(Geo.at(at, g.rng.randf()), prof, 10, STONE)
	for y in [.33, .66]: g.lathe(Geo.at(at), [Vector2(r * .97, h * y), Vector2(r * 1.05, h * y + .04), Vector2(r * 1.05, h * y + .13), Vector2(r * .95, h * y + .17)], 10, STONE2, false)
	if broken: g.rock(at + Vector3(.1, h, 0), Vector3(r * .85, .35, r * .85), STONE2)
	else: g.box(Geo.at(at + Vector3(0, h + .14, 0)), Vector3(r * 2.7, .3, r * 2.7), STONE2)
	var c := CylinderShape3D.new(); c.radius = r * 1.05; c.height = h + .3; _col(c, Geo.at(at + Vector3(0, h / 2 + .15, 0)))
func arch(g: Geo, at: Vector3, yaw: float, w: float, h: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	for q in [-1, 1]: pillar(g, at + b * Vector3(q * w / 2, 0, 0), h, .5)
	for i in 9:
		var a := lerpf(0, PI, (i + .5) / 9.); var p := Vector3(cos(a) * w / 2, sin(a) * w * .42 + .35, 0); g.box(Transform3D(b * Basis(Vector3.BACK, a), at + Vector3(0, h, 0) + b * p), Vector3(.95, w * .19, 1.05), STONE if i != 4 else CORAL, 1., true, .03)
func wall(g: Geo, a: Vector3, b: Vector3, h: float, ruin := .5) -> void:
	var d := (b - a); var L := d.length(); d /= L; var yaw := atan2(d.x, d.z); var n_ := int(L / 1.7); var step := L / n_
	for i in n_:
		var hh := h * (1. - ruin * g.rng.randf()); var rows := maxi(1, int(hh / .95)); var p := a + d * (i + .5) * step
		for y in rows: g.box(Geo.at(p + Vector3(0, y * .95 + .475, 0) + d * (.25 if y % 2 else -.1), yaw + g.rng.randf_range(-.02, .02)), Vector3(.9, .95, step * 1.02), [STONE, STONE, STONE2][g.rng.randi() % 3], .985, true, .035)
		var s := BoxShape3D.new(); s.size = Vector3(.95, rows * .95 + (.0 if rows < 3 else 3.), step * 1.05); _col(s, Geo.at(p + Vector3(0, s.size.y / 2, 0), yaw))
func tree(g: Geo, at: Vector3, s := 1.) -> void:
	var l := Vector3(g.rng.randf_range(-.4, .4), 0, g.rng.randf_range(-.4, .4)) * s; g.tube([at - Vector3(0, .3, 0), at + Vector3(0, .5, 0) * s, at + l + Vector3(0, 1.8, 0) * s, at + l * 1.6 + Vector3(0, 3.1, 0) * s], [.42 * s, .26 * s, .2 * s, .12 * s], 7, WOOD)
	for i in 4: var a := i * 1.7 + g.rng.randf(); g.ball(Geo.at(at + l * 1.6 + Vector3(sin(a) * .95 * float(i > 0), 3.4 + (.7 if i == 0 else .1 * i), cos(a) * .95 * float(i > 0)) * s), Vector3(1.25, .85, 1.25) * s * (1.1 if i == 0 else .9), LEAF if i % 2 else LEAF2, 10, 6, true, .06)
	var c := CylinderShape3D.new(); c.radius = .28 * s; c.height = 3 * s; _col(c, Geo.at(at + Vector3(0, 1.5 * s, 0)))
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
func rift(at: Vector3, r: float, up := false) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * r * 2.; m.mesh = q; var s := ShaderMaterial.new(); s.shader = load("res://shaders/rift.gdshader"); m.material_override = s; add_child(m); m.position = at + Vector3(0, .13, 0) * float(not up)
	if not up: m.rotation = Vector3(-PI / 2, at.x, 0); m.set_meta("r", r); m.add_to_group("rift")
	return m
func lantern(g: Geo, at: Vector3) -> void:
	block(g, at, Vector3(1.1, .5, 1.1), STONE2); g.tube([at + Vector3(0, .5, 0), at + Vector3(0, 2.2, 0)], [.13, .09], 7, BRONZE); g.lathe(Geo.at(at + Vector3(0, 2.2, 0)), [Vector2(.1, 0), Vector2(.3, .06), Vector2(.3, .12)], 6, BRONZE); g.lathe(Geo.at(at + Vector3(0, 2.3, 0)), [Vector2(.2, 0), Vector2(.26, .2), Vector2(.2, .42)], 6, GOLD); g.lathe(Geo.at(at + Vector3(0, 2.7, 0)), [Vector2(.36, 0), Vector2(.2, .16), Vector2(0, .34)], 6, TEAL)
	var l := OmniLight3D.new(); l.light_color = Color("ffd27a"); l.light_energy = .8; l.omni_range = 5.; l.position = at + Vector3(0, 2.5, 0); add_child(l)
static func drop_heart(p: Node, at: Vector3) -> void:
	var h := Pickup.new(); p.get_parent().add_child(h); h.global_position = at + Vector3(0, .6, 0)
func done(g: Geo) -> void: g.commit(self, Geo.cel(1., 0.), .020)

# --- places --------------------------------------------------------------------
func _backdrop() -> void:
	var s := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 700; sm.height = 1400; s.mesh = sm; var m := ShaderMaterial.new(); m.shader = load("res://shaders/sky.gdshader"); s.material_override = m; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.position.y = -14; add_child(s)
	var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(1500, 1500); w.mesh = pm; m = ShaderMaterial.new(); m.shader = load("res://shaders/sea.gdshader"); w.material_override = m; w.position.y = -16; add_child(w)
	var g := Geo.new(77)
	for i in 16:
		var a := TAU * i / 16. + g.rng.randf() * .3; var r := g.rng.randf_range(130, 260); var h := g.rng.randf_range(12, 42); var p := Vector3(sin(a) * r, -16, cos(a) * r - 35); g.rock(p + Vector3(0, h * .25, 0), Vector3(g.rng.randf_range(12, 26), h * .75, g.rng.randf_range(12, 26)), ROCK2 if i % 2 else ROCK); g.rock(p + Vector3(0, h * .78, 0), Vector3(13, h * .30, 13), GRASS)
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
	bridge_(g, Vector3(0, 0, -11.2), Vector3(0, 1.03, -16.2), 4.); done(g)
	Rig.statue("cheer", self, Vector3(5.2, 0, 3.9), -2.4, 1.08); Rig.statue("hurt", self, Vector3(7.7, 0, 4.6), -2.0, .8)

func _plaza() -> void:
	var g := Geo.new(22); var c := Vector3(0, 1, -34); plateau(g, c, 17, 20, 2, 900, [[0, -18, 0, -51, 2.6], [-17, -34, 17, -34, 2.6], [0, -34, 0, -34, 6.6]])
	for z in [[Vector3(0, 1, -18), Vector3(0, 1, -28)], [Vector3(0, 1, -40), Vector3(0, 1, -51)]]: pave(g, z[0], z[1], 4.4)
	for q in [-1, 1]: pave(g, Vector3(6 * q, 1, -34), Vector3(16.6 * q, 1, -34), 4.4)
	for r in 3:   # worn mosaic rings
		var R := 2.6 + r * 1.35; var n_ := 14 + r * 6
		for i in n_: var a := TAU * i / n_; if g.rng.randf() < .92: g.box(Geo.at(c + Vector3(sin(a), 0, cos(a)) * R, a), Vector3(TAU * R / n_ * .93, .12, 1.22), [STONE, TEAL, STONE2][(r + i % 2) % 3], .97, false)
	# the broken sun: a giant bronze ring snapped in two
	block(g, c, Vector3(3.4, .9, 3.4), STONE2, .78); block(g, c + Vector3(0, .9, 0), Vector3(2.2, .8, 2.2), STONE, .78); var p := []; var rr := []
	for i in 19: var a := lerpf(-2.3, 1.7, i / 18.); p.append(c + Vector3(sin(a) * 2.6, 4.6 + cos(a) * 2.6, sin(a) * .5)); rr.append(.30)
	g.tube(p, rr, 8, BRONZE)
	for i in 7: var a := lerpf(-2.0, 1.4, i / 6.); g.tube([c + Vector3(sin(a) * 2.8, 4.6 + cos(a) * 2.8, sin(a) * .5), c + Vector3(sin(a) * 3.7, 4.6 + cos(a) * 3.7, sin(a) * .6)], [.22, .03], 6, BRONZE)
	g.tube([c + Vector3(6.6, .1, 5.6), c + Vector3(7.6, .9, 6.6), c + Vector3(9.0, .9, 6.7), c + Vector3(10, .1, 5.9)], [.3, .3, .3, .3], 8, BRONZE)
	for i in 8:
		var a := TAU * (i + .5) / 8; pillar(g, c + Vector3(sin(a), 0, cos(a)) * 12.6, [5., 3., 5., 5., 2.2, 5., 3.6, 5.][i], .6, i in [1, 4, 6])
	for t in [[-10.5, -24, 1.2], [11, -44, 1.15], [-11.5, -45, 1.]]: tree(g, Vector3(t[0], 1, t[1]), t[2])
	block(g, Vector3(0, .1, -50.2), Vector3(5.4, .95, 3.4), STONE); arch(g, Vector3(0, 1, -47.6), 0., 5., 3.4)
	bridge_(g, Vector3(15.6, 1, -34), Vector3(26.4, 1, -34), 3.8); bridge_(g, Vector3(-15.6, 1, -34), Vector3(-28.4, 1, -34), 3.8)
	# bronze gatehouse on the west bridge
	for q in [-1, 1]: block(g, Vector3(-22, 1, -34 + 3.3 * q), Vector3(1.7, 5.6, 3.4), STONE)
	block(g, Vector3(-22, 5., -34), Vector3(1.8, 1.7, 3.6), STONE2); symbol(g, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-21.05, 5.8, -34)), 0, 1.3); done(g)
	gate = Node3D.new(); gate.position = Vector3(-22, 1, -34); add_child(gate); g = Geo.new(5)
	for i in 6: g.box(Geo.at(Vector3(0, 2, -1.45 + i * .58)), Vector3(.24, 4, .5), BRONZE if i % 2 else Geo.hexc("a86c3a"))
	g.box(Geo.at(Vector3(.16, 2, 0)), Vector3(.2, .4, 3.2), DARK); g.ball(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(.25, 2, 0)), Vector3(.36, .12, .36), GOLD, 12, 6); g.commit(gate, Geo.cel(), .016)
	var bs := BoxShape3D.new(); bs.size = Vector3(.6, 4, 3.6); var gc := _col(bs, Geo.at(Vector3(-22, 3, -34))); gate.set_meta("col", gc)
	var gp := prop(Vector3(-21, 2, -34), "Open", _gate, Callable(), 2.8); gate.set_meta("prop", gp)
	if G.flag("gate"): gate.position.y = -3.4; gc.disabled = true; gp.enabled = false
	Rig.statue("hurt", self, Vector3(4.6, 1, -43), PI, 1.05); Rig.statue("roll", self, Vector3(-5.2, 1, -42.4), 2.6, 1.); rift(Vector3(8.4, 1, -24.6), 1.7); ring(Vector3(0, 7.6, -56))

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
	block(g, Vector3(49.6, .1, -26.4), Vector3(2.8, .95, 3), STONE); done(g); rift(c + Vector3(-9.4, 0, 5.4), 1.7); Rig.statue("taunt", self, c + Vector3(-5.2, 0, -8.4), .3, .9)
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
	block(g, c + Vector3(0, 0, 0), Vector3(1.8, .7, 1.8), STONE2); block(g, Vector3(-38.2, .1, -19.6), Vector3(3.4, .95, 3), STONE); tree(g, c + Vector3(8.4, 0, 9.4), 1.); done(g); rift(c + Vector3(6.4, 0, 6.2), 1.5); Rig.statue("throw", self, c + Vector3(-7.4, 0, 3.6), -2.2, 1.05); ring(Vector3(-36.4, 7.6, -14.6))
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
	g.box(Geo.at(Vector3(-26.8, 5.5, -2.2)), Vector3(.6, .4, 5.4), WOOD); done(g); Rig.statue("cheer", self, c + Vector3(3.2, 0, -3.6), 1.6, 1.)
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
	var g := Geo.new(66); var c := Vector3(63, 2, -26.4); plateau(g, c, 5.5, 12, 6, 260, []); tree(g, c + Vector3(2.4, 0, -2.2), 1.5); block(g, Vector3(58.6, 1.1, -26.4), Vector3(2.6, .95, 3.), STONE); block(g, c + Vector3(.6, 0, .6), Vector3(1.3, .8, 1.3), STONE2); done(g)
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
	symbol(g, Transform3D(Basis.IDENTITY, c + Vector3(0, 6.8, -13.55)), 0, 1.8); done(g); Rig.statue("throw", self, c + Vector3(-11.6, 0, 4.2), 2.2, 1.); Rig.statue("hurt", self, c + Vector3(11.4, 0, 5.2), -2.2, 1.)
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
	for f in [["chipper", 6, 1, -27], ["chipper", -7, 1, -39], ["chipper", 34, 1, -38], ["chipper", 40, 1, -29], ["urnback", 44, 1, -37], ["chipper", -35, 1, -39], ["urnback", -45, 1, -27], ["urnback", 9, 1, -41]]:
		var e := Foe.new(); e.kind = f[0]; e.position = Vector3(f[1], f[2] + .1, f[3]); if e.kind == "urnback": e.hp = 2
		foes.add_child(e)
func _score() -> void:
	if boss and boss.st != "wait": return
	Fx.music("trixsey" if here == "terrace" and boss else {"camp": "camp", "hall": "bells"}.get(here, "ruins"))
func start_boss() -> void:
	if boss and boss.st == "wait": boss.start(); Fx.music("battle", .5); boss_started.emit(boss)
func spot_pos() -> Vector3: return Vector3(1.2, .2, 2.4)
func _physics_process(_d: float) -> void:
	if hero == null: return
	var p := hero.global_position; grass_mat.set_shader_parameter("hero", p)
	for k in AREAS:
		if k != here and Vector2(p.x - AREAS[k][1].x, p.z - AREAS[k][1].z).length() < AREAS[k][2] - 1.5: here = k; area.emit(AREAS[k][0]); _score()
	if boss and boss.st == "wait" and p.distance_to(Vector3(0, 2, -78)) < 12.5 and hero.is_on_floor(): start_boss()
	if p.y < -7 and hero.st != "stone":
		hero.global_position = hero.safe + Vector3.UP * .3; hero.velocity = Vector3.ZERO; hero.reset_physics_interpolation(); hero.inv = 0; hero.damage(1, hero.global_position); hero.velocity = Vector3.ZERO
	for r in get_tree().get_nodes_in_group("rift"):
		if Vector2(p.x - r.position.x, p.z - r.position.z).length() < r.get_meta("r") * .72 and absf(p.y - r.position.y) < .5: hero.turn_stone()
