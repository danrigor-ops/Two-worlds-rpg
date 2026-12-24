class_name UiPainter
extends RefCounted
## Small 16x16 icons the UI kit doesn't have (status effects, the "!" bubble,
## a plain item). A PNG with the same name in assets/ui/ replaces any of them.

## 16x16 icons as rows of palette letters ('.' is clear).
const PALETTE := {
	"k": "#0a0d1c", "w": "#f7efd8", "g": "#e9b84a", "d": "#9a6a30", "r": "#d9483b", "b": "#4fa3e0",
	"n": "#5fbf4a", "p": "#a86fd0", "s": "#a9b4c8", "t": "#35a3a5", "o": "#e88a3a", "f": "#e8b98a",
}
const ICONS := {
	"icon_item": [
		"................", "................", "...kkkkkkkkkk...", "...kddddddddk...", "...kdoooooodk...", "...kdooggoodk...",
		"...kdogggggdk...", "...kdogggoodk...", "...kdooggoodk...", "...kdoooooodk...", "...kddddddddk...", "...kkkkkkkkkk...",
		"................", "................", "................", "................"],
	"bubble_alert": [
		"....kkkkkkkk....", "...kwwwwwwwwk...", "..kwwwwrrwwwwk..", "..kwwwwrrwwwwk..", "..kwwwwrrwwwwk..", "..kwwwwrrwwwwk..",
		"..kwwwwrrwwwwk..", "..kwwwwwwwwwwk..", "..kwwwwrrwwwwk..", "..kwwwwrrwwwwk..", "...kwwwwwwwwk...", "....kkwwwwkk....",
		"......kwwk......", ".......kk.......", "................", "................"],
	"status_poison": [
		"................", ".......kk.......", "......kppk......", ".....kppppk.....", "....kpwppppk....", "...kpwpppppPk...",
		"...kppppppppk...", "...kpkkppkkpk...", "...kpkkppkkpk...", "...kppppppppk...", "....kppkkppk....", ".....kppppk.....",
		"......kkkk......", "................", "................", "................"],
	"status_slow": [
		"................", "................", "......kkkk......", "......kbbk......", "......kbbk......", "......kbbk......",
		"......kbbk......", "...kkkkbbkkkk...", "...kbbbbbbbbk...", "....kbbbbbbk....", ".....kbbbbk.....", "......kbbk......",
		".......kk.......", "................", "................", "................"],
	"status_fog": [
		"................", "................", ".....kkkk.......", "....kssssk.kk...", "...ksssssskssk..", "..ksssssssssssk.",
		"..ksssssssssssk.", "...kkkkkkkkkkk..", ".kssssssssssk...", "..kkkkkkkkkk....", "...ksssssssssk..", "....kkkkkkkkk...",
		"................", "................", "................", "................"],
	"status_soaked": [
		"................", ".....k..........", "....kbk....k....", "....kbk...kbk...", "...kbbbk..kbk...", "...kbwbk.kbbbk..",
		"....kkk..kbwbk..", "..........kkk...", "......k.........", ".....kbk........", ".....kbk........", "....kbbbk.......",
		"....kbwbk.......", ".....kkk........", "................", "................"],
	"status_shielded": [
		"................", "...kkkkkkkkkk...", "...kggggggggk...", "...kgwwggggdk...", "...kgwgggggdk...", "...kggggggddk...",
		"...kggggggddk...", "....kggggddk....", "....kgggdddk....", ".....kggddk.....", "......kddk......", ".......kk.......",
		"................", "................", "................", "................"],
	"status_guard": [
		"................", "...kkkkkkkkkk...", "...kssssssssk...", "...kswwssssbk...", "...kswsssssbk...", "...ksssssbbbk...",
		"...ksssssbbbk...", "....kssssbbk....", "....ksssbbbk....", ".....kssbbk.....", "......kbbk......", ".......kk.......",
		"................", "................", "................", "................"],
}


static func has(name: String) -> bool:
	return ICONS.has(name)


static func paint(name: String) -> Image:
	return _icon(ICONS[name])


static func _icon(rows: Array) -> Image:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		var row: String = rows[y]
		for x in mini(16, row.length()):
			var ch := row[x].to_lower()
			if PALETTE.has(ch):
				img.set_pixel(x, y, Color(PALETTE[ch]))
	return img
