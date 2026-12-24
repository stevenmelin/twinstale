class_name Trixsey
extends CharacterBody3D
# Boss, an original family design. Ability: Copy Cat. She repeats Roxine's last moves, then gets dizzy.
signal beaten
signal says(line: String)
const MAXHP := 24
var hp := MAXHP
var st := "wait"
var t := 0.0
var yaw := 0.0
var rig: Rig
var whip := Whip.new(Color("f7a8d8"))
var script_: Array = []    # copied moves still to perform
var dur := 1.0
var hits := false
var dir := Vector3.ZERO
var girth := .45
var home := Vector3.ZERO
var fake := false
var boss: Trixsey
var fakes: Array = []
var turn := 0
var split := false
var guard := 0
var lines := ["Copy cat, copy cat!", "Is this how you do it?", "Your moves look better on ME!", "Mew! ...haha! Just kidding!"]

func _ready() -> void:
	add_to_group("foe"); collision_layer = 4; collision_mask = 1; home = global_position
	var s := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = .36; c.height = 1.6; s.shape = c; s.position.y = .8; add_child(s)
	rig = Rig.make("trixsey"); add_child(rig); whip.trail = Color("ffd6ee"); add_child(whip)
func go(s: String, d := 1.) -> void: st = s; t = 0.; dur = d; hits = false
func _notification(w: int) -> void:
	if w == NOTIFICATION_PREDELETE and is_instance_valid(rig):   # hand the model back for reuse
		if rig.get_parent() == self: remove_child(rig)
		rig.set_flash(0.); rig.j.hat.visible = true
		if not Rig.spare.has("trixsey"): Rig.spare["trixsey"] = []
		if Rig.spare["trixsey"].size() < 4: Rig.spare["trixsey"].append(rig)
		else: rig.free()
func start() -> void: go("taunt", 1.5); Fx.play("taunt"); says.emit(lines[3])
func hero() -> Hero: return get_tree().get_first_node_in_group("hero")

func hurt(n: int, d: Vector3) -> void:
	if st in ["wait", "gone", "poof"]: return
	if fake: _pop(); return
	# Outside her dizzy spell she blocks most light hits with a twirl.
	if st != "dizzy" and st not in ["copy", "throw"]:
		guard += 1
		if guard % 3 != 0: Fx.play("ui", 1.5); Fx.burst(global_position + Vector3.UP, Color("ffd6ee"), 6, 3); velocity = d * 6.; return
	hp -= n; Fx.play("hit"); Fx.stop(.06); Fx.shake = .25; rig.set_flash(.9); Fx.burst(global_position + Vector3.UP, Color("f7a8d8"), 10, 5); G.changed.emit()
	if st != "dizzy": velocity = d * 4.
	if hp <= 0: _leave()
	elif hp <= MAXHP / 2 and not split: split = true; whip.hide_rope(); rig.j.hat.visible = true; go("splitting", .7); Fx.play("taunt", 1.2); says.emit("Now which one is me?")
func _leave() -> void:
	whip.hide_rope(); remove_from_group("foe"); _clear(); go("bow", 2.6); rig.j.hat.visible = true; says.emit("Okay, okay! You win... this time!"); Fx.play("taunt", .9)
func _clear() -> void:
	for f in fakes:
		if is_instance_valid(f): f._pop(true)
	fakes = []
func _pop(quiet := false) -> void:
	if st == "gone": return
	st = "gone"; remove_from_group("foe"); Fx.play("poof"); Fx.burst(global_position + Vector3.UP * .8, Color("e6d6ff"), 14, 3.5, false, 2.)
	if not quiet and is_instance_valid(boss): boss.says.emit("Nope! Not me!")
	queue_free()

func _next() -> void:
	turn += 1; guard = 0; var h := hero()
	if h.st == "stone": go("taunt", 2.); return
	if turn % 3 == 0 and not fake: go("throw", .85); return
	go("read", .75); script_ = h.recent.duplicate(); if script_.is_empty(): script_ = ["whip"]
	if not fake: says.emit(lines[turn % 3]); Fx.play("taunt")
func _do_copy() -> void:
	if script_.is_empty():
		rig.set_flash(0.); whip.hide_rope(); go("dizzy", 2.5 if hp > MAXHP / 2 else 2.1) if not fake else go("stroll", 1.4); return
	var m: String = script_.pop_front(); var o := (hero().global_position - global_position) * Vector3(1, 0, 1); yaw = atan2(o.x, o.z); dir = o.normalized()
	set_meta("m", m); go("copy", {"whip": .72, "spin": .85, "dash": .55, "jump": .95}[m])
	if m == "jump": velocity = dir * clampf(o.length() * 1.15, 2., 7.) + Vector3.UP * 9.5; Fx.play("jump")
	elif m == "dash": Fx.play("roll")

