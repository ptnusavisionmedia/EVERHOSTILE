extends VBoxContainer
## Hasil pertandingan: angka utama, tim, rekor, lalu kembali ke lobby.

const UI := preload("res://scripts/ui/ui_kit.gd")

var game
var _body: VBoxContainer
var _status: Label
var _return: Label
var _retry: Button
var _built := false
var _short := false          # layar HP: baris dan angka dirapatkan


func setup(owner_game, short := false) -> void:
	game = owner_game
	_short = short


func _ready() -> void:
	add_theme_constant_override("separation", 5 if _short else 12)
	var head := UI.text(self, Txt.t("res.title"), 22 if _short else 30, UI.AMBER, true)
	head.add_theme_font_override("font", UI.title_font())
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.divider(self)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 4 if _short else 12)
	add_child(_body)
	_status = UI.text(self, "", 15, UI.RED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_retry = Button.new()
	_retry.text = Txt.t("res.retry")
	_retry.custom_minimum_size = Vector2(0, 48)
	_retry.pressed.connect(func(): game.profile.save())
	add_child(_retry)
	var back := Button.new()
	back.text = Txt.t("res.back")
	back.custom_minimum_size = Vector2(0, 48 if _short else 58)
	back.focus_mode = Control.FOCUS_NONE
	back.add_theme_font_size_override("font_size", 22)
	UI.paint(back, "on")
	back.pressed.connect(func(): game.return_from_results())
	add_child(back)
	_return = UI.text(self, "", 14, UI.SOFT)
	_return.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	refresh()


func _tile(parent: Node, caption: String, value: String) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UI.box("glass", 8 if _short else 14))
	parent.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	panel.add_child(v)
	UI.text(v, value, 26 if _short else 32, UI.WHITE, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.text(v, caption, 14, UI.SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build(r: Dictionary) -> void:
	_built = true
	var coop: bool = r["category"] == "coop"
	UI.text(_body, "%s  •  %s" % [Txt.say(r["reason"]), Txt.t("coop" if coop else "solo")], 17, UI.SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 10)
	_body.add_child(tiles)
	_tile(tiles, Txt.t("res.waves"), str(r["completed"]))
	_tile(tiles, Txt.t("res.time"), game.format_time(r["active_ms"] / 1000.0))
	var kills := 0
	for p in r["players"].values():
		kills += int(p["kills"])
	_tile(tiles, Txt.t("res.kills"), str(kills))
	if coop:
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size.y = minf(60.0 if _short else 120.0, r["players"].size() * 30.0)
		_body.add_child(scroll)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(list)
		for id in r["players"]:
			var p: Dictionary = r["players"][id]
			var row := HBoxContainer.new()
			list.add_child(row)
			var who := UI.text(row, p["name"], 16, UI.AMBER if id == game.my_id else UI.WHITE)
			who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			who.clip_text = true
			UI.text(row, Txt.t("res.score", [p["kills"], p["assists"]]), 16, UI.SOFT)
	var best: Dictionary = game.profile.data["best_coop" if coop else "best_solo"]
	if game.banked > 0:
		var demon: bool = game.map_id == "hell"
		UI.text(_body, Txt.t("res.tokens", [game.banked, game.profile.data["demon_tokens" if demon else "tokens"]]), 18, UI.FAMILY["demon" if demon else "undead"], true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if game.new_record:
		UI.text(_body, Txt.t("res.new"), 26, UI.AMBER, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.text(_body, Txt.t("res.best", [best["completed"], game.format_time(best["active_ms"] / 1000.0)]), 16, UI.WHITE).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func refresh() -> void:
	var r: Dictionary = game.view.get("results", {})
	_retry.visible = game.profile.dirty
	_status.text = Txt.t(game.profile.status)
	_status.visible = _status.text != ""
	if r.is_empty():
		return
	if not _built:
		_build(r)
	_return.text = Txt.t("res.return", [int(ceil(game.view.get("time_left", 0.0)))])
