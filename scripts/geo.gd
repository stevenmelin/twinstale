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
static func ink(w := .012, pull := 0., wob := 0.) -> ShaderMaterial:
	var k := "ink%s/%s/%s" % [w, pull, wob]
	if not _cel.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/outline.gdshader"); m.set_shader_parameter("width", w); m.set_shader_parameter("pull", pull); m.set_shader_parameter("wobble", wob); _cel[k] = m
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

# Soft-edged block: every edge is rolled over, so nothing in the world has a hard cube corner.
func box(x: Transform3D, s: Vector3, col: Color, taper := 1., line := true, wob := 0., soft := .26) -> void:
	var b := v.size(); var ob := ov.size(); var h := s * .5; var m := minf(h.x, minf(h.y, h.z)); var r := minf(m * .9, clampf(m * soft * 2., .012, .20)); var nb := x.basis.orthonormalized()
	for i in 8:
		var sg := Vector3(-1 if i & 1 == 0 else 1, -1 if i & 2 == 0 else 1, -1 if i & 4 == 0 else 1); var j := Vector3.ZERO
		if wob > 0: j = Vector3(rng.randf_range(-wob, wob), rng.randf_range(-wob, wob), rng.randf_range(-wob, wob))
		for ax in 3:
			var p := h - Vector3(r, r, r); p[ax] = h[ax]; p *= sg
			if i & 2: p.x *= taper; p.z *= taper
			var q := Vector3.ONE * .42; q[ax] = 1.; q = (nb * (q * sg)).normalized(); p = x * (p + j)
			v.append(p); n.append(q); c.append(col)
			if line: ov.append(p); on.append(q); oc.append(col)
	for f in _bx():
		ix.append_array([b + f[0], b + f[1], b + f[2]])
		if line: oi.append_array([ob + f[0], ob + f[1], ob + f[2]])
static var _bxt := []
static func _bx() -> Array:   # triangles of a rounded block, wound once and reused
	if _bxt.size(): return _bxt
	var P := []
	for i in 8:
		for ax in 3: var p := Vector3(.7, .7, .7); p[ax] = 1.; P.append(p * Vector3(-1 if i & 1 == 0 else 1, -1 if i & 2 == 0 else 1, -1 if i & 4 == 0 else 1))
	var q := []; var bit := [1, 2, 4]
	for ax in 3:
		var u: int = bit[(ax + 1) % 3]; var w: int = bit[(ax + 2) % 3]
		for sd in 2:
			var o: int = bit[ax] * sd; q.append([o * 3 + ax, (o + u) * 3 + ax, (o + u + w) * 3 + ax, (o + w) * 3 + ax])
		for e in 4:
			var o: int = (u if e & 1 else 0) + (w if e & 2 else 0); var k: int = o + bit[ax]; var a1 := (ax + 1) % 3; var a2 := (ax + 2) % 3
			q.append([o * 3 + a1, k * 3 + a1, k * 3 + a2, o * 3 + a2])
	for i in 8: q.append([i * 3, i * 3 + 1, i * 3 + 2])
	for f in q:
		for t in ([[f[0], f[1], f[2]], [f[0], f[2], f[3]]] if f.size() == 4 else [f]):
			var g: Vector3 = (P[t[1]] - P[t[0]]).cross(P[t[2]] - P[t[0]])
			_bxt.append([t[0], t[2], t[1]] if g.dot(P[t[0]] + P[t[1]] + P[t[2]]) > 0 else t)
	return _bxt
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

# Smooth boulder / cloud lump: a ball pushed around by soft noise.
func blob(x: Transform3D, r: Vector3, col: Color, amp := .18, freq := 1.6, seg := 14, rows := 9, top := Color(0, 0, 0, 0), line := true) -> void:
	var ns := FastNoiseLite.new(); ns.seed = rng.randi() % 9999; ns.frequency = freq * .5; var b := v.size(); var ob := ov.size(); var P := []
	for j in rows + 1:
		var t := PI * j / rows
		for i in seg:
			var a := TAU * i / seg; var d := Vector3(sin(t) * cos(a), -cos(t), sin(t) * sin(a)); P.append(d * r * (1. + ns.get_noise_3dv(d * 2.) * amp * 2.))
	for j in rows + 1:
		for i in seg:
			var p: Vector3 = P[j * seg + i]; var du: Vector3 = P[j * seg + (i + 1) % seg] - P[j * seg + (i + seg - 1) % seg]; var dv: Vector3 = P[mini(j + 1, rows) * seg + i] - P[maxi(j - 1, 0) * seg + i]; var nn := du.cross(dv)
			if nn.length_squared() < 1e-12: nn = p
			if nn.dot(p) < 0: nn = -nn
			nn = (x.basis * nn.normalized()).normalized(); var cc := col
			if top.a > 0 and nn.y > .55: cc = top
			v.append(x * p); n.append(nn); c.append(cc)
			if line: ov.append(x * p); on.append(nn); oc.append(cc)
	for j in rows:
		for i in seg:
			var q := [j * seg + i, j * seg + (i + 1) % seg, (j + 1) * seg + (i + 1) % seg, (j + 1) * seg + i]
			for t in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				var f: Vector3 = (P[t[1]] - P[t[0]]).cross(P[t[2]] - P[t[0]])
				if f.length_squared() < 1e-14: continue
				if f.dot(P[t[0]] + P[t[1]] + P[t[2]]) > 0: t = [t[0], t[2], t[1]]
				ix.append_array([b + t[0], b + t[1], b + t[2]])
				if line: oi.append_array([ob + t[0], ob + t[1], ob + t[2]])
