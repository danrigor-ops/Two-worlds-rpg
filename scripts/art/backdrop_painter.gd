class_name BackdropPainter
extends RefCounted
## Paints stand-in 480x270 battle backdrops, one per region, until a finished
## picture exists at assets/backdrops/<region>.png. Scenery stays above
## y = 120; the ground below it is where everyone stands.

const W := 480
const H := 270
const HORIZON := 120

## First two letters of a map id -> region.
const REGIONS := {
	"KA": "forest", "SM": "village", "BS": "station", "TR": "station", "VT": "veil_train", "RV": "river", "BK": "veil_town",
	"GT": "rubber_grove", "SB": "flowers", "PM": "carnival", "EH": "mountains", "LM": "lantern_moon",
	"AR": "archive", "FC": "crossing", "EP": "station",
}

## sky top, sky bottom, far shapes, near shapes, ground, ground detail, light
const LOOKS := {
	"forest": ["#1b1440", "#7a4a86", "#2a2a5a", "#16323a", "#4f8a45", "#3c7038", "#ffd98a"],
	"village": ["#5aa6d8", "#f4dba8", "#6fa08a", "#4a7a4a", "#c49d62", "#a9814c", "#fff2c0"],
	"station": ["#2a3a78", "#f0a878", "#6a5a80", "#4a3a50", "#a08c78", "#867462", "#ffe08a"],
	"veil_train": ["#1a1438", "#4a3a78", "#6a4530", "#4a2c22", "#7a4a34", "#643a28", "#c8a8ff"],
	"river": ["#142850", "#4a88a8", "#24506a", "#163a40", "#6a7a58", "#566648", "#8fe0ff"],
	"veil_town": ["#241a4a", "#a878b8", "#54407a", "#3a2c5a", "#8a7a98", "#766686", "#ffd0f0"],
	"rubber_grove": ["#0c1430", "#2c4a68", "#1c3044", "#122230", "#3c5a40", "#2e4834", "#bfe0ff"],
	"flowers": ["#6a5ac0", "#ffb8c8", "#7a78b8", "#4a8a68", "#6aa858", "#568e48", "#fff0b0"],
	"carnival": ["#1a0f3c", "#8a3a78", "#4a2a68", "#2e1a48", "#a87858", "#906248", "#ffcf5a"],
	"mountains": ["#5a78a8", "#dfe6ee", "#8a9cb8", "#5a7a78", "#7a9068", "#667a56", "#ffffff"],
	"lantern_moon": ["#0c1034", "#5a4a90", "#2c2a5c", "#1a1a40", "#6a6a86", "#585874", "#ffd070"],
	"archive": ["#1a1834", "#5a5080", "#4a3e5e", "#33294a", "#8a80a0", "#766c8c", "#d8d0ff"],
	"crossing": ["#080a26", "#4a3a8a", "#3a3a78", "#242450", "#7a70a8", "#665c94", "#ffe0a0"],
}


static func region_for(map_id: String) -> String:
	return REGIONS.get(map_id.left(2), "forest")


static func paint(region: String) -> Image:
	var c: Array = LOOKS.get(region, LOOKS["forest"]).map(func(h: String) -> Color: return Color(h))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(region)
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in range(0, HORIZON + 8, 8):
		img.fill_rect(Rect2i(0, y, W, 8), (c[0] as Color).lerp(c[1], floorf(y / 8.0) / (HORIZON / 8.0)))
		for x in range(0, W, 4):   # a dithered edge between the bands
			img.fill_rect(Rect2i(x, y - 2, 2, 2), (c[0] as Color).lerp(c[1], floorf(y / 8.0) / (HORIZON / 8.0)))
	match region:
		"forest", "river", "rubber_grove":
			_stars(img, rng, c[6], 24)
			_forest(img, rng, c, region)
		"flowers", "mountains":
			_hills(img, rng, c, region == "mountains")
		"veil_train", "archive":
			_interior(img, rng, c, region == "archive")
		"crossing":
			_stars(img, rng, c[6], 90)
			_bridge(img, c)
		_:
			if region != "village":
				_stars(img, rng, c[6], 40)
			if region == "lantern_moon":
				_disc(img, 240, 52, 36, Color("#ffe9b0"))
				_disc(img, 230, 46, 7, Color("#f0d090"))
				_disc(img, 254, 62, 5, Color("#f0d090"))
			_town(img, rng, c, region)
	_ground(img, rng, c, region)
	return img


static func _disc(img: Image, cx: int, cy: int, r: int, c: Color) -> void:
	for dy in range(-r, r + 1):
		var half := int(sqrt(float(r * r - dy * dy)))
		img.fill_rect(Rect2i(cx - half, cy + dy, half * 2 + 1, 1), c)


