class_name Bomb
extends Node3D
## A mine lying on the track. The first car other than its owner that gets within HIT_RADIUS is
## thrown by the blast and the bomb disappears. The owner is immune, so it never sets off its own bomb.

const HIT_RADIUS := 1.5      # horizontal distance that counts as driving into it
const DROP_OFFSET := 2.5     # metres behind the owner where it is laid

var _owner_car: RcCar
var _model: Node3D
var _age := 0.0


func _init() -> void:
	_model = ToyModels.bomb()
	add_child(_model)


func lay(owner_car: RcCar) -> void:
	_owner_car = owner_car


func _process(delta: float) -> void:
	_age += delta
	var spark := _model.get_node("Spark") as Node3D
	spark.scale = Vector3.ONE * (1.0 + 0.4 * sin(_age * 35.0))


func _physics_process(_delta: float) -> void:
	if _owner_car == null or get_parent() == null:
		return
	for c in get_parent().get_children():
		if not (c is RcCar) or c == _owner_car:
			continue
		var offset: Vector3 = c.global_position - global_position
		offset.y = 0.0
		if offset.length() < HIT_RADIUS:
			(c as RcCar).knock_back(global_position)
			Explosion.spawn(get_parent(), global_position)
			queue_free()
			return
