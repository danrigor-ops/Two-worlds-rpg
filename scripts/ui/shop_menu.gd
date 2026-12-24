class_name ShopMenu
extends CanvasLayer
## A spirit stall (content/shops.json). Prices are in Dewdrops.
## Up/down picks, A buys one, B leaves.

signal closed

var shop_id := ""
var row := 0
var title_label: Label
var purse_label: Label
var list: MenuList
var detail_label: Label
var _items: Array = []


func _ready() -> void:
	layer = 15
	add_child(UI.panel("panel_menu", Rect2(70, 20, 340, 230)))
	title_label = UI.label(Rect2(90, 28, 200, 20), "", Assets.UI_GOLD)
	add_child(title_label)
	purse_label = UI.label(Rect2(260, 28, 128, 20), "", Assets.UI_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	add_child(purse_label)
	list = MenuList.new().setup(Rect2(96, 54, 294, 120), 22)
	add_child(list)
	detail_label = UI.wrapped(Rect2(90, 184, 300, 54), Assets.UI_SOFT)
	add_child(detail_label)
	visible = false


static func shop_def(id: String) -> Dictionary:
	return JsonUtil.load_dict("res://content/shops.json").get("shops", {}).get(id, {})


func open(id: String) -> void:
	shop_id = id
	_items = shop_def(id).get("items", [])
	Audio.sfx("ui_open")
	row = 0
	visible = true
	InputManager.push_mode(InputManager.Mode.MENU)
	_refresh("")


func close() -> void:
	Audio.sfx("ui_close")
	visible = false
	InputManager.pop_mode(InputManager.Mode.MENU)
	closed.emit()


func _process(_delta: float) -> void:
	if not visible:
		return
	var m := InputManager.Mode.MENU
	if InputManager.just_pressed("cancel", m) or InputManager.just_pressed("menu", m):
		close()
	elif InputManager.just_pressed("move_down", m) and not _items.is_empty():
		row = (row + 1) % _items.size()
		Audio.sfx("ui_move")
		_refresh("")
	elif InputManager.just_pressed("move_up", m) and not _items.is_empty():
		row = (row - 1 + _items.size()) % _items.size()
		Audio.sfx("ui_move")
		_refresh("")
	elif InputManager.just_pressed("confirm", m) and not _items.is_empty():
		var before := GameState.item_count(_items[row])
		var line := buy(_items[row])
		Audio.sfx("coin" if GameState.item_count(_items[row]) > before else "ui_error")
		_refresh(line)


## Buys one. Returns the line to show.
func buy(item_id: String) -> String:
	var def: Dictionary = GameState.item_defs().get(item_id, {})
	var price := int(def.get("price_dp", 0))
	if price <= 0:
		return "That's not for sale."
	if GameState.item_count(item_id) >= 99:
		return "Your bag can't hold any more of those."
	if not GameState.buy_with_dewdrops(item_id, price):
		return "Not enough Dewdrops."
	return "Bought a %s." % def.get("name", item_id)


func _refresh(feedback: String) -> void:
	title_label.text = shop_def(shop_id).get("name", "Stall")
	purse_label.text = "Dewdrops %d" % int(GameState.data["wallet"]["dewdrops"])
	var defs := GameState.item_defs()
	list.set_rows(_items.map(func(id: String) -> Dictionary:
		var d: Dictionary = defs.get(id, {})
		return {"text": "%s  (have %d)" % [d.get("name", id), GameState.item_count(id)], "icon": Assets.item_icon(id), "right": "%d DP" % int(d.get("price_dp", 0))}), row)
	if feedback != "":
		detail_label.text = feedback
	elif not _items.is_empty():
		detail_label.text = defs.get(_items[row], {}).get("text", "")