static func _stars(img: Image, rng: RandomNumberGenerator, c: Color, count: int) -> void:
	for i in count:
		var s := 2 if rng.randf() < 0.2 else 1
		img.fill_rect(Rect2i(rng.randi_range(0, W), rng.randi_range(0, 80), s, s), c.darkened(rng.randf() * 0.4))


static func _forest(img: Image, rng: RandomNumberGenerator, c: Array, region: String) -> void:
	for layer in 2:
		var col: Color = c[2 + layer]
		var step := 34 if layer == 0 else 58
		if region == "rubber_grove":
			step = 30 if layer == 0 else 48   # planted in rows
		for x in range(-10, W + 20, step):
			var jitter := 0 if region == "rubber_grove" else rng.randi_range(-10, 10)
			var w := (5 if layer == 0 else 10) if region == "rubber_grove" else (8 if layer == 0 else 16)
			var trunk := col.darkened(0.25)
			img.fill_rect(Rect2i(x + jitter, 20, w, HORIZON), trunk)
			img.fill_rect(Rect2i(x + jitter, 20, maxi(1, w / 5), HORIZON), trunk.lightened(0.12))
			if region == "rubber_grove" and layer == 1:
				img.fill_rect(Rect2i(x + jitter - 1, 82, w + 1, 2), Color("#d8d8c8"))   # the tapped cut
				img.fill_rect(Rect2i(x + jitter + 2, 88, 5, 4), Color("#c8b090"))       # and its cup
			if region == "river" and layer == 1:
				for k in 4:   # mangrove prop roots
					img.fill_rect(Rect2i(x + jitter - 6 + k * 8, 96 + (k % 2) * 6, 3, 30), trunk)
			for k in 5:
				var r := rng.randi_range(14, 24) + layer * 6
				_disc(img, x + jitter + rng.randi_range(-18, 26), rng.randi_range(-4, 20) + layer * 4, r, col.lightened(0.04 * (k % 3)))
	for x in range(0, W, 14):
		_disc(img, x + rng.randi_range(-4, 4), HORIZON + 2, rng.randi_range(7, 13), (c[3] as Color).lightened(0.05))
	for i in 12:
		var p := Vector2i(rng.randi_range(8, W - 8), rng.randi_range(40, 110))
		img.fill_rect(Rect2i(p.x, p.y, 2, 2), c[6])


static func _hills(img: Image, rng: RandomNumberGenerator, c: Array, peaks: bool) -> void:
	for layer in 2:
		var col: Color = c[2 + layer]
		var phase := rng.randf() * TAU
		for x in W:
			var h := 0.0
			if peaks and layer == 0:
				h = 86.0 - absf(fposmod(x + 60.0, 150.0) - 75.0) * 0.95 + sin(x * 0.21) * 2.0
			else:
				h = 34.0 - layer * 12.0 + sin(x * 0.018 + phase) * 16.0 + sin(x * 0.05) * 5.0
			var top := HORIZON - int(maxf(h, 4.0))
			img.fill_rect(Rect2i(x, top, 1, HORIZON - top + 6), col)
			if peaks and layer == 0 and h > 62.0:
				img.fill_rect(Rect2i(x, top, 1, int((h - 62.0) * 0.8) + (x % 3)), Color("#f4f8ff"))
	if not peaks:
		for i in 260:
			var p := Vector2i(rng.randi_range(0, W), rng.randi_range(98, HORIZON + 4))
			img.fill_rect(Rect2i(p.x, p.y, 2, 2), [Color("#ff9ac0"), Color("#fff0b0"), Color("#e8a0ff"), Color("#ffffff")][i % 4])


static func _town(img: Image, rng: RandomNumberGenerator, c: Array, region: String) -> void:
	for layer in 2:
		var col: Color = c[2 + layer]
		var x := -12
		while x < W:
			var w := rng.randi_range(38, 64)
			var top := (52 if layer == 0 else 72) + rng.randi_range(-8, 10)
			if region == "carnival" and layer == 1:
				for k in w:   # striped tents
					var peak := top - 14 + int(absf(k - w / 2.0) * 0.9)
					img.fill_rect(Rect2i(x + k, peak, 1, HORIZON + 4 - peak), Color("#c84a5a") if (k / 7) % 2 == 0 else Color("#f0dcc0"))
				x += w + 14
				continue
			img.fill_rect(Rect2i(x, top, w, HORIZON + 4 - top), col)
			img.fill_rect(Rect2i(x - 3, top - 5, w + 6, 6), col.darkened(0.25))   # eaves
			for wx in range(x + 7, x + w - 9, 14):
				var lit := rng.randf() < 0.65
				img.fill_rect(Rect2i(wx, top + 10, 7, 10), c[6] if lit else col.darkened(0.35))
				img.fill_rect(Rect2i(wx + 3, top + 10, 1, 10), col.darkened(0.2))
			if layer == 1:
				for wx in range(x + 4, x + w - 12, 18):   # five-foot-way arches
					img.fill_rect(Rect2i(wx, HORIZON - 20, 12, 24), col.darkened(0.4))
					_disc(img, wx + 6, HORIZON - 20, 6, col.darkened(0.4))
			x += w + (2 if layer == 1 else 6)
	if region in ["carnival", "lantern_moon"]:
		for x2 in range(6, W, 20):
			var y := 34 + int(sin(x2 * 0.04) * 10.0)
			img.fill_rect(Rect2i(x2 - 10, y - 5, 20, 1), (c[3] as Color).darkened(0.3))
			_disc(img, x2, y, 3, [c[6], Color("#ff8a5c"), Color("#8fe0d0")][(x2 / 20) % 3])


