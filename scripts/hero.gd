class_name Hero
extends CharacterBody3D
signal died(stone: bool)
const SPEED := 6.4
const JUMP := 8.8
const REACH := 4.3
var rig: Rig
var whip: Whip
var st := "move"
var t := 0.0
var yaw := PI
var combo := 0
var hp := 4
var safe := Vector3.ZERO
var inv := 0.0
var coyote := 0.0
var buffer := 0.0
var again := false
var hits := []
var ring: Node3D
var roll_dir := Vector3.FORWARD
var recent: Array[String] = []   # Trixsey reads this
var frozen := false
var step_t := 0.0
var air_v := 0.0
var piv := Vector3.ZERO
var rope := 0.0
var arc := 0.0
var mowed := false
var fling := 0.0   # keeps hook momentum in the air

func _ready() -> void:
	collision_layer = 2; collision_mask = 1 | 4; floor_snap_length = .35; floor_max_angle = deg_to_rad(50)
	var s := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = .32; c.height = 1.5; s.shape = c; s.position.y = .75; add_child(s)
	rig = Rig.make("roxine"); add_child(rig); whip = Whip.new(); add_child(whip)
	add_to_group("hero"); hp = G.me().max
func hand() -> Vector3: return (rig.j.handR as Node3D).global_position
func go(s: String) -> void: st = s; t = 0.
func note(m: String) -> void:
	recent.append(m)
	if recent.size() > 3: recent.pop_front()

func _physics_process(d: float) -> void:
	t += d; fling = 0. if is_on_floor() else maxf(0, fling - d); inv = maxf(0, inv - d); buffer = maxf(0, buffer - d)
	var cam: Cam = get_tree().get_first_node_in_group("cam")
	var m := Vector2.ZERO if frozen else Pad.move()
	var dir := (cam.right() * m.x + cam.fwd() * m.y) if cam else Vector3.ZERO
	if frozen and st != "stone": st = "move" if st not in ["cheer"] else st
	coyote = .12 if is_on_floor() else maxf(0, coyote - d)
	if not frozen and Pad.hit("jump"): buffer = .14
	var hv := Vector3(velocity.x, 0, velocity.z)
	velocity.y -= 24. * d * (1.25 if velocity.y < 0 else 1.)
	velocity.y = maxf(velocity.y, -22)
	match st:
		"move":
			var tgt := dir * SPEED; hv = hv.move_toward(tgt, d * (48. if is_on_floor() else (5. if fling > 0 else 22.)))
			if dir.length() > .1: yaw = lerp_angle(yaw, atan2(dir.x, dir.z), 1. - exp(-d * 14.))
			if not frozen: _actions(dir, cam)
			if is_on_floor():
				step_t += hv.length() * d
				if step_t > 2.2: step_t = 0.; Fx.play("step", 1., -8)
		"attack":
			hv = hv.move_toward(dir * 1.6, d * 40.)
			var full := combo == 2; var k := t / (.46 if full else .36)
			if Pad.hit("attack") and k > .25: again = true
			if k > .22 and k < .75:
				_whip_hits(full)
				if not mowed and k > .34: mowed = true; get_parent().level.mow(global_position, yaw, REACH, full)
			if Pad.hit("dodge") and k > .45: _roll(dir); 
			elif k >= 1.:
				whip.hide_rope()
				if again and combo < 2: combo += 1; _swing(cam)
				else: go("move"); combo = 0
		"roll":
			hv = roll_dir * lerpf(11.5, 6., t / .42)
			if t > .42: go("move")
		"hook":
			var to := ring.global_position - Vector3.UP * 1.9 - global_position
			if t < .16: hv = Vector3.ZERO; velocity.y = 0
			else:
				var v := to.normalized() * 19.; hv = Vector3(v.x, 0, v.z); velocity.y = v.y
				if to.length() < 1.3 or t > 1.6:
					var f := roll_dir; hv = f * 9.; velocity.y = 8.; fling = 1.2; go("move"); whip.hide_rope(); note("jump")
		"swing":   # hang from a branch and arc across
			const T := 1.08; var k := (t - .14) / T
			if k < 0.: hv = Vector3.ZERO; velocity.y = 0.
			else:
				k = minf(k, 1.); var th := -arc * cos(PI * k); var L := rope * (1. - .24 * sin(PI * k)); var to := piv + roll_dir * sin(th) * L + Vector3.DOWN * (cos(th) * L + 1.5); var v := (to - global_position) / d; v = v.limit_length(24.); hv = Vector3(v.x, 0, v.z); velocity.y = v.y
				if k >= .93 or (k > .5 and Pad.hit("jump")) or (k > .3 and is_on_wall()): hv = roll_dir * 8.8; velocity.y = 7.; fling = 1.1; whip.hide_rope(); go("move"); note("jump"); Fx.play("jump")
		"hurt":
			hv = hv.move_toward(Vector3.ZERO, d * 14.)
			if t > .38: go("move")
		"cheer", "stone": hv = hv.move_toward(Vector3.ZERO, d * 60.)
	if st in ["move", "attack"] and is_on_floor(): hv += get_parent().level.events.pull(global_position) * d * 12.
	velocity.x = hv.x; velocity.z = hv.z
	air_v = velocity.y
	var was := is_on_floor()
	move_and_slide()
	if is_on_floor():
		if not was and air_v < -6: Fx.play("step", .8, -2); Fx.burst(global_position, Color("e9dfc0"), 6, 2.2)
		var n := get_floor_normal()
		if st == "move" and n.y > .95 and _solid_around(): safe = global_position
	_draw(d)

