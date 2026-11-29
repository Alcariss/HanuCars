class_name CarCatalog
extends RefCounted
## The modelled Duplo cars and the loader that validates and scales them.

const IDS: Array[String] = ["car2", "car3", "car4", "car6", "car7", "car8", "car9"]
const WHEEL_NAMES: Array[String] = ["wheel_FL", "wheel_FR", "wheel_RL", "wheel_RR"]

## Relative weight class per model (light / medium / heavy); car4 is the heaviest mesh.
const MASS_BY_ID := {"car2": 0.8, "car3": 0.8, "car4": 1.5, "car6": 1.0, "car7": 1.0, "car8": 1.2, "car9": 1.0}

static var last_error := ""


static func mass_of(id: String) -> float:
	return MASS_BY_ID.get(id, 1.0)


static func model_path(id: String) -> String:
	return "res://assets/cars/%s.glb" % id


static func validate(model: Node) -> bool:
	for w in WHEEL_NAMES:
		for part in ["_tyre", "_hub"]:
			var node_name: String = w + part
			if model.find_child(node_name, true, false) == null:
				last_error = "car model is missing node '%s'" % node_name
				return false
	last_error = ""
	return true


static func instantiate(id: String) -> Node3D:
	var path := model_path(id)
	if not ResourceLoader.exists(path):
		last_error = "no model file for car '%s' (%s)" % [id, path]
		push_error(last_error)
		return null
	var scene: PackedScene = load(path)
	var model := scene.instantiate() as Node3D
	if not validate(model):
		push_error("%s: %s" % [id, last_error])
		model.free()
		return null
	model.scale = Vector3.ONE * GameConfig.GAME_SCALE
	return model
