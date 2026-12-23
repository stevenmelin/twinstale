class_name Whip
extends MeshInstance3D
# Rope drawn fresh each frame: swings, grapples, or hides.
var im := ImmediateMesh.new()
var col := Color("ffe6a3")
var trail := Color("fff7dc")
func _init(c := Color("ffe6a3")) -> void:
	col = c; mesh = im; top_level = true; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; material_override = m
func _ready() -> void: global_transform = Transform3D.IDENTITY
func hide_rope() -> void: im.clear_surfaces()
func _strip(p: PackedVector3Array, w: float, c: Color, taper := true) -> void:
	var cam := get_viewport().get_camera_3d(); if cam == null: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in p.size():
		var d := p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]; var s := d.cross(cam.global_position - p[i]).normalized() * w * (1. - .75 * i / p.size() if taper else 1.)
		im.surface_set_color(c); im.surface_add_vertex(p[i] + s); im.surface_set_color(c); im.surface_add_vertex(p[i] - s)
	im.surface_end()
func line(a: Vector3, b: Vector3, slack := 0.) -> void:
	im.clear_surfaces(); var p := PackedVector3Array()
	for i in 17: var t := i / 16.; p.append(a.lerp(b, t) + Vector3.UP * sin(t * TAU * 2.) * slack * (1. - t))
	_strip(p, .06, Color("2a1a24")); _strip(p, .035, col)
func swing(hand: Vector3, yaw: float, k: float, reach: float, mir: float, full: bool) -> void:
	im.clear_surfaces(); var env := smoothstep(.05, .30, k) * smoothstep(1., .62, k); if env < .03: return
	var span := TAU * 1.1 if full else 2.9; var p := PackedVector3Array(); var arc := PackedVector3Array()
	for i in 22:
		var t := i / 21.; var a := yaw + mir * (smoothstep(.02, .60, k - t * .14) - .5) * span
		p.append(hand + Vector3(sin(a), 0, cos(a)) * reach * t * env + Vector3.UP * (sin(t * 7. - k * 16.) * .13 * t - .25 * t))
		var b := yaw + mir * (smoothstep(.02, .60, k - .14 - t * .20) - .5) * span; arc.append(hand + Vector3(sin(b), 0, cos(b)) * reach * env * .97 + Vector3.UP * -.2)
	var tc := trail; tc.a = .75 * env; _strip(arc, .22, tc)
	_strip(p, .075, Color("2a1a24")); _strip(p, .045, col)
