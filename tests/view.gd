extends SceneTree
# Model viewer for development: godot -s tests/view.gd -- <kind> [pose]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var k: String = a[0]; var pose: String = a[1] if a.size() > 1 else "move"; var root3 := Node3D.new(); root.add_child(root3); await process_frame
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("9fc4c8"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("a7b4ea"); e.ambient_light_energy = .74; var we := WorldEnvironment.new(); we.environment = e; root3.add_child(we)
	var sun := DirectionalLight3D.new(); sun.light_color = Color("fff0cf"); sun.light_energy = .37; root3.add_child(sun); sun.look_at_from_position(Vector3(2.5, 3.5, 4), Vector3.ZERO); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 20
	var cam := Camera3D.new(); cam.fov = 28; root3.add_child(cam); cam.current = true; var big := k == "riftling"
	for i in 4:
		var h := Node3D.new(); root3.add_child(h); var r: Node3D
		if big: r = load("res://scripts/riftling.gd").model()
		else: r = Rig.make(k)
		h.add_child(r); h.position.x = (i - 1.5) * (2.6 if big else 1.15); h.rotation.y = [0., .7, PI / 2, PI][i]
		if not big: for q in 40: r.animate(.05, pose, 5.2 if pose == "move" and a.size() > 2 else 0., .5)
	cam.look_at_from_position(Vector3(0, 1.25, 10.5 if big else 5.0), Vector3(0, 1.2 if big else .95, 0)); await create_timer(.4).timeout; await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/view.png"); quit()