func _physics_process(d: float) -> void:
	t += d; velocity.y -= 24. * d; var h := hero(); var o := (h.global_position - global_position) * Vector3(1, 0, 1); var r := o.length(); var hv := Vector3(velocity.x, 0, velocity.z).move_toward(Vector3.ZERO, d * 24.); var a := "move"; var sp := 0.; var k := clampf(t / dur, 0, 1); var fl := 0.
	match st:
		"wait": yaw = atan2(o.x, o.z); a = "taunt" if r < 12 else "move"
		"taunt":
			a = "taunt"; yaw = atan2(o.x, o.z)
			if t > dur: _next()
		"stroll":
			yaw = lerp_angle(yaw, atan2(o.x, o.z), .15); var side := o.normalized().cross(Vector3.UP) * (1. if turn % 2 else -1.); hv = side * 3.4 + o.normalized() * (2.2 if r > 4.5 else -2.); sp = 4.
			if t > dur: _next()
		"read":   # tell: she glows and mimics a pose before copying
			a = "taunt"; yaw = lerp_angle(yaw, atan2(o.x, o.z), .2); fl = .35 * float(fmod(t, .2) < .1)
			if t > dur: _do_copy()
		"copy":
			var m: String = get_meta("m")
			if m in ["whip", "spin"]:
				var q := clampf((t - .30) / (dur - .30), 0, 1)
				if t < .30: a = "throw"; k = 0.; yaw = lerp_angle(yaw, atan2(o.x, o.z), .2); hv = o.normalized() * (7. if r > 3.4 else 0.); fl = .3
				else:
					a = "spin" if m == "spin" else "swingA"; k = q; whip.swing((rig.j.handR as Node3D).global_position, yaw, q, 3.9, 1., m == "spin")
					if not has_meta("snd") or get_meta("snd") != script_.size(): set_meta("snd", script_.size()); Fx.play("whip", 1.25)
					if q > .25 and q < .7 and not hits and r < 4.1 and (m == "spin" or absf(angle_difference(yaw, atan2(o.x, o.z))) < 1.) and h.global_position.y - global_position.y < .9: hits = h.damage(1, global_position)
			elif m == "dash":
				a = "roll"; hv = dir * 12.5
				if not hits and r < .9 and h.global_position.y - global_position.y < .9: hits = h.damage(1, global_position)
			else:
				a = "air"; sp = velocity.y; hv = Vector3(velocity.x, 0, velocity.z)
				if t > .2 and is_on_floor():
					Fx.burst(global_position, Color("ffd6ee"), 14, 6); Fx.shake = .35; Fx.play("hit", .6)
					if r < 2.3 and h.is_on_floor(): h.damage(1, global_position)
					t = dur + 1.
			if t > dur: whip.hide_rope(); _do_copy()
		"throw":
			a = "throw"; yaw = lerp_angle(yaw, atan2(o.x, o.z), .2); k = 0. if t < .45 else clampf((t - .45) / .15, 0, 1); fl = .3 * float(t < .45 and fmod(t, .16) < .08)
			if t > .45 and rig.j.hat.visible:
				rig.j.hat.visible = false; Fx.play("whip", .7)
				for e in ([-.35, .35] if split else [0.]): var s := Shot.launch(get_parent(), global_position + Vector3.UP * 1.0, o.normalized().rotated(Vector3.UP, e) * 12.5, "hat", self); var hat := (rig.j.hat as Node3D).duplicate(); hat.visible = true; hat.transform = Transform3D(Basis.IDENTITY, Vector3(0, -.1, 0)); s.spin.add_child(hat)
			if t > dur + .9: rig.j.hat.visible = true; go("stroll", 1.)
		"dizzy":
			a = "dizzy"
			if t > dur: go("stroll", 1.3); Fx.play("taunt", 1.1)
		"splitting":
			a = "taunt"; fl = .5
			if t > dur:
				Fx.play("poof"); Fx.burst(global_position + Vector3.UP, Color("e6d6ff"), 18, 5, false, 2.4)
				for e in [-1, 1]:
					var f := Trixsey.new(); f.fake = true; f.boss = self; f.hp = 1; f.split = true; get_parent().add_child(f); f.global_position = home + Vector3(3.8 * e, .2, 0); f.turn = e + 3; f.rig.j.hat.visible = false; f.reset_physics_interpolation(); f.go("stroll", 1.2 + e * .5); fakes.append(f)   # the copies forgot the hat
				go("stroll", 1.5)
		"bow":
			a = "taunt"
			if t > dur: Fx.play("poof"); Fx.burst(global_position + Vector3.UP * .8, Color("e6d6ff"), 24, 5, false, 2.6); beaten.emit(); st = "gone"; queue_free(); return
	velocity.x = hv.x; velocity.z = hv.z; move_and_slide()
	var c := (global_position - home) * Vector3(1, 0, 1)
	if c.length() > 11.5: global_position -= c.normalized() * (c.length() - 11.5)
	if global_position.y < home.y - 4: global_position = home
	rig.rotation.y = yaw; rig.animate(d, a, sp, k)
	if st != "dizzy" or t > .15: rig.set_flash(fl)
