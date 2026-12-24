extends Node
# Plays the demo through the same input layer a person uses. "--bot" = full run, "--shots" = pictures.
var main: Main
var clock := 0.0
var side := 0.
var deaths := 0
var last := 4
func _physics_process(d: float) -> void: clock += d
func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS; _run.call_deferred()
func _note() -> void:
	if h().hp < last: print('  hit, hp=', h().hp, ' at ', h().global_position, ' t=%.0f' % clock)
	last = h().hp
func h() -> Hero: return main.hero
func lv() -> Level: return main.level
func w(s: float) -> void:
	var e := clock + s
	while clock < e: await get_tree().physics_frame
func fail(s: String) -> void: print("BOT FAIL: ", s, " at ", h().global_position, " state ", h().st, " hp ", h().hp, " t=", clock); get_tree().quit(1); await w(999)
func steer(p: Vector3) -> void:
	var o := (p - h().global_position) * Vector3(1, 0, 1); o = o.normalized()
	if lv().events.st != "calm":   # walk around an open Rift
		var r: Vector3 = (h().global_position - lv().events.pud.global_position) * Vector3(1, 0, 1)
		if r.length() < 4.2 and r.normalized().dot(o) < .3: var s := r.normalized().cross(Vector3.UP); side = side if side != 0. else signf(s.dot(o) + .001); o = (s * side + r.normalized() * (1.4 if r.length() < 3. else .3)).normalized()
	Pad.stick = Vector2(o.dot(main.cam.right()), o.dot(main.cam.fwd()))
func face(p: Vector3) -> void: var o := p - h().global_position; main.cam.yaw = atan2(-o.x, -o.z)
func go(x: float, z: float, tol := .7, limit := 14.) -> void:
	side = 0.; var s := clock; var p := Vector3(x, 0, z); face(p); var mark := h().global_position; var mt := clock
	while ((p - h().global_position) * Vector3(1, 0, 1)).length() > tol:
		if near_foe(): var q := clock; await fight(5.); s += clock - q; face(p)
		steer(p)
		if clock - mt > .9:
			if h().global_position.distance_to(mark) < .5: Pad.stick = Pad.stick.rotated(1.4); await w(.5)
			mark = h().global_position; mt = clock
		if clock - s > limit: Pad.stick = Vector2.ZERO; await fail("could not reach %s,%s" % [x, z])
		await get_tree().physics_frame
	Pad.stick = Vector2.ZERO
func hop(x: float, z: float, tol := .8) -> void: face(Vector3(x, 0, z)); steer(Vector3(x, 0, z)); await w(.12); Pad.press("jump"); await go(x, z, tol, 4.); await w(.5)
func _foes() -> Array:
	var o := lv().foes.get_children()
	if lv().events.beast.is_in_group("foe"): o.append(lv().events.beast)
	return o
func cross(dirx: float) -> void:
	await go(21. - dirx * 3.9, -34, .45); await fight(6.); face(Vector3(21, 0, -34)); await w(.15); Pad.press("hook"); await w(.3)
	if h().st != "swing": await fail("swing did not latch")
	await w(2.2)
	if (h().global_position.x - 21.) * dirx < 2. or h().global_position.y < 0.: await fail("swing landed wrong")
	print("  swung across t=%.0f" % clock)
func near_foe() -> bool:
	if lv().boss and lv().boss.st != 'wait': return false
	for f in _foes():
		if not f.is_queued_for_deletion() and f.global_position.distance_to(h().global_position) < 4.: return true
	return false
func fight(radius: float) -> void:
	var s := clock; var mark := h().global_position; var mt := clock
	while true:
		var e: Node3D = null; var bd := radius
		for f in _foes():
			if not f.is_queued_for_deletion() and f.global_position.distance_to(h().global_position) < bd: bd = f.global_position.distance_to(h().global_position); e = f
		if e == null: break
		if clock - s > 45: await fail("fight too long")
		if clock - mt > 1.4:
			if h().global_position.distance_to(mark) < .4 and bd > 3.4: Pad.stick = Pad.stick.rotated(1.5); await w(.6)
			mark = h().global_position; mt = clock
		if h().hp <= 2 and G.me().tonics > 0: Pad.press("tonic")
		if not is_instance_valid(e): continue   # it fell while we were sidestepping
		if e is Riftling and e.st in ["wind", "slide", "burst"] and bd < 3.2 and h().st == "move": Pad.stick = -Vector2((e.global_position - h().global_position).dot(main.cam.right()), (e.global_position - h().global_position).dot(main.cam.fwd())).normalized(); Pad.press("dodge")
		elif bd > 3.4: steer(e.global_position)
		else: Pad.stick = Vector2.ZERO; Pad.press("attack")
		await w(.05)
	Pad.stick = Vector2.ZERO; await w(.3)
