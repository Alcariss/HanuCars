class_name WeaponIcons
extends RefCounted
## Simple flat icons for the weapons, drawn once into small textures (no asset files needed):
## lightning bolt = turbo, shield, rocket, ball bomb.

const SIZE := 64

static var _cache := {}


static func texture(id: String) -> ImageTexture:
	if not _cache.has(id):
		var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		_disc(img, Vector2(32, 32), 31.0, Color(0.05, 0.07, 0.12, 0.85))
		_disc(img, Vector2(32, 32), 27.0, Color(0.96, 0.96, 0.98, 0.95))
		match id:
			"turbo":
				_poly(img, [Vector2(37, 7), Vector2(17, 36), Vector2(30, 36), Vector2(25, 58), Vector2(47, 26), Vector2(34, 26)], Color(1.0, 0.75, 0.0))
			"shield":
				_poly(img, [Vector2(32, 8), Vector2(51, 15), Vector2(49, 35), Vector2(32, 56), Vector2(15, 35), Vector2(13, 15)], Color(0.1, 0.45, 0.85))
				_poly(img, [Vector2(32, 15), Vector2(44, 20), Vector2(43, 34), Vector2(32, 47), Vector2(21, 34), Vector2(20, 20)], Color(0.55, 0.8, 1.0))
			"rocket":
				_poly(img, [Vector2(32, 6), Vector2(40, 20), Vector2(40, 42), Vector2(24, 42), Vector2(24, 20)], Color(0.85, 0.1, 0.1))
				_poly(img, [Vector2(32, 6), Vector2(37, 15), Vector2(27, 15)], Color(0.97, 0.97, 0.97))
				_poly(img, [Vector2(24, 34), Vector2(13, 49), Vector2(24, 44)], Color(0.6, 0.05, 0.05))
				_poly(img, [Vector2(40, 34), Vector2(51, 49), Vector2(40, 44)], Color(0.6, 0.05, 0.05))
				_poly(img, [Vector2(27, 44), Vector2(32, 58), Vector2(37, 44)], Color(1.0, 0.55, 0.0))
			"bomb":
				_disc(img, Vector2(30, 38), 17.0, Color(0.08, 0.08, 0.1))
				_poly(img, [Vector2(38, 24), Vector2(42, 28), Vector2(50, 17), Vector2(46, 13)], Color(0.5, 0.35, 0.15))
				_disc(img, Vector2(50, 12), 5.0, Color(1.0, 0.6, 0.0))
				_disc(img, Vector2(50, 12), 2.5, Color(1.0, 0.95, 0.5))
			_:
				return null
		_cache[id] = ImageTexture.create_from_image(img)
	return _cache[id]


static func _disc(img: Image, c: Vector2, r: float, col: Color) -> void:
	for y in SIZE:
		for x in SIZE:
			if Vector2(x + 0.5, y + 0.5).distance_to(c) <= r:
				img.set_pixel(x, y, col)


static func _poly(img: Image, pts: Array, col: Color) -> void:
	var poly := PackedVector2Array(pts)
	for y in SIZE:
		for x in SIZE:
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), poly):
				img.set_pixel(x, y, col)
