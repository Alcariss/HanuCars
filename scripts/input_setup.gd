class_name InputSetup
extends RefCounted
## Registers the per-player input actions and reads them. Player index is 0-based;
## index 0 uses actions p1_*, index 1 uses p2_*. Steer > 0 means right.
## P1: WASD + Space (handbrake) + R (reset) + E (weapon). P2: arrow keys + Right Ctrl + Enter + / (weapon) always work,
## The gamepad (triggers, left stick, X, Y, A=weapon) works on top of the keys for P1 when playing solo, for P2 in a two-player race (see install).

const ACTIONS := ["throttle", "brake", "left", "right", "handbrake", "reset", "weapon"]


## `human_players` decides who gets the gamepad: the only human when playing solo (P1), P2 in a two-player race.
static func install(human_players: int = 1) -> void:
	_player(1, {
		"throttle": KEY_W, "brake": KEY_S, "left": KEY_A, "right": KEY_D,
		"handbrake": KEY_SPACE, "reset": KEY_R, "weapon": KEY_E,
	}, human_players < 2)
	_player(2, {
		"throttle": KEY_UP, "brake": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT,
		"handbrake": KEY_CTRL, "reset": KEY_ENTER, "weapon": KEY_SLASH,
	}, human_players >= 2)


static func axes(player: int) -> Dictionary:
	var p := "p%d_" % (player + 1)
	return {
		"throttle": Input.get_axis(p + "brake", p + "throttle"),
		"steer": Input.get_axis(p + "left", p + "right"),
		"handbrake": Input.is_action_pressed(p + "handbrake"),
	}


static func p2_uses_gamepad() -> bool:
	return not Input.get_connected_joypads().is_empty()


static func _player(n: int, keys: Dictionary, with_pad: bool) -> void:
	for a in ACTIONS:
		var name := "p%d_%s" % [n, a]
		if InputMap.has_action(name):
			InputMap.erase_action(name)
		InputMap.add_action(name, 0.2)
		var k := InputEventKey.new()
		k.physical_keycode = keys[a]
		InputMap.action_add_event(name, k)
	if with_pad:
		var p := "p%d_" % n
		_pad_axis(p + "throttle", JOY_AXIS_TRIGGER_RIGHT, 1.0)
		_pad_axis(p + "brake", JOY_AXIS_TRIGGER_LEFT, 1.0)
		_pad_axis(p + "left", JOY_AXIS_LEFT_X, -1.0)
		_pad_axis(p + "right", JOY_AXIS_LEFT_X, 1.0)
		_pad_button(p + "handbrake", JOY_BUTTON_X)
		_pad_button(p + "reset", JOY_BUTTON_Y)
		_pad_button(p + "weapon", JOY_BUTTON_A)


static func _pad_axis(action: String, axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	InputMap.action_add_event(action, e)


static func _pad_button(action: String, button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	InputMap.action_add_event(action, e)
