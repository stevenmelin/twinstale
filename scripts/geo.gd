class_name Geo
extends RefCounted
# Mesh sculpting helpers. Everything in the game is modelled with these, in vertex colour.
var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
var ov := PackedVector3Array(); var on := PackedVector3Array(); var oc := PackedColorArray(); var oi := PackedInt32Array()
var rng := RandomNumberGenerator.new()
static var _cel := {}

func _init(s := 1) -> void: rng.seed = s
static func hexc(h: String, glow := false) -> Color:
	var q := Color(h); q.a = 0.0 if glow else 1.0; return q

static func cel(paint := 0.0, rim := .35) -> ShaderMaterial:
	var k := "%s/%s" % [paint, rim]
	if not _cel.has(k): _cel[k] = new_cel(paint, rim)
	return _cel[k]
static func new_cel(paint := 0.0, rim := .35) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/cel.gdshader")
	m.set_shader_parameter("paint", paint); m.set_shader_parameter("rim", rim); return m
static func ink(w := .012) -> ShaderMaterial:
	var k := "ink%s" % w
	if not _cel.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/outline.gdshader"); m.set_shader_parameter("width", w); _cel[k] = m
	return _cel[k]

func tri(a: Vector3, b: Vector3, d: Vector3, nn: Vector3, col: Color) -> void:
	var f := (b - a).cross(d - a)
	if f.length_squared() < 1e-12: return
	if f.dot(nn) > 0: var t := b; b = d; d = t
	else: f = -f
	f = f.normalized()
	for p in [a, b, d]: ix.append(v.size()); v.append(p); n.append(f); c.append(col)
func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, nn: Vector3, col: Color) -> void:
	tri(a, b, d, nn, col); tri(a, d, e, nn, col)

func box(x: Transform3D, s: Vector3, col: Color, taper := 1., line := true, wob := 0.) -> void:
	var p: Array[Vector3] = []
	for i in 8:
		var q := Vector3(-1 if i & 1 == 0 else 1, -1 if i & 2 == 0 else 1, -1 if i & 4 == 0 else 1) * s * .5
		if i & 2: q.x *= taper; q.z *= taper
		if wob > 0: q += Vector3(rng.randf_range(-wob, wob), rng.randf_range(-wob, wob), rng.randf_range(-wob, wob))
		p.append(x * q)
	var m := x.origin
	var fs := [[0,1,3,2],[4,5,7,6],[0,1,5,4],[2,3,7,6],[0,2,6,4],[1,3,7,5]]
	for f in fs:
		var ce: Vector3 = (p[f[0]] + p[f[1]] + p[f[2]] + p[f[3]]) * .25
		quad(p[f[0]], p[f[1]], p[f[2]], p[f[3]], ce - m, col)
	if line:
		var b := ov.size()
		for i in 8:
			var q := Vector3(-1 if i & 1 == 0 else 1, -1 if i & 2 == 0 else 1, -1 if i & 4 == 0 else 1)
			ov.append(p[i]); on.append((x.basis.orthonormalized() * q)); oc.append(col)
		for f in fs:
			var ce: Vector3 = (p[f[0]] + p[f[1]] + p[f[2]] + p[f[3]]) * .25
			_ot(b, f[0], f[1], f[2], ce - m); _ot(b, f[0], f[2], f[3], ce - m)
func _ot(b: int, i: int, j: int, k: int, nn: Vector3) -> void:
	var f := (ov[b + j] - ov[b + i]).cross(ov[b + k] - ov[b + i])
	if f.dot(nn) > 0: var t := j; j = k; k = t
	oi.append_array([b + i, b + j, b + k])

