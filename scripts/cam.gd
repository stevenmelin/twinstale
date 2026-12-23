class_name Cam
extends Camera3D
var hero: Hero
var yaw := 0.0
var pitch := -.24
var dist := 6.2
var target: Node3D
var focus := Vector3.ZERO
var cine := {}   # {from, look} fixed shot
func _ready() -> void: add_to_group("cam"); fov = 62; far = 900; near = .08; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func fwd() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func right() -> Vector3: return Vector3(cos(yaw), 0, -sin(yaw))
func snap() -> void: focus = hero.global_position + Vector3.UP * 1.45
func _process(d: float) -> void:
	if hero == null: return
	if cine.size():
		global_position = global_position.lerp(cine.from, 1. - exp(-d * 2.5)); look_at(cine.look); return
	var l := Pad.take_look(d); yaw -= l.x; pitch = clampf(pitch - l.y, -1.15, .45)
	if Pad.hit("lock") and not get_tree().paused: _toggle()
	if target and (not is_instance_valid(target) or not target.is_in_group("foe") or target.global_position.distance_to(hero.global_position) > 17): target = null
	if target:
		var o := target.global_position - hero.global_position; yaw = lerp_angle(yaw, atan2(-o.x, -o.z), 1. - exp(-d * 5.)); pitch = lerpf(pitch, -.30, 1. - exp(-d * 3.))
	elif l.length() < .001 and hero.st == "move":   # gentle follow so touch players rarely need to steer the camera
		var m := Pad.move(); yaw -= m.x * absf(m.x) * d * (1.15 if Pad.device == "touch" else .7) * (1. if m.y > -.5 else .3)
	var p := hero.get_global_transform_interpolated().origin + Vector3.UP * 1.45
	focus.x = lerpf(focus.x, p.x, 1. - exp(-d * 16.)); focus.z = lerpf(focus.z, p.z, 1. - exp(-d * 16.)); focus.y = lerpf(focus.y, p.y, 1. - exp(-d * 8.))
	var back := Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3(.0, 0, 1); var want := dist * (1. - .3 * maxf(0, pitch)); var q := PhysicsRayQueryParameters3D.create(focus, focus + back * (want + .3), 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q); if h: want = maxf(.9, focus.distance_to(h.position) - .3)
	global_position = focus + back * want; rotation = Vector3(pitch, yaw, 0)
	if Fx.shake > 0: h_offset = randf_range(-1, 1) * Fx.shake * .12; v_offset = randf_range(-1, 1) * Fx.shake * .12
	else: h_offset = 0; v_offset = 0
func _toggle() -> void:
	if target: target = null; return
	var bd := 16.
	for e in get_tree().get_nodes_in_group("foe"):
		var q: float = e.global_position.distance_to(hero.global_position)
		if q < bd: bd = q; target = e
	if target == null: yaw = hero.yaw + PI; pitch = -.24