func use(what: String) -> void:
	await w(.2)
	if h().nearest_prop() == null: await fail("nothing to use: " + what)
	Pad.press("interact"); await w(.3)
func strike(p: Vector3) -> void: await fight(8.); face(p); await w(.1); Pad.press("attack"); await w(.7)
func hook(to: Vector3, land: String) -> void:
	face(to); await w(.15); Pad.press("hook"); await w(.3)
	if h().st != "hook": await fail("hook did not latch")
	await w(2.2)
	if h().global_position.y < 0. or lv().here != land: await fail("hook landed wrong, wanted " + land + " got " + lv().here)
	print("  hooked to ", land, " t=%.0f" % clock)
func check(c: bool, s: String) -> void:
	if not c: await fail(s)
	else: print("  ok: ", s, "  t=%.0f hp=%d" % [clock, h().hp])
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://%s.png" % n); print("shot ", n)

func _run() -> void:
	await get_tree().process_frame
	if "--shotperf" in OS.get_cmdline_user_args(): await _perf(); return
	if "--shots" in OS.get_cmdline_user_args(): await _shots(); return
	if main.hud.mode == "title":
		G.reset(); main.hud.set_menu("play", []); main._begin("play")
	h().died.connect(func(_x): deaths += 1; print('  petrified at ', h().global_position, ' t=%.0f' % clock); if not lv().boss or lv().boss.st == 'wait': fail('petrified'))
	G.changed.connect(_note)
	await w(.6); clock = 0.
	await go(0, -6); await go(0, -20); await fight(12.); await go(7, -31.5); await go(15, -34)
	await go(-7, -30.5); await go(-14, -34); await go(-20, -34); await use("gate"); await check(not G.flag("gate"), "bronze gate refuses without the key")
	await go(-14, -34); await go(-7, -30.5); await go(7, -30.5); await go(15, -34); await cross(1.); await go(28, -34); await fight(16.); await go(38, -30); await go(41.6, -28.6)
	await hop(44.4, -28.6); await hop(47.4, -30.8); await hop(47.8, -34.8); await hop(46.8, -38.4); await go(46.4, -38.6, .5); await use("chest"); await check(G.flag("key"), "bronze key"); await w(1.6)
	await go(44, -35.2, .9); await go(36, -33.2); await go(28, -34); await cross(-1.); await go(15, -34); await go(7, -30.5); await go(-7, -30.5); await go(-14, -34); await go(-20, -34); await use("gate"); await w(1.8); await check(G.flag("gate"), "gate opened")
	await go(-30, -34); await fight(20.); await go(-39, -30.4); await go(-44, -31.6)
	await go(-46.2, -39.6); await strike(Vector3(-46.2, 0, -43)); await go(-37.8, -39.8); await strike(Vector3(-37.8, 0, -43)); await go(-37.4, -34); await go(-41, -29.2); await go(-45.2, -28.4); await strike(Vector3(-45.2, 0, -25)); await w(2.6); if not G.flag("bells"):   # a stray hit can spoil the tune, just as it can for a person
		await go(-41, -29.2); await go(-37.4, -34); await go(-37.8, -39.8); await go(-46.2, -39.6); await strike(Vector3(-46.2, 0, -43)); await go(-37.8, -39.8); await strike(Vector3(-37.8, 0, -43)); await go(-37.4, -34); await go(-41, -29.2); await go(-45.2, -28.4); await strike(Vector3(-45.2, 0, -25)); await w(2.6)
	await check(G.flag("bells"), "bells in mural order")
	await go(-41, -31.9, .5); await use("hookcord"); await check(G.has("hookcord"), "hookcord"); await w(1.7)
	await go(-38.2, -19.4, .5); await hook(Vector3(-36.4, 0, -14.6), "ledge"); await go(-29.4, -4.6); await strike(Vector3(-27.6, 0, -4.9)); await w(1.6); await check(G.flag("bridge"), "shortcut lowered")
	await go(-27.4, -2.2); await go(-14, -1.6); await go(-3, -1); await check(lv().here == "camp", "walked the shortcut home"); await check(G.me().glints > 0, "loot collected (%d glints, %d tonics, rifts seen %d)" % [G.me().glints, G.me().tonics, lv().events.count]); await go(2.4, 1.6); await use("rest"); await check(h().hp == G.me().max, "rested")
	await go(0, -6); await go(0, -20); await fight(14.); await go(7, -30.5); await go(15, -34); await cross(1.); await go(28, -34); await fight(14.); await go(38, -34.5); await _east(); await hook(Vector3(54.2, 0, -26.4), "islet"); await go(62.5, -26, .6); await use("seed"); await check(G.me().max == 5, "heartseed from backtracking"); await w(1.7)
	await go(58.6, -26.4, .5); await hook(Vector3(54.2, 0, -26.4), "cloister"); await go(41.4, -26); await go(28, -34); await cross(-1.); await go(15, -34); await go(7, -37); await go(0, -43); await go(0, -50.4, .5); await hook(Vector3(0, 0, -56), "terrace")
	var t0 := clock; await _boss(); await check(G.flag("boss"), "Trixsey beaten in %.0fs" % (clock - t0)); await w(2.6)
	await go(0, -89.2, .9); await use("door"); await w(2.6); await check(main.hud.mode == "end", "demo end reached"); print("BOT PASS minutes=%.1f deaths=%d" % [clock / 60., deaths]); get_tree().quit(0)