func loft(rows: Array, col: Color, top := Color(0, 0, 0, 0), line := true) -> void:
	var R := rows.size(); var K: int = rows[0].size(); var C := []
	for r in rows:
		var m := Vector3.ZERO
		for p in r: m += p
		C.append(m / K)
	var b := v.size(); var ob := ov.size(); var N := []
	for j in R:
		for i in K:
			var p: Vector3 = rows[j][i]; var nn: Vector3 = (rows[j][(i + 1) % K] - rows[j][(i + K - 1) % K]).cross(rows[mini(j + 1, R - 1)][i] - rows[maxi(j - 1, 0)][i]); var out: Vector3 = p - C[j]
			if nn.length_squared() < 1e-12: nn = out
			if nn.dot(out) < 0: nn = -nn
			nn = nn.normalized()
			if j == 0: nn = (nn + (C[0] - C[1]).normalized() * .8).normalized()
			if j == R - 1: nn = (nn + (C[-1] - C[-2]).normalized() * .8).normalized()
			N.append(nn); var cc := top if top.a > 0 and nn.y > .6 else col
			v.append(p); n.append(nn); c.append(cc)
			if line: ov.append(p); on.append(nn); oc.append(cc)
	var put := func(t: Array, want: Vector3) -> void:
		var f: Vector3 = (v[b + t[1]] - v[b + t[0]]).cross(v[b + t[2]] - v[b + t[0]])
		if f.length_squared() < 1e-14: return
		if f.dot(want) > 0: t = [t[0], t[2], t[1]]
		ix.append_array([b + t[0], b + t[1], b + t[2]])
		if line: oi.append_array([ob + t[0], ob + t[1], ob + t[2]])
	for j in R - 1:
		for i in K:
			var i2 := (i + 1) % K; var q := [j * K + i, j * K + i2, (j + 1) * K + i2, (j + 1) * K + i]; var w: Vector3 = N[q[0]] + N[q[1]] + N[q[2]] + N[q[3]]; put.call([q[0], q[1], q[2]], w); put.call([q[0], q[2], q[3]], w)
	for e in [[0, C[0] - C[1]], [(R - 1) * K, C[-1] - C[-2]]]:
		for i in range(1, K - 1): put.call([e[0], e[0] + i, e[0] + i + 1], e[1])
static func rrect(ce: Vector3, ax: Vector3, ay: Vector3, soft := .35) -> Array:   # rounded rectangle, 12 points
	var o := []
	for q in [[1, 1], [-1, 1], [-1, -1], [1, -1]]:
		var ex := [[1., 1. - soft], [1. - soft * .3, 1. - soft * .3], [1. - soft, 1.]]
		if q[0] * q[1] < 0: ex.reverse()
		for e in ex: o.append(ce + ax * e[0] * q[0] + ay * e[1] * q[1])
	return o
func rock(at_: Vector3, r: Vector3, col: Color, top := Color(0, 0, 0, 0)) -> void: blob(at(at_, rng.randf() * TAU), r, col, .22, 1.3, 12, 7, top)

