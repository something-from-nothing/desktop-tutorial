class_name Tex
extends RefCounted
## Textures painted in code: faces (eyes, brows, nose shading, lips,
## stubble and beards), shirt fabric with stripes or hoops, hair strands,
## grass and concrete. Nothing is copied from real kits or players.

static var _cache := {}


static func _smooth(edge0: float, edge1: float, x: float) -> float:
	var t: float = clamp((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## Soft ellipse coverage at (u,v): 1 inside, fading to 0 at the edge.
static func _ell(u: float, v: float, cu: float, cv: float, ru: float, rv: float, soft: float = 0.25) -> float:
	var d: float = sqrt(pow((u - cu) / ru, 2.0) + pow((v - cv) / rv, 2.0))
	return 1.0 - _smooth(1.0 - soft, 1.0, d)


static func noise_img(size: int, seed_value: int, freq: float, base: Color, var_amt: float) -> Image:
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.frequency = freq
	n.fractal_octaves = 3
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var k: float = n.get_noise_2d(x, y) * var_amt
			img.set_pixel(x, y, Color(base.r + k, base.g + k, base.b + k))
	return img


static func grass_material(shade: Color) -> StandardMaterial3D:
	var key := "grass" + shade.to_html()
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	var n := FastNoiseLite.new()
	n.seed = 11
	n.frequency = 0.09
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for y in 128:
		for x in 128:
			var k: float = n.get_noise_2d(x, y) * 0.06 + rng.randf_range(-0.035, 0.035)
			img.set_pixel(x, y, Color(shade.r + k * 0.6, shade.g + k, shade.b + k * 0.5))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_scale = Vector3(6, 6, 1)
	m.roughness = 0.95
	var nt := NoiseTexture2D.new()
	nt.width = 128
	nt.height = 128
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 4.0
	var nn := FastNoiseLite.new()
	nn.frequency = 0.2
	nt.noise = nn
	m.normal_enabled = true
	m.normal_texture = nt
	m.normal_scale = 0.6
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = m
	return m


static func concrete_material() -> StandardMaterial3D:
	if _cache.has("concrete"):
		return _cache.concrete
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(noise_img(64, 3, 0.15, Color("#3c4652"), 0.06))
	m.uv1_scale = Vector3(30, 2, 1)
	m.roughness = 1.0
	_cache.concrete = m
	return m


## Shirt fabric: a fine knit plus the team pattern.
## pattern: "pinstripe", "hoops", "plain".
static func kit_material(main: Color, second: Color, pattern: String) -> StandardMaterial3D:
	var key := "kit%s%s%s" % [main.to_html(), second.to_html(), pattern]
	if _cache.has(key):
		return _cache[key]
	var w := 128
	var img := Image.create(w, w, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for y in w:
		for x in w:
			var c := main
			if pattern == "pinstripe" and x % 16 < 2:
				c = main.lerp(second, 0.55)
			elif pattern == "stripes" and (x / 21) % 2 == 1:
				c = second
			elif pattern == "checks" and ((x / 16) + (y / 16)) % 2 == 1:
				c = second
			elif pattern == "hoops" and (y / 16) % 2 == 1:
				c = main.darkened(0.35).lerp(second, 0.25)
			# knit texture: tiny alternating rows plus grain
			var k: float = (0.03 if (x + y) % 2 == 0 else -0.03) + rng.randf_range(-0.02, 0.02)
			img.set_pixel(x, y, Color(c.r + k, c.g + k, c.b + k))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_scale = Vector3(2, 2, 1)
	m.roughness = 0.75
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_cache[key] = m
	return m


static func hair_material(hair: Color) -> StandardMaterial3D:
	var key := "hair" + hair.to_html()
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for x in 64:
		var strand: float = rng.randf_range(-0.08, 0.08)
		for y in 64:
			var k: float = strand + rng.randf_range(-0.03, 0.03) + sin(y * 0.4 + x) * 0.02
			img.set_pixel(x, y, Color(hair.r + k, hair.g + k, hair.b + k))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_scale = Vector3(3, 3, 1)
	m.roughness = 0.6
	_cache[key] = m
	return m


## A face painted round a sphere. SphereMesh UVs: u goes round the head,
## +X (the way the player faces) is u = 0.25; v = 0 is the top of the head.
## beard: 0 none, 1 stubble, 2 full beard, 3 moustache and goatee.
static func face_material(skin: Color, hair: Color, eye: Color, beard: int, seed_value: int) -> StandardMaterial3D:
	var W := 384
	var H := 192
	var img := Image.create(W, H, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.frequency = 0.08
	img.fill(skin.darkened(0.02))
	var x0 := int(0.14 * W)
	var x1 := int(0.36 * W)
	var y0 := int(0.36 * H)
	var y1 := int(0.82 * H)
	var lip := skin.darkened(0.25).lerp(Color("#b5544e"), 0.45)
	var brow := hair.darkened(0.15)
	var stub := skin.darkened(0.35).lerp(hair, 0.35)
	var brow_lift := rng.randf_range(-0.006, 0.006)
	var mouth_w := rng.randf_range(0.032, 0.042)
	var dark_eye := Color("#2a1a12")
	var white_col := Color("#f3efe9")
	for y in range(y0, y1):
		var v := float(y) / H
		for x in range(x0, x1):
			var u := float(x) / W
			var du := u - 0.25
			var adu: float = abs(du)
			var c := skin
			c = c.darkened(0.02 + n.get_noise_2d(x, y) * 0.03 * (1.0 - _smooth(0.08, 0.11, adu)))
			if v > 0.55 and v < 0.66 and adu > 0.03 and adu < 0.09:
				c = c.lerp(Color("#d9776c"), _ell(adu, v, 0.058, 0.6, 0.03, 0.045, 0.9) * 0.18)
			if v > 0.58:
				var jaw: float = _smooth(0.6, 0.68, v) * (1.0 - _smooth(0.085, 0.11, adu))
				var around_mouth: float = _ell(u, v, 0.25, 0.68, 0.05, 0.05, 0.6) if adu < 0.05 else 0.0
				if beard == 1:
					if rng.randf() < 0.55:
						c = c.lerp(stub, max(jaw, around_mouth * 0.8) * 0.45)
				elif beard == 2:
					c = c.lerp(hair.darkened(rng.randf_range(0.0, 0.25)), max(jaw, around_mouth) * 0.92)
				elif beard == 3 and adu < 0.035:
					var tache: float = _ell(u, v, 0.25, 0.645, 0.032, 0.011, 0.5)
					var goatee: float = _ell(u, v, 0.25, 0.745, 0.018, 0.035, 0.5)
					c = c.lerp(hair.darkened(0.1), max(tache, goatee) * 0.9)
			if v > 0.38 and v < 0.5 and adu > 0.008 and adu < 0.08:
				var side := 1.0 if du > 0.0 else -1.0
				var eu: float = 0.25 + side * 0.043
				c = c.darkened(_ell(u, v, eu, 0.455, 0.032, 0.03, 0.9) * 0.1)
				if abs(u - eu) < 0.022 and v > 0.444 and v < 0.486:
					var white := _ell(u, v, eu, 0.465, 0.021, 0.019, 0.35)
					var ec := white_col
					ec = ec.lerp(eye, _ell(u, v, eu - side * 0.002, 0.468, 0.0095, 0.016, 0.3))
					ec = ec.lerp(Color("#0c0c0c"), _ell(u, v, eu - side * 0.002, 0.468, 0.0045, 0.0075, 0.3))
					ec = ec.lerp(Color.WHITE, _ell(u, v, eu - 0.003, 0.459, 0.0025, 0.004, 0.4) * 0.9)
					c = c.lerp(ec, white)
				if abs(u - eu) < 0.025 and v > 0.44 and v < 0.47:
					var lid := _ell(u, v, eu, 0.452, 0.023, 0.006, 0.6) * (1.0 - _ell(u, v, eu, 0.465, 0.021, 0.017, 0.2))
					c = c.lerp(dark_eye, lid * 0.85)
				if v < 0.43:
					var bv: float = 0.405 + brow_lift + pow((u - eu) / 0.03, 2.0) * 0.01
					c = c.lerp(brow, _ell(u, v, eu + side * 0.004, bv, 0.028, 0.008, 0.5) * 0.95)
			if v > 0.48 and v < 0.6 and adu < 0.02:
				c = c.darkened(_ell(u, v, 0.262, 0.54, 0.006, 0.05, 0.9) * 0.15)
				c = c.lerp(skin.darkened(0.55), _ell(adu, v, 0.009, 0.585, 0.005, 0.005, 0.6) * 0.8)
			if v > 0.635 and v < 0.685 and adu < 0.05:
				c = c.lerp(lip.darkened(0.12), _ell(u, v, 0.25, 0.652, mouth_w, 0.008, 0.5))
				c = c.lerp(lip.lightened(0.05), _ell(u, v, 0.25, 0.668, mouth_w * 0.85, 0.01, 0.5))
				c = c.lerp(Color("#3a1712"), _ell(u, v, 0.25, 0.659, mouth_w * 1.02, 0.0028, 0.4) * 0.85)
			img.set_pixel(x, y, c)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 0.7
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m


static func skin_material(skin: Color) -> StandardMaterial3D:
	var key := "skin" + skin.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(noise_img(32, 4, 0.3, skin, 0.03))
	m.roughness = 0.7
	_cache[key] = m
	return m
