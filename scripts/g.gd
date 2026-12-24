extends Node
# Game state. Each twin owns their own upgrades and hearts (fully separate); the world is shared.
signal changed
const SAVE := "user://twinstale_save.json"
var playing := false
var twin := "roxine"
var twins := {}
var world := {}
var spot := "camp"

func _ready() -> void:
	reset()
	_adopt_old_save()
# The game was first called Everdine; bring that save across once.
func _adopt_old_save() -> void:
	if has_save(): return
	for old in ["user://everdine_save.json", OS.get_user_data_dir().get_base_dir().path_join("Everdine/everdine_save.json")]:
		if FileAccess.file_exists(old):
			var f := FileAccess.open(SAVE, FileAccess.WRITE)
			if f == null: push_error("Could not bring the old save across: " + error_string(FileAccess.get_open_error())); return
			f.store_string(FileAccess.get_file_as_string(old)); return
# On quitting, free every model kept for reuse while the engine is still running.
func _exit_tree() -> void:
	for k in Rig.spare:
		for r in Rig.spare[k]:
			if is_instance_valid(r): r.free()
	Rig.spare = {}
	for k in Foe._proto:
		for m in Foe._proto[k][0]: m.free()
		for q in Foe._proto[k][1]: q[1].free()
	Foe._proto = {}
	for d in [Loot._m, Breakable._m]:
		for k in d: d[k].free()
		d.clear()
	if is_instance_valid(Shot._shard_m): Shot._shard_m.free()
	Shot._shard_m = null; Level._fl = null; Geo._cel = {}
func reset() -> void:
	twins = {"roxine": {"max": 4, "up": {}, "glints": 0, "tonics": 0}, "maxine": {"max": 4, "up": {}, "glints": 0, "tonics": 0}}
	world = {}
	spot = "camp"
func me() -> Dictionary: return twins[twin]
func earn(n: int) -> void: me().glints += n; changed.emit()
func has(up: String) -> bool: return me().up.get(up, false)
func give(up: String) -> void: me().up[up] = true; save(); changed.emit()
func flag(f: String) -> bool: return world.get(f, false)
func set_flag(f: String, v := true) -> void: world[f] = v; save(); changed.emit()
func has_save() -> bool: return FileAccess.file_exists(SAVE)

func save() -> void:
	if Main.testing: return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f == null:
		push_error("Could not write save file: " + error_string(FileAccess.get_open_error())); return
	f.store_string(JSON.stringify({"twins": twins, "world": world, "spot": spot, "twin": twin}))

func load_save() -> bool:
	if not has_save(): return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not (d is Dictionary and d.has("twins") and d.has("world")):
		push_error("Save file is damaged; starting a new game"); return false
	twins = d.twins; world = d.world; spot = d.spot; twin = d.twin
	for t in twins:
		twins[t].max = int(twins[t].max)
		for k in ["glints", "tonics"]: twins[t][k] = int(twins[t].get(k, 0))
	return true
