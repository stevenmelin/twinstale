extends Node
# One input layer for controller, keyboard/mouse, touch overlay and the automated test.
const ACTIONS := ["jump", "attack", "dodge", "hook", "interact", "lock", "pause", "tonic"]
var device := "kb"          # kb / pad / touch
var stick := Vector2.ZERO   # from touch overlay or test
var look := Vector2.ZERO    # accumulated radians, consumed by camera
var sens := 1.0
var _queue := {}
var _just := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100
	var keys := {"jump": [KEY_SPACE], "attack": [KEY_J], "dodge": [KEY_SHIFT, KEY_K], "hook": [KEY_E, KEY_L], "interact": [KEY_F], "lock": [KEY_Q], "pause": [KEY_ESCAPE, KEY_P], "tonic": [KEY_R]}
	var btn := {"jump": [JOY_BUTTON_A], "attack": [JOY_BUTTON_X], "dodge": [JOY_BUTTON_B], "hook": [JOY_BUTTON_RIGHT_SHOULDER], "interact": [JOY_BUTTON_Y], "lock": [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_STICK], "pause": [JOY_BUTTON_START], "tonic": [JOY_BUTTON_DPAD_UP]}
	for a in ACTIONS:
		InputMap.add_action(a)
		for k in keys[a]:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
		for b in btn[a]:
			var j := InputEventJoypadButton.new(); j.button_index = b; j.device = -1; InputMap.action_add_event(a, j)
	if DisplayServer.is_touchscreen_available() and (OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("mobile")):
		device = "touch"

func press(a: String) -> void: _queue[a] = true
func hit(a: String) -> bool: return _just.get(a, false)

func _physics_process(_d: float) -> void:
	_just = _queue
	_queue = {}
	for a in ACTIONS:
		if Input.is_action_just_pressed(a): _just[a] = true

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag: device = "touch"
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > .35): device = "pad"
	elif e is InputEventKey: device = "kb"
	elif e is InputEventMouseButton and device != "touch":
		device = "kb"
		if e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not get_tree().paused and G.playing: press("attack")
	elif e is InputEventMouseMotion and device == "kb":
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			look += e.screen_relative * .0032 * sens

func move() -> Vector2:
	var v := stick
	for id in Input.get_connected_joypads():
		var j := Vector2(Input.get_joy_axis(id, JOY_AXIS_LEFT_X), -Input.get_joy_axis(id, JOY_AXIS_LEFT_Y))
		if j.length() > .2: v += j * inverse_lerp(.2, 1., minf(j.length(), 1.))
	v.x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	v.y += float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	return v.limit_length(1.)

func take_look(d: float) -> Vector2:
	var v := look
	look = Vector2.ZERO
	for id in Input.get_connected_joypads():
		var j := Vector2(Input.get_joy_axis(id, JOY_AXIS_RIGHT_X), Input.get_joy_axis(id, JOY_AXIS_RIGHT_Y))
		if j.length() > .18: v += j * j.length() * 2.9 * d * sens
	return v
