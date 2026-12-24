class_name Hud
extends Control
# Everything drawn on top: hearts, prompts, boss bar, touch controls, title and pause menus.
signal chosen(what: String)
var main: Node
var title: Font = load("res://art/Marcellus-Regular.ttf")
var body_f: Font
var area_t := 9.0; var area_s := ""
var line_t := 9.0; var line_s := ""
var boss: Trixsey
var fade := 0.0
var cover := 0.0
var _sig := ""
var _age := 0.0
var mode := "title"   # title / play / pause / end
var menu := VBoxContainer.new()
var ins := Vector2.ZERO
var stick_id := -1; var stick_o := Vector2.ZERO; var stick_p := Vector2.ZERO
var look_id := -1; var look_p := Vector2.ZERO
var held := {}
const INK := Color("14233a"); const CREAM := Color("fff6df"); const GOLDC := Color("ffd05c"); const CORALC := Color("ff7a62")

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; process_mode = PROCESS_MODE_ALWAYS
	body_f = load("res://art/Nunito-ExtraBold.ttf")
	menu.add_theme_constant_override("separation", 12); add_child(menu)
	if OS.has_feature("web"):
		var s = JavaScriptBridge.eval("window.gameInsets?window.gameInsets():'0,0'", true)
		if s is String: var p: PackedStringArray = s.split(","); ins = Vector2(float(p[0]), float(p[1]))
func show_area(s: String) -> void: area_s = s; area_t = 0.
func show_line(s: String) -> void: line_s = s; line_t = 0.

func set_menu(m: String, items: Array) -> void:
	mode = m
	for c in menu.get_children(): menu.remove_child(c); c.queue_free()
	for it in items:
		var b := Button.new(); b.text = it[0]; b.custom_minimum_size = Vector2(330, 58); b.add_theme_font_override("font", body_f); b.add_theme_font_size_override("font_size", 24)
		for st in ["normal", "hover", "pressed", "focus"]:
			var s := StyleBoxFlat.new(); s.set_corner_radius_all(29); s.bg_color = {"normal": Color(CREAM, .94), "hover": GOLDC, "pressed": CORALC, "focus": GOLDC}[st]; s.set_border_width_all(3); s.border_color = INK; b.add_theme_stylebox_override(st, s)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(c, INK)
		b.pressed.connect(func(): Fx.play("ui"); chosen.emit(it[1])); menu.add_child(b)
	menu.visible = items.size() > 0
	if items.size() and Pad.device != "touch": (menu.get_child(0) as Button).grab_focus.call_deferred()
	held = {}; stick_id = -1; look_id = -1; Pad.stick = Vector2.ZERO

func buttons() -> Dictionary:
	var w := size.x - maxf(ins.y * size.x, 18); var h := size.y
	return {"attack": [Vector2(w - 118, h - 122), 68.], "jump": [Vector2(w - 262, h - 84), 48.], "dodge": [Vector2(w - 238, h - 206), 46.], "hook": [Vector2(w - 106, h - 262), 48.], "pause": [Vector2(w - 44, 46), 30.], "interact": [Vector2(w - 400, h - 190), 46.], "tonic": [Vector2(w - 226, h - 318), 36.]}
func _shown(k: String) -> bool:
	if k == "hook": return G.has("hookcord") or aim != null
	if k == "tonic": return G.me().tonics > 0
	if k == "interact": return near != null and is_instance_valid(near) and not main.hero.frozen
	return true
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and mode != "play":   # touch-to-mouse emulation is off, so press menu buttons directly
			for b: Button in menu.get_children():
				if b.get_global_rect().grow(4).has_point(e.position): b.pressed.emit(); get_viewport().set_input_as_handled(); return
		if mode != "play": return
		if e.pressed:
			var bs := buttons()
			for k in bs:
				if _shown(k) and e.position.distance_to(bs[k][0]) < bs[k][1] * 1.18: held[e.index] = k; Pad.press(k); return
			if e.position.x < size.x * .45 and stick_id < 0: stick_id = e.index; stick_o = e.position; stick_p = e.position
			elif look_id < 0: look_id = e.index
		else:
			held.erase(e.index)
			if e.index == stick_id: stick_id = -1; Pad.stick = Vector2.ZERO
			if e.index == look_id: look_id = -1
	elif e is InputEventScreenDrag and mode == "play":
		if e.index == stick_id:
			stick_p = e.position; var v := (stick_p - stick_o) / 74.
			if v.length() > 1.35: stick_o = stick_p - v.normalized() * 74. * 1.35
			v = v.limit_length(1.); Pad.stick = Vector2(v.x, -v.y) if v.length() > .14 else Vector2.ZERO
		elif e.index == look_id: Pad.look += e.relative * .0056 * Pad.sens

