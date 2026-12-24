extends Node
## Finds art. Finished PNGs are picked up by file name from assets/ (see
## assets/README.md); anything missing gets a generated placeholder instead, so
## art can arrive one file at a time with no code or manifest changes.

const MANIFEST_PATH := "res://content/asset_manifest.json"
const TILES_PATH := "res://content/tiles.json"
const TILE := 16
const STATUSES := ["PLACEHOLDER", "CONCEPT", "CANDIDATE", "APPROVED", "INTEGRATED", "TESTED"]

# UI palette, from the UI kit.
const UI_INK := Color("#101220")
const UI_TEXT := Color("#fafaf5")
const UI_GOLD := Color("#ffe582")
const UI_SOFT := Color("#b9c6e6")
const UI_OFF := Color("#848c9e")

const FONT_PATH := "res://assets/fonts/two_worlds_jersey.ttf"
const FONT_SIZE := 19   # the font's own pixel grid; use whole multiples only

## Stretch margins (left, top, right, bottom) of the frames in assets/ui/.
const FRAMES := {
	"panel_menu": [18, 26, 18, 14], "panel_dialogue": [18, 26, 18, 14], "panel_card": [14, 26, 14, 12],
	"frame_portrait": [12, 12, 12, 12], "frame_minimap": [14, 14, 14, 14],
	"name_tag": [14, 7, 14, 7], "message_bar": [14, 7, 14, 7], "location_tag": [14, 7, 14, 7],
	"map_plaque": [10, 5, 10, 5], "button": [8, 4, 8, 4], "button_selected": [8, 4, 8, 4],
	"button_disabled": [8, 4, 8, 4], "bar_frame": [5, 3, 5, 3], "boss_frame": [5, 3, 5, 3],
}

## Where finished art is looked for. Tests point this somewhere else.
var art_root := "res://assets/"
var font: Font
var manifest: Dictionary = {}
var tiles: Dictionary = {}
var ui_theme: Theme
var _textures := {}
var _tileset: TileSet
var _frames := {}
var _found := {}   # art path -> Texture2D or null


func _ready() -> void:
	manifest = JsonUtil.load_dict(MANIFEST_PATH)
	tiles = JsonUtil.load_dict(TILES_PATH).get("tiles", {})
	font = load(FONT_PATH)
	ui_theme = _build_theme()
	get_tree().root.theme = ui_theme
	# Controls under a CanvasLayer don't inherit the window theme, so also
	# make the engine fallbacks match.
	ThemeDB.fallback_font = font
	ThemeDB.fallback_font_size = FONT_SIZE
	var base := ThemeDB.get_default_theme()
	base.default_font = font
	base.default_font_size = FONT_SIZE
	base.set_constant("line_spacing", "Label", -3)


func entry(asset_id: String) -> Dictionary:
	return manifest.get("assets", {}).get(asset_id, {})


func character_entry(member_id: String) -> Dictionary:
	return entry(manifest.get("characters", {}).get(member_id, ""))


func is_placeholder(asset_id: String) -> bool:
	return entry(asset_id).get("status", "PLACEHOLDER") == "PLACEHOLDER"


## Problems with the manifest itself (missing fields, unknown status, broken paths).
func validate() -> Array[String]:
	var e: Array[String] = []
	var assets: Dictionary = manifest.get("assets", {})
	if assets.is_empty():
		e.append("asset manifest has no assets")
	for id: String in assets:
		var a: Dictionary = assets[id]
		if a.get("status") not in STATUSES:
			e.append("asset %s has unknown status %s" % [id, str(a.get("status"))])
		var path: String = a.get("path", "")
		if path != "" and not ResourceLoader.exists(path):
			e.append("asset %s points at missing file %s" % [id, path])
		if a.get("kind") == "character_sheet":
			for key: String in ["frame_width", "frame_height", "frame_order", "origin_y"]:
				if not a.has(key):
					e.append("asset %s is missing %s" % [id, key])
	for member: String in manifest.get("characters", {}):
		if not assets.has(manifest["characters"][member]):
			e.append("character %s uses unknown asset %s" % [member, manifest["characters"][member]])
	return e


# --- Finished art by file name -------------------------------------------------

## The picture at assets/<folder>/<id>.png, or null if it isn't there yet.
func find_art(folder: String, id: String) -> Texture2D:
	var path := "%s%s/%s.png" % [art_root, folder, id]
	if not _found.has(path):
		var tex: Texture2D = null
		if ResourceLoader.exists(path):
			tex = load(path)
		elif FileAccess.file_exists(path):   # dropped in, but not imported by the editor yet
			var img := Image.load_from_file(path)
			if img:
				tex = ImageTexture.create_from_image(img)
		_found[path] = tex
	return _found[path]


## Forgets everything already looked up (tests, or after adding art).
func refresh_art() -> void:
	_found.clear()
	_textures.clear()
	_frames.clear()
	_tileset = null


## A UI picture: assets/ui/<name>.png, else a small painted stand-in.
func ui(name: String) -> Texture2D:
	var tex := find_art("ui", name)
	if tex:
		return tex
	var key := "ui:" + name
	if not _textures.has(key):
		_textures[key] = ImageTexture.create_from_image(UiPainter.paint(name)) if UiPainter.has(name) else null
	return _textures[key]


