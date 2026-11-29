class_name BombWeapon
extends Weapon
## Lays a Bomb on the track behind the holder.


func _init() -> void:
	id = "bomb"
	display_name = "BOMB"


func use(car: RcCar) -> void:
	var parent := car.get_parent()
	if parent == null:
		return
	var bomb := Bomb.new()
	parent.add_child(bomb)
	bomb.global_position = car.global_position - car.forward() * Bomb.DROP_OFFSET
	bomb.lay(car)
