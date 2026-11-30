class_name ShopPanel
extends Control
## Merchant overlay: what is for sale, or what the satchel will fetch.
##
## Like the rest of the interface it is drawn in code. It holds no economy rules:
## the host decides prices, affordability and what a purchase does, and only hands
## the panel rows to display.

const PANEL := Color(UiTheme.PANEL_DEEP, 0.94)
const INK := UiTheme.INK
const MUTED := UiTheme.MUTED
const GOLD := UiTheme.GOLD
const ROW_BG := Color(UiTheme.RAISED, 0.9)

var mode := "buy"
var title := ""
var rows: Array = []
var stones := 0
var selected := 0


## How many rows the stall window shows at once — one law for
## the panel's drawing and the host's number-key window alike.
static func visible_capacity(view: Vector2) -> int:
	return maxi(1, int((view.y - 180.0 - 124.0) / 32.0))

var _font: Font


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_sync_view_size()
	get_viewport().size_changed.connect(_sync_view_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	visible = false



func _sync_view_size() -> void:
	var view := get_viewport_rect().size
	if size != view:
		size = view
		position = Vector2.ZERO
		queue_redraw()

func setup(mode_value: String, title_value: String, row_data: Array, stones_value: int, selected_value: int = 0) -> void:
	mode = mode_value
	title = title_value
	rows = row_data
	stones = stones_value
	selected = clampi(selected_value, 0, maxi(0, rows.size() - 1))
	visible = true
	queue_redraw()


func hide_panel() -> void:
	visible = false


func _text(pos: Vector2, text: String, font_size: int = 13, color: Color = INK) -> void:
	UiFrame.text(self, _font, pos, text, font_size, color)


func _draw() -> void:
	# Code-created full-rect controls under a CanvasLayer report size (0, 0);
	# the viewport is the truth (the same pattern Hud draws with).
	var view := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, view), PANEL)
	var panel := Rect2(Vector2(120, 90), Vector2(view.x - 240.0, view.y - 180.0))
	UiFrame.panel(self, panel, Color("#0d1418", 0.98))

	var x := panel.position.x + 24.0
	var y := panel.position.y + 34.0
	_text(Vector2(x, y), title, 20)
	y += 22.0
	var subtitle := "Buying" if mode == "buy" else ("Selling" if mode == "sell" else "Auction")
	_text(Vector2(x, y), "%s · arrows choose · ENTER trade · TAB switch · E close" % subtitle, 12, MUTED)
	y += 12.0
	_text(Vector2(panel.end.x - 24.0 - 150.0, panel.position.y + 34.0), "Spirit stones: %d" % stones, 14, GOLD)
	y += 22.0

	if rows.is_empty():
		_text(Vector2(x, y + 20.0), "Nothing to trade today.", 13, MUTED)
	else:
		# The window follows the selection (Milestone 15): the
		# whole stock and satchel are reachable, ten-odd at a time.
		var win := UiFrame.list_window(rows.size(), selected, visible_capacity(view))
		var first := int(win["first"])
		var shown := rows.slice(first, int(win["last"]) + 1)
		var row_width := panel.size.x - 48.0
		for vi in shown.size():
			var i := first + vi
			var row: Dictionary = shown[vi]
			var rect := Rect2(Vector2(x - 8.0, y), Vector2(row_width, 30.0))
			if i == selected:
				draw_rect(rect, Color(UiTheme.RAISED_ACTIVE, 0.95))
				draw_rect(Rect2(rect.position, Vector2(3.0, 30.0)), GOLD)
			elif i % 2 == 0:
				draw_rect(rect, ROW_BG)
			var color := Color(String(row.get("color", "#e6eef2")))
			_text(Vector2(x, y + 20.0), "%d.  %s" % [i + 1, String(row.get("name", "?"))], 13, color)
			var price_text := "%d stones" % int(row.get("price", 0))
			_text(Vector2(panel.end.x - 24.0 - 110.0, y + 20.0), price_text, 13, GOLD)
			y += 32.0
		if rows.size() > shown.size():
			_text(Vector2(x, y + 14.0), "rows %d-%d of %d" % [first + 1, first + shown.size(), rows.size()], 11, MUTED)

	var footer := "Enter an inn to rest, or sell spoils here."
	if mode == "buy":
		footer = "Merchant stock refreshes every day."
	elif mode == "auction":
		footer = "Your bid is held in escrow — beaten, it returns at once. The gavel falls when you close the stall."
	else:
		footer = "Selling pays 40%% of an item's value. %s sells all junk at once." % Options.binding_label("use_item")
	_text(Vector2(x, panel.end.y - 20.0), footer, 11, Color("#6b7b84"))