# Cloth: a grid of points given real thickness, with a lining colour on the inside. grid[row][col], outward = away from `mid`.
func cloth(grid: Array, col: Color, lin: Color, th := .02, closed := false, line := true) -> void:
	var R := grid.size(); var K: int = grid[0].size(); var N := []
	for j in R:
		var rowc := Vector3.ZERO
		for i in K: rowc += grid[j][i]
		rowc /= K; var nr := []
		for i in K:
			var l := (i + K - 1) % K if closed else maxi(i - 1, 0); var rr := (i + 1) % K if closed else mini(i + 1, K - 1)
			var nn: Vector3 = (grid[j][rr] - grid[j][l]).cross(grid[mini(j + 1, R - 1)][i] - grid[maxi(j - 1, 0)][i])
			if nn.dot(grid[j][i] - rowc) < 0: nn = -nn
			nr.append(nn.normalized())
		N.append(nr)
	var b := v.size(); var ob := ov.size()
	for side in 2:
		for j in R:
			for i in K:
				var p: Vector3 = grid[j][i] - N[j][i] * th * side; v.append(p); n.append(N[j][i] * (1 - 2 * side)); c.append(lin if side else col); ov.append(p); on.append(N[j][i] * (1 - 2 * side)); oc.append(col)
	var sheet := R * K
	if not line: ov.resize(ob); on.resize(ob); oc.resize(ob)
	var put := func(t: Array, want: Vector3) -> void:
		var f: Vector3 = (v[b + t[1]] - v[b + t[0]]).cross(v[b + t[2]] - v[b + t[0]])
		if f.dot(want) > 0: t = [t[0], t[2], t[1]]
		ix.append_array([b + t[0], b + t[1], b + t[2]])
		if line: oi.append_array([ob + t[0], ob + t[1], ob + t[2]])
	for j in R - 1:
		for i in (K if closed else K - 1):
			var i2 := (i + 1) % K; var q := [j * K + i, j * K + i2, (j + 1) * K + i2, (j + 1) * K + i]; var w: Vector3 = N[j][i] + N[j + 1][i2]
			put.call([q[0], q[1], q[2]], w); put.call([q[0], q[2], q[3]], w); put.call([q[0] + sheet, q[1] + sheet, q[2] + sheet], -w); put.call([q[0] + sheet, q[2] + sheet, q[3] + sheet], -w)
	for j in [0, R - 1]:
		var w: Vector3 = grid[0][0] - grid[1][0] if j == 0 else grid[R - 1][0] - grid[R - 2][0]
		for i in (K if closed else K - 1): var i2 := (i + 1) % K; var q := [j * K + i, j * K + i2, j * K + i2 + sheet, j * K + i + sheet]; put.call([q[0], q[1], q[2]], w); put.call([q[0], q[2], q[3]], w)
	if not closed:
		for i in [0, K - 1]:
			var w: Vector3 = grid[0][0] - grid[0][1] if i == 0 else grid[0][K - 1] - grid[0][K - 2]
			for j in R - 1: var q := [j * K + i, (j + 1) * K + i, (j + 1) * K + i + sheet, j * K + i + sheet]; put.call([q[0], q[1], q[2]], w); put.call([q[0], q[2], q[3]], w)

var bi := PackedInt32Array(); var bw := PackedFloat32Array(); var obi := PackedInt32Array(); var obw := PackedFloat32Array()
func commit(parent: Node3D, mat: Material, width := .012, shadow := true) -> MeshInstance3D:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix
	if bi.size(): a[Mesh.ARRAY_BONES] = bi; a[Mesh.ARRAY_WEIGHTS] = bw
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if oi.size() and width > 0:
		var o := []; o.resize(Mesh.ARRAY_MAX)
		o[Mesh.ARRAY_VERTEX] = ov; o[Mesh.ARRAY_NORMAL] = on; o[Mesh.ARRAY_COLOR] = oc; o[Mesh.ARRAY_INDEX] = oi
		if obi.size(): o[Mesh.ARRAY_BONES] = obi; o[Mesh.ARRAY_WEIGHTS] = obw
		var om := ArrayMesh.new(); om.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
		var x := MeshInstance3D.new(); x.mesh = om; x.material_override = ink(width, _p(mat, "paint"), _p(mat, "wobble"))
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.add_child(x)
	return mi
static func _p(m: Material, k: String) -> float:
	var q = (m as ShaderMaterial).get_shader_parameter(k) if m is ShaderMaterial else null
	return q if q != null else 0.
# Merge vertices that share a small cell: a lighter copy of a detailed model for background use.
func simplify(cell: float) -> void:
	for L in 2:
		var V := v if L == 0 else ov; var N := n if L == 0 else on; var C := c if L == 0 else oc; var I := ix if L == 0 else oi
		var seen := {}; var to := PackedInt32Array(); var nv := PackedVector3Array(); var nn := PackedVector3Array(); var nc := PackedColorArray(); var ct := PackedInt32Array()
		for i in V.size():
			var k := Vector4i(roundi(V[i].x / cell), roundi(V[i].y / cell), roundi(V[i].z / cell), 0 if N[i].z + N[i].x * .3 >= 0 else 1)
			if not seen.has(k): seen[k] = nv.size(); nv.append(Vector3.ZERO); nn.append(Vector3.ZERO); nc.append(C[i]); ct.append(0)
			var j: int = seen[k]; to.append(j); nv[j] += V[i]; nn[j] += N[i]; ct[j] += 1
		for j in nv.size(): nv[j] /= ct[j]; nn[j] = nn[j].normalized() if nn[j].length_squared() > 1e-8 else Vector3.UP
		var ni := PackedInt32Array()
		for i in range(0, I.size(), 3):
			var a := to[I[i]]; var b := to[I[i + 1]]; var d := to[I[i + 2]]
			if a != b and b != d and a != d: ni.append_array([a, b, d])
		if L == 0: v = nv; n = nn; c = nc; ix = ni
		else: ov = nv; on = nn; oc = nc; oi = ni
static func far(m: MeshInstance3D, dist: float) -> void:   # don't draw small things a long way off
	m.visibility_range_end = dist
	for q in m.get_children():
		if q is MeshInstance3D: q.visibility_range_end = dist * .7
static func at(p: Vector3, yaw := 0., s := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(s), p)
