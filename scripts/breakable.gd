class_name Breakable
extends Prop
# Crates, barrels and pots. One whip crack and they burst; they come back when you rest.
var kind := "crate"
var mesh_: MeshInstance3D
var col := CollisionShape3D.new()
static var _m := {}
static func build(k: String) -> MeshInstance3D:
	if not _m.has(k):
		var g := Geo.new(4); var wood := Geo.hexc("b9783f"); var wood2 := Geo.hexc("8f5836"); var iron := Geo.hexc("5b4a63"); var clay := Geo.hexc("cf7450"); var cream := Geo.hexc("f3d9a0")
		match k:
			"crate", "gold":
				var a := wood if k == "crate" else Geo.hexc("3f8f94"); var b := wood2 if k == "crate" else Geo.hexc("ecc056"); g.box(Geo.at(Vector3(0, .40, 0)), Vector3(.74, .74, .74), a, 1., true, 0., .25)
				for s in [-1, 1]:
					for t in [-1, 1]: g.box(Geo.at(Vector3(.36 * s, .40, .36 * t)), Vector3(.14, .82, .14), b, 1., true, .008, .4); g.box(Geo.at(Vector3(0, .40 + .36 * s, .37 * t)), Vector3(.68, .13, .10), b, 1., true, .008, .4); g.box(Geo.at(Vector3(.37 * t, .40 + .36 * s, 0)), Vector3(.10, .13, .68), b, 1., true, .008, .4)
					g.box(Transform3D(Basis(Vector3.BACK, .78), Vector3(0, .40, .375 * s)), Vector3(.80, .10, .05), b, 1., false, 0., .4); g.box(Transform3D(Basis(Vector3.RIGHT, .78), Vector3(.375 * s, .40, 0)), Vector3(.05, .10, .80), b, 1., false, 0., .4)
			"barrel":
				g.lathe(Geo.at(Vector3.ZERO), [Vector2(.27, 0), Vector2(.35, .20), Vector2(.385, .46), Vector2(.35, .72), Vector2(.28, .92), Vector2(.25, .92), Vector2(.24, .87), Vector2(0, .86)], 14, wood)
				for y in [.16, .70]: g.lathe(Geo.at(Vector3(0, y, 0)), [Vector2(.33, -.01), Vector2(.375, 0), Vector2(.375, .08), Vector2(.33, .09)], 14, iron)
			"pot":
				g.lathe(Geo.at(Vector3.ZERO), [Vector2(.15, 0), Vector2(.27, .12), Vector2(.33, .30), Vector2(.27, .47), Vector2(.15, .56), Vector2(.14, .62), Vector2(.21, .69), Vector2(.17, .70), Vector2(.10, .62), Vector2(0, .58)], 16, clay); g.lathe(Geo.at(Vector3(0, .29, 0)), [Vector2(.32, -.05), Vector2(.338, -.03), Vector2(.336, .05), Vector2(.315, .07)], 16, cream, false)
				for i in 7: var a := TAU * i / 7.; g.box(Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * .333 + Vector3(0, .30, 0)) * Transform3D(Basis(Vector3.BACK, .785), Vector3.ZERO), Vector3(.055, .055, .02), Geo.hexc("2d8f95"), 1., false)
		var h := Node3D.new(); _m[k] = g.commit(h, Geo.cel(1., .2), .012); h.remove_child(_m[k]); h.free()
	return _m[k].duplicate()
func _ready() -> void:
	super(); add_to_group("breakable"); girth = .5; on_strike = _smash; mesh_ = build(kind); add_child(mesh_); Geo.far(mesh_, 34.)
	var b := StaticBody3D.new(); add_child(b); var s := BoxShape3D.new(); s.size = Vector3(.8, .82, .8) if kind in ["crate", "gold"] else Vector3(.6, .8, .6); col.shape = s; col.position.y = .41; b.add_child(col)
func _smash() -> void:
	enabled = false; mesh_.visible = false; col.set_deferred("disabled", true); var at := global_position + Vector3.UP * .4
	Fx.play("crumble", 1.25 if kind != "pot" else 1.5); Fx.play("shatter" if kind == "pot" else "hit", 1.2, -5); Fx.burst(at, {"pot": Color("e08a63"), "gold": Color("ffd766")}.get(kind, Color("c98c55")), 14, 5.5, true, 1.7); Fx.burst(at, Color("f4e6c6"), 6, 2.4)
	if kind == "gold":
		Loot.drop(get_parent(), at, "tonic")
		for i in 3: Loot.drop(get_parent(), at, "glint5")
	else: Loot.spill(get_parent(), at, 2 if kind == "pot" else 3, .55)
func restore() -> void:
	if kind == "gold" and not enabled: return   # treasure is once per visit
	enabled = true; mesh_.visible = true; col.set_deferred("disabled", false)
