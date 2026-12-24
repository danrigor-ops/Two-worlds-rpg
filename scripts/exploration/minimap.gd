class_name Minimap
extends Control
## A small map in the corner: two screen pixels per tile, centred on the party.

const FRAME := Rect2(396, 6, 78, 62)
const ZOOM := 2.0

var _texture: ImageTexture
var _image: Image
var _spot := Vector2.ZERO        # leader, in tiles
var _marks: Array[Vector2] = []  # people with something new to say


func _ready() -> void:
	position = FRAME.position
	size = FRAME.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_map(map: MapData) -> void:
	_image = Image.create(map.width, map.height, false, Image.FORMAT_RGB8)
	for y in map.height:
		for x in map.width:
			_paint(map, Vector2i(x, y))
	_texture = ImageTexture.create_from_image(_image)
	queue_redraw()   # the party may arrive on the same spot it left; the old texture is gone


func update_cell(map: MapData, cell: Vector2i) -> void:
	if _texture:
		_paint(map, cell)
		_texture.update(_image)
		queue_redraw()


func _paint(map: MapData, cell: Vector2i) -> void:
	var d: Dictionary = MapData.tile_defs().get(map.tile_name(cell), {})
	var c := Color(d.get("color", "#141c3a"))
	_image.set_pixel(cell.x, cell.y, c.darkened(0.35) if d.get("solid", false) else c)


func set_party(feet: Vector2, marks: Array[Vector2]) -> void:
	var spot := (feet / MapData.TILE * 2.0).round() / 2.0
	if spot != _spot or marks != _marks:
		_spot = spot
		_marks = marks
		queue_redraw()


func _draw() -> void:
	if _texture == null:
		return
	var window := Rect2(Vector2(7, 7), size - Vector2(14, 14))
	draw_rect(window, Color("#121d33"))
	var tiles := window.size / ZOOM
	var from := _spot - tiles / 2.0
	var full := _texture.get_size()
	for axis in 2:   # stop at the edge of the map; centre maps smaller than the window
		from[axis] = (full[axis] - tiles[axis]) / 2.0 if full[axis] <= tiles[axis] else clampf(from[axis], 0.0, full[axis] - tiles[axis])
	var part := Rect2(from, tiles).intersection(Rect2(Vector2.ZERO, full))
	draw_texture_rect_region(_texture, Rect2(window.position + (part.position - from) * ZOOM, part.size * ZOOM), part)
	for m in _marks:
		var at := window.position + (m / MapData.TILE - from) * ZOOM
		if window.grow(-1).has_point(at):
			draw_rect(Rect2(at.round() - Vector2(1, 1), Vector2(3, 3)), Assets.UI_GOLD)
	var me := (window.position + (_spot - from) * ZOOM).round()
	draw_rect(Rect2(me - Vector2(2, 2), Vector2(4, 4)), Color.WHITE)
	draw_rect(Rect2(me - Vector2(1, 1), Vector2(2, 2)), Color("#e8384a"))
	draw_style_box(Assets.frame("frame_minimap"), Rect2(Vector2.ZERO, size))
