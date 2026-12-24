class_name Loot
extends Node3D
# Things that fall out of things: glints (money), heartseeds (health) and tonics (carried healing).
var kind := "glint"
var t := 0.0
var v := Vector3.ZERO
static var _m := {}
static func mesh(k: String) -> MeshInstance3D:
	if not _m.has(k):
		var g := Geo.new()
		match k:
			"glint": g.lathe(Transform3D(Basis.from_scale(Vector3(1, 1, .55)), Vector3(0, -.17, 0)), [Vector2(0, 0), Vector2(.10, .11), Vector2(.115, .19), Vector2(.05, .31), Vector2(0, .36)], 6, Geo.hexc("ffd24a", true)); g.box(Geo.at(Vector3(0, .02, .058)), Vector3(.03, .10, .02), Geo.hexc("fff6cf", true), 1., false)
			"glint5": g.lathe(Transform3D(Basis.from_scale(Vector3(1, 1, .55)), Vector3(0, -.24, 0)), [Vector2(0, 0), Vector2(.14, .15), Vector2(.165, .26), Vector2(.07, .43), Vector2(0, .50)], 6, Geo.hexc("5fd0ff", true)); g.box(Geo.at(Vector3(0, .02, .085)), Vector3(.04, .14, .02), Geo.hexc("e4fbff", true), 1., false)
			"heart": g.lathe(Geo.at(Vector3(0, -.18, 0)), [Vector2(0, 0), Vector2(.14, .08), Vector2(.17, .2), Vector2(.08, .34), Vector2(0, .44)], 12, Geo.hexc("ff7f6a", true)); g.tube([Vector3(0, .24, 0), Vector3(.05, .33, 0)], [.018, .012], 5, Geo.hexc("7cc46a"))
			"tonic": g.lathe(Geo.at(Vector3(0, -.2, 0)), [Vector2(.06, 0), Vector2(.15, .04), Vector2(.16, .16), Vector2(.06, .28), Vector2(.055, .36), Vector2(.075, .38), Vector2(.0, .39)], 12, Geo.hexc("7fe0a0", true)); g.lathe(Geo.at(Vector3(0, .17, 0)), [Vector2(.05, 0), Vector2(.05, .08), Vector2(0, .085)], 8, Geo.hexc("8a5a44"))
		var h := Node3D.new(); _m[k] = g.commit(h, Geo.cel(), .011); h.remove_child(_m[k]); h.free()
	return _m[k].duplicate()
static func drop(p: Node, at: Vector3, k: String) -> void:
	var l := Loot.new(); l.kind = k; l.v = Vector3(randf_range(-2.2, 2.2), randf_range(4., 6.), randf_range(-2.2, 2.2)); p.add_child(l); l.global_position = at + Vector3.UP * .5; l.reset_physics_interpolation()
# Roll what falls out: `n` rolls, each with `chance`. Hurt players find more health.
static func spill(p: Node, at: Vector3, n := 1, chance := .5) -> void:
	var h: Hero = p.get_tree().get_first_node_in_group("hero"); var need: float = 1. - float(h.hp) / G.me().max
	for i in n:
		if randf() > chance: continue
		var r := randf()
		drop(p, at, "heart" if r < .10 + need * .30 else ("tonic" if r > .965 else ("glint5" if r > .90 else "glint")))
func _ready() -> void: add_child(mesh(kind)); add_to_group("loot"); scale = Vector3.ONE * 1.15
func _physics_process(d: float) -> void:
	t += d; rotation.y += d * 3.4; var h: Hero = get_tree().get_first_node_in_group("hero"); var o := h.global_position + Vector3.UP * .8 - global_position; var r := o.length()
	if t > .45 and r < 3.4 and h.st != "stone": v = v.lerp(o.normalized() * 11., 1. - exp(-d * 9.)); global_position += v * d
	elif v != Vector3.ZERO:
		v.y -= 16. * d; var q := PhysicsRayQueryParameters3D.create(global_position, global_position + v * d + Vector3.DOWN * .28, 1); var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit: global_position = hit.position + Vector3.UP * .3; v = Vector3(v.x * .4, -v.y * .35, v.z * .4) if v.y < -2. else Vector3.ZERO
		else: global_position += v * d
	if t > .35 and r < .9: _take(h)
	elif t > 16. or global_position.y < -12.: queue_free()
func _take(h: Hero) -> void:
	match kind:
		"glint": G.earn(1); Fx.play("key", 1.35, -7)
		"glint5": G.earn(5); Fx.play("key", 1.1, -4)
		"heart": h.heal(1); Fx.play("heart")
		"tonic": G.me().tonics = mini(G.me().tonics + 1, 5); Fx.play("upgrade", 1.2, -4); G.changed.emit()
	queue_free()
