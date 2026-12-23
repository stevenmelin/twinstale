class_name Rig
extends Node3D
# Hand-built characters with code-driven animation. Faces +Z.
# Roxine and Trixsey follow the family's original drawings; Maxine's bow design comes later.
var j := {}
var mat: ShaderMaterial
var face_mat: ShaderMaterial
var kind := "roxine"
var tails: Array = []
var phase := 0.0

static func make(k: String, petrified := false) -> Rig:
	var r := Rig.new(); r.kind = k; r.mat = Geo.new_cel(0., .4); r._build()
	if petrified: r.set_stone(1.)
	return r
func set_stone(s: float) -> void:
	mat.set_shader_parameter("stone", s)
	if face_mat: face_mat.set_shader_parameter("stone", s)
func set_flash(s: float) -> void:
	mat.set_shader_parameter("flash", s)
	if face_mat: face_mat.set_shader_parameter("flash", s)
func _jt(name_: String, parent: String, p: Vector3) -> Node3D:
	var q := Node3D.new(); q.position = p; (j[parent] if parent else self).add_child(q); j[name_] = q; return q
func _put(g: Geo, joint: String, w := .009) -> MeshInstance3D: return g.commit(j[joint], mat, w)

func _build() -> void:
	var rox := kind != "trixsey"
	var skin_ := Geo.hexc("f6cfa8" if rox else "f3cfbd")
	_jt("hips", "", Vector3(0, .80, 0)); _jt("torso", "hips", Vector3(0, .06, 0)); _jt("head", "torso", Vector3(0, .44, .01))
	for s in [-1, 1]:
		var k := "L" if s > 0 else "R"
		_jt("arm" + k, "torso", Vector3(.165 * s if rox else .14 * s, .335, 0)); _jt("fore" + k, "arm" + k, Vector3(0, -.225, 0)); _jt("hand" + k, "fore" + k, Vector3(0, -.225, 0))
		_jt("leg" + k, "hips", Vector3(.085 * s, 0, 0)); _jt("shin" + k, "leg" + k, Vector3(0, -.36, 0)); _jt("foot" + k, "shin" + k, Vector3(0, -.36, 0))
	_head(skin_)
	if rox: _roxine(skin_)
	else: _trixsey(skin_)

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
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = face_mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; j.head.add_child(m)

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