func _east() -> void: await go(41.4, -26, .7); await go(49.8, -26.4, .5)
func _boss() -> void:
	var s := clock; var seen := {}
	while not G.flag("boss"):
		var b := lv().boss; if b == null or not is_instance_valid(b): break
		if clock - s > 260: await fail("boss too long hp=%d %s" % [b.hp, seen])
		seen[b.st] = true; var o := b.global_position - h().global_position; var r := o.length()
		if b.st in ["dizzy", "copy"] and r < 4.: Pad.stick = Vector2.ZERO; Pad.press("attack" if b.st == "dizzy" or b.t < .3 else "dodge")
		elif r > 3.6: steer(b.global_position)
		else: Pad.press("attack"); Pad.stick = Vector2.ZERO
		face(b.global_position); await w(.05)
	print("  boss states seen: ", seen.keys()); Pad.stick = Vector2.ZERO
func _shots() -> void:
	await w(2.); await shot("0_title"); G.reset(); main.hud.set_menu("play", []); main._begin("play"); lv().events.wait = 999.
	var V := [["1_camp", Vector3(1, .3, 4), Vector3(0, 0, -30)], ["2_plaza", Vector3(2.5, 1.3, -22.5), Vector3(-2, 0, -40)], ["3_swing", Vector3(13.5, 1.3, -34), Vector3(40, 0, -34)], ["4_hall", Vector3(-32.5, 1.3, -34), Vector3(-50, 0, -34)], ["5_cloister", Vector3(30, 1.3, -33), Vector3(46, 0, -38)]]
	for v in V:
		main._place(v[1], 0.); face(v[2]); h().yaw = main.cam.yaw + PI; main.cam.pitch = -.12; main.cam.snap(); await w(.9)
		if v[0] == "3_swing":
			await go(17.2, -34, .4); face(Vector3(21, 0, -34)); await w(.2); Pad.press("hook"); await w(.55)
		await shot(v[0]); await w(1.)
	for f in lv().foes.get_children(): f.queue_free()
	main._place(Vector3(-2.6, 1.3, -29.5), 0.); face(Vector3(-8.6, 0, -26.4)); h().yaw = main.cam.yaw + PI; main.cam.snap(); lv().events.start_at(Vector3(-8.6, 1, -26.4)); await w(3.6); await shot("6_rift")
	lv().events.stop(); Pad.device = "touch"; main._begin("boss"); await w(.6); await go(0, -73); await w(1.2); await shot("7_trixsey")
	var p := h().global_position; h().frozen = true; h().yaw = 0; main.cam.cine = {"from": p + Vector3(1.1, 1.35, 2.7), "look": p + Vector3(0, .95, 0)}; main.cam.global_position = main.cam.cine.from; await w(.4); await shot("8_rox"); get_tree().quit(0)
func _perf() -> void:
	await w(1.); G.reset(); main.hud.set_menu("play", []); main._begin("play"); lv().events.wait = 999.
	for v in [["camp", Vector3(1, .3, 4)], ["plaza", Vector3(2.5, 1.3, -22.5)], ["hall", Vector3(-32.5, 1.3, -34)], ["terrace", Vector3(0, 2.2, -66)]]:
		main._place(v[1], 0.); main.cam.yaw = 0.; main.cam.snap(); await w(1.); var pr := 0.; var ph := 0.
		for i in 30: await get_tree().process_frame; pr += Performance.get_monitor(Performance.TIME_PROCESS); ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		print("PERF ", v[0], " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " objects ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " script ms %.1f physics ms %.1f" % [pr * 1000. / 30., ph * 1000. / 30.])
	get_tree().quit(0)
