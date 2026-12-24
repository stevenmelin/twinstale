class_name Rig
extends Node3D
# Hand-built characters with code-driven animation. Faces +Z.
# Roxine and Trixsey follow the family's original drawings; Maxine's bow design comes later.
var j := {}
var order: Array[String] = []        # joints in creation order = bone order
var sk := Skeleton3D.new()
var whole := Geo.new()               # the entire body as one skinned mesh
var body_mesh: MeshInstance3D
var hipy := .80
var mat: ShaderMaterial
var face_mat: ShaderMaterial
var kind := "roxine"
var tails: Array = []
var phase := 0.0
var hat_mesh: MeshInstance3D

static var spare := {}
static func reserve(k: String, n: int) -> void:
	if not spare.has(k): spare[k] = []
	while spare[k].size() < n: spare[k].append(_new(k))
static func make(k: String, petrified := false) -> Rig:
	if not petrified and spare.has(k) and spare[k].size(): return spare[k].pop_back()
	return _new(k, petrified)
static func _new(k: String, petrified := false) -> Rig:
	var r := Rig.new(); r.kind = k; r.mat = Geo.new_cel(0., .4); r._build(); r._finish()
	if petrified: r.set_stone(1.)
	return r
func set_stone(s: float) -> void:
	mat.set_shader_parameter("stone", s)
	if face_mat: face_mat.set_shader_parameter("stone", s)
func set_flash(s: float) -> void:
	mat.set_shader_parameter("flash", s)
	if face_mat: face_mat.set_shader_parameter("flash", s)
func _jt(name_: String, parent: String, p: Vector3) -> Node3D:
	var q := Node3D.new(); q.position = p; (j[parent] if parent else self).add_child(q); j[name_] = q; order.append(name_); sk.add_bone(name_); var i := order.size() - 1
	if parent: sk.set_bone_parent(i, order.find(parent))
	sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, p)); sk.reset_bone_pose(i); return q
func _rest(joint: String) -> Vector3:
	var p := Vector3.ZERO; var q: Node = j[joint]
	while q != self: p += (q as Node3D).position; q = q.get_parent()
	return p
# Add a part to the body. With `child`, skin blends smoothly from `joint` into `child` around the bend.
func _put(g: Geo, joint: String, child := "", blend := .07) -> void:
	var o := _rest(joint); var A := order.find(joint); var B := order.find(child) if child else A; var cy: float = (j[child] as Node3D).position.y if child else 0.
	var W := whole
	for layer in 2:
		var src := g.v if layer == 0 else g.ov; var base := W.v.size() if layer == 0 else W.ov.size()
		for p in src:
			var k := smoothstep(cy + blend, cy - blend, p.y) if child else 0.
			(W.bi if layer == 0 else W.obi).append_array([A, B, 0, 0]); (W.bw if layer == 0 else W.obw).append_array([1. - k, k, 0., 0.])
			(W.v if layer == 0 else W.ov).append(p + o)
		(W.n if layer == 0 else W.on).append_array(g.n if layer == 0 else g.on); (W.c if layer == 0 else W.oc).append_array(g.c if layer == 0 else g.oc)
		for i in (g.ix if layer == 0 else g.oi): (W.ix if layer == 0 else W.oi).append(i + base)
func _finish() -> void:
	add_child(sk); body_mesh = whole.commit(sk, mat, .0085); var sn := sk.create_skin_from_rest_transforms()
	for m in [body_mesh, body_mesh.get_child(0)]: m.skin = sn; m.skeleton = m.get_path_to(sk); m.extra_cull_margin = 1.5
func _pose() -> void:
	for i in order.size(): sk.set_bone_pose_rotation(i, (j[order[i]] as Node3D).quaternion)
	sk.set_bone_pose_position(0, (j.hips as Node3D).position)

const HS := .84   # Roxine's head, scaled for taller anime proportions
func _build() -> void:
	var rox := kind != "trixsey"
	if rox: _build_roxine(); return
	var skin_ := Geo.hexc("f6cfa8" if rox else "f3cfbd")
	_jt("hips", "", Vector3(0, .80, 0)); _jt("torso", "hips", Vector3(0, .06, 0)); _jt("head", "torso", Vector3(0, .44, .01))
	for s in [-1, 1]:
		var k := "L" if s > 0 else "R"
		_jt("arm" + k, "torso", Vector3(.165 * s if rox else .14 * s, .335, 0)); _jt("fore" + k, "arm" + k, Vector3(0, -.225, 0)); _jt("hand" + k, "fore" + k, Vector3(0, -.225, 0))
		_jt("leg" + k, "hips", Vector3(.085 * s, 0, 0)); _jt("shin" + k, "leg" + k, Vector3(0, -.36, 0)); _jt("foot" + k, "shin" + k, Vector3(0, -.36, 0))
	_head(skin_)
	_trixsey(skin_)

func _hand(g: Geo, col: Color) -> void:
	g.ball(Geo.at(Vector3(0, -.05, .005)), Vector3(.045, .062, .036), col, 8, 6)
	g.tube([Vector3(0, -.03, .02), Vector3(0, -.06, .055)], [.018, .013], 6, col)

const HP := [Vector2(0, -.215), Vector2(.05, -.208), Vector2(.105, -.17), Vector2(.155, -.10), Vector2(.187, -.02), Vector2(.198, .06), Vector2(.182, .14), Vector2(.12, .20), Vector2(0, .225)]
func _hr(y: float) -> float:
	for i in HP.size() - 1:
		if y <= HP[i + 1].y: return lerpf(HP[i].x, HP[i + 1].x, inverse_lerp(HP[i].y, HP[i + 1].y, y))
	return 0.