func _process(d: float) -> void:
	size = get_viewport_rect().size; position = Vector2.ZERO; area_t += d; line_t += d; _refresh(d); menu.size = Vector2(330, 0)
	menu.position = Vector2(size.x * .5 - 165, size.y * .52) if mode in ["title", "end"] else Vector2(size.x * .5 - 165, size.y * .5 - menu.get_combined_minimum_size().y * .42)
# Redrawing text and icons is costly on a phone, so only do it when something visible changed.
func _refresh(d: float) -> void:
	_age += d; var h: Hero = main.hero; var live := mode != "play" or cover > 0. or fade > 0. or area_t < 3.5 or line_t < 4.4 or stick_id >= 0 or main.cam.target != null
	var tg = h.hook_target(main.cam) if mode == "play" and not h.frozen else null; var np = h.nearest_prop() if mode == "play" and not h.frozen else null; near = np; aim = tg
	var sig := "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [h.hp, G.me().max, G.me().glints, G.me().tonics, G.flag("key"), held.values(), np, size, Pad.device, (str(boss.hp) + boss.st) if boss and is_instance_valid(boss) else ""]
	if sig != _sig or tg != null or (np != null and Pad.device != "touch") or (live and _age > .030): _sig = sig; _age = 0.; queue_redraw(); _idle = 2
	elif _idle > 0: _idle -= 1; queue_redraw()
