extends VBoxContainer
## Toko 20 detik. Saldo dan waktu tetap terlihat saat daftar digulir.

var game
var _height := 400.0
var _balance: Label
var _message: Label
var _buttons := {}


func setup(owner_game, height: float) -> void:
	game = owner_game
	_height = height


func _ready() -> void:
	_balance = Label.new()
	_balance.add_theme_font_size_override("font_size", 26)
	add_child(_balance)
	_message = Label.new()
	_message.text = "Satu ketukan = beli atau pasang"
	add_child(_message)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, _height - 90)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for item in Cfg.SHOP:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 58)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.pressed.connect(func(): game.request_buy(item))
		list.add_child(b)
		_buttons[item] = b
	var close := Button.new()
	close.text = "Tutup (B)"
	close.custom_minimum_size = Vector2(0, 48)
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): game.hud.close())
	add_child(close)
	refresh()


func show_message(text: String) -> void:
	_message.text = text


func refresh() -> void:
	var me: Dictionary = game.my_data()
	if me.is_empty():
		return
	_balance.text = "TOKO — %d Cash — %d dtk" % [me["cash"], int(ceil(game.view.get("time_left", 0.0)))]
	for item in Cfg.SHOP:
		var block := MatchSim.buy_block(me, item)
		var price := MatchSim.price_of(me, item)
		var action := block
		if block == "":
			action = "Pasang" if price == 0 else "Beli (sisa %d)" % (me["cash"] - price)
		var b: Button = _buttons[item]
		b.text = "%s — %d  [%s]\n%s" % [Cfg.ITEM_NAMES[item], price, action, Cfg.ITEM_INFO[item]]
		b.modulate = Color.WHITE if block == "" else Color(1, 1, 1, 0.55)
