class_name BallSkins
extends RefCounted
## Equirectangular textures for the rolling balls, painted once in code:
## "basketball" (orange with black seams) and "bowling" (dark blue marble with three finger holes).

const W := 256
const H := 128
const KINDS: Array[String] = ["basketball", "bowling"]

static var _cache := {}


static func texture(kind: String) -> ImageTexture:
	if not _cache.has(kind):
		var img: Image
		match kind:
			"basketball":
				img = _basketball()
			"bowling":
				img = _bowling()
			_:
				return null
		_cache[kind] = ImageTexture.create_from_image(img)
	return _cache[kind]


static func _basketball() -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var u := float(x) / W
			var v := float(y) / H
			var pebble := 0.04 * sin(x * 2.9) * sin(y * 3.7)
			var c := Color(0.93 + pebble, 0.42 + pebble, 0.1, 1.0)
			var seam := 0.0
			seam = maxf(seam, 1.0 - absf(v - 0.5) * H / 2.2)                      # equator
			seam = maxf(seam, 1.0 - minf(absf(u - 0.25), absf(u - 0.75)) * W / 2.2 / maxf(sin(v * PI), 0.25))   # two meridians
			var curve := 0.5 + 0.27 * sin(u * TAU * 2.0)                          # the two curved side seams
			seam = maxf(seam, 1.0 - absf(v - curve) * H / 2.2)
			if seam > 0.0:
				c = c.lerp(Color(0.06, 0.04, 0.03), clampf(seam * 1.5, 0.0, 1.0))
			img.set_pixel(x, y, c)
	return img


static func _bowling() -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var holes := [Vector2(0.25, 0.34), Vector2(0.28, 0.40), Vector2(0.22, 0.40)]    # (u, v) of the finger holes
	for y in H:
		for x in W:
			var u := float(x) / W
			var v := float(y) / H
			var swirl := 0.5 + 0.5 * sin(u * 25.0 + sin(v * 9.0) * 3.0 + v * 7.0)
			var c := Color(0.05, 0.1 + 0.08 * swirl, 0.38 + 0.25 * swirl, 1.0)
			if (u > 0.54 and u < 0.58) and (v > 0.62 and v < 0.66):                # a bright glint
				c = c.lerp(Color.WHITE, 0.6)
			for h in holes:
				var dx: float = (u - h.x) * W / maxf(sin(h.y * PI), 0.3)                  # holes stretch towards the poles
				var dy: float = (v - h.y) * H
				if dx * dx + dy * dy < 30.0:
					c = Color(0.01, 0.01, 0.02)
			img.set_pixel(x, y, c)
	return img