static func _interior(img: Image, rng: RandomNumberGenerator, c: Array, shelves: bool) -> void:
	img.fill_rect(Rect2i(0, 0, W, HORIZON + 6), c[3])
	if shelves:
		for x in range(4, W, 80):
			img.fill_rect(Rect2i(x, 0, 72, HORIZON), (c[3] as Color).darkened(0.35))
			for y in range(2, HORIZON - 6, 24):
				var bx := x + 4
				while bx < x + 64:
					var bw := rng.randi_range(3, 7)
					var bh := rng.randi_range(13, 19)
					img.fill_rect(Rect2i(bx, y + 20 - bh, bw, bh), [Color("#8a5a6a"), Color("#5a6a98"), Color("#a89a78"), Color("#6a5a8a")][rng.randi() % 4])
					bx += bw + 1
				img.fill_rect(Rect2i(x, y + 20, 72, 3), c[2])
		return
	img.fill_rect(Rect2i(0, 10, W, 4), (c[2] as Color).lightened(0.15))
	for x in range(14, W, 92):
		img.fill_rect(Rect2i(x - 4, 22, 76, 62), (c[2] as Color).lightened(0.1))
		img.fill_rect(Rect2i(x, 26, 68, 54), c[0])
		for k in 7:
			img.fill_rect(Rect2i(x + rng.randi_range(2, 60), 28 + rng.randi_range(0, 48), rng.randi_range(4, 14), 1), c[6])
		img.fill_rect(Rect2i(x + 33, 26, 2, 54), c[2])
		img.fill_rect(Rect2i(x - 2, 94, 72, 26), Color("#7a3038"))   # seat backs
		img.fill_rect(Rect2i(x - 2, 94, 72, 3), Color("#a04850"))


static func _bridge(img: Image, c: Array) -> void:
	for x in W:
		var sag := int(pow((x - 240.0) / 240.0, 2.0) * 34.0)
		img.fill_rect(Rect2i(x, 92 - sag, 1, 3), c[2])
		img.fill_rect(Rect2i(x, 108 - sag / 3, 1, 20), c[3])
		if x % 24 == 0:
			img.fill_rect(Rect2i(x, 92 - sag, 2, 30), c[2])
			_disc(img, x, 100 - sag, 4, c[6])
			_disc(img, x, 100 - sag, 2, Color.WHITE)


static func _ground(img: Image, rng: RandomNumberGenerator, c: Array, region: String) -> void:
	var g: Color = c[4]
	var d: Color = c[5]
	for y in range(HORIZON, H, 6):
		img.fill_rect(Rect2i(0, y, W, 6), g.darkened(0.22 * (1.0 - clampf((y - HORIZON) / 40.0, 0.0, 1.0))))
	if region in ["veil_train", "archive", "carnival", "station", "veil_town", "lantern_moon", "crossing"]:
		# Boards or paving, spaced wider toward the viewer.
		var y := float(HORIZON)
		var gap := 5.0
		while y < H:
			img.fill_rect(Rect2i(0, int(y), W, 1), d)
			for i in 9:
				img.fill_rect(Rect2i(rng.randi_range(0, W), int(y), 1, int(gap)), d)
			gap *= 1.28
			y += gap
	else:
		for i in 240:
			var p := Vector2i(rng.randi_range(0, W), rng.randi_range(HORIZON + 4, H - 4))
			var s := 1 + (p.y - HORIZON) / 60
			img.fill_rect(Rect2i(p.x, p.y, 3 * s, 1), d)
			img.fill_rect(Rect2i(p.x + s, p.y - s, 1, s), g.lightened(0.12))
	if region == "river":
		for y in range(HORIZON + 2, HORIZON + 16, 2):
			img.fill_rect(Rect2i(0, y, W, 2), Color("#2c6a88").lerp(Color("#1c4a68"), (y - HORIZON) / 16.0))
		for i in 40:
			img.fill_rect(Rect2i(rng.randi_range(0, W), HORIZON + 3 + rng.randi_range(0, 11), rng.randi_range(4, 16), 1), c[6])