## A stretchable UI frame, ready for draw_style_box or a Panel.
func frame(name: String) -> StyleBox:
	if not _frames.has(name):
		var box := StyleBoxTexture.new()
		box.texture = ui(name)
		var m: Array = FRAMES[name]
		for side in 4:
			box.set_texture_margin(side, m[side])
		_frames[name] = box
	return _frames[name]


## Character ids share art when the manifest gives them the same sheet
## (elias_ep is Elias), so files are named after the sheet, not the id.
func art_id(char_id: String) -> String:
	return str(manifest.get("characters", {}).get(char_id, char_id)).trim_suffix("_overworld")


## 64x64 head for cards and dialogue. The stand-in is the map sprite, enlarged.
func portrait(char_id: String) -> Texture2D:
	var tex := find_art("portraits", art_id(char_id))
	if tex:
		return tex
	var key := "portrait:" + art_id(char_id)
	if not _textures.has(key):
		var a := character_entry(char_id)
		if a.is_empty():
			return null
		var head := texture(manifest["characters"][char_id]).get_image().get_region(Rect2i(0, 0, 32, 32))
		head.convert(Image.FORMAT_RGBA8)
		head.resize(64, 64, Image.INTERPOLATE_NEAREST)
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		img.fill(Color("#24506a"))
		img.blend_rect(head, Rect2i(0, 0, 64, 64), Vector2i.ZERO)
		_textures[key] = ImageTexture.create_from_image(img)
	return _textures[key]


## Large transparent waist-up picture for dialogue, or null.
func bust(char_id: String) -> Texture2D:
	return find_art("busts", art_id(char_id))


## Battle sprite: {"texture", "region", "scale", "flip"}. Heroes stand on the
## right facing left; enemies on the left facing right. Battle art is drawn
## that way round, so it is only flipped when someone fights on the other side
## (Galen's trial). Without battle art the map sprite is enlarged.
func battle_sprite(char_id: String, side: String, boss: bool) -> Dictionary:
	var tex := find_art("battle", art_id(char_id))
	if tex:
		var drawn_as := "hero" if GameState.data.get("members", {}).has(char_id) else "enemy"
		return {"texture": tex, "region": Rect2(Vector2.ZERO, tex.get_size()), "scale": 1, "flip": drawn_as != side}
	var a := character_entry(char_id)
	var order: Array = a.get("frame_order", ["down", "left", "right", "up"])
	var fw := int(a.get("frame_width", 32))
	var fh := int(a.get("frame_height", 40))
	var facing := "left" if side == "hero" else "right"
	return {"texture": texture(manifest["characters"][char_id]), "region": Rect2(order.find(facing) * fw, 0, fw, fh),
		"scale": 3 if boss else 2, "flip": false}


## One large picture of a vehicle or boat on the map, or null.
func prop(char_id: String) -> Texture2D:
	return find_art("props", art_id(char_id))


## A finished painting of a whole map, or null. It has to match the map's size
## exactly, or walls and doors wouldn't line up with the picture.
func map_painting(map_id: String, pixels: Vector2i) -> Texture2D:
	var tex := find_art("maps", map_id)
	if tex and Vector2i(tex.get_size()) != pixels:
		push_warning("maps/%s.png should be %d x %d; using tiles" % [map_id, pixels.x, pixels.y])
		return null
	return tex


## Battle backdrop for the region a map belongs to.
func backdrop(map_id: String) -> Texture2D:
	var region := BackdropPainter.region_for(map_id)
	var tex := find_art("backdrops", region)
	if tex:
		return tex
	var key := "backdrop:" + region
	if not _textures.has(key):
		_textures[key] = ImageTexture.create_from_image(BackdropPainter.paint(region))
	return _textures[key]


## 16x16 picture for an item.
func item_icon(item_id: String) -> Texture2D:
	var tex := find_art("icons", item_id)
	return tex if tex else ui("icon_item")


func texture(asset_id: String) -> Texture2D:
	if _textures.has(asset_id):
		return _textures[asset_id]
	var a := entry(asset_id)
	var tex: Texture2D
	var path: String = a.get("path", "")
	var found := find_art("characters", asset_id.trim_suffix("_overworld")) if a.get("kind") == "character_sheet" else null
	if found and not _sheet_fits(found, a):
		push_warning("%s.png should be %d pixels wide; using the placeholder" % [asset_id.trim_suffix("_overworld"), int(a["frame_width"]) * a["frame_order"].size()])
		found = null
	if found:
		tex = found
	elif path != "" and ResourceLoader.exists(path):
		tex = load(path)
	elif a.get("kind") == "character_sheet":
		tex = ImageTexture.create_from_image(_make_character_sheet(a))
	else:
		push_warning("No texture for asset %s" % asset_id)
		tex = ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	_textures[asset_id] = tex
	return tex


## A sheet has one frame per direction across; extra rows are walking steps.
static func _sheet_fits(tex: Texture2D, a: Dictionary) -> bool:
	return tex.get_width() == int(a["frame_width"]) * a["frame_order"].size() and tex.get_height() % int(a["frame_height"]) == 0


