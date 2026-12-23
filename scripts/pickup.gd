class_name Pickup
extends Node3D
var t := 0.0
func _ready() -> void:
	var g := Geo.new(); g.lathe(Geo.at(Vector3(0, -.18, 0)), [Vector2(0, 0), Vector2(.14, .08), Vector2(.17, .2), Vector2(.08, .34), Vector2(0, .44)], 9, Geo.hexc("ff7f6a", true)); g.commit(self, Geo.cel(), .012)
func _physics_process(d: float) -> void:
	t += d; rotation.y += d * 3.; var h: Hero = get_tree().get_first_node_in_group("hero")
	if t > .4 and h.global_position.distance_to(global_position) < 1.5: h.heal(1); Fx.play("heart"); Fx.burst(global_position, Color("ffb0a0"), 8, 3); queue_free()
	elif t > 14: queue_free()