func _head(col: Color) -> void:
	var g := Geo.new(); g.lathe(Transform3D(Basis.from_scale(Vector3(1, 1, .96)), Vector3(0, .20, 0)), HP, 20, col)
	for s in [-1, 1]: g.ball(Geo.at(Vector3(.195 * s, .16, -.01)), Vector3(.022, .045, .035), col, 8, 6)
	g.tube([Vector3(0, -.07, -.01), Vector3(0, .04, 0)], [.055, .05], 8, col)
	var hs := HS if kind != "trixsey" else 1.
	for i in g.v.size(): g.v[i] *= hs
	for i in g.ov.size(): g.ov[i] *= hs
	_put(g, "head")
	# face decal hugging the head
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 14
	for a in N + 1:
		for b in N + 1:
			var yy := lerpf(-.20, .13, float(a) / N); var an := lerpf(-1.12, 1.12, float(b) / N); var r := _hr(yy) + .0035
			var p := Vector3(sin(an) * r, yy + .20, cos(an) * r * .96)
			st.set_uv(Vector2(.5 + p.x / .40, 1. - inverse_lerp(-.20, .19, yy))); st.set_normal(Vector3(sin(an), 0, cos(an))); st.add_vertex(p)
	for a in N:
		for b in N:
			var i := a * (N + 1) + b
			for q in [i, i + N + 1, i + 1, i + 1, i + N + 1, i + N + 2]: st.add_index(q)
	face_mat = ShaderMaterial.new(); face_mat.shader = load("res://shaders/face.gdshader")
	face_mat.set_shader_parameter("tex", load("res://art/face_%s.png" % ("trixsey" if kind == "trixsey" else "roxine")))
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = face_mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.scale = Vector3.ONE * hs; j.head.add_child(m)

func _tuft(g: Geo, a: Vector3, b: Vector3, bend: Vector3, w: float, col: Color, flat := .5) -> void:
	var p := []; var r := []
	for i in 6:
		var t := i / 5.; p.append(a.lerp(b, t) + bend * sin(t * PI)); r.append(w * [.75, 1., .92, .7, .4, .02][i])
	g.tube(p, r, 6, col, flat, Vector3.RIGHT)
func _cap(g: Geo, col: Color, up := .05) -> void:
	# swept skull cap: full at the back, open above the brow
	var rings := []
	for i in 8:
		var t := i / 7.; var y := lerpf(up, .232, t); var r := (_hr(minf(y, .2)) + .014) if t < .97 else .01
		if i == 6: r = .13
		rings.append([Vector3(0, y + .20, -.028 * (1. - t)), Vector3(r, 0, 0), Vector3(0, 0, r), col])
	g.skin(rings, 18)