func _solid_around() -> bool:
	if get_parent().level.events.st != "calm" and get_parent().level.events.pud.global_position.distance_to(global_position) < 5.: return false
	var sp := get_world_3d().direct_space_state
	for a in 4:
		var o := global_position + Vector3(cos(a * PI / 2), .4, sin(a * PI / 2)) * Vector3(1.1, 1, 1.1)
		var q := PhysicsRayQueryParameters3D.create(o, o + Vector3.DOWN * 1.1, 1)
		if sp.intersect_ray(q).is_empty(): return false
	for r in get_tree().get_nodes_in_group("rift"):
		if r.global_position.distance_to(global_position) < r.get_meta("r") + 1.4: return false
	return true

func _actions(dir: Vector3, cam: Cam) -> void:
	if buffer > 0 and coyote > 0:
		velocity.y = JUMP; buffer = 0; coyote = 0; Fx.play("jump"); note("jump")
	if Pad.hit("interact"):
		var n := nearest_prop()
		if n: n.use(self); return
	if Pad.hit("attack"): combo = 0; _swing(cam)
	elif Pad.hit("dodge") and is_on_floor(): _roll(dir)
	elif Pad.hit("tonic"):
		if G.me().tonics > 0 and hp < G.me().max: G.me().tonics -= 1; heal(3); Fx.play("upgrade"); Fx.burst(global_position + Vector3.UP, Color("8ff0b0"), 14, 4.)
		else: Fx.play("ui", .6)
	elif Pad.hit("hook"):
		var r := hook_target(cam)
		if r and r.is_in_group("swing"):
			var o := (r.global_position - global_position) * Vector3(1, 0, 1); piv = r.global_position; ring = r; roll_dir = o.normalized(); yaw = atan2(o.x, o.z); var up := piv.y - global_position.y - 1.5; rope = Vector2(o.length(), up).length(); arc = clampf(atan2(o.length(), up), .55, 1.15); go("swing"); Fx.play("hook")
		elif r:
			ring = r; roll_dir = (r.global_position - global_position) * Vector3(1, 0, 1); roll_dir = roll_dir.normalized(); yaw = atan2(roll_dir.x, roll_dir.z); go("hook"); Fx.play("hook")
		else: Fx.play("ui", .6)

func nearest_prop() -> Prop:
	var best: Prop = null; var bd := 99.
	for p: Prop in get_tree().get_nodes_in_group("prop"):
		if p.on_use.is_valid() and p.enabled:
			var q := p.global_position.distance_to(global_position)
			if q < p.reach and q < bd: bd = q; best = p
	return best
func hook_target(cam: Cam) -> Node3D:
	var best: Node3D = null; var bs := -1.
	for r: Node3D in get_tree().get_nodes_in_group("swing") + (get_tree().get_nodes_in_group("ring") if G.has("hookcord") else []):
		if not r.is_visible_in_tree(): continue
		var o := r.global_position - global_position - Vector3.UP
		if o.length() > (9.6 if r.is_in_group("swing") else 14.5) or o.length() < 2. or (r.is_in_group("swing") and Vector2(o.x, o.z).length() < 2.2): continue
		var s := (o * Vector3(1, 0, 1)).normalized().dot(cam.fwd()) - o.length() * .02
		if s > .2 and s > bs: bs = s; best = r
	return best

