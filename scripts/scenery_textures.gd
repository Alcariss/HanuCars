class_name SceneryTextures
extends RefCounted
## Textures for the playroom scenery, painted once in code (no image assets).

const GLYPHS := {
	"A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
	"B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
	"C": ["01111", "10000", "10000", "10000", "10000", "10000", "01111"],
	"D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
	"E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
	"H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
	"L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
	"O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
	"V": ["10001", "10001", "10001", "10001", "01010", "01010", "00100"],
}

static var _cache := {}


static func wood() -> ImageTexture:
	if not _cache.has("wood"):
		var s := 256
		var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
		for y in s:
			var plank := y / 32
			var tint := 0.88 + 0.06 * float((plank * 7) % 5)
			for x in s:
				var shift := (plank % 2) * 90
				var grain := 0.04 * sin((x + shift) * 0.09 + plank * 2.0) + 0.03 * sin(y * 0.7 + x * 0.015)
				var c := Color(0.66, 0.47, 0.30) * (tint + grain)
				if y % 32 < 2 or (x + shift) % 128 < 2:
					c = Color(0.30, 0.20, 0.12)
				c.a = 1.0
				img.set_pixel(x, y, c)
		_cache["wood"] = ImageTexture.create_from_image(img)
	return _cache["wood"]


static func rug() -> ImageTexture:
	if not _cache.has("rug"):
		var s := 128
		var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
		var bands := [Color(0.80, 0.25, 0.25), Color(0.96, 0.88, 0.60), Color(0.25, 0.50, 0.75), Color(0.96, 0.88, 0.60)]
		for y in s:
			for x in s:
				var d := maxf(absf(x - s * 0.5), absf(y - s * 0.5)) / (s * 0.5)    # 0 centre .. 1 edge
				var c: Color = bands[mini(int(d * 4.0), 3)]
				if d < 0.5 and (int(x / 8) + int(y / 8)) % 2 == 0:
					c = c.lightened(0.18)
				img.set_pixel(x, y, c)
		_cache["rug"] = ImageTexture.create_from_image(img)
	return _cache["rug"]


static func wallpaper() -> ImageTexture:
	if not _cache.has("wallpaper"):
		var s := 128
		var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
		for y in s:
			for x in s:
				var c := Color(0.97, 0.90, 0.62) if (x / 16) % 2 == 0 else Color(0.62, 0.82, 0.93)
				var dx := (x % 32) - 16
				var dy := (y % 32) - 16
				if dx * dx + dy * dy < 12:
					c = Color(1, 1, 1)
				img.set_pixel(x, y, c)
		_cache["wallpaper"] = ImageTexture.create_from_image(img)
	return _cache["wallpaper"]


static func finish() -> ImageTexture:
	if not _cache.has("finish"):
		var img := Image.create(16, 4, false, Image.FORMAT_RGBA8)
		for y in 4:
			for x in 16:
				img.set_pixel(x, y, Color.WHITE if (x + y) % 2 == 0 else Color(0.08, 0.08, 0.1))
		_cache["finish"] = ImageTexture.create_from_image(img)
	return _cache["finish"]


## A toy alphabet block face: `letter` in white on a `color` square with a lighter border.
static func letter_cube(letter: String, color: Color) -> ImageTexture:
	var key := "cube_%s_%s" % [letter, color.to_html()]
	if not _cache.has(key):
		var s := 64
		var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
		img.fill(color)
		for i in s:
			for w in 3:
				for p in [Vector2i(i, w), Vector2i(i, s - 1 - w), Vector2i(w, i), Vector2i(s - 1 - w, i)]:
					img.set_pixelv(p, color.lightened(0.35))
		var glyph: Array = GLYPHS.get(letter, GLYPHS["A"])
		for gy in 7:
			for gx in 5:
				if (glyph[gy] as String)[gx] == "1":
					img.fill_rect(Rect2i(12 + gx * 8, 6 + gy * 7, 8, 7), Color.WHITE)
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]
