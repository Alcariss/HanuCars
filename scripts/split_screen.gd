class_name SplitScreen
extends Control
## Two side-by-side viewports of the same 3D world, one chase camera each.

var _containers: Array[SubViewportContainer] = []
var _cameras: Array[ChaseCamera] = []


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_apply_layout)


## One player gets the whole window. Two players: the left half takes the extra pixel of an odd
## width. Never returns an empty left rectangle.
static func layout(window_size: Vector2i, players := 2) -> Array[Rect2]:
	var w := maxi(window_size.x, 1)
	var h := maxi(window_size.y, 1)
	if players == 1:
		return [Rect2(0, 0, w, h)]
	var left := maxi(ceili(w / 2.0), 1)
	return [Rect2(0, 0, left, h), Rect2(left, 0, w - left, h)]


func add_player(index: int, car: RcCar) -> void:
	var container := SubViewportContainer.new()
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.handle_input_locally = false
	vp.audio_listener_enable_3d = true      # every player hears the world from their own camera
	vp.size = Vector2i(640, 720)
	container.add_child(vp)
	var cam := ChaseCamera.new()
	cam.current = true
	cam.far = 800.0
	cam.fov = 70.0
	vp.add_child(cam)
	add_child(container)
	cam.follow(car)
	while _containers.size() <= index:
		_containers.append(null)
		_cameras.append(null)
	_containers[index] = container
	_cameras[index] = cam
	_apply_layout()


func viewport_count() -> int:
	return _containers.filter(func(c): return c != null).size()


func viewport_of(index: int) -> SubViewport:
	return _containers[index].get_child(0) as SubViewport


func camera(index: int) -> ChaseCamera:
	return _cameras[index]


func _apply_layout() -> void:
	var rects := layout(Vector2i(size), viewport_count())
	for i in _containers.size():
		var c := _containers[i]
		if c == null:
			continue
		var r := rects[mini(i, 1)]
		c.position = r.position
		c.size = r.size