func _trixsey(skin_: Color) -> void:
	var hair := Geo.hexc("ab98d8"); var dark := Geo.hexc("473366"); var vest := Geo.hexc("6a3f8f"); var cream := Geo.hexc("e6d5c6"); var pink := Geo.hexc("f191a8"); var skirt := Geo.hexc("8c57b5"); var gold := Geo.hexc("f4cf6a"); var fur := Geo.hexc("b9aec9")
	var g := Geo.new(); _cap(g, hair, .02)
	for t in [[-.18, .30, .10, -.215, .04, .10], [-.12, .35, .16, -.13, .175, .205], [-.04, .37, .185, -.06, .195, .222], [.04, .37, .185, .03, .20, .225], [.11, .35, .16, .125, .175, .205], [.18, .30, .10, .215, .04, .10]]:
		_tuft(g, Vector3(t[0], t[1], t[2] - .03), Vector3(t[3], t[4] + .03, t[5]), Vector3(0, .02, .035), .055, hair)
	for i in 5: var a := lerpf(-1.2, 1.2, i / 4.) + PI; var d := Vector3(sin(a), 0, cos(a)); _tuft(g, d * .14 + Vector3(0, .3, 0), d * .21 + Vector3(0, .06, 0), d * .04, .08, hair)
	_tuft(g, Vector3(0, .42, .02), Vector3(-.08, .50, .06), Vector3(.04, .05, 0), .018, hair)
	for s in [-1, 1]:
		g.ball(Geo.at(Vector3(.20 * s, .34, -.05)), Vector3(.045, .045, .045), pink, 8, 6); _tuft(g, Vector3(.21 * s, .35, -.05), Vector3(.36 * s, .42, -.04), Vector3(0, .06, 0), .04, hair)
	_put(g, "head")
	for s in [-1, 1]: _chain("hair%d" % s, "head", Vector3(.225 * s, .34, -.05), Vector3(.035 * s, -.155, -.012), 6, [.055, .068, .066, .058, .044, .026, .003], hair, .75)
	# mouse top hat, tipped to one side as in the drawing
	var hat := _jt("hat", "head", Vector3(.06, .425, 0)); hat.rotation = Vector3(-.05, 0, -.28)
	g = Geo.new(); g.lathe(Geo.at(Vector3.ZERO), [Vector2(.02, -.012), Vector2(.20, -.01), Vector2(.205, .008), Vector2(.13, .015)], 18, dark); g.lathe(Geo.at(Vector3.ZERO), [Vector2(.125, .0), Vector2(.12, .1), Vector2(.14, .21), Vector2(.135, .22), Vector2(.02, .222)], 18, fur); g.lathe(Geo.at(Vector3.ZERO), [Vector2(.12, .012), Vector2(.13, .015), Vector2(.128, .05), Vector2(.12, .052)], 18, pink)
	for s in [-1, 1]:
		g.ball(Transform3D(Basis(Vector3.FORWARD, .3 * s), Vector3(.125 * s, .25, 0)), Vector3(.075, .078, .022), fur, 12, 8); g.ball(Transform3D(Basis(Vector3.FORWARD, .3 * s), Vector3(.125 * s, .25, .016)), Vector3(.048, .05, .014), pink, 10, 6, false)
	hat_mesh = g.commit(hat, mat, .009)
	var hm := MeshInstance3D.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		for y in 2: var a := lerpf(-.75, .75, i / 8.); st.set_uv(Vector2(i / 8., 1 - y)); st.set_normal(Vector3(sin(a), 0, cos(a))); st.add_vertex(Vector3(sin(a) * (.125 + .014 * y), .06 + .13 * y, cos(a) * (.125 + .014 * y)))
	for i in 8:
		for q in [0, 1, 2, 2, 1, 3]: st.add_index(i * 2 + q)
	hm.mesh = st.commit(); var hf := ShaderMaterial.new(); hf.shader = load("res://shaders/face.gdshader"); hf.set_shader_parameter("tex", load("res://art/face_hat.png")); hm.material_override = hf; hat.add_child(hm)
	g = Geo.new()  # blouse, vest, bow
	g.lathe(Geo.at(Vector3.ZERO, 0, Vector3(1, 1, .74)), [Vector2(.095, -.06), Vector2(.10, .03), Vector2(.125, .2), Vector2(.13, .3), Vector2(.08, .37), Vector2(.05, .41)], 14, cream)
	g.lathe(Geo.at(Vector3(0, 0, -.004), 0, Vector3(1, 1, .8)), [Vector2(.09, -.075), Vector2(.115, -.07), Vector2(.11, .03), Vector2(.13, .16), Vector2(.10, .20)], 14, vest)
	g.tube([Vector3(-.055, .37, .03), Vector3(0, .31, .11), Vector3(.055, .37, .03)], [.022, .028, .022], 6, vest)
	for s in [-1, 1]:
		g.tube([Vector3(0, .295, .115), Vector3(.05 * s, .325, .125), Vector3(.09 * s, .29, .115)], [.012, .034, .03], 6, pink, .5); _tuft(g, Vector3(0, .29, .118), Vector3(.045 * s, .14, .125), Vector3.ZERO, .018, pink); g.ball(Geo.at(Vector3(.035 * s, .06, .095)), Vector3.ONE * .012, gold, 6, 4)
		g.tube([Vector3(0, .2, -.10), Vector3(.10 * s, .27, -.15), Vector3(.13 * s, .18, -.14)], [.015, .05, .04], 6, pink, .4)
	_put(g, "torso")
	g = Geo.new()  # knee-length pleated skirt, two tiers with cream trim
	for tier in [[.05, -.17, .11, .235, skirt], [-.09, -.31, .19, .29, vest]]:
		var rings := []
		for i in 5:
			var t := i / 4.; rings.append([Vector3(0, lerpf(tier[0], tier[1], t), 0), Vector3(lerpf(tier[2], tier[3], sqrt(t)), 0, 0), Vector3(0, 0, lerpf(tier[2], tier[3], sqrt(t)) * .9), tier[4] if i < 4 else cream])
		g.skin(rings, 20)
		for i in 16:
			var a := TAU * i / 16; var d := Vector3(sin(a), 0, cos(a) * .9); g.tube([d * tier[2] * 1.03 + Vector3(0, tier[0] - .02, 0), d * lerpf(tier[2], tier[3], .7) * 1.03 + Vector3(0, lerpf(tier[0], tier[1], .5), 0), d * tier[3] * 1.01 + Vector3(0, tier[1] + .012, 0)], [.008, .02, .032], 5, tier[4], .6, Vector3.UP, false)
			g.ball(Geo.at(d * tier[3] * 1.01 + Vector3(0, tier[1], 0)), Vector3(.034, .02, .034), cream, 6, 4, false)
	_put(g, "hips")
	_chain("tail", "hips", Vector3(0, -.05, -.16), Vector3(0, .02, -.16), 8, [.03, .029, .027, .025, .022, .019, .015, .011, .003], pink, 1.)
	for k in ["L", "R"]:
		g = Geo.new(); g.ball(Geo.at(Vector3(0, -.05, 0)), Vector3(.075, .09, .075), cream, 10, 8); g.tube([Vector3(0, -.1, 0), Vector3(0, -.23, 0)], [.05, .045], 8, cream); _put(g, "arm" + k)
		g = Geo.new(); g.tube([Vector3(0, .02, 0), Vector3(0, -.1, 0), Vector3(0, -.17, 0), Vector3(0, -.19, 0)], [.045, .058, .06, .035], 8, cream); g.tube([Vector3(0, -.18, 0), Vector3(0, -.21, 0)], [.045, .045], 8, vest); _put(g, "fore" + k)
		g = Geo.new(); _hand(g, skin_); _put(g, "hand" + k)
		var stripes := func(g: Geo, y0: float, y1: float, r0: float, r1: float) -> void:
			var p := []; var r := []; var cs := []
			for i in 5:
				for e in 2: p.append(Vector3(0, lerpf(y0, y1, (i + e * .96) / 5.), 0)); r.append(lerpf(r0, r1, (i + e) / 5.)); cs.append(dark if i % 2 == 0 else cream)
			g.tube(p, r, 10, dark, 1., Vector3.RIGHT, true, cs)
		g = Geo.new(); stripes.call(g, .02, -.38, .068, .05); _put(g, "leg" + k)
		g = Geo.new(); stripes.call(g, .02, -.33, .052, .036); _put(g, "shin" + k)
		g = Geo.new(); g.tube([Vector3(0, .05, 0), Vector3(0, .0, 0)], [.046, .05], 8, cream); g.ball(Geo.at(Vector3(0, -.025, .05)), Vector3(.055, .045, .115), dark, 10, 8); g.ball(Geo.at(Vector3(0, -.06, .04)), Vector3(.06, .02, .125), Geo.hexc("201530"), 10, 6); g.tube([Vector3(-.05, 0, .06), Vector3(0, .025, .065), Vector3(.05, 0, .06)], [.011, .011, .011], 5, gold); _put(g, "foot" + k)


# --- Roxine, modelled from the family drawing --------------------------------
func _lock(g: Geo, pts: Array, w: float, side: Vector3, col: Color, hi: Color, flat := .42) -> void:
	# one pointed lock of hair along a curve, with a highlight band
	var p := []; var r := []; var cs := []; var n := 8
	for i in n:
		var t := float(i) / (n - 1); var u := 1. - t
		p.append(pts[0] * u * u * u + pts[1] * 3. * u * u * t + pts[2] * 3. * u * t * t + pts[3] * t * t * t)
		r.append(w * [.55, .92, 1.08, 1.05, .90, .66, .36, .012][i]); cs.append(hi if i in [2, 3] else col)
	g.tube(p, r, 7, col, flat, side, true, cs)

