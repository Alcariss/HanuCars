class_name Explosion
extends Node3D
## A short fireball at a blast point: a bright sphere that swells and fades, then removes itself.

const DURATION := 0.5
const LIFETIME := 0.75           # the sound is a bit longer than the flash
const END_RADIUS := 2.2

var _age := 0.0
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _boom: AudioStreamPlayer3D


func _init() -> void:
	_mesh = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 16
	sm.rings = 8
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(1.0, 0.6, 0.1, 0.9)
	sm.material = _mat
	_mesh.mesh = sm
	_mesh.scale = Vector3.ONE * 0.2
	add_child(_mesh)
	_boom = AudioStreamPlayer3D.new()
	_boom.name = "Boom"
	_boom.stream = ChipSound.stream("explosion")
	_boom.volume_db = 0.0
	_boom.unit_size = 12.0
	_boom.max_distance = 90.0
	add_child(_boom)


## Spawns an explosion as a child of `parent` at world position `at`.
static func spawn(parent: Node, at: Vector3) -> void:
	if parent == null:
		return
	var e := Explosion.new()
	parent.add_child(e)
	e.global_position = at


func _ready() -> void:
	_boom.play()


func _process(delta: float) -> void:
	_age += delta
	var k := clampf(_age / DURATION, 0.0, 1.0)
	_mesh.scale = Vector3.ONE * lerpf(0.2, END_RADIUS, 1.0 - (1.0 - k) * (1.0 - k))
	_mat.albedo_color = Color(1.0, lerpf(0.7, 0.15, k), 0.05, 0.9 * (1.0 - k))
	_mesh.visible = k < 1.0
	if _age >= LIFETIME:
		queue_free()
