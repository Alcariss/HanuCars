class_name ChaseCamera
extends Camera3D
## Follows an RcCar from behind and slightly above with a little smoothing.

const DISTANCE := 7.0
const HEIGHT := 3.2
const SMOOTH := 6.0

var target: RcCar


func follow(car: RcCar) -> void:
	target = car
	if is_inside_tree():
		_snap()


func _snap() -> void:
	global_position = _desired()
	look_at(target.global_position + Vector3.UP, Vector3.UP)


func _desired() -> Vector3:
	return target.global_position - target.forward() * DISTANCE + Vector3.UP * HEIGHT


func _process(delta: float) -> void:
	if target == null or not target.is_inside_tree():
		return
	global_position = global_position.lerp(_desired(), clampf(delta * SMOOTH, 0.0, 1.0))
	look_at(target.global_position + Vector3.UP, Vector3.UP)