func _roxine(skin_: Color) -> void:
	var v := kind == "villager"
	var hair := Geo.hexc("7a3b3f"); var coat := Geo.hexc("f0a63a"); var lin := Geo.hexc("fbe9c4"); var shirt := Geo.hexc("35405f"); var pant := Geo.hexc("2f7f86"); var trim := Geo.hexc("1f5a68"); var boot := Geo.hexc("b4483a"); var sole := Geo.hexc("4a2b33"); var metal := Geo.hexc("f2d98a")
	var g := Geo.new()
	_cap(g, hair, .03)
	for t in [[-.17, .30, .13, -.20, .13, .17], [-.10, .36, .17, -.115, .185, .215], [-.02, .38, .185, -.045, .20, .225], [.06, .37, .18, .05, .185, .222], [.12, .34, .15, .15, .165, .185], [.185, .29, .09, .235, .10, .10]]:
		_tuft(g, Vector3(t[0], t[1], t[2] - .03), Vector3(t[3], t[4] + .03, t[5] - .01), Vector3(0, .02, .035), .058, hair)
	for i in 11:
		var a := lerpf(-1.75, 1.75, i / 10.) + PI; var d := Vector3(sin(a), 0, cos(a)); var lng := .055 * float(i % 2)
		_tuft(g, d * .15 + Vector3(0, .27, 0), d * (.262 + lng) + Vector3(0, .035 + .06 * float(i % 2), 0), d * .045, .058, hair, .55)
	for i in 8:
		var a := lerpf(-1.9, 1.9, i / 7.) + PI; var d := Vector3(sin(a), 0, cos(a)); _tuft(g, d * .10 + Vector3(0, .36, 0), d * .285 + Vector3(0, .27 + .05 * float(i % 2), 0), d * .02 + Vector3(0, .05, 0), .055, hair, .55)
	for i in 5:
		var a := lerpf(-1.4, 1.4, i / 4.) + PI; var d := Vector3(sin(a), 0, cos(a)); _tuft(g, d * .02 + Vector3(0, .41, .03), d * .19 + Vector3(0, .455, -.02), Vector3(0, .035, 0), .05, hair, .6)
	_tuft(g, Vector3(0, .42, 0), Vector3(.10, .55, .03), Vector3(-.05, .05, 0), .024, hair); _tuft(g, Vector3(.01, .42, -.02), Vector3(-.07, .52, -.02), Vector3(.03, .03, 0), .02, hair)
	_put(g, "head")
	g = Geo.new()  # shirt, open hoodie, hood
	g.lathe(Geo.at(Vector3.ZERO, 0, Vector3(1, 1, .72)), [Vector2(.12, -.06), Vector2(.125, .05), Vector2(.14, .2), Vector2(.14, .3), Vector2(.09, .37), Vector2(.05, .40)], 14, shirt)
	for s in [-1, 1]:
		g.tube([Vector3(.03 * s, .39, -.075), Vector3(.12 * s, .33, .035), Vector3(.115 * s, .18, .075), Vector3(.125 * s, .02, .075), Vector3(.14 * s, -.06, .06)], [.05, .062, .06, .062, .07], 8, coat, .6)
		g.tube([Vector3(.07 * s, .37, .05), Vector3(.066 * s, .2, .118), Vector3(.076 * s, -.04, .118)], [.017, .017, .02], 6, lin)
	g.lathe(Geo.at(Vector3(0, 0, -.045), 0, Vector3(1.05, 1, .62)), [Vector2(.02, -.09), Vector2(.17, -.085), Vector2(.165, .05), Vector2(.165, .2), Vector2(.15, .33), Vector2(.05, .39)], 14, coat)
	g.tube([Vector3(-.12, .36, .03), Vector3(-.13, .38, -.07), Vector3(-.06, .36, -.17), Vector3(.06, .36, -.17), Vector3(.13, .38, -.07), Vector3(.12, .36, .03)], [.035, .055, .075, .075, .055, .035], 8, coat, 1., Vector3.UP)
	g.ball(Geo.at(Vector3(0, .30, -.17)), Vector3(.12, .10, .055), coat, 10, 6)
	_put(g, "torso")
	g = Geo.new()  # belt and hips
	g.lathe(Geo.at(Vector3.ZERO, 0, Vector3(1, 1, .8)), [Vector2(.13, .06), Vector2(.15, 0), Vector2(.15, -.07), Vector2(.08, -.13)], 14, pant)
	g.lathe(Geo.at(Vector3.ZERO, 0, Vector3(1, 1, .8)), [Vector2(.13, .015), Vector2(.158, .02), Vector2(.158, .06), Vector2(.13, .065)], 14, sole)
	g.box(Geo.at(Vector3(.01, .04, .13)), Vector3(.085, .06, .03), metal); g.box(Geo.at(Vector3(.01, .04, .143)), Vector3(.045, .026, .02), sole, 1, false)
	_put(g, "hips")
	for k in ["L", "R"]:
		var s := 1 if k == "L" else -1
		g = Geo.new(); g.tube([Vector3(0, .02, 0), Vector3(.012 * s, -.05, 0), Vector3(.01 * s, -.16, 0), Vector3(0, -.24, 0)], [.05, .073, .066, .062], 10, coat); _put(g, "arm" + k)
		g = Geo.new(); g.tube([Vector3(0, .03, 0), Vector3(0, -.05, 0), Vector3(0, -.07, 0)], [.062, .068, .06], 10, coat); g.tube([Vector3(0, -.06, 0), Vector3(0, -.09, 0)], [.066, .066], 10, lin)
		g.tube([Vector3(0, -.05, 0), Vector3(0, -.22, 0)], [.038, .03], 8, skin_); g.tube([Vector3(0, -.175, 0), Vector3(0, -.2, 0)], [.046, .046], 8, metal); _put(g, "fore" + k)
		g = Geo.new(); _hand(g, skin_); _put(g, "hand" + k)
		g = Geo.new(); g.tube([Vector3(0, .03, 0), Vector3(0, -.1, 0), Vector3(0, -.26, 0), Vector3(0, -.39, 0)], [.085, .105, .108, .098], 10, pant); g.tube([Vector3(.085 * s, -.08, 0), Vector3(.10 * s, -.24, 0)], [.045, .05], 6, trim, .4, Vector3.UP); _put(g, "leg" + k)
		g = Geo.new(); g.tube([Vector3(0, .05, 0), Vector3(0, -.05, 0), Vector3(0, -.13, 0), Vector3(0, -.15, 0)], [.095, .108, .085, .05], 10, pant); g.tube([Vector3(0, -.11, 0), Vector3(0, -.145, 0)], [.092, .088], 10, trim)
		g.tube([Vector3(0, -.12, 0), Vector3(0, -.3, 0)], [.042, .042], 8, skin_); _put(g, "shin" + k)
		g = Geo.new(); g.tube([Vector3(0, .15, 0), Vector3(0, .11, 0), Vector3(0, .02, 0), Vector3(0, -.05, .01)], [.082, .092, .07, .078], 10, boot); g.tube([Vector3(0, .155, 0), Vector3(0, .12, 0)], [.088, .09], 10, lin)
		g.ball(Geo.at(Vector3(0, -.02, .075)), Vector3(.085, .07, .135), boot, 12, 8); g.ball(Geo.at(Vector3(0, -.055, .05)), Vector3(.09, .028, .17), sole, 12, 6); g.box(Transform3D(Basis(Vector3.RIGHT, .35), Vector3(0, .05, .075)), Vector3(.17, .03, .06), metal); _put(g, "foot" + k)
	if v: scale = Vector3.ONE * .97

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
	_put(g, "hat")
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
	j.hips.position.y = lerpf(j.hips.position.y, hy, w); j.hips.rotation = lean if state in ["roll", "spin"] else j.hips.rotation.lerp(lean, w)
	for c in tails:
		for i in c.s.size():
			if c.n == "tail": c.s[i].rotation = Vector3([.25, .15, .25, .35, .4, .1, -.45, -.6][i] + sin(_t * 2.4 - i * .6) * .10, sin(_t * 1.7 - i * .5) * .16, 0)
			else: c.s[i].rotation = Vector3(clampf(absf(speed) * .035, 0, .22) + sin(_t * 2. - i * .7) * .05, 0, sin(_t * 1.6 - i * .6) * .05)

