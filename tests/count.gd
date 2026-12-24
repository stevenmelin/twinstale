extends Node
var main: Main
# Lists the heaviest meshes: godot --headless -- --count
func _ready() -> void:
	await get_tree().create_timer(1.).timeout; var by := {}; _walk(main, by); var k := by.keys(); k.sort_custom(func(a, b): return by[a][0] > by[b][0])
	for q in k.slice(0, 22): print("%8d tris %4d x  %s" % [by[q][0], by[q][1], q])
	get_tree().quit()
func _walk(n: Node, by: Dictionary) -> void:
	for c in n.get_children():
		var t := 0
		if c is MeshInstance3D and c.mesh:
			for s in c.mesh.get_surface_count():
				var a: Array = c.mesh.surface_get_arrays(s); t += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
		elif c is MultiMeshInstance3D: t = c.multimesh.instance_count * c.multimesh.mesh.surface_get_array_len(0) / 3
		if t > 0:
			var p := c.get_parent(); var nm := "%s in %s in %s%s" % [c.get_class(), p.get_class(), p.get_parent().get_script().get_global_name() if p.get_parent() and p.get_parent().get_script() else (p.get_script().get_global_name() if p.get_script() else p.get_parent().get_class()), "" if t < 3000 else " [%d]" % t]; var e: Array = by.get(nm, [0, 0]); by[nm] = [e[0] + t, e[1] + 1]
		_walk(c, by)
