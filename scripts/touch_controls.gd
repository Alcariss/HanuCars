class_name TouchControls
extends CanvasLayer
## On-screen buttons for phones (player 1 actions), asking for landscape and fullscreen on the first touch.
## Layout "race": steering bottom-left, gas/brake/drift/weapon bottom-right, reset above the steering.
## Layout "menu": left/right to browse, 1P/2P toggle and START.

const DISC := 128

static var _disc: ImageTexture

var layout := "race"
var forced := false                  # show even without a touchscreen (tests, desktop preview)
var screen_size := Vector2.ZERO      # defaults to the viewport; tests set it

var _buttons: Array[TouchScreenButton] = []
var _rotate: ColorRect
var _fullscreen_asked := false


func _ready() -> void:
	layer = 20
	if not InputMap.has_action("p1_throttle"):
		InputSetup.install(1)
	if screen_size == Vector2.ZERO:
		screen_size = get_viewport().get_visible_rect().size
		get_viewport().size_changed.connect(func() -> void:
			screen_size = get_viewport().get_visible_rect().size
			refresh())
	_rotate = ColorRect.new()
	_rotate.color = Color(0.05, 0.05, 0.1, 0.92)
	_rotate.set_anchors_preset(Control.PRESET_FULL_RECT)
	var msg := Label.new()
	msg.text = "Please rotate your phone\nto landscape"
	msg.add_theme_font_size_override("font_size", 40)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	msg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rotate.add_child(msg)
	add_child(_rotate)
	for spec in _specs():
		_buttons.append(_make_button(spec))
	refresh()


func active() -> bool:
	return forced or DisplayServer.is_touchscreen_available()


func buttons() -> Array[TouchScreenButton]:
	return _buttons


func button_for(action: String) -> TouchScreenButton:
	for b in _buttons:
		if b.action == action:
			return b
	return null


func button_rect(b: TouchScreenButton) -> Rect2:
	return Rect2(b.position, b.texture_normal.get_size() * b.scale)


func rotate_notice_visible() -> bool:
	return _rotate.visible


func refresh() -> void:
	visible = active()
	_rotate.visible = active() and screen_size.y > screen_size.x
	var specs := _specs()
	for i in _buttons.size():
		var rect: Rect2 = specs[i]["rect"]
		_buttons[i].position = rect.position
		_buttons[i].scale = Vector2.ONE * rect.size.x / DISC


func _input(event: InputEvent) -> void:
	# Fullscreen and orientation lock need a user gesture; the first touch is it.
	if not _fullscreen_asked and active() and event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_fullscreen_asked = true
		if OS.has_feature("web") and not forced:
			JavaScriptBridge.eval("(function(){var d=document.documentElement;var f=d.requestFullscreen||d.webkitRequestFullscreen;"
					+ "var p=f?f.call(d):null;var lock=function(){try{screen.orientation.lock('landscape').catch(function(){});}catch(e){}};"
					+ "if(p&&p.then){p.then(lock).catch(lock);}else{lock();}})()", true)


## Button specs [{action, label, rect}] for the current layout and screen size.
func _specs() -> Array:
	var s := screen_size if screen_size != Vector2.ZERO else Vector2(1280, 720)
	var u := clampf(s.y * 0.2, 48.0, 110.0)
	var m := u * 0.25
	var by := s.y - m - u
	var left := Rect2(m, by, u, u)
	var right := Rect2(m * 2.0 + u, by, u, u)
	var gas := Rect2(s.x - m - u, by, u, u)
	var brake := Rect2(gas.position.x - m - u, by, u, u)
	if layout == "menu":
		return [
			{"action": "p1_left", "label": "<", "rect": left},
			{"action": "p1_right", "label": ">", "rect": right},
			{"action": "p1_throttle", "label": "1P/2P", "rect": brake},
			{"action": "p1_handbrake", "label": "START", "rect": gas},
		]
	var small := u * 0.8
	return [
		{"action": "p1_left", "label": "<", "rect": left},
		{"action": "p1_right", "label": ">", "rect": right},
		{"action": "p1_throttle", "label": "GAS", "rect": gas},
		{"action": "p1_brake", "label": "BRAKE", "rect": brake},
		{"action": "p1_weapon", "label": "USE", "rect": Rect2(gas.position.x, by - m - u, u, u)},
		{"action": "p1_handbrake", "label": "DRIFT", "rect": Rect2(brake.position.x, by - m - u, u, u)},
		{"action": "p1_reset", "label": "R", "rect": Rect2(m, by - m - small, small, small)},
	]


func _make_button(spec: Dictionary) -> TouchScreenButton:
	var b := TouchScreenButton.new()
	b.texture_normal = _disc_texture()
	b.action = spec["action"]
	b.modulate = Color(1, 1, 1, 0.55)
	var label := Label.new()
	label.text = spec["label"]
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color.BLACK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = Vector2(DISC, DISC)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(label)
	add_child(b)
	return b


static func _disc_texture() -> ImageTexture:
	if _disc == null:
		var img := Image.create(DISC, DISC, false, Image.FORMAT_RGBA8)
		var c := (DISC - 1) * 0.5
		for y in DISC:
			for x in DISC:
				var d := Vector2(x - c, y - c).length() / c
				var col := Color(0, 0, 0, 0)
				if d <= 1.0:
					col = Color(1, 1, 1, 1) if d > 0.9 else Color(0.85, 0.9, 1.0, 0.8)
				img.set_pixel(x, y, col)
		_disc = ImageTexture.create_from_image(img)
	return _disc
