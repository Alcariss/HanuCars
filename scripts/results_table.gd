class_name ResultsTable
extends Control
## The table shown after the race: place, name, total time and best lap for every car.

var _title: Label
var _rows: Label
var _hint: Label
var _lines: Array[String] = []


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.7)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(box)
	_title = _label(box, 48, "RESULTS")
	_rows = _label(box, 30, "")
	_hint = _label(box, 22, "Space / Enter: another race    Esc: menu")


## `names` is indexed by car.
func show_results(results: Array[Dictionary], names: Array[String]) -> void:
	_lines.clear()
	for r in results:
		var total: float = r["total"]
		var best: float = r["best_lap"]
		_lines.append("%d.  %s    %s    best lap %s%s" % [
			r["place"], names[r["car"]],
			Hud.format_time(total) if total >= 0.0 else "--:--.--",
			Hud.format_time(best) if best >= 0.0 else "--:--.--",
			"  *" if r["fastest"] else ""])
	_rows.text = "\n".join(_lines)


func row_texts() -> Array[String]:
	return _lines


func _label(parent: Control, size_px: int, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l