func _foe(cam: Cam) -> Node3D:
	if cam.target and is_instance_valid(cam.target): return cam.target
	var best: Node3D = null; var bd := 6.5
	for e in get_tree().get_nodes_in_group("foe"):
		if e.global_position.distance_to(global_position) < bd: bd = e.global_position.distance_to(global_position); best = e
	for e: Prop in get_tree().get_nodes_in_group("prop"):
		if e.on_strike.is_valid() and e.enabled and e.global_position.distance_to(global_position) < minf(bd, 4.6): bd = e.global_position.distance_to(global_position); best = e
	return best
func _swing(cam: Cam) -> void:
	go("attack"); again = false; hits = []; mowed = false; Fx.play("whip", [1., 1.1, .82][combo]); note("spin" if combo == 2 else "whip")
	var m := Pad.move(); var e := _foe(cam)
	if e: var o := e.global_position - global_position; yaw = atan2(o.x, o.z); 
	elif m.length() > .3: var q := cam.right() * m.x + cam.fwd() * m.y; yaw = atan2(q.x, q.z)
	velocity += Vector3(sin(yaw), 0, cos(yaw)) * 3.2
func _roll(dir: Vector3) -> void:
	whip.hide_rope(); roll_dir = dir.normalized() if dir.length() > .2 else Vector3(sin(yaw), 0, cos(yaw)); yaw = atan2(roll_dir.x, roll_dir.z); inv = maxf(inv, .36); go("roll"); Fx.play("roll"); note("dash")
func _whip_hits(full: bool) -> void:
	for e in get_tree().get_nodes_in_group("foe") + get_tree().get_nodes_in_group("prop"):
		if e in hits: continue
		if e is Prop and not (e.on_strike.is_valid() and e.enabled): continue
		var o: Vector3 = e.global_position - global_position
		if absf(o.y) > 2.6: continue
		o.y = 0
		if o.length() > REACH + (e.girth if "girth" in e else .3): continue
		if not full and o.length() > .8 and absf(angle_difference(yaw, atan2(o.x, o.z))) > 1.15: continue
		hits.append(e)
		if e is Prop: e.strike()
		else: e.hurt(2 if full else 1, o.normalized())

func damage(n: int, from: Vector3) -> bool:
	if inv > 0 or st in ["stone", "hook", "swing", "cheer"] or frozen: return false
	hp -= n; inv = 1.1; whip.hide_rope(); Fx.play("hurt"); Fx.shake = .5; Fx.stop(.07); G.changed.emit()
	var o := (global_position - from) * Vector3(1, 0, 1); velocity = o.normalized() * 7.5 + Vector3.UP * 4.; go("hurt")
	if hp <= 0: turn_stone()
	return true
func turn_stone() -> void:
	if st == "stone": return
	hp = 0; whip.hide_rope(); go("stone"); Fx.play("stone"); G.changed.emit(); died.emit(true)
func heal(n: int) -> void: hp = mini(hp + n, G.me().max); G.changed.emit()

func _draw(d: float) -> void:
	var a := st; var sp := Vector2(velocity.x, velocity.z).length(); var k := 0.
	match st:
		"move":
			if not is_on_floor() and coyote <= 0: a = "air"; sp = velocity.y
		"attack": a = ["swingA", "swingB", "spin"][combo]; k = t / (.46 if combo == 2 else .36); whip.swing(hand(), yaw, k, REACH, -1. if combo == 1 else 1., combo == 2)
		"roll": k = t / .42
		"swing": whip.line(hand(), piv, maxf(0, .4 - t * 3.)); a = "hook"
		"hook": whip.line(hand(), ring.global_position, maxf(0, .5 - t * 2.))
		"stone": rig.set_stone(minf(1, t * 1.6)); a = ""
	if a == "": return
	rig.rotation.y = yaw; rig.animate(d, a, sp, clampf(k, 0, 1)); rig.set_flash(.55 if inv > .95 else 0.)
	rig.visible = inv <= 0 or st == "roll" or fmod(inv, .16) < .11