## A hero's moving steps: assets/characters/<id>_walk.png or <id>_run.png, one
## row per step, or null. tools/walk_frames.py draws them from the standing sheet.
func gait(char_id: String, name: String) -> Texture2D:
	var tex := find_art("characters", "%s_%s" % [art_id(char_id), name])
	return tex if tex and _sheet_fits(tex, character_entry(char_id)) else null


# --- Tileset -----------------------------------------------------------------

func tileset() -> TileSet:
	if _tileset:
		return _tileset
	var count := tiles.size()
	var tex: Texture2D
	var path: String = entry("tileset_prologue").get("path", "")
	if path != "" and ResourceLoader.exists(path):
		tex = load(path)
	else:
		var img := Image.create(TILE * count, TILE, false, Image.FORMAT_RGBA8)
		for name: String in tiles:
			var ox := int(tiles[name]["index"]) * TILE
			_paint_tile(img, ox, tiles[name])
			var art := find_art("tiles", name)
			if art and art.get_size() == Vector2(TILE, TILE):
				var piece := art.get_image()
				piece.convert(Image.FORMAT_RGBA8)
				img.blend_rect(piece, Rect2i(0, 0, TILE, TILE), Vector2i(ox, 0))
		tex = ImageTexture.create_from_image(img)

	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Vector2i(TILE, TILE)
	ts.add_source(src, 0)
	var h := TILE / 2.0
	var square := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	for name: String in tiles:
		var coords := Vector2i(int(tiles[name]["index"]), 0)
		src.create_tile(coords)
		if tiles[name].get("solid", false):
			var td := src.get_tile_data(coords, 0)
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, square)
	_tileset = ts
	return ts


func tile_index(name: String) -> int:
	return int(tiles.get(name, {}).get("index", -1))


# --- Placeholder painting ----------------------------------------------------

static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, h), c)


