class_name BrickDebris
extends RigidBody3D
## A brick shot off a car: a small solid box that lies on the track as an obstacle. At most MAX_DEBRIS
## exist at once (the oldest disappears first) so a long race cannot bury the track.

const MAX_DEBRIS := 120
const GROUP := "brick_debris"
const SELF_HIT_GRACE := 0.7      # seconds a brick ignores the car it came from
const GROW := 1.5                # loose bricks are drawn this much bigger than on the car, so they read as obstacles
const MIN_HEIGHT := 0.5          # collision box at least this tall: a car (sphere, radius 0.4) must hit it, not roll over it


## Turns `brick` (a MeshInstance3D of a car model, scaled by `scale_factor`) into loose debris in
## `world`, thrown away from `origin`. The brick leaves the car model.
static func shoot_off(brick: MeshInstance3D, world: Node, origin: Vector3, scale_factor: float, source: PhysicsBody3D = null) -> BrickDebris:
	var gt := brick.global_transform
	var aabb := brick.mesh.get_aabb()
	var centre := aabb.get_center()
	var d := BrickDebris.new()
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var s := scale_factor * GROW
	var box := BoxShape3D.new()
	box.size = aabb.size * s
	box.size.y = maxf(box.size.y, MIN_HEIGHT)
	shape.shape = box
	shape.position.y = (box.size.y - aabb.size.y * s) * 0.5     # the box's floor is the brick's floor
	d.add_child(shape)
	brick.get_parent().remove_child(brick)
	brick.transform = Transform3D(Basis.from_scale(Vector3.ONE * s), -centre * s)
	d.add_child(brick)
	world.add_child(d)
	d.global_transform = Transform3D(gt.basis.orthonormalized(), gt * centre)
	var away := d.global_position - origin
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	d.linear_velocity = away * randf_range(3.0, 6.0) + Vector3.UP * randf_range(4.0, 7.0)
	d.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
	if source != null:     # bricks start inside the car: let them clear it before they can touch it again
		d.add_collision_exception_with(source)
		world.get_tree().create_timer(SELF_HIT_GRACE).timeout.connect(func() -> void:
			if is_instance_valid(d) and is_instance_valid(source):
				d.remove_collision_exception_with(source))
	var all := world.get_tree().get_nodes_in_group(GROUP)
	while all.size() > MAX_DEBRIS:
		(all.pop_front() as Node).queue_free()
	return d


func _init() -> void:
	mass = 2.0
	linear_damp = 0.3
	angular_damp = 1.0
	var mat := PhysicsMaterial.new()
	mat.friction = 0.7
	mat.bounce = 0.3
	physics_material_override = mat
	add_to_group(GROUP)