func _build_roxine() -> void:
	hipy = .93
	_jt("hips", "", Vector3(0, .93, 0)); _jt("torso", "hips", Vector3(0, .07, 0)); _jt("head", "torso", Vector3(0, .475, .012))
	for s in [-1, 1]:
		var k := "L" if s > 0 else "R"
		_jt("arm" + k, "torso", Vector3(.158 * s, .372, -.005)); _jt("fore" + k, "arm" + k, Vector3(0, -.245, 0)); _jt("hand" + k, "fore" + k, Vector3(0, -.235, 0))
		_jt("leg" + k, "hips", Vector3(.083 * s, -.01, 0)); _jt("shin" + k, "leg" + k, Vector3(0, -.435, 0)); _jt("foot" + k, "shin" + k, Vector3(0, -.415, 0))
	var skin_ := Geo.hexc("e8b48c"); var hair := Geo.hexc("7d3434"); var hi := Geo.hexc("a84f42"); var coat := Geo.hexc("e08e2c"); var lin := Geo.hexc("e6cfa6"); var shirt := Geo.hexc("3a4468"); var pant := Geo.hexc("38808a"); var trim := Geo.hexc("22586a"); var thread := Geo.hexc("e9d7a8"); var boot := Geo.hexc("a8443a"); var sole := Geo.hexc("43283a"); var metal := Geo.hexc("f0cf74"); var strap := Geo.hexc("5d3340")
	_head(skin_)
	var g := Geo.new()
	# hair: a close cap, then layered locks. All in head units, scaled to HS at the end.
	var rings := []
	for i in 9:
		var t := i / 8.; var y := lerpf(.0, .245, sin(t * PI / 2)); var r: float = (_hr(minf(y, .19)) + .012) if i < 7 else [.105, .012][i - 7]
		rings.append([Vector3(0, y + .20, -.032 * (1. - t)), Vector3(r, 0, 0), Vector3(0, 0, r * .98), hair])
	g.skin(rings, 20)
	# fringe: long, uneven, the middle lock falling between the eyes
	for f in [[-.13, .355, -.215, .13, .19, .050], [-.095, .39, -.150, .125, .235, .052], [-.05, .41, -.085, .155, .245, .050], [-.005, .415, -.012, .105, .252, .046], [.04, .415, .058, .165, .248, .050], [.085, .395, .128, .12, .235, .052], [.125, .36, .196, .15, .195, .050]]:
		var a := Vector3(f[0] * .55, f[1], .085); var e := Vector3(f[2], f[3] + .04, f[4] - .012)
		_lock(g, [a, a + Vector3(f[0] * .4, .035, .105), Vector3(lerpf(f[0], f[2], .7), lerpf(f[1], f[3], .45) + .02, f[4] + .012), e], f[5], Vector3(1, 0, -signf(f[2]) * absf(f[2]) * 2.2).normalized(), hair, hi)
	# sides: sweep past the ears and flick outward
	for s in [-1, 1]:
		for q in [[.095, .03, .262, .150, .046], [.035, .005, .300, .185, .050], [-.035, -.01, .275, .115, .052]]:
			var a := Vector3(.12 * s, .37, q[0]); _lock(g, [a, Vector3(.235 * s, .33, q[0] + .02), Vector3(.200 * s, .17, q[0] + q[1]), Vector3(q[2] * s, q[3] - .015, q[0] + .035)], q[4], Vector3(.15 * s, 0, 1).normalized(), hair, hi)
	# back: three shingled rows
	for row in [[8, .29, .225, .045, .056, 1.65], [7, .35, .262, .135, .066, 1.7], [6, .41, .262, .245, .070, 1.6]]:
		for i in row[0]:
			var a := lerpf(-row[5], row[5], float(i) / (row[0] - 1)) + PI; var d := Vector3(sin(a), 0, cos(a)); var jag := .035 * float(i % 2)
			_lock(g, [d * .06 + Vector3(0, row[1] + .03, 0), d * (row[2] - .01) + Vector3(0, row[1] + .025, 0), d * (row[2] - .015) + Vector3(0, row[3] + .07, 0), d * (row[2] + .055 + jag) + Vector3(sin(a * 3.) * .02, row[3] - jag, 0)], row[4], Vector3(cos(a), 0, -sin(a)), hair, hi)
	# the double cowlick
	_lock(g, [Vector3(-.01, .43, .01), Vector3(-.05, .54, .02), Vector3(.05, .585, .05), Vector3(.115, .525, .085)], .021, Vector3.FORWARD, hair, hi, .7)
	_lock(g, [Vector3(-.015, .43, -.01), Vector3(-.07, .50, 0), Vector3(-.10, .53, .03), Vector3(-.125, .485, .055)], .017, Vector3.FORWARD, hair, hi, .7)
	for i in g.v.size(): g.v[i] *= HS
	for i in g.ov.size(): g.ov[i] *= HS
	_put(g, "head")

	# shirt and neck
	g = Geo.new(); g.lathe(Geo.at(Vector3(0, 0, .004), 0, Vector3(1, 1, .70)), [Vector2(.122, -.09), Vector2(.112, .04), Vector2(.125, .16), Vector2(.142, .28), Vector2(.132, .36), Vector2(.075, .415), Vector2(.052, .43)], 18, shirt)
	g.lathe(Geo.at(Vector3(0, .418, .004), 0, Vector3(1, 1, .8)), [Vector2(.066, -.012), Vector2(.072, 0), Vector2(.066, .014), Vector2(.05, .012)], 14, lin); _put(g, "torso")
	# open hoodie with a real lining, flaring at the hem
	var grid := []
	for q in [[.415, .085, .065, .50], [.385, .148, .098, .46], [.30, .176, .124, .50], [.18, .172, .128, .56], [.06, .176, .132, .60], [-.015, .190, .142, .66], [-.060, .198, .150, .72], [-.072, .193, .145, .72]]:
		var row := []
		for i in 21:
			var a := lerpf(q[3], TAU - q[3], i / 20.); var fold := 1. + .028 * sin(i * 2.3 + q[0] * 9.) * smoothstep(.3, -.1, q[0]); row.append(Vector3(sin(a) * q[1] * fold, q[0], cos(a) * q[2] * fold - .006))
		grid.append(row)
	g = Geo.new(); g.cloth(grid, coat, lin, .016)
	for s in [-1, 1]:
		var e: Array = []; var er := []
		for r in grid: e.append((r[0] if s > 0 else r[-1]) + Vector3(.004 * s, 0, .006)); er.append(.017)
		g.tube(e, er, 7, lin, .8)
	# big slouchy hood
	g.tube([Vector3(-.085, .395, .085), Vector3(-.145, .405, .02), Vector3(-.150, .415, -.075), Vector3(-.075, .41, -.150), Vector3(.075, .41, -.150), Vector3(.150, .415, -.075), Vector3(.145, .405, .02), Vector3(.085, .395, .085)], [.026, .046, .058, .066, .066, .058, .046, .026], 10, coat, 1., Vector3.UP)
	g.blob(Geo.at(Vector3(0, .325, -.165)), Vector3(.135, .125, .075), coat, .06, 1., 14, 9); g.tube([Vector3(-.07, .425, -.10), Vector3(0, .418, -.118), Vector3(.07, .425, -.10)], [.02, .05, .02], 8, lin, .6, Vector3.UP)
	for s in [-1, 1]: g.tube([Vector3(.075 * s, .385, .098), Vector3(.082 * s, .30, .128), Vector3(.078 * s, .235, .134)], [.0065, .0065, .0065], 5, lin); g.ball(Geo.at(Vector3(.078 * s, .228, .134)), Vector3.ONE * .011, metal, 6, 4)
	_put(g, "torso")
	# hips: wrapped belt, slanted buckle with its notch
	g = Geo.new(); g.lathe(Geo.at(Vector3.ZERO, 0, Vector3(1, 1, .78)), [Vector2(.118, .10), Vector2(.138, .03), Vector2(.158, -.05), Vector2(.150, -.12), Vector2(.05, -.165)], 18, pant)
	var bt := Transform3D(Basis(Vector3.BACK, .10) * Basis.from_scale(Vector3(1, 1, .80)), Vector3(0, .015, 0)); g.lathe(bt, [Vector2(.14, -.022), Vector2(.158, -.02), Vector2(.161, .02), Vector2(.145, .032)], 18, strap); g.lathe(Transform3D(Basis(Vector3.BACK, -.16) * Basis.from_scale(Vector3(1, 1, .80)), Vector3(0, -.008, 0)), [Vector2(.145, -.016), Vector2(.166, -.012), Vector2(.167, .012), Vector2(.15, .018)], 18, sole)
	g.box(Transform3D(Basis(Vector3.BACK, .14), Vector3(.015, .008, .138)), Vector3(.098, .070, .030), metal, 1., true, 0., .5); g.box(Transform3D(Basis(Vector3.BACK, .14), Vector3(.004, .016, .153)), Vector3(.030, .034, .012), strap, 1., false); g.box(Transform3D(Basis(Vector3.BACK, .14), Vector3(.028, -.006, .153)), Vector3(.026, .022, .012), strap, 1., false)
	var cp := []; var cr := []   # spare whip, coiled at his side
	for i in 34: var a := i * .56; cp.append(Vector3(-.178 - .006 * (i % 3), -.075 + cos(a) * .062, .02 + sin(a) * .062)); cr.append(.0095)
	g.tube(cp, cr, 5, metal, 1., Vector3.RIGHT); _put(g, "hips")

	for k in ["L", "R"]:
		var s := 1. if k == "L" else -1.; var long_: bool = k == "R"
		# arm: one continuous skin, sleeve pushed up on the right, short on the left
		g = Geo.new(); g.tube([Vector3(0, .02, 0), Vector3(0, -.12, 0), Vector3(0, -.225, 0), Vector3(0, -.265, 0), Vector3(0, -.34, 0), Vector3(0, -.43, 0), Vector3(0, -.485, 0)], [.040, .040, .036, .036, .037, .030, .026], 10, skin_); _put(g, "arm" + k, "fore" + k, .06)
		g = Geo.new()
		if long_:
			g.tube([Vector3(-.012 * s, .055, 0), Vector3(.018 * s, .015, 0), Vector3(.022 * s, -.06, 0), Vector3(.016 * s, -.15, .002), Vector3(.008 * s, -.225, .006), Vector3(.004, -.27, .004), Vector3(0, -.325, 0), Vector3(0, -.355, 0)], [.045, .078, .088, .086, .080, .084, .076, .05], 12, coat)
			g.tube([Vector3(0, -.315, 0), Vector3(0, -.335, 0), Vector3(0, -.365, 0), Vector3(0, -.378, 0)], [.072, .080, .076, .05], 12, lin)
		else:
			g.tube([Vector3(-.012 * s, .055, 0), Vector3(.018 * s, .015, 0), Vector3(.024 * s, -.06, 0), Vector3(.018 * s, -.13, 0), Vector3(.012 * s, -.185, 0)], [.045, .078, .088, .090, .086], 12, coat)
			g.tube([Vector3(.012 * s, -.165, 0), Vector3(.012 * s, -.185, 0), Vector3(.012 * s, -.215, 0), Vector3(.012 * s, -.226, 0)], [.084, .093, .089, .05], 12, lin)
		_put(g, "arm" + k, "fore" + k, .07)
		g = Geo.new()
		if not long_: g.tube([Vector3(0, -.178, 0), Vector3(0, -.186, 0), Vector3(0, -.200, 0), Vector3(0, -.208, 0)], [.036, .044, .044, .036], 12, metal)
		else: g.tube([Vector3(0, -.165, 0), Vector3(0, -.175, 0), Vector3(0, -.215, 0), Vector3(0, -.225, 0)], [.030, .036, .034, .028], 10, strap)
		_put(g, "fore" + k)
		g = Geo.new(); _fingers(g, skin_, s, long_); _put(g, "hand" + k)
		# leg: shin skin under wide, patched trousers
		g = Geo.new(); g.tube([Vector3(0, -.30, 0), Vector3(0, -.42, .004), Vector3(0, -.47, 0), Vector3(0, -.58, -.010), Vector3(0, -.70, -.004), Vector3(0, -.82, 0)], [.050, .052, .047, .052, .040, .036], 10, skin_); _put(g, "leg" + k, "shin" + k, .07)
		grid = []; var prof := [[.045, .066], [-.04, .094], [-.15, .098], [-.27, .098], [-.37, .106], [-.435, .116], [-.49, .118], [-.53, .100]] if not long_ else [[.045, .066], [-.04, .094], [-.15, .098], [-.27, .094], [-.38, .096], [-.44, .102], [-.52, .100], [-.60, .098], [-.65, .100]]
		for r in prof.size():
			var row := []
			for i in 16:
				var a := TAU * i / 16.; var last := r == prof.size() - 1; var rag := (.030 * sin(i * 2.1) + .035 * float(i % 5 == 0)) if last and long_ else 0.; var f := 1. + .05 * sin(i * 1.9 + r * 1.3) * smoothstep(0., 3., r); row.append(Vector3(sin(a) * prof[r][1] * f + .010 * s, prof[r][0] + rag, cos(a) * prof[r][1] * f * .96))
			grid.append(row)
		g = Geo.new(); g.cloth(grid, pant, trim, .012, true)
		if not long_: g.tube([Vector3(.01 * s, -.490, 0), Vector3(.01 * s, -.505, 0), Vector3(.01 * s, -.535, 0), Vector3(.01 * s, -.545, 0)], [.108, .122, .116, .09], 16, trim)
		# big side pocket: a darker panel edged with running stitch
		var P := func(u: float, y: float) -> Vector3: var a := s * lerpf(.35, 2.1, u); return Vector3(sin(a) * .107 + .010 * s, y, cos(a) * .103)
		var pan := []
		for y in 5: var row := []; for u in 7: row.append(P.call(u / 6., lerpf(-.06, -.30 + .05 * absf(u - 3) / 3., y / 4.))); pan.append(row)
		g.cloth(pan, trim, trim, .004, false, false)
		for i in 9: var u := i / 8.; var a: Vector3 = P.call(u, -.085); var e: Vector3 = P.call(minf(u + .06, 1.), -.085); g.tube([a * Vector3(1.03, 1, 1.03), e * Vector3(1.03, 1, 1.03)], [.0045, .0045], 4, thread, 1., Vector3.UP, false)
		if long_:   # knee patch
			var kp := []
			for y in 5: var row := []; for u in 6: var a := lerpf(-.75, .75, u / 5.); row.append(Vector3(sin(a) * .109 + .01 * s, lerpf(-.35, -.49, y / 4.), cos(a) * .106)); kp.append(row)
			g.cloth(kp, Geo.hexc("5aa3a0"), trim, .004, false, false)
			for i in 6:
				for y in [-.355, -.495]: var a := lerpf(-.68, .60, i / 5.); g.tube([Vector3(sin(a) * .115 + .01 * s, y, cos(a) * .112), Vector3(sin(a + .11) * .115 + .01 * s, y, cos(a + .11) * .112)], [.0045, .0045], 4, thread, 1., Vector3.UP, false)
		_put(g, "leg" + k, "shin" + k, .08)
		# boots: slouched cuff, buckled strap, stitched panel, big toe cap
		g = Geo.new(); g.tube([Vector3(0, .185, -.005), Vector3(0, .13, -.008), Vector3(0, .06, -.008), Vector3(0, -.01, .0), Vector3(0, -.045, .01)], [.070, .078, .068, .074, .06], 12, boot)
		for q in [[.205, .083, lin], [.165, .088, boot], [.128, .084, boot]]: g.tube([Vector3(0, q[0] + .017, -.005), Vector3(0, q[0] + .010, -.005), Vector3(0, q[0] - .012, -.005), Vector3(0, q[0] - .020, -.005)], [q[1] - .012, q[1], q[1], q[1] - .012], 14, q[2])
		var fr := []   # foot, lofted heel to toe
		for q in [[-.085, .018, .020, .030], [-.070, .058, .058, .010], [.0, .070, .072, .010], [.075, .076, .064, -.004], [.140, .088, .058, -.014], [.200, .084, .050, -.020], [.238, .050, .032, -.030], [.246, .002, .002, -.034]]: fr.append([Vector3(.004 * s, q[3], q[0]), Vector3(q[1], 0, 0), Vector3(0, q[2], 0), boot])
		g.skin(fr, 14)
		var tc := []
		for q in [[.128, .086, .060, -.014], [.140, .094, .064, -.012], [.200, .091, .056, -.018], [.238, .062, .040, -.026], [.256, .034, .022, -.030], [.262, .002, .002, -.032]]: tc.append([Vector3(.004 * s, q[3], q[0]), Vector3(q[1], 0, 0), Vector3(0, q[2], 0), strap])
		g.skin(tc, 14)
		var sl := []
		for q in [[-.095, .030], [-.075, .070], [0., .080], [.08, .086], [.15, .100], [.215, .094], [.252, .066], [.270, .034], [.275, .002]]: sl.append([Vector3(.004 * s, -.062, q[0]), Vector3(q[1], 0, 0), Vector3(0, .024 * minf(1., q[1] * 24.), 0), sole])
		g.skin(sl, 14); g.tube([Vector3(-.078, .035, .02), Vector3(-.05, .066, .055), Vector3(0, .074, .068), Vector3(.05, .066, .055), Vector3(.078, .035, .02)], [.012, .015, .015, .015, .012], 6, strap, .6, Vector3.UP); g.box(Transform3D(Basis(Vector3.RIGHT, -.5), Vector3(.034 * s, .073, .072)), Vector3(.040, .034, .016), metal, 1., true, 0., .5); _put(g, "foot" + k)
	if kind == "villager": scale = Vector3.ONE * .97

