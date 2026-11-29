class_name Hud
extends Control
## Per-viewport race overlay: countdown/GO/finish banner, lap, clock and place for one player.

var center_text := ""
var lap_text := ""
var time_text := "0:00.00"
var place_text := ""
var hint_text := ""
var weapon_text := ""
var shield_text := ""

var _race: RaceController
var _player := 0
var _center: Label
var _lap: Label
var _time: Label
var _place: Label
var _hint: Label
var _weapon: Label
var _shield: Label
var _banner_left := 0.0
var _finished := false


static func format_time(seconds: float) -> String:
	var s := maxf(seconds, 0.0)
	var total_cs := int(round(s * 100.0))
	var minutes := total_cs / 6000
	var rest := total_cs % 6000
	return "%d:%02d.%02d" % [minutes, rest / 100, rest % 100]


static func ordinal(n: int) -> String:
	match n:
		1: return "1st"
		2: return "2nd"
		3: return "3rd"
		_: return "%dth" % n


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center = _label(64, Control.PRESET_CENTER)
	_lap = _label(28, Control.PRESET_TOP_LEFT)
	_time = _label(28, Control.PRESET_TOP_RIGHT)
	_place = _label(36, Control.PRESET_BOTTOM_LEFT)
	_hint = _label(22, Control.PRESET_CENTER_BOTTOM)
	_weapon = _label(32, Control.PRESET_BOTTOM_RIGHT)
	_shield = _label(32, Control.PRESET_CENTER_TOP)
	if DisplayServer.is_touchscreen_available():
		_touch_layout()


func bind(race: RaceController, player: int) -> void:
	_race = race
	_player = player
	lap_text = "LAP 1/%d" % race.laps
	race.countdown_tick.connect(func(n: int) -> void: _set_center(str(n)))
	race.race_started.connect(func() -> void:
		_set_center("GO!")
		_banner_left = 1.0)
	race.lap_completed.connect(func(p: int, _t: float) -> void:
		if p == _player:
			lap_text = "LAP %d/%d" % [mini(race.lap_of(p), race.laps), race.laps])
	race.player_finished.connect(func(p: int, place: int, _total: float) -> void:
		if p == _player:
			_finished = true
			place_text = ordinal(place)
			_set_center("FINISH! %s" % ordinal(place))
			_banner_left = 0.0)
	race.race_over.connect(func() -> void:
		hint_text = "Space / Enter: another race    Esc: back to the menu")
	_refresh()


func bind_weapon(car: RcCar) -> void:
	car.weapon_changed.connect(func(w: Weapon) -> void:
		weapon_text = w.display_name if w != null else ""
		_refresh())
	weapon_text = car.held_weapon.display_name if car.held_weapon != null else ""
	car.shield_changed.connect(func(on: bool) -> void:
		shield_text = "SHIELD" if on else ""
		_refresh())
	shield_text = "SHIELD" if car.is_shielded() else ""


func _process(delta: float) -> void:
	if _race != null:
		time_text = format_time(_race.race_time())
		if not _finished and not _race.players.is_empty():
			place_text = "%d/%d" % [_race.place_of(_player), _race.players.size()]
	if _banner_left > 0.0:
		_banner_left -= delta
		if _banner_left <= 0.0:
			_set_center("")
	_refresh()


func label_rects() -> Array[Rect2]:
	return [_center.get_global_rect(), _lap.get_global_rect(), _time.get_global_rect(), _place.get_global_rect(), _hint.get_global_rect(), _weapon.get_global_rect(), _shield.get_global_rect()]


func _set_center(text: String) -> void:
	center_text = text


func _refresh() -> void:
	_center.text = center_text
	_lap.text = lap_text
	_time.text = time_text
	_place.text = place_text
	_hint.text = hint_text
	_weapon.text = weapon_text
	_shield.text = shield_text


func _label(size_px: int, preset: Control.LayoutPreset) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", Color(1, 1, 1))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 16)
	# The label is placed while its text is still empty, so say which way it grows once text arrives.
	match preset:
		Control.PRESET_TOP_RIGHT:
			l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		Control.PRESET_BOTTOM_LEFT:
			l.grow_vertical = Control.GROW_DIRECTION_BEGIN
		Control.PRESET_BOTTOM_RIGHT:
			l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			l.grow_vertical = Control.GROW_DIRECTION_BEGIN
		Control.PRESET_CENTER:
			l.grow_horizontal = Control.GROW_DIRECTION_BOTH
			l.grow_vertical = Control.GROW_DIRECTION_BOTH
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Control.PRESET_CENTER_BOTTOM:
			l.grow_horizontal = Control.GROW_DIRECTION_BOTH
			l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return l


## On a phone the thumbs cover the bottom corners: place and weapon move under the lap/time row, the key hint goes.
func _touch_layout() -> void:
	_hint.visible = false
	for l in [_place, _weapon]:
		var label: Label = l
		var right := label == _weapon
		label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT if right else Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 16)
		label.offset_top += 44.0
		label.offset_bottom += 44.0
		label.grow_horizontal = Control.GROW_DIRECTION_BEGIN if right else Control.GROW_DIRECTION_END
		label.grow_vertical = Control.GROW_DIRECTION_END
