class_name CarSelect
extends Control
## Car selection for one or two human players (throttle/brake keys switch between the two modes;
## computer cars fill the rest of the grid). P1 and P2 steer-left/right choose, handbrake (P1) or
## Enter (P2) confirms. Both players may pick the same car.

signal confirmed(p1_id: String, p2_id: String)

var auto_start := true            # switch to the race scene on confirm
const MOVES := {"p1_left": [0, -1], "p1_right": [0, 1], "p2_left": [1, -1], "p2_right": [1, 1]}

var player_count := 1             # human players: 1 or 2

var _index := [0, 1]
var _held := {}                   # action -> pressed, so a held stick moves only once
var _labels: Array[Label] = []
var _previews: Array[Node3D] = []
var _boxes: Array[Control] = []
var _hint: Label


func selection_for(player: int) -> String:
	return CarCatalog.IDS[_index[player]]


## Puts player 1 on the car `id` (e.g. chosen on the web intro page). Unknown ids are ignored.
func preselect(id: String) -> void:
	var i := CarCatalog.IDS.find(id)
	if i >= 0:
		_index[0] = i
		_refresh_view(0)


## The `?car=` URL parameter of the web build ("" elsewhere).
static func requested_car() -> String:
	if not OS.has_feature("web"):
		return ""
	var v = JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('car') || ''")
	return str(v)


func move(player: int, step: int) -> void:
	var n := CarCatalog.IDS.size()
	_index[player] = posmod(_index[player] + step, n)
	_refresh_view(player)


func set_player_count(n: int) -> void:
	if n < 1 or n > 2:
		return
	player_count = n
	InputSetup.install(n)                  # the gamepad follows the humans
	_refresh_mode()


func toggle_player_count() -> void:
	set_player_count(3 - player_count)


func confirm() -> void:
	Main.player_count = player_count
	Main.selected_ids = [selection_for(0), selection_for(1)]
	confirmed.emit(selection_for(0), selection_for(1))
	if auto_start and is_inside_tree():
		get_tree().change_scene_to_file("res://scenes/main.tscn")


func _ready() -> void:
	var touch := TouchControls.new()
	touch.layout = "menu"
	add_child(touch)
	player_count = Main.player_count
	InputSetup.install(player_count)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(row)
	for p in 2:
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(box)
		_boxes.append(box)
		var title := Label.new()
		title.text = "PLAYER %d" % (p + 1)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(title)
		var container := SubViewportContainer.new()
		container.stretch = true
		container.size_flags_vertical = Control.SIZE_EXPAND_FILL
		container.custom_minimum_size = Vector2(320, 320)
		var vp := SubViewport.new()
		vp.own_world_3d = true
		vp.transparent_bg = false
		container.add_child(vp)
		var cam := Camera3D.new()
		cam.position = Vector3(0, 1.4, 4.0)
		vp.add_child(cam)
		var env := Environment.new()               # without ambient light the side facing away from the lamp is pitch black
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.3, 0.3, 0.32)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.75, 0.78, 0.85)
		env.ambient_light_energy = 0.8
		var we := WorldEnvironment.new()
		we.environment = env
		vp.add_child(we)
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-35, 30, 0)
		vp.add_child(light)
		var holder := Node3D.new()
		vp.add_child(holder)
		_previews.append(holder)
		box.add_child(container)
		var name_label := Label.new()
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_labels.append(name_label)
		box.add_child(name_label)
		_refresh_view(p)
	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 12)
	add_child(_hint)
	_refresh_mode()
	preselect(requested_car())


func _refresh_mode() -> void:
	if _hint == null:
		return
	_boxes[1].visible = player_count == 2
	_hint.text = "%d PLAYER%s (W / S or Up / Down to switch)    P1: A / D to choose, Space to start    P2: ← / → to choose, Enter to start" % [player_count, "" if player_count == 1 else "S"]


func _refresh_view(player: int) -> void:
	if player >= _labels.size():
		return
	_labels[player].text = selection_for(player)
	var holder := _previews[player]
	for c in holder.get_children():
		c.queue_free()
	var model := CarCatalog.instantiate(selection_for(player))
	if model != null:
		model.scale = Vector3.ONE * 18.0
		holder.add_child(model)


func _process(delta: float) -> void:
	for h in _previews:
		h.rotate_y(delta * 0.8)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) < 0.2:
		for a in MOVES:
			_held[a] = false
	for a in MOVES:
		# An axis event "is" both left and right of its axis; only the pressed direction acts.
		if event.is_action(a):
			var pressed := event.is_action_pressed(a)
			var was: bool = _held.get(a, false)
			_held[a] = pressed
			if pressed and not was:
				move(MOVES[a][0], MOVES[a][1])
	if event.is_action_pressed("p1_throttle") or event.is_action_pressed("p1_brake") \
			or event.is_action_pressed("p2_throttle") or event.is_action_pressed("p2_brake"):
		toggle_player_count()
	if event.is_action_pressed("p1_handbrake") or event.is_action_pressed("p2_reset"):
		confirm()
