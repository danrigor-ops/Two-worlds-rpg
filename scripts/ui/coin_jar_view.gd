class_name CoinJarView
extends CanvasLayer
## The Coin Jar puzzle screen. Up/down picks a coin, A drops it on the pile.
## B leaves (the coins stay where they are until you come back to the jar).

signal closed(solved: bool)

var jar := CoinJar.new()
var row := 0
var list: MenuList
var pile_label: Label
var msg_label: Label
var _rows: Array = []


func _ready() -> void:
	layer = 15
	add_child(UI.panel("panel_menu", Rect2(50, 14, 380, 242)))
	add_child(UI.label(Rect2(70, 22, 340, 20), "Encik Lim's coins: make piles of 50 cents", Assets.UI_GOLD))
	list = MenuList.new().setup(Rect2(78, 50, 170, 126), 20)
	add_child(list)
	pile_label = UI.wrapped(Rect2(264, 50, 146, 120))
	add_child(pile_label)
	msg_label = UI.wrapped(Rect2(70, 190, 340, 54), Assets.UI_SOFT)
	add_child(msg_label)
	visible = false


func open() -> void:
	visible = true
	Audio.sfx("coins_fall")
	row = 0
	InputManager.push_mode(InputManager.Mode.MENU)
	msg_label.text = "Reno: How many is fifty?\nLumi: It's written on them."
	_refresh()


func close() -> void:
	Audio.sfx("ui_close")
	visible = false
	InputManager.pop_mode(InputManager.Mode.MENU)
	closed.emit(jar.is_solved())


func _process(_delta: float) -> void:
	if not visible:
		return
	var m := InputManager.Mode.MENU
	if InputManager.just_pressed("cancel", m):
		close()
	elif InputManager.just_pressed("move_down", m):
		row = (row + 1) % _rows.size()
		Audio.sfx("ui_move")
		_refresh()
	elif InputManager.just_pressed("move_up", m):
		row = (row - 1 + _rows.size()) % _rows.size()
		Audio.sfx("ui_move")
		_refresh()
	elif InputManager.just_pressed("confirm", m):
		choose(_rows[row])


## A row value: a coin (int) or "repour". Public so tests can drive it.
func choose(value: Variant) -> void:
	if value is String:
		jar.repour()
		Audio.sfx("coins_fall")
		msg_label.text = "You tip the coins back into the jar and start again."
		_refresh()
		return
	var r := jar.add(int(value))
	Audio.sfx({"none": "ui_error", "over": "coins_fall", "pile": "perfect", "solved": "perfect"}.get(r, "coin"))
	match r:
		"none":
			msg_label.text = "There are no %d cent coins left." % value
		"over":
			msg_label.text = "That's more than fifty! The pile slides apart."
			if jar.wrong >= 2:
				msg_label.text += "\nLumi: Start with the big coins, then fill the gap with small ones."
		"pile":
			msg_label.text = "Fifty cents exactly. A neat little stack! (%d of %d)" % [jar.piles_done, jar.piles_needed()]
			if not jar.still_possible():
				msg_label.text = "Lumi: Hmm. What's left won't make fifties. Tip the jar out again?"
		"solved":
			msg_label.text = "Lumi: That's all of them!"
			_refresh()
			close()
			return
		_:
			if not jar.still_possible():
				msg_label.text = "Lumi: That one won't come out right. Try another coin."
				jar.undo_last()
			else:
				msg_label.text = ""
	_refresh()


func _refresh() -> void:
	_rows = []
	for v: int in CoinJar.DENOMS:
		_rows.append(v)
	_rows.append("repour")
	list.set_rows(_rows.map(func(v: Variant) -> Dictionary:
		if v is String:
			return {"text": "Tip the jar out again"}
		return {"text": "%d cents" % v, "right": "x%d" % int(jar.remaining.get(v, 0))}), row)
	var pile_text := " + ".join(jar.pile.map(func(c: int) -> String: return str(c)))
	pile_label.text = "Pile: %d cents\n%s\n\nStacks done: %d of %d" % [jar.pile_total(), pile_text, jar.piles_done, jar.piles_needed()]