# Collapse a posed character into one still mesh (petrified villagers).
static func statue(pose: String, parent: Node3D, at: Vector3, yaw: float, size := 1.) -> void:
	var r := Rig.make("villager"); parent.add_child(r)
	for i in 40: r.animate(.05, pose, 0., .5)
	var g := Geo.new(); _gather(r, Transform3D.IDENTITY, g)
	var m := Geo.new_cel(1., .2); m.set_shader_parameter("stone", 1.)
	var mi := g.commit(parent, m, .010); mi.transform = Geo.at(at, yaw, Vector3.ONE * size); r.queue_free(); r.visible = false
	var b := StaticBody3D.new(); var s := CollisionShape3D.new(); var c := CylinderShape3D.new(); c.radius = .35; c.height = 1.7; s.shape = c; s.position.y = .85; b.add_child(s); mi.add_child(b)
static func _gather(n: Node, x: Transform3D, g: Geo) -> void:
	for q in n.get_children():
		if not q is Node3D: continue
		var y: Transform3D = x * q.transform
		if q is MeshInstance3D and q.mesh is ArrayMesh:
			var a: Array = q.mesh.surface_get_arrays(0)
			if a[Mesh.ARRAY_COLOR] != null:
				var line: bool = q.get_parent() is MeshInstance3D; var o := g.ov.size() if line else g.v.size()
				for p in a[Mesh.ARRAY_VERTEX]: (g.ov if line else g.v).append(y * p)
				for p in a[Mesh.ARRAY_NORMAL]: (g.on if line else g.n).append((y.basis * p).normalized())
				(g.oc if line else g.c).append_array(a[Mesh.ARRAY_COLOR])
				for i in a[Mesh.ARRAY_INDEX]: (g.oi if line else g.ix).append(i + o)
		_gather(q, y, g)