func _fingers(g: Geo, col: Color, s: float, fist: bool) -> void:
	g.blob(Geo.at(Vector3(0, -.045, 0)), Vector3(.024, .046, .036), col, .0, 1., 10, 7)
	if fist:
		for i in 4: g.tube([Vector3(0, -.075, .027 - i * .017), Vector3(-.022 * s, -.094, .027 - i * .017), Vector3(-.036 * s, -.072, .027 - i * .017)], [.011, .0115, .009], 6, col, 1., Vector3.BACK)
	else:
		for i in 4: g.tube([Vector3(0, -.078, .030 - i * .019), Vector3(.002, -.115 - .008 * float(i in [1, 2]), .042 - i * .026), Vector3(.0, -.142 - .012 * float(i in [1, 2]), .048 - i * .030)], [.011, .0095, .005], 6, col, 1., Vector3.BACK)
	g.tube([Vector3(0, -.03, .028), Vector3(-.006 * s, -.058, .056), Vector3(-.008 * s, -.086, .062)], [.013, .011, .006], 6, col, 1., Vector3.RIGHT)

func _chain(nm: String, parent: String, at: Vector3, step: Vector3, cnt: int, rad: Array, col: Color, flat: float) -> void:
	var prev := parent; var segs := []
	for i in cnt:
		var q := _jt("%s_%d" % [nm, i], prev, at if i == 0 else step); prev = "%s_%d" % [nm, i]
		var g := Geo.new(); g.tube([Vector3.ZERO - step * .08, step * .5, step * 1.06], [rad[i], (rad[i] + rad[i + 1]) * .5, rad[i + 1]], 7, col, flat); _put(g, prev); segs.append(q)
	tails.append({"n": nm, "s": segs})

