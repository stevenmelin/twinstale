class_name Shot
extends Node3D
# Flying hazards: rift shard (arcs) and Trixsey's hat (boomerang).
var v := Vector3.ZERO
var kind := "shard"
var t := 0.0
var owner_: Node3D
var spin := Node3D.new()
static var _shard_m: MeshInstance3D
static func launch(p: Node, at: Vector3, vel: Vector3, k: String, who: Node3D = null) -> Shot:
	var s := Shot.new(); s.kind = k; s.v = vel; s.owner_ = who; p.add_child(s); s.global_position = at; s.reset_physics_interpolation(); return s
func _ready() -> void:
	add_to_group("shot"); add_child(spin); 
	if kind == "shard" and _shard_m: spin.add_child(_shard_m.duplicate())
	elif kind == "shard": var g := Geo.new(); g.lathe(Geo.at(Vector3(0, -.2, 0)), [Vector2(0, 0), Vector2(.12, .16), Vector2(0, .5)], 5, Geo.hexc("b45cff", true)); _shard_m = g.commit(spin, Geo.cel(), .012).duplicate()
func _physics_process(d: float) -> void:
	t += d; var h: Hero = get_tree().get_first_node_in_group("hero")
	if kind == "shard":
		v.y -= 11 * d; spin.rotation += Vector3(9, 5, 0) * d; global_position += v * d
		var q := PhysicsRayQueryParameters3D.create(global_position - v * d, global_position + v * d, 1)
		if t > 4 or get_world_3d().direct_space_state.intersect_ray(q): Fx.burst(global_position, Color("c98bff"), 6, 3, true); queue_free(); return
	else:
		if not is_instance_valid(owner_): queue_free(); return
		var back := t > .75; if back: v = v.lerp((owner_.global_position + Vector3.UP * 1.3 - global_position).normalized() * 13., 1. - exp(-d * 7.))
		spin.rotation.y += 22 * d; global_position += v * d
		if (back and global_position.distance_to(owner_.global_position + Vector3.UP * 1.3) < .9) or t > 3.2: queue_free(); return
	if global_position.distance_to(h.global_position + Vector3.UP * .75) < (.62 if kind == "shard" else .85) and h.damage(1, global_position) and kind == "shard": queue_free()
