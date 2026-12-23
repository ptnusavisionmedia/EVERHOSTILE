extends VBoxContainer
## Toko 20 detik. Saldo dan waktu tetap terlihat saat daftar digulir.

const UI := preload("res://scripts/ui/ui_kit.gd")
const Glyph := preload("res://scripts/ui/glyph.gd")

var game
var _height := 400.0
var _balance: Label
var _clock: Label
var _message: Label
var _rows := {}


func setup(owner_game, height: float) -> void:
	game = owner_game
	_height = height


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	add_child(head)
	UI.text(head, Txt.t("shop.title"), 32, UI.WHITE, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clock = UI.text(head, "", 22, UI.SOFT, true)
	head.add_child(Glyph.new("coin", 34, UI.AMBER))
	_balance = UI.text(head, "", 28, UI.AMBER, true)
	_message = UI.text(self, Txt.t("shop.hint"), 15, UI.SOFT)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, minf(_height - 90, 252))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for item in Cfg.SHOP:
		_rows[item] = _make_row(list, item)
	var close := Button.new()
	close.text = Txt.t("shop.close")
	close.custom_minimum_size = Vector2(0, 50)
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): game.hud.close())
	add_child(close)
	refresh()


func _make_row(list: Node, item: String) -> Dictionary:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 78)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(func(): game.request_buy(item))
	list.add_child(b)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	line.add_theme_constant_override("separation", 14)
	b.add_child(line)
	line.add_child(Glyph.new(item, 52, UI.GREEN if item == "heal" else UI.AMBER))
	var words := _column(line)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.text(words, Txt.t("item." + item), 20, UI.WHITE, true)
	var about := UI.text(words, Txt.t("info." + item), 14, UI.SOFT)
	about.clip_text = true
	about.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var cost := _column(line)
	var price := UI.text(cost, "", 20, UI.AMBER, true)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var state := UI.text(cost, "", 14, UI.WHITE)
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return {"button": b, "price": price, "state": state}


func _column(parent: Node) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	parent.add_child(v)
	return v


func show_message(message) -> void:
	_message.text = Txt.say(message)
	_message.add_theme_color_override("font_color", UI.WHITE)


func refresh() -> void:
	var me: Dictionary = game.my_data()
	if me.is_empty():
		return
	_balance.text = str(me["cash"])
	_clock.text = Txt.t("shop.clock", [int(ceil(game.view.get("time_left", 0.0)))])
	for item in Cfg.SHOP:
		var block := MatchSim.buy_block(me, item)
		var row: Dictionary = _rows[item]
		row["price"].text = Txt.t("shop.price", [MatchSim.price_of(me, item)])
		row["state"].text = Txt.t("shop.buy") if block.is_empty() else Txt.say(block)
		row["button"].modulate = Color.WHITE if block.is_empty() else Color(1, 1, 1, 0.6)
