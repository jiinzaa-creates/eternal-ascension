class_name NpcLabel
extends Node2D
## An NPC's name label, drawn on its own overlay (W17c).
##
## Through W17b the label was drawn inside `Npc._draw`, and the
## W17b screenshot showed what that costs: the body is a child
## sprite and every neighbouring NPC is a canvas item drawn
## after it, so sprites painted over the text and names lost
## letters to a passing robe. This node carries the label —
## backing plate, outline, text — at z_index 100, above every
## body in the yard (damage numbers, the other readout trusted
## to sit high, use z 500). `Npc` owns the words and the
## position; this node only draws them.

const BACKING := Color(0.04, 0.06, 0.07, 0.5)
const OUTLINE := 4
const TEXT_COLOR := Color("#c8d4da")
const OUTLINE_COLOR := Color("#10181c")
const FONT_SIZE := 10

var text := ""


func _init() -> void:
	z_index = 100


func set_text(value: String) -> void:
	if text == value:
		return
	text = value
	queue_redraw()


func _draw() -> void:
	if text.is_empty():
		return
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
	draw_rect(Rect2(Vector2(-2, -9), Vector2(text_size.x + 4.0, 13.0)), BACKING)
	draw_string_outline(font, Vector2.ZERO, text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, OUTLINE, OUTLINE_COLOR)
	draw_string(font, Vector2.ZERO, text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, TEXT_COLOR)