var _idle := 0
var near: Prop
var aim: Node3D
func _txt(f: Font, p: Vector2, s: String, sz: int, c: Color, ol := 8, al := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x; var q := p - Vector2(w / 2 if al == HORIZONTAL_ALIGNMENT_CENTER else 0., 0)
	if ol > 0: draw_string_outline(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, ol, Color(INK, c.a))
	draw_string(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
func _seed(c: Vector2, r: float, full: bool) -> void:
	var p := PackedVector2Array()
	for i in 25: var a := TAU * i / 24.; var y := -cos(a); p.append(c + Vector2(sin(a) * r * (.80 + .24 * y), y * r * 1.12 - r * .05))
	draw_colored_polygon(p, CORALC if full else Color(INK, .55)); draw_polyline(p, INK, 3.5, true)
	if full: draw_circle(c + Vector2(-r * .25, r * .10), r * .2, Color(1, 1, 1, .8))
func _icon(k: String, c: Vector2, r: float, col: Color) -> void:
	var w := r * .11
	match k:
		"attack":
			var p := PackedVector2Array(); for i in 18: var t := i / 17.; p.append(c + Vector2(lerpf(-.48, .5, t) * r, sin(t * 6.4) * .34 * r * (1. - t * .3)))
			draw_polyline(p, col, w * 1.5, true); draw_circle(c + Vector2(-.48 * r, 0), w * 1.9, col)
		"jump": draw_polyline([c + Vector2(-.36, .08) * r, c + Vector2(0, -.32) * r, c + Vector2(.36, .08) * r], col, w * 1.6, true); draw_polyline([c + Vector2(-.36, .42) * r, c + Vector2(0, .02) * r, c + Vector2(.36, .42) * r], col, w * 1.6, true)
		"dodge":
			for i in 3: draw_line(c + Vector2(-.46 + i * .08, -.25 + i * .25) * r, c + Vector2(.12 + i * .1, -.25 + i * .25) * r, col, w * 1.3, true)
			draw_polyline([c + Vector2(.18, -.4) * r, c + Vector2(.5, 0) * r, c + Vector2(.18, .4) * r], col, w * 1.6, true)
		"hook": draw_arc(c + Vector2(.12, -.14) * r, r * .28, 0, TAU, 24, col, w * 1.5, true); draw_line(c + Vector2(-.08, .08) * r, c + Vector2(-.46, .46) * r, col, w * 1.5, true)
		"tonic": draw_circle(c + Vector2(0, r * .12), r * .36, Color("7fe0a0")); draw_rect(Rect2(c + Vector2(-r * .12, -r * .5), Vector2(r * .24, r * .34)), col)
		"pause": draw_line(c + Vector2(-.22, -.32) * r, c + Vector2(-.22, .32) * r, col, r * .2); draw_line(c + Vector2(.22, -.32) * r, c + Vector2(.22, .32) * r, col, r * .2)
		"interact": _txt(body_f, c + Vector2(0, r * .18), near.prompt, 21, col, 0)
func _draw() -> void:
	if cover > 0.:   # also makes the big title letters ready before play
		draw_rect(Rect2(Vector2.ZERO, size), Color(.09, .16, .25, cover))
		if cover >= 1.:
			for q in [[title, 50, 11], [title, 30, 9], [body_f, 25, 9], [body_f, 26, 8], [body_f, 23, 0], [body_f, 21, 0], [body_f, 20, 0]]: _txt(q[0], Vector2(size.x / 2, size.y * .9), "ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz 0123456789.,!?'()", q[1], Color(1, 1, 1, .012), q[2])
			_txt(title, size / 2., "Loading...", 50, CREAM, 11); return
	if fade > 0: draw_rect(Rect2(Vector2.ZERO, size), Color(.05, .09, .16, fade))
	var L := maxf(ins.x * size.x, 22)
	if mode in ["title", "end"]:
		draw_rect(Rect2(Vector2.ZERO, size), Color(.05, .12, .22, .22 if mode == "title" else .55)); _txt(title, Vector2(size.x / 2, size.y * .30), "Twins Tale" if mode == "title" else "To be continued", 104 if mode == "title" else 74, CREAM, 16)
		_txt(body_f, Vector2(size.x / 2, size.y * .39), "Ancient Ruins demo" if mode == "title" else "The door is open. So are the Rifts.", 28, GOLDC, 9)
		if size.y > size.x: _txt(body_f, Vector2(size.x / 2, size.y * .47), "Turn your phone sideways to play", 40, CREAM, 10)
		return
	if mode == "pause": draw_rect(Rect2(Vector2.ZERO, size), Color(.05, .12, .22, .55)); _txt(title, Vector2(size.x / 2, size.y * .20), "Paused", 64, CREAM, 12); return
	var h: Hero = main.hero
	for i in G.me().max: _seed(Vector2(L + 22 + i * 40, 40), 17, i < h.hp)
	var gx := Vector2(L + 20, 88); draw_colored_polygon([gx + Vector2(0, -16), gx + Vector2(10, -2), gx + Vector2(0, 16), gx + Vector2(-10, -2)], INK); draw_colored_polygon([gx + Vector2(0, -12), gx + Vector2(7, -2), gx + Vector2(0, 12), gx + Vector2(-7, -2)], GOLDC); _txt(body_f, gx + Vector2(18, 9), str(G.me().glints), 26, CREAM, 8, HORIZONTAL_ALIGNMENT_LEFT)
	if G.me().tonics > 0: var q := Vector2(L + 118, 88); draw_circle(q + Vector2(0, 4), 12, INK); draw_circle(q + Vector2(0, 4), 9, Color("7fe0a0")); draw_rect(Rect2(q + Vector2(-4, -15), Vector2(8, 10)), INK); _txt(body_f, q + Vector2(18, 9), str(G.me().tonics) + ("  (R)" if Pad.device == "kb" else ""), 26, CREAM, 8, HORIZONTAL_ALIGNMENT_LEFT)
	if G.flag("key") and not G.flag("gate"): draw_circle(Vector2(L + 20, 130), 10, GOLDC); draw_line(Vector2(L + 28, 130), Vector2(L + 56, 130), GOLDC, 6); draw_line(Vector2(L + 50, 130), Vector2(L + 50, 142), GOLDC, 6)
	if boss and is_instance_valid(boss) and boss.st != "bow":
		var w := 420.; var p := Vector2(size.x / 2 - w / 2, 62); _txt(title, Vector2(size.x / 2, 48), "Trixsey, the Copy Cat", 30, CREAM, 9); draw_rect(Rect2(p - Vector2(4, 4), Vector2(w + 8, 20)), INK); draw_rect(Rect2(p, Vector2(w * maxf(0, boss.hp) / Trixsey.MAXHP, 12)), Color("e77ad0") if boss.st != "dizzy" else GOLDC)
	if area_t < 3.4 and not (boss and is_instance_valid(boss) and boss.st != "wait"): var a := smoothstep(0, .5, area_t) * smoothstep(3.4, 2.6, area_t); _txt(title, Vector2(size.x / 2, 128), area_s, 50, Color(CREAM, a), 11); draw_line(Vector2(size.x / 2 - 130 * a, 146), Vector2(size.x / 2 + 130 * a, 146), Color(GOLDC, a), 3)
	if line_t < 4.2: _txt(body_f, Vector2(size.x / 2, size.y - (56 if Pad.device != "touch" else 34)), line_s, 25, Color(CREAM, smoothstep(4.2, 3.7, line_t)), 9)
	var cam: Cam = main.cam
	if aim != null and is_instance_valid(aim) and not h.frozen:
		var r := aim
		if not cam.is_position_behind(r.global_position): var q := cam.unproject_position(r.global_position); draw_arc(q, 27 + sin(Time.get_ticks_msec() * .008) * 3, 0, TAU, 32, INK, 9, true); draw_arc(q, 27 + sin(Time.get_ticks_msec() * .008) * 3, 0, TAU, 32, GOLDC, 4, true)
	if cam.target and is_instance_valid(cam.target): var q := cam.unproject_position(cam.target.global_position + Vector3.UP * 1.0); for i in 4: var v := Vector2.RIGHT.rotated(i * PI / 2 + Time.get_ticks_msec() * .002); draw_colored_polygon([q + v * 24, q + v * 40 + v.orthogonal() * 8, q + v * 40 - v.orthogonal() * 8], CORALC)
	if Pad.device == "touch":
		if stick_id >= 0: draw_circle(stick_o, 76, Color(INK, .28)); draw_arc(stick_o, 76, 0, TAU, 48, Color(CREAM, .7), 3, true); draw_circle(stick_o + (stick_p - stick_o).limit_length(74), 32, Color(CREAM, .85))
		else: var o := Vector2(L + 150, size.y - 145); draw_arc(o, 70, 0, TAU, 48, Color(CREAM, .35), 3, true); draw_circle(o, 28, Color(CREAM, .30))
		var bs := buttons()
		for k in bs:
			if not _shown(k): continue
			var on: bool = k in held.values(); var c: Vector2 = bs[k][0]; var r: float = bs[k][1] * (.92 if on else 1.); draw_circle(c, r, Color(GOLDC, .9) if on or k == "interact" else Color(INK, .42)); draw_arc(c, r, 0, TAU, 48, Color(CREAM, .85), 3, true); _icon(k, c, r, INK if on or k == "interact" else CREAM)
	else:
		var n := near if not h.frozen else null
		if n and is_instance_valid(n) and not cam.is_position_behind(n.global_position):
			var q := cam.unproject_position(n.global_position + Vector3.UP * .9).clamp(Vector2(120, 90), size - Vector2(120, 90)); var key := "Y" if Pad.device == "pad" else "F"; var w := body_f.get_string_size(n.prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 64; var sb := StyleBoxFlat.new(); sb.bg_color = Color(INK, .82); sb.set_corner_radius_all(21); draw_style_box(sb, Rect2(q - Vector2(w / 2, 21), Vector2(w, 42))); draw_circle(q + Vector2(-w / 2 + 22, 0), 15, GOLDC); _txt(body_f, q + Vector2(-w / 2 + 22, 7), key, 20, INK, 0); _txt(body_f, q + Vector2(-w / 2 + 46, 8), n.prompt, 23, CREAM, 0, HORIZONTAL_ALIGNMENT_LEFT)