# --- animation ---------------------------------------------------------------
func _r(n: String, e: Vector3, w: float) -> void: j[n].rotation = j[n].rotation.lerp(e, w)
var _t := 0.0
func animate(d: float, state: String, speed := 0., k := 0.) -> void:
	_t += d; var w := 1. - exp(-d * 16.); var hy := .80; var s := sin(phase); var co := cos(phase)
	phase += d * (5. + speed * 1.75) if speed > .3 else 0.
	var lean := Vector3.ZERO
	match state:
		"move":
			if speed > .3:
				var a := clampf(speed / 6., .3, 1.1); hy += absf(co) * .05 * a - .03
				_r("legL", Vector3(-s * .95 * a, 0, 0), w); _r("legR", Vector3(s * .95 * a, 0, 0), w)
				_r("shinL", Vector3(maxf(0, co) * 1.5 * a + .15, 0, 0), w); _r("shinR", Vector3(maxf(0, -co) * 1.5 * a + .15, 0, 0), w)
				_r("armL", Vector3(s * .9 * a, 0, .28), w); _r("armR", Vector3(-s * .9 * a, 0, -.28), w); _r("foreL", Vector3(-1.1 * a, 0, 0), w); _r("foreR", Vector3(-1.1 * a, 0, 0), w)
				_r("torso", Vector3(.20 * a, s * .16, 0), w); _r("head", Vector3(-.12 * a, -s * .10, 0), w); _r("footL", Vector3(.2 * s, 0, 0), w); _r("footR", Vector3(-.2 * s, 0, 0), w)
			else:
				var b := sin(_t * 2.2); hy += b * .006
				_r("legL", Vector3(-.03, .12, .07), w); _r("legR", Vector3(.05, -.12, -.07), w); _r("shinL", Vector3(.05, 0, 0), w); _r("shinR", Vector3(.05, 0, 0), w); _r("footL", Vector3.ZERO, w); _r("footR", Vector3.ZERO, w)
				_r("armL", Vector3(.05, 0, .26 + b * .02), w); _r("armR", Vector3(-.1, 0, -.26 - b * .02), w); _r("foreL", Vector3(-.35, 0, 0), w); _r("foreR", Vector3(-.5, 0, 0), w)
				_r("torso", Vector3(b * .015, .06, 0), w); _r("head", Vector3(-b * .02, sin(_t * .7) * .12, 0), w)
		"air":
			var u := clampf(speed / 8., -1, 1)
			_r("legL", Vector3(-.9, 0, .05), w); _r("legR", Vector3(.25 - u * .3, 0, -.05), w); _r("shinL", Vector3(1.2, 0, 0), w); _r("shinR", Vector3(.7, 0, 0), w)
			_r("armL", Vector3(-.3 - u * .5, 0, 1.1 - u * .4), w); _r("armR", Vector3(-.3 - u * .5, 0, -1.1 + u * .4), w); _r("foreL", Vector3(-.5, 0, 0), w); _r("foreR", Vector3(-.5, 0, 0), w); _r("torso", Vector3(.1 + u * .1, 0, 0), w); _r("head", Vector3(-.1, 0, 0), w)
		"roll":
			hy = .48; lean.x = k * TAU
			for q in ["L", "R"]: _r("leg" + q, Vector3(-1.9, 0, 0), w * 2); _r("shin" + q, Vector3(2.1, 0, 0), w * 2); _r("arm" + q, Vector3(-1.2, 0, 0), w * 2); _r("fore" + q, Vector3(-1.4, 0, 0), w * 2)
			_r("torso", Vector3(.7, 0, 0), w * 2); _r("head", Vector3(.5, 0, 0), w * 2)
		"swingA", "swingB", "spin":
			var m := -1. if state == "swingB" else 1.; var e := smoothstep(.08, .42, k)
			hy = .74; var tw := lerpf(-.8, .75, e) * m
			if state == "spin": lean.y = e * TAU
			_r("torso", Vector3(.16, tw if state != "spin" else -.4, 0), .6); _r("head", Vector3(0, -tw * .7, 0), .6); _r("armR", Vector3(-1.45, lerpf(-1.1, .9, e) * m, -.35), .7); _r("foreR", Vector3(lerpf(-1.3, -.1, e), 0, 0), .7); _r("armL", Vector3(.5, 0, .8), .4); _r("foreL", Vector3(-.8, 0, 0), .4)
			_r("legL", Vector3(-.65, 0, .1), .4); _r("legR", Vector3(.55, 0, -.1), .4); _r("shinL", Vector3(.6, 0, 0), .4); _r("shinR", Vector3(.35, 0, 0), .4)
		"hook":
			lean.x = .5; _r("armR", Vector3(-2.9, 0, -.1), .5); _r("foreR", Vector3.ZERO, .5); _r("armL", Vector3(.4, 0, .5), w); _r("legL", Vector3(.3, 0, 0), w); _r("legR", Vector3(.7, 0, 0), w); _r("shinL", Vector3(.6, 0, 0), w); _r("shinR", Vector3(.9, 0, 0), w)
		"hurt": _r("torso", Vector3(-.4, .3, 0), .5); _r("head", Vector3(-.3, 0, 0), .5); _r("armL", Vector3(-.6, 0, 1.1), .5); _r("armR", Vector3(-.6, 0, -1.1), .5); _r("legL", Vector3(-.5, 0, 0), .5); _r("shinL", Vector3(.8, 0, 0), .5)
		"cheer": _r("armR", Vector3(-3.0, 0, -.15), w); _r("foreR", Vector3(-.1, 0, 0), w); _r("armL", Vector3(0, 0, .5), w); _r("foreL", Vector3(-1.4, 0, 0), w); _r("legL", Vector3(0, 0, .1), w); _r("legR", Vector3(0, 0, -.1), w); _r("torso", Vector3(-.08, 0, 0), w); _r("head", Vector3(-.2, 0, 0), w); _r("shinL", Vector3.ZERO, w); _r("shinR", Vector3.ZERO, w)
		"taunt":  # finger to lips, hand to hat, cheeky bend
			hy += absf(sin(_t * 7.)) * .04; _r("torso", Vector3(.35, 0, .12), w); _r("head", Vector3(-.25, 0, .25), w); _r("armR", Vector3(-2.7, 0, -.75), w); _r("foreR", Vector3(-1.2, 0, 0), w); _r("armL", Vector3(-1.1, 0, -.1), w); _r("foreL", Vector3(-2.0, 0, 0), w); _r("legL", Vector3(-.3, 0, .08), w); _r("legR", Vector3(-.25, 0, -.08), w); _r("shinL", Vector3(.1, 0, 0), w); _r("shinR", Vector3(.1, 0, 0), w)
		"throw": _r("armR", Vector3(lerpf(-3.2, -.6, k), 0, -.2), .5); _r("foreR", Vector3(lerpf(-1.2, 0, k), 0, 0), .5); _r("torso", Vector3(lerpf(-.3, .4, k), 0, 0), .4); _r("legL", Vector3(-.5, 0, 0), .4); _r("legR", Vector3(.4, 0, 0), .4)
		"dizzy":
			hy = .70; lean.z = sin(_t * 5.) * .10; _r("torso", Vector3(.45, sin(_t * 5.) * .2, 0), w); _r("head", Vector3(.2, 0, sin(_t * 5. + 1.) * .4), w); _r("armL", Vector3(-.4, 0, .15), w); _r("armR", Vector3(-.4, 0, -.15), w); _r("foreL", Vector3.ZERO, w); _r("foreR", Vector3.ZERO, w)
			for q in ["L", "R"]: _r("leg" + q, Vector3(-.5, 0, .1 if q == "L" else -.1), w); _r("shin" + q, Vector3(.9, 0, 0), w)
	j.hips.position.y = lerpf(j.hips.position.y, hy + hipy - .80, w); j.hips.rotation = lean if state in ["roll", "spin"] else j.hips.rotation.lerp(lean, w)
	for c in tails:
		for i in c.s.size():
			if c.n == "tail": c.s[i].rotation = Vector3([.25, .15, .25, .35, .4, .1, -.45, -.6][i] + sin(_t * 2.4 - i * .6) * .10, sin(_t * 1.7 - i * .5) * .16, 0)
			else: c.s[i].rotation = Vector3(clampf(absf(speed) * .035, 0, .22) + sin(_t * 2. - i * .7) * .05, 0, sin(_t * 1.6 - i * .6) * .05)
	_pose()

