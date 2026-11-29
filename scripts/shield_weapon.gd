class_name ShieldWeapon
extends Weapon
## Raises a shield around the car for a few seconds (see RcCar.activate_shield).

const DURATION := 5.0


func _init() -> void:
	id = "shield"
	display_name = "SHIELD"


func use(car: RcCar) -> void:
	car.activate_shield(DURATION)