# rings: Array of [centre, basis_x, basis_z, colour]. Smooth skin between rings, closed at both ends.
func skin(rings: Array, seg: int, line := true) -> void:
	var b := v.size(); var rc := rings.size()
	var pts: Array = []
	for r in rings:
		for i in seg:
			var a := TAU * i / seg
			pts.append(r[0] + r[1] * cos(a) + r[2] * sin(a))
	for j in rc:
		for i in seg:
			var p: Vector3 = pts[j * seg + i]
			var du: Vector3 = pts[j * seg + (i + 1) % seg] - pts[j * seg + (i + seg - 1) % seg]
			var dv: Vector3 = pts[mini(j + 1, rc - 1) * seg + i] - pts[maxi(j - 1, 0) * seg + i]
			var nn := du.cross(dv)
			var out: Vector3 = p - rings[j][0]
			if j == 0: out += (rings[0][0] - rings[1][0])
			if j == rc - 1: out += (rings[-1][0] - rings[-2][0])
			if nn.length_squared() < 1e-14: nn = out
			if nn.dot(out) < 0: nn = -nn
			nn = nn.normalized()
			v.append(p); n.append(nn); c.append(rings[j][3])
			if line: ov.append(p); on.append(nn); oc.append(rings[j][3])
	var ob := ov.size() - rc * seg
	for j in rc - 1:
		for i in seg:
			var q := [j * seg + i, j * seg + (i + 1) % seg, (j + 1) * seg + (i + 1) % seg, (j + 1) * seg + i]
			for t in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				var f: Vector3 = (pts[t[1]] - pts[t[0]]).cross(pts[t[2]] - pts[t[0]])
				if f.length_squared() < 1e-16: continue
				if f.dot(n[b + t[0]] + n[b + t[1]] + n[b + t[2]]) > 0: t = [t[0], t[2], t[1]]
				ix.append_array([b + t[0], b + t[1], b + t[2]])
				if line: oi.append_array([ob + t[0], ob + t[1], ob + t[2]])

func lathe(x: Transform3D, prof: Array, seg: int, col: Color, line := true) -> void:
	var r: Array = []
	for p in prof: r.append([x * Vector3(0, p.y, 0), x.basis.x * maxf(p.x, .0005), x.basis.z * maxf(p.x, .0005), col])
	skin(r, seg, line)

func tube(pts: Array, rad: Array, seg: int, col: Color, flat := 1., side := Vector3.RIGHT, line := true, cols := []) -> void:
	var r: Array = []
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var z := side.cross(d)
		if z.length() < .05: z = Vector3.FORWARD.cross(d)
		z = z.normalized(); var xx := d.cross(z).normalized()
		var q: float = maxf(rad[i], .0008)
		r.append([pts[i], xx * q, z * q * flat, cols[i] if cols.size() else col])
	skin(r, seg, line)

func ball(x: Transform3D, r: Vector3, col: Color, seg := 12, rings := 8, line := true, wob := 0.) -> void:
	var a: Array = []
	for j in rings + 1:
		var t := PI * j / rings; var k := 1. + rng.randf_range(-wob, wob)
		a.append([x * Vector3(0, -cos(t) * r.y, 0), x.basis.x * maxf(sin(t), .01) * r.x * k, x.basis.z * maxf(sin(t), .01) * r.z * k, col])
	skin(a, seg, line)

func rock(at: Vector3, r: Vector3, col: Color) -> void:
	var b := Basis.from_euler(Vector3(rng.randf_range(-.3, .3), rng.randf() * TAU, rng.randf_range(-.3, .3)))
	var g := Geo.new(rng.randi()); g.ball(Transform3D(b, at), r, col, 7, 4, true, .22)
	for i in range(0, g.ix.size(), 3):   # flat facets
		var p := [g.v[g.ix[i]], g.v[g.ix[i + 1]], g.v[g.ix[i + 2]]]
		tri(p[0], p[1], p[2], (p[0] + p[1] + p[2]) / 3. - at, col)
	var o := ov.size(); ov.append_array(g.ov); on.append_array(g.on); oc.append_array(g.oc)
	for i in g.oi: oi.append(i + o)

func commit(parent: Node3D, mat: Material, width := .012, shadow := true) -> MeshInstance3D:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if oi.size() and width > 0:
		var o := []; o.resize(Mesh.ARRAY_MAX)
		o[Mesh.ARRAY_VERTEX] = ov; o[Mesh.ARRAY_NORMAL] = on; o[Mesh.ARRAY_COLOR] = oc; o[Mesh.ARRAY_INDEX] = oi
		var om := ArrayMesh.new(); om.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
		var x := MeshInstance3D.new(); x.mesh = om; x.material_override = ink(width)
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.add_child(x)
	return mi
static func at(p: Vector3, yaw := 0., s := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(s), p)