func _paint_tile(img: Image, ox: int, def: Dictionary) -> void:
	var base := Color(def["color"])
	var acc := Color(def["accent"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(def["pattern"]) + ox
	_rect(img, ox, 0, TILE, TILE, base)
	match def["pattern"]:
		"speckle":
			for i in 7:
				img.set_pixel(ox + rng.randi_range(0, 15), rng.randi_range(0, 15), acc)
		"flowers":
			for p: Vector2i in [Vector2i(3, 4), Vector2i(11, 3), Vector2i(7, 10), Vector2i(13, 12)]:
				_rect(img, ox + p.x, p.y, 2, 2, acc)
				img.set_pixel(ox + p.x, p.y + 2, base.darkened(0.25))
		"tree":
			_rect(img, ox, 0, TILE, TILE, Color("#4b8a3d"))
			_rect(img, ox + 2, 1, 12, 11, acc)
			_rect(img, ox + 3, 2, 10, 9, base)
			_rect(img, ox + 5, 3, 3, 2, base.lightened(0.25))
			_rect(img, ox + 7, 12, 2, 4, Color("#5a3e2b"))
		"water":
			for y in [3, 8, 13]:
				_rect(img, ox + (y % 5), y, 5, 1, acc)
		"planks":
			for y in [0, 5, 10, 15]:
				_rect(img, ox, y, TILE, 1, acc)
			img.set_pixel(ox + 6, 2, acc)
			img.set_pixel(ox + 11, 7, acc)
			img.set_pixel(ox + 3, 12, acc)
		"thatch":
			for y in [0, 4, 8, 12]:
				_rect(img, ox, y + 3, TILE, 1, acc)
				for x in range((y / 2) % 4, TILE, 4):
					_rect(img, ox + x, y, 1, 3, base.lightened(0.18) if x % 8 < 4 else acc.lightened(0.15))
		"cottage":
			for x in [0, 5, 10, 15]:
				_rect(img, ox + x, 0, 1, TILE, acc)
			_rect(img, ox, 0, TILE, 2, acc.darkened(0.3))
			_rect(img, ox + 4, 5, 8, 7, acc.darkened(0.3))
			_rect(img, ox + 5, 6, 6, 5, Color("#f7d774"))
			_rect(img, ox + 7, 6, 1, 5, acc)
		"cobble":
			for y in [3, 7, 11, 15]:
				_rect(img, ox, y, TILE, 1, acc)
			for joint: Vector2i in [Vector2i(3, 0), Vector2i(10, 0), Vector2i(7, 4), Vector2i(14, 4), Vector2i(1, 8), Vector2i(9, 8), Vector2i(5, 12), Vector2i(12, 12)]:
				_rect(img, ox + joint.x, joint.y, 1, 3, acc)
				_rect(img, ox + joint.x + 1, joint.y, 1, 1, base.lightened(0.25))
		"bark":
			for x in [1, 5, 8, 12]:
				_rect(img, ox + x, 0, 1, TILE, acc)
			_rect(img, ox + 3, 2, 1, 8, base.lightened(0.2))
			_rect(img, ox + 10, 6, 1, 9, base.lightened(0.2))
			_rect(img, ox + 6, 11, 2, 3, acc)
		"canopy":
			for leaf: Vector2i in [Vector2i(0, 1), Vector2i(8, 0), Vector2i(4, 6), Vector2i(12, 7), Vector2i(1, 11), Vector2i(9, 12)]:
				_rect(img, ox + leaf.x, leaf.y + 3, 4, 1, acc)
				_rect(img, ox + leaf.x, leaf.y, 4, 3, base.lightened(0.12))
				_rect(img, ox + leaf.x, leaf.y, 2, 1, base.lightened(0.35))
		"great_root":
			_rect(img, ox, 0, TILE, TILE, Color("#5d9e4b"))
			_rect(img, ox + 1, 0, 14, 9, base)
			_rect(img, ox, 5, 5, 8, base)
			_rect(img, ox + 11, 5, 5, 8, base)
			_rect(img, ox + 6, 9, 4, 4, acc)
			for x in [2, 8, 13]:
				_rect(img, ox + x, 0, 1, 9, acc)
		"awning":
			for x in [2, 10]:
				_rect(img, ox + x, 0, 4, 14, acc)
			_rect(img, ox, 0, TILE, 1, base.lightened(0.3))
			_rect(img, ox, 14, TILE, 2, base.darkened(0.45))
		"brick":
			for y in [0, 4, 8, 12]:
				_rect(img, ox, y, TILE, 1, acc)
				var off := 0 if (y / 4) % 2 == 0 else 4
				for x in [off, off + 8]:
					_rect(img, ox + x, y, 1, 4, acc)
		"door":
			_rect(img, ox, 0, TILE, TILE, Color("#3e2a1c"))
			_rect(img, ox + 2, 1, 12, 15, base)
			_rect(img, ox + 3, 2, 10, 13, base.lightened(0.15))
			_rect(img, ox + 11, 8, 2, 2, acc)
		"sign":
			_rect(img, ox, 0, TILE, TILE, Color("#4b8a3d"))
			_rect(img, ox + 7, 8, 2, 8, Color("#5a3e2b"))
			_rect(img, ox + 2, 2, 12, 7, acc)
			_rect(img, ox + 4, 4, 8, 1, Color("#5a3e2b"))
			_rect(img, ox + 4, 6, 6, 1, Color("#5a3e2b"))
		"root":
			_rect(img, ox + 1, 1, 14, 14, base.darkened(0.3))
			_rect(img, ox + 3, 3, 10, 10, base)
			_rect(img, ox + 7, 7, 2, 2, acc)
		"bed":
			_rect(img, ox + 1, 1, 14, 14, Color("#5a3320"))
			_rect(img, ox + 2, 2, 12, 12, base)
			_rect(img, ox + 3, 2, 10, 4, acc)
		"exit":
			_rect(img, ox, 0, 2, TILE, acc)
			_rect(img, ox + 14, 0, 2, TILE, acc)
			for y in [3, 9]:
				_rect(img, ox + 6, y, 4, 1, base.darkened(0.3))
				_rect(img, ox + 7, y + 1, 2, 1, base.darkened(0.3))
		"stall":
			_rect(img, ox, 0, TILE, TILE, Color("#7a4528"))
			for x in range(0, TILE, 4):
				_rect(img, ox + x, 0, 2, 7, acc)
			_rect(img, ox, 7, TILE, 1, Color("#5a3320"))
			_rect(img, ox + 3, 10, 3, 3, Color("#f2d45c"))
			_rect(img, ox + 9, 10, 3, 3, Color("#6fbf4a"))
		"crate":
			_rect(img, ox, 0, TILE, TILE, Color("#4b8a3d"))
			_rect(img, ox + 2, 2, 12, 12, acc)
			_rect(img, ox + 3, 3, 10, 10, base)
			_rect(img, ox + 3, 7, 10, 1, acc)
		"roots":
			for y in [2, 7, 12]:
				_rect(img, ox + (y % 3), y, 13, 2, acc)
			_rect(img, ox + 5, 0, 2, TILE, acc)
			_rect(img, ox + 11, 4, 2, 9, base.lightened(0.15))
		"log":
			_rect(img, ox, 0, TILE, TILE, Color("#3f7fc4"))
			_rect(img, ox, 4, TILE, 8, base)
			_rect(img, ox, 4, TILE, 1, acc)
			_rect(img, ox, 11, TILE, 1, acc)
			_rect(img, ox + 4, 7, 3, 2, acc)
		"float_crate":
			_rect(img, ox, 0, TILE, TILE, Color("#3f7fc4"))
			_rect(img, ox, 13, TILE, 2, Color("#8fc3ef"))
			_rect(img, ox + 2, 2, 12, 12, acc)
			_rect(img, ox + 3, 3, 10, 10, base)
			_rect(img, ox + 3, 7, 10, 1, acc)
		"pillar":
			_rect(img, ox, 0, TILE, TILE, Color("#3f7fc4"))
			_rect(img, ox + 1, 0, 5, TILE, base)
			_rect(img, ox + 10, 0, 5, TILE, base)
			_rect(img, ox, 2, TILE, 3, acc)
			for p: Vector2i in [Vector2i(2, 9), Vector2i(12, 12), Vector2i(3, 13)]:
				_rect(img, ox + p.x, p.y, 2, 2, Color("#d8d0b8"))
		"post":
			_rect(img, ox, 0, TILE, TILE, Color("#4b8a3d"))
			_rect(img, ox + 5, 1, 6, 15, base)
			_rect(img, ox + 5, 4, 6, 1, acc)
			_rect(img, ox + 5, 9, 6, 1, acc)
			_rect(img, ox + 7, 6, 2, 2, Color("#8fc3ef"))
		"pit":
			_rect(img, ox, 0, TILE, 1, acc)
			_rect(img, ox, 15, TILE, 1, acc)
			for x in [2, 7, 12]:
				img.set_pixel(ox + x, 7, Color("#2c2140"))
		"stone":
			_rect(img, ox + 2, 3, 12, 10, acc)
			_rect(img, ox + 3, 4, 10, 8, acc.darkened(0.2))
		"bridge":
			for y in [1, 5, 9, 13]:
				_rect(img, ox + 1, y, 14, 3, acc)
			_rect(img, ox, 0, 1, TILE, acc.darkened(0.3))
			_rect(img, ox + 15, 0, 1, TILE, acc.darkened(0.3))
		"marker":
			_rect(img, ox + 3, 2, 10, 13, Color("#4a4a5e"))
			_rect(img, ox + 4, 3, 8, 11, Color("#5e5e74"))
			_rect(img, ox + 6, 5, 4, 6, acc)
		"post":
			_rect(img, ox + 5, 0, 6, 16, acc)
			_rect(img, ox + 4, 2, 8, 2, acc.darkened(0.3))
			_rect(img, ox + 4, 10, 8, 2, acc.darkened(0.3))
		"gate":
			_rect(img, ox, 0, TILE, TILE, base)
			for x in [1, 6, 11]:
				_rect(img, ox + x, 0, 3, TILE, Color("#6b4a8f"))
			_rect(img, ox, 7, TILE, 2, acc)
		"shophouse":
			_rect(img, ox, 0, TILE, 4, acc)
			_rect(img, ox, 4, TILE, 1, acc.darkened(0.3))
			_rect(img, ox + 3, 7, 4, 5, Color("#5a7a9e"))
			_rect(img, ox + 9, 7, 4, 5, Color("#5a7a9e"))
		"fence":
			_rect(img, ox, 0, TILE, TILE, Color("#5d9e4b"))
			for x in [1, 6, 11]:
				_rect(img, ox + x, 3, 3, 12, acc)
			_rect(img, ox, 6, TILE, 2, acc.darkened(0.15))
		"checker":
			for y in [0, 8]:
				for x in [0, 8]:
					if (x + y) % 16 == 0:
						_rect(img, ox + x, y, 8, 8, acc)
		"shelf":
			_rect(img, ox, 0, TILE, TILE, Color("#3e2a1c"))
			_rect(img, ox, 5, TILE, 2, base)
			_rect(img, ox, 13, TILE, 2, base)
			_rect(img, ox + 2, 1, 3, 4, acc)
			_rect(img, ox + 9, 2, 4, 3, Color("#c94f4f"))
			_rect(img, ox + 4, 9, 4, 4, Color("#6fbf4a"))
			_rect(img, ox + 11, 8, 3, 5, acc)
		"coins":
			for p2: Vector2i in [Vector2i(2, 3), Vector2i(8, 2), Vector2i(5, 8), Vector2i(11, 9), Vector2i(3, 12), Vector2i(10, 13)]:
				_rect(img, ox + p2.x, p2.y, 3, 2, acc)
				img.set_pixel(ox + p2.x + 1, p2.y, acc.lightened(0.4))
			_rect(img, ox + 6, 4, 4, 5, Color("#9fb0c8"))  # the tipped jar
		"bus":
			_rect(img, ox, 0, TILE, 3, Color("#f4ecd2"))
			_rect(img, ox, 3, TILE, 1, Color("#2b5f47"))
			_rect(img, ox + 2, 5, 12, 5, Color("#9fc0d8"))
			_rect(img, ox, 12, TILE, 2, acc)
		"box":
			_rect(img, ox, 0, TILE, TILE, Color("#7a5a3a"))
			_rect(img, ox + 1, 1, 14, 14, base)
			_rect(img, ox + 1, 1, 14, 1, base.lightened(0.2))
			_rect(img, ox + 1, 7, 14, 2, acc)
			_rect(img, ox + 7, 1, 2, 14, acc)
		"lever", "lever_on":
			_rect(img, ox, 0, TILE, TILE, Color("#8a7a68"))
			_rect(img, ox + 4, 11, 8, 4, base)
			var tilt := 3 if def["pattern"] == "lever_on" else -3
			for k in 9:
				_rect(img, ox + 7 + (tilt * k) / 8, 11 - k, 2, 1, Color("#3a3a3a"))
			_rect(img, ox + 6 + tilt, 1, 4, 3, acc)
		"rail":
			for x in [3, 11]:
				_rect(img, ox + x, 0, 2, TILE, acc)
			for y in [2, 7, 12]:
				_rect(img, ox, y, TILE, 2, Color("#5a3e2b"))
			for x in [3, 11]:
				_rect(img, ox + x, 0, 2, TILE, acc.lightened(0.3))
		"desk":
			_rect(img, ox, 0, TILE, TILE, Color("#c8c0a8"))
			_rect(img, ox, 3, TILE, 10, base)
			_rect(img, ox + 2, 4, 6, 4, acc)
			_rect(img, ox + 9, 5, 5, 3, acc.darkened(0.1))
			_rect(img, ox + 1, 13, 2, 3, base.darkened(0.3))
			_rect(img, ox + 13, 13, 2, 3, base.darkened(0.3))
		"nest":
			_rect(img, ox, 0, TILE, TILE, Color("#8a7a68"))
			for p3: Vector2i in [Vector2i(1, 2), Vector2i(6, 1), Vector2i(10, 4), Vector2i(3, 8), Vector2i(9, 10), Vector2i(2, 12)]:
				_rect(img, ox + p3.x, p3.y, 5, 3, base)
				_rect(img, ox + p3.x + 1, p3.y + 1, 3, 1, acc)
		"rug":
			_rect(img, ox, 0, TILE, 1, acc)
			_rect(img, ox, 15, TILE, 1, acc)
			_rect(img, ox + 6, 6, 4, 4, acc)


## A 4-frame (down, left, right, up) 32x40 stand-in for a character. It is
## deliberately simple; it only marks colours from the concept art.
func _make_character_sheet(a: Dictionary) -> Image:
	var fw := int(a["frame_width"])
	var fh := int(a["frame_height"])
	var order: Array = a["frame_order"]
	var p: Dictionary = a["placeholder"]
	var hair := Color(p["hair"])
	var skin := Color(p["skin"])
	var body := Color(p["body"])
	var acc := Color(p["accent"])
	var legs := Color(p["legs"])
	var lumi: bool = p["style"] == "lumi"
	var eye := Color("#1a1420")
	var img := Image.create(fw * order.size(), fh, false, Image.FORMAT_RGBA8)
	if p["style"] == "thornkeeper":
		for i in order.size():
			var o := i * fw
			_rect(img, o + 5, 10, 22, 28, body)
			_rect(img, o + 7, 6, 18, 6, hair)
			for tx: int in [4, 9, 15, 21, 26]:
				_rect(img, o + tx, 3 + (tx % 3), 2, 5, skin)   # thorns
			_rect(img, o + 3, 18, 3, 12, skin)
			_rect(img, o + 26, 18, 3, 12, skin)
			if order[i] != "up":
				var ex := 10 if order[i] != "right" else 14
				_rect(img, o + ex, 15, 3, 3, acc)
				if order[i] == "down":
					_rect(img, o + 19, 15, 3, 3, acc)
			_rect(img, o + 7, 36, 6, 2, legs)
			_rect(img, o + 19, 36, 6, 2, legs)
		_outline(img)
		return img
	if p["style"] == "leafling":
		_paint_leafling(img, order, fw, body, hair, acc, eye)
		_outline(img)
		return img
	if p["style"] == "kettle":
		for i in order.size():
			var o := i * fw
			_rect(img, o + 8, 22, 16, 14, body)            # pot
			_rect(img, o + 10, 19, 12, 4, skin)            # lid
			_rect(img, o + 14, 16, 4, 3, legs)             # knob
			_rect(img, o + 24, 24, 5, 3, body)             # spout
			_rect(img, o + 28, 21, 2, 4, body)
			_rect(img, o + 4, 23, 4, 8, legs)              # handle
			_rect(img, o + 10, 33, 12, 2, body.darkened(0.3))  # dent
			if order[i] != "up":
				_rect(img, o + 13, 26, 3, 3, acc)          # the one open eye
				_rect(img, o + 18, 27, 3, 1, eye)          # the closed one
		_outline(img)
		return img
	if p["style"] == "item":
		for i in order.size():
			var o := i * fw
			_rect(img, o + 9, 28, 14, 9, body)             # a postcard on the ground
			_rect(img, o + 18, 29, 4, 4, acc)              # stamp
			_rect(img, o + 10, 31, 6, 1, Color("#5a5a5a"))
			_rect(img, o + 10, 33, 7, 1, Color("#5a5a5a"))
		_outline(img)
		return img
	if p["style"] in ["moth", "monarch", "dust", "flicker", "clock", "postbox", "conductor", "bird", "fish", "snail", "pole", "bell"]:
		_paint_spirit(img, order, fw, p["style"], hair, skin, body, acc, legs, eye)
		_outline(img)
		return img
	var human: bool = p["style"] == "human"
	for i in order.size():
		var f: String = order[i]
		var o := i * fw
		if lumi:
			_rect(img, o + 9, 21, 14, 15, body)        # flowing dress
			_rect(img, o + 8, 33, 16, 3, body)
			_rect(img, o + 9, 28, 14, 2, acc)          # blue sash
			_rect(img, o + 11, 36, 10, 1, acc)         # echo glow under feet
		elif human:
			_rect(img, o + 11, 31, 4, 8, legs)
			_rect(img, o + 17, 31, 4, 8, legs)
			_rect(img, o + 8, 20, 16, 12, body)        # shirt or baju
			_rect(img, o + 8, 29, 16, 2, acc)          # sash or belt
			_rect(img, o + 6, 21, 2, 8, skin)          # arms
			_rect(img, o + 24, 21, 2, 8, skin)
		else:
			_rect(img, o + 11, 32, 4, 6, legs)
			_rect(img, o + 17, 32, 4, 6, legs)
			_rect(img, o + 9, 21, 14, 12, body)        # tunic
			_rect(img, o + 8, 20, 16, 3, acc)          # red scarf
			_rect(img, o + 20, 24, 4, 6, Color("#7a5a3a"))  # satchel
		_rect(img, o + 8, 7, 16, 14, skin)             # head
		match f:
			"up":
				_rect(img, o + 7, 4, 18, 17, hair)
			"left":
				_rect(img, o + 7, 4, 18, 6, hair)
				_rect(img, o + 17, 4, 8, 14, hair)
				_rect(img, o + 10, 13, 2, 3, eye)
			"right":
				_rect(img, o + 7, 4, 18, 6, hair)
				_rect(img, o + 7, 4, 8, 14, hair)
				_rect(img, o + 20, 13, 2, 3, eye)
			_:
				_rect(img, o + 7, 4, 18, 6, hair)
				_rect(img, o + 12, 13, 2, 3, eye)
				_rect(img, o + 18, 13, 2, 3, eye)
		if lumi and f != "up":
			_rect(img, o + 6, 8, 3, 18, hair)          # long hair
			_rect(img, o + 23, 8, 3, 18, hair)
			_rect(img, o + 20, 6, 2, 2, acc)           # flower clip
		elif p["style"] == "elder" and f != "up":
			_rect(img, o + 8, 1, 16, 5, hair)          # hair bun
			_rect(img, o + 12, 0, 8, 2, hair)
		elif p["style"] == "merchant" and f != "up":
			_rect(img, o + 6, 2, 20, 3, acc)           # wide hat
			_rect(img, o + 10, 0, 12, 3, acc)
		elif p["style"] == "reno":
			for sx: int in [8, 12, 17, 21]:            # spiky hair
				_rect(img, o + sx, 2, 2, 2, hair)
			_rect(img, o + 13, 1, 3, 2, Color("#6fbf4a"))  # leaf
	_outline(img)
	return img


## Chapter 1 object spirits and Veil creatures. Placeholders only.
static func _paint_spirit(img: Image, order: Array, fw: int, style: String, hair: Color, skin: Color, body: Color, acc: Color, legs: Color, eye: Color) -> void:
	for i in order.size():
		var o := i * fw
		var f: String = order[i]
		match style:
			"moth", "monarch":
				var big := style == "monarch"
				var w := 14 if big else 10
				_rect(img, o + 16 - w, 12, w, 14 if big else 10, hair)       # wings
				_rect(img, o + 16, 12, w, 14 if big else 10, hair)
				_rect(img, o + 16 - w + 2, 15, 4, 3, acc)
				_rect(img, o + 16 + w - 6, 15, 4, 3, acc)
				_rect(img, o + 14, 10, 4, 18 if big else 14, body)          # body
				_rect(img, o + 13, 7, 1, 4, body)                           # feelers
				_rect(img, o + 18, 7, 1, 4, body)
				if big:
					_rect(img, o + 11, 4, 10, 3, skin)                      # a paper crown
				if f != "up":
					_rect(img, o + 14, 11, 1, 1, acc)
					_rect(img, o + 17, 11, 1, 1, acc)
			"dust":
				_rect(img, o + 6, 18, 20, 18, body)
				_rect(img, o + 4, 22, 24, 12, body)
				for d: Vector2i in [Vector2i(8, 20), Vector2i(20, 24), Vector2i(12, 30), Vector2i(23, 31)]:
					_rect(img, o + d.x, d.y, 3, 2, hair)
				if f != "up":
					_rect(img, o + 11, 24, 3, 3, acc)
					_rect(img, o + 18, 24, 3, 3, acc)
			"flicker":
				_rect(img, o + 14, 18, 4, 20, legs)                         # post
				_rect(img, o + 10, 4, 12, 16, body)                         # lamp head
				_rect(img, o + 13, 6, 6, 5, acc)                            # red lamp
				_rect(img, o + 13, 13, 6, 5, skin)                          # green lamp
			"clock":
				_rect(img, o + 4, 6, 24, 24, body)
				_rect(img, o + 6, 8, 20, 20, skin)                          # face
				_rect(img, o + 15, 10, 2, 9, eye)                           # hands
				_rect(img, o + 16, 17, 7, 2, eye)
				_rect(img, o + 14, 30, 4, 8, legs)                          # bracket
				_rect(img, o + 15, 7, 2, 2, acc)
			"conductor":
				_rect(img, o + 10, 14, 12, 22, body)                        # long coat
				_rect(img, o + 11, 36, 4, 3, legs)
				_rect(img, o + 17, 36, 4, 3, legs)
				_rect(img, o + 7, 16, 3, 14, body)                          # thin arms
				_rect(img, o + 22, 16, 3, 14, body)
				_rect(img, o + 11, 2, 10, 11, skin.darkened(0.4))           # lantern face
				_rect(img, o + 13, 4, 6, 7, skin)
				_rect(img, o + 9, 0, 14, 3, hair)                           # cap, badge rubbed blank
				_rect(img, o + 14, 0, 4, 2, acc.darkened(0.5))
			"bird":
				_rect(img, o + 10, 18, 12, 10, body)                        # round body
				_rect(img, o + 12, 26, 8, 4, skin)                          # orange belly
				_rect(img, o + 11, 12, 10, 8, body)                         # head
				_rect(img, o + (21 if f != "left" else 5), 15, 6, 2, acc)   # long beak
				_rect(img, o + 13, 30, 2, 6, legs)
				_rect(img, o + 17, 30, 2, 6, legs)
				if f != "up":
					_rect(img, o + 15, 14, 2, 2, eye)
			"fish":
				_rect(img, o + 7, 24, 18, 10, body)                         # mudskipper body
				_rect(img, o + 10, 20, 8, 6, body)
				_rect(img, o + 11, 18, 3, 3, hair)                          # goggly eyes on top
				_rect(img, o + 16, 18, 3, 3, hair)
				_rect(img, o + 12, 19, 1, 1, eye)
				_rect(img, o + 17, 19, 1, 1, eye)
				_rect(img, o + 4, 30, 5, 4, acc)                            # fins
				_rect(img, o + 23, 30, 5, 4, acc)
				for d: Vector2i in [Vector2i(10, 27), Vector2i(18, 29)]:
					_rect(img, o + d.x, d.y, 2, 2, skin)
			"snail":
				_rect(img, o + 4, 32, 24, 5, skin)                          # foot
				_rect(img, o + 8, 18, 16, 15, body)                         # shell
				_rect(img, o + 12, 22, 8, 7, acc)
				_rect(img, o + 14, 24, 4, 3, body)
				_rect(img, o + 22, 24, 4, 9, skin)                          # head
				_rect(img, o + 22, 19, 1, 5, skin)
				_rect(img, o + 25, 19, 1, 5, skin)
				_rect(img, o + 22, 18, 2, 2, eye)
			"bell":
				_rect(img, o + 13, 4, 6, 4, body.darkened(0.3))          # crown
				_rect(img, o + 10, 8, 12, 8, body)
				_rect(img, o + 8, 16, 16, 12, body)
				_rect(img, o + 5, 28, 22, 4, body.lightened(0.1))       # lip
				_rect(img, o + 14, 32, 4, 4, acc)                       # clapper
				for d: Vector2i in [Vector2i(9, 18), Vector2i(19, 12), Vector2i(21, 22), Vector2i(7, 29)]:
					_rect(img, o + d.x, d.y, 3, 2, hair)               # barnacles
				if f != "up":
					_rect(img, o + 12, 18, 2, 3, eye)
					_rect(img, o + 18, 18, 2, 3, eye)
			"pole":
				_rect(img, o + 11, 4, 10, 36, body)                         # an old jetty post
				for y in [10, 20, 30]:
					_rect(img, o + 11, y, 10, 1, body.darkened(0.3))
				_rect(img, o + 10, 26, 12, 3, acc)                          # rope
				if f != "up":
					_rect(img, o + 13, 13, 2, 2, eye)
					_rect(img, o + 18, 13, 2, 2, eye)
					_rect(img, o + 14, 17, 4, 1, eye)
			"postbox":
				_rect(img, o + 9, 10, 14, 28, body)
				_rect(img, o + 8, 7, 16, 5, hair)                           # cap
				_rect(img, o + 11, 16, 10, 2, acc)                          # the slot (his mouth)
				if f != "up":
					_rect(img, o + 12, 12, 2, 2, Color("#f4ecd2"))
					_rect(img, o + 18, 12, 2, 2, Color("#f4ecd2"))
				_rect(img, o + 11, 24, 10, 6, legs)


## A small walking leaf wearing a parcel. Placeholder only.
static func _paint_leafling(img: Image, order: Array, fw: int, leaf: Color, vein: Color, parcel: Color, eye: Color) -> void:
	for i in order.size():
		var o := i * fw
		var f: String = order[i]
		for y in range(20, 37):
			var half := int(7.0 * sin(PI * (y - 19) / 18.0)) + 1
			_rect(img, o + 16 - half, y, half * 2, 1, leaf)
		_rect(img, o + 15, 21, 2, 15, vein)
		_rect(img, o + 15, 17, 2, 4, vein)                   # stem
		_rect(img, o + 12, 36, 3, 2, vein)                   # feet
		_rect(img, o + 18, 36, 3, 2, vein)
		_rect(img, o + 10, 12, 12, 8, parcel)                 # the parcel
		_rect(img, o + 15, 12, 2, 8, parcel.darkened(0.35))
		match f:
			"down":
				_rect(img, o + 12, 26, 2, 3, eye)
				_rect(img, o + 18, 26, 2, 3, eye)
			"left":
				_rect(img, o + 11, 26, 2, 3, eye)
			"right":
				_rect(img, o + 19, 26, 2, 3, eye)


static func _outline(img: Image) -> void:
	var src := img.duplicate() as Image
	var line := Color("#140f1c")
	for y in img.get_height():
		for x in img.get_width():
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx := x + d.x
				var ny := y + d.y
				if nx >= 0 and ny >= 0 and nx < img.get_width() and ny < img.get_height() and src.get_pixel(nx, ny).a > 0.0:
					img.set_pixel(x, y, line)
					break


func _build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = FONT_SIZE
	t.set_stylebox("panel", "Panel", frame("panel_menu"))
	t.set_color("font_color", "Label", UI_TEXT)
	t.set_constant("line_spacing", "Label", -3)
	return t