# Collapse a posed character into one still mesh (petrified villagers).
static func statue(pose: String, parent: Node3D, at: Vector3, yaw: float, size := 1.) -> void:
	var r := Rig.make("villager")
	for i in 40: r.animate(.05, pose, 0., .5)
	var M := []
	for nm in r.order:
		var x := Transform3D.IDENTITY; var q: Node = r.j[nm]
		while q != r: x = (q as Node3D).transform * x; q = q.get_parent()
		M.append(x * Transform3D(Basis.IDENTITY, -r._rest(nm)))
	var g := r.whole
	for L in 2:
		var V := g.v if L == 0 else g.ov; var N := g.n if L == 0 else g.on; var I := g.bi if L == 0 else g.obi; var W := g.bw if L == 0 else g.obw
		for i in V.size():
			var a: Transform3D = M[I[i * 4]]; var b: Transform3D = M[I[i * 4 + 1]]; var k := W[i * 4 + 1]; V[i] = (a * V[i]).lerp(b * V[i], k); N[i] = (a.basis * N[i]).lerp(b.basis * N[i], k).normalized()
		if L == 0: g.v = V; g.n = N
		else: g.ov = V; g.on = N
	g.bi = PackedInt32Array(); g.bw = PackedFloat32Array(); g.obi = PackedInt32Array(); g.obw = PackedFloat32Array()
	g.simplify(.034)
	var m := Geo.new_cel(1., .2); m.set_shader_parameter("stone", 1.)
	var mi := g.commit(parent, m, .010); Geo.far(mi, 60.); mi.transform = Geo.at(at, yaw, Vector3.ONE * size); r.free()
	var b := StaticBody3D.new(); var s := CollisionShape3D.new(); var c := CylinderShape3D.new(); c.radius = .35; c.height = 1.7; s.shape = c; s.position.y = .85; b.add_child(s); mi.add_child(b)
