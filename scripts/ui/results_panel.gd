extends VBoxContainer
## Hasil pertandingan.

var game
var _text: Label
var _retry: Button


func setup(owner_game) -> void:
	game = owner_game


func _ready() -> void:
	var title := Label.new()
	title.text = "PERTANDINGAN BERAKHIR"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("ff8a24"))
	add_child(title)
	_text = Label.new()
	add_child(_text)
	_retry = Button.new()
	_retry.text = "Coba simpan lagi"
	_retry.pressed.connect(func(): game.profile.save())
	add_child(_retry)
	var back := Button.new()
	back.text = "Kembali ke Lobby"
	back.custom_minimum_size = Vector2(0, 56)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func(): game.return_from_results())
	add_child(back)
	refresh()


func refresh() -> void:
	var r: Dictionary = game.view.get("results", {})
	_retry.visible = game.profile.dirty
	if r.is_empty():
		return
	var lines := PackedStringArray()
	lines.append("%s • %s" % [r["reason"], "Co-op" if r["category"] == "coop" else "Solo"])
	lines.append("Wave selesai: %d" % r["completed"])
	lines.append("Waktu aktif: %s" % game.format_time(r["active_ms"] / 1000.0))
	for id in r["players"]:
		var p: Dictionary = r["players"][id]
		lines.append("%s%s — %d kill, %d assist" % ["> " if id == game.my_id else "  ", p["name"], p["kills"], p["assists"]])
	var best: Dictionary = game.profile.data["best_coop" if r["category"] == "coop" else "best_solo"]
	lines.append("Rekor lokal: %d wave • %s%s" % [best["completed"], game.format_time(best["active_ms"] / 1000.0), "   REKOR BARU!" if game.new_record else ""])
	if game.profile.status != "":
		lines.append(game.profile.status)
	lines.append("Otomatis kembali dalam %d dtk" % int(ceil(game.view.get("time_left", 0.0))))
	_text.text = "\n".join(lines)
