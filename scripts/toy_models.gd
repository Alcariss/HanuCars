class_name ToyModels
extends RefCounted
## Procedural visuals for the weapons (primitive meshes only, cheap on the Intel UHD 620).
## Rocket: local -Z is its heading, nose at -Z, flame at +Z. Bomb: ball at the origin, fuse on top.


static func _mat(color: Color, emissive := false, rough := 0.4, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if emissive:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


static func _part(parent: Node3D, node_name: String, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _cyl(top: float, bottom: float, height: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = 14
	c.rings = 1
	return c


static func _sparks(node_name: String, color: Color, dir: Vector3, amount: int, life: float, speed: float, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = node_name
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.direction = dir
	p.spread = 14.0
	p.initial_velocity_min = speed * 0.6
	p.initial_velocity_max = speed
	p.gravity = Vector3.ZERO
	var s := SphereMesh.new()
	s.radius = size
	s.height = size * 2.0
	s.radial_segments = 6
	s.rings = 3
	s.material = _mat(color, true)
	p.mesh = s
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	return p


## Red rocket with a white nose cone, four fins, a flickering flame cone and a smoke/fire trail.
static func rocket() -> Node3D:
	var root := Node3D.new()
	var red := _mat(Color(0.85, 0.1, 0.08), false, 0.35)
	var white := _mat(Color(0.95, 0.95, 0.92), false, 0.35)
	_part(root, "Body", _cyl(0.14, 0.14, 0.6), red, Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
	_part(root, "Nose", _cyl(0.0, 0.14, 0.3), white, Vector3(0, 0, -0.45), Vector3(-PI * 0.5, 0, 0))
	for k in 4:
		var fin := BoxMesh.new()
		fin.size = Vector3(0.025, 0.2, 0.22)
		var a := k * PI * 0.5
		_part(root, "Fin%d" % k, fin, white, Vector3(sin(a), cos(a), 0) * 0.17 + Vector3(0, 0, 0.22), Vector3(0, 0, -a))
	_part(root, "Flame", _cyl(0.0, 0.11, 0.5), _mat(Color(1.0, 0.65, 0.1), true), Vector3(0, 0, 0.55), Vector3(PI * 0.5, 0, 0))
	_part(root, "FlameCore", _cyl(0.0, 0.06, 0.3), _mat(Color(1.0, 0.95, 0.6), true), Vector3(0, 0, 0.45), Vector3(PI * 0.5, 0, 0))
	var trail := _sparks("Trail", Color(1.0, 0.5, 0.1), Vector3(0, 0, 1), 28, 0.5, 2.5, 0.09)
	trail.position = Vector3(0, 0, 0.75)
	root.add_child(trail)
	return root


## Black ball bomb with a cap, a bent fuse and a glowing, sparking tip.
static func bomb() -> Node3D:
	var root := Node3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.4
	ball.height = 0.8
	ball.radial_segments = 20
	ball.rings = 10
	_part(root, "Ball", ball, _mat(Color(0.08, 0.08, 0.09), false, 0.25, 0.4), Vector3.ZERO)
	_part(root, "Cap", _cyl(0.09, 0.11, 0.1), _mat(Color(0.3, 0.3, 0.32), false, 0.4, 0.6), Vector3(0, 0.42, 0))
	var rope := _mat(Color(0.55, 0.4, 0.2), false, 0.9)
	_part(root, "Fuse", _cyl(0.02, 0.025, 0.22), rope, Vector3(0.02, 0.57, 0), Vector3(0, 0, -0.15))
	_part(root, "FuseTip", _cyl(0.02, 0.02, 0.16), rope, Vector3(0.09, 0.72, 0), Vector3(0, 0, -0.9))
	var spark := SphereMesh.new()
	spark.radius = 0.06
	spark.height = 0.12
	spark.radial_segments = 8
	spark.rings = 4
	_part(root, "Spark", spark, _mat(Color(1.0, 0.85, 0.3), true), Vector3(0.16, 0.77, 0))
	var burst := _sparks("Sparks", Color(1.0, 0.7, 0.2), Vector3(0, 1, 0), 14, 0.4, 1.4, 0.025)
	burst.position = Vector3(0.16, 0.77, 0)
	burst.spread = 60.0
	root.add_child(burst)
	return root


## Fire left behind a boosting car: particles stay where they were emitted, so a moving car draws a line.
static func fire_trail() -> CPUParticles3D:
	var p := _sparks("BoostFire", Color(1.0, 0.6, 0.1), Vector3(0, 0.3, 0), 90, 1.0, 0.4, 0.2)
	p.spread = 25.0
	p.emitting = false
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 0.5, 1.0))
	g.set_color(1, Color(0.9, 0.1, 0.0, 0.0))
	g.add_point(0.35, Color(1.0, 0.5, 0.05, 0.9))
	p.color_ramp = g
	(p.mesh as SphereMesh).material = _mat(Color(1, 1, 1), true)
	((p.mesh as SphereMesh).material as StandardMaterial3D).vertex_color_use_as_albedo = true
	((p.mesh as SphereMesh).material as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return p
