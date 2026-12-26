extends Control
## Panel tempur: wave, tim, HP, koin, dan senjata. Semuanya tipis dan menempel di
## tepi supaya tengah layar kosong. Digambar ulang hanya saat datanya berubah.

const UI := preload("res://scripts/ui/ui_kit.gd")
const Baked := preload("res://scripts/ui/baked.gd")
const AMBER := UI.AMBER
const RED := UI.RED
const SOFT := UI.SOFT
const WHITE := UI.WHITE
## Warna tiap skill, sama dengan cahaya senjatanya.
const SKILL_TINT := {"rockets": Color("ff9a3c"), "kraken": Color("3cd8ff"), "grave": Color("9dff4f")}
const CALL_TIME := 1.2
const ARM := Vector2(232, 66)        # kartu senjata di PC
const SKILL_WIDE := 66.0             # tempat pengisi skill di panel HP layar sentuh

var info := {}
var touching := false
var keep_out: Array = []   # tombol sentuh di baris atas; kotak koin menghindarinya
var dock := 0.0            # dasar panel HP di layar sentuh, di atas kotak senjata
var _bake := Baked.new()   # panel dilukis sekali, lalu ditempel
var _bold: Font
var _glass: StyleBox
var _wave := 0
var _wave_total := 1.0    # zombie terbanyak yang terlihat pada wave ini
var _hp := 0.0            # HP yang tergambar, menyusul nilai asli
var _ghost := 0.0         # jejak HP yang baru hilang
var _max := 100.0
var _seen := ""
## Nama skill dan pengisinya digambar terpisah supaya gerakannya tidak menggambar ulang seluruh HUD.
var _banner: Control
var _meter: Control
var _call := ""            # skill yang namanya sedang ditampilkan besar
var _call_time := 0.0
var _meter_seen := ""


func _init() -> void:
	add_child(_bake)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bold = UI.font(true, 1)
	_glass = UI.box("glass")
	material = Baked.material()
	_bake.paint = _paint
	_meter = Control.new()
	_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meter.visible = false
	_meter.draw.connect(_draw_meter)
	add_child(_meter)
	_banner = Control.new()
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	_banner.draw.connect(_draw_banner)
	add_child(_banner)


func feed(data: Dictionary, touch_mode: bool, delta: float) -> void:
	info = data
	touching = touch_mode
	visible = not data.is_empty()
	if not visible:
		return
	if data.has("wave_no"):
		if data["wave_no"] != _wave:
			_wave = data["wave_no"]
			_wave_total = 1.0
		_wave_total = maxf(_wave_total, data["left"])
	_max = maxf(1.0, data.get("max_hp", 100.0))
	var target: float = data.get("hp", 0)
	_hp = lerpf(_hp, target, minf(1.0, delta * 14.0)) if absf(_hp - target) > 0.3 else target
	_ghost = maxf(_hp, _ghost - delta * 45.0)
	var low := target > 0.0 and target <= 30.0
	var now := "%d|%d|%s|%s|%s" % [int(_hp * 2), int(_ghost * 2), size, [touching, keep_out, dock], Txt.lang]
	for key in ["wave_no", "left", "title", "clock", "cash", "tokens", "weapon", "tier_no", "slot", "arsenal", "boss", "squad", "view", "hint", "price", "rush", "owned"]:
		now += "|" + str(data.get(key, ""))
	if low:
		now += str(Time.get_ticks_msec() / 120)
	if now != _seen:
		_seen = now
		queue_redraw()
	_feed_skill(delta)


func _feed_skill(delta: float) -> void:
	_meter.visible = info.has("skill")
	if _meter.visible:
		var full: bool = info["charge"] >= 1.0
		var now := "%s|%d|%s" % [info["skill"], int(info["charge"] * 60.0), Txt.lang]
		if now != _meter_seen:
			_meter_seen = now
			_meter.queue_redraw()
		_meter.position = _arm().position if not touching else Vector2(_life().end.x - SKILL_WIDE, _life().position.y)
		_meter.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.014) if full else 1.0
	if _call_time > 0.0:
		_call_time = maxf(0.0, _call_time - delta)
		var t := CALL_TIME - _call_time
		_banner.position = Vector2(_mid(), size.y * 0.24)
		_banner.scale = Vector2.ONE * lerpf(1.35, 1.0, smoothstep(0.0, 0.16, t))
		_banner.modulate.a = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(CALL_TIME - 0.4, CALL_TIME, t))
		_banner.visible = _call_time > 0.0


## Nama skill besar di atas layar saat skill keluar.
func announce(key: String) -> void:
	_call = key
	_call_time = CALL_TIME
	_banner.queue_redraw()


func _line(on: Control, at: Vector2, text: String, px: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, bold := true) -> void:
	var font: Font = _bold if bold else UI.font()
	on.draw_string_outline(font, at, text, align, width, px, 4 if px < 20 else 7, UI.INK)
	on.draw_string(font, at, text, align, width, px, color)


## Letak kotak koin: kanan atas, di sebelah kiri tombol yang ada di sana. Bila sampai
## menabrak panel wave, kotaknya turun ke bawah tombol.
func _purse_at(wide: float) -> Rect2:
	var box := Rect2(size.x - 12.0 - wide, 8, wide, 32)
	if not touching:
		return box
	var low := 8.0
	var tall := box.size.y
	for again in keep_out.size():
		for r in keep_out:
			if box.grow(4.0).intersects(r):
				box.position.x = r.position.x - 10.0 - wide
				box.position.y = clampf(r.get_center().y - tall * 0.5, 6.0, 40.0)
				low = maxf(low, r.end.y + 8.0)
	if box.position.x < _mid() + 106.0:
		box.position = Vector2(size.x - 12.0 - wide, low)
	return box


## Kartu senjata di kanan bawah, hanya di PC; di layar sentuh kotak senjatanya adalah tombol.
func _arm() -> Rect2:
	return Rect2(size - ARM - Vector2(12, 12), ARM)


## Tengah layar. Panel berada di area aman yang bisa tergeser lubang kamera.
func _mid() -> float:
	if not is_inside_tree():
		return size.x * 0.5
	return get_viewport_rect().size.x * 0.5 - global_position.x


func _life() -> Rect2:
	if not touching:
		return Rect2(12, size.y - 50, 232, 38)
	var wide := 212.0 + (SKILL_WIDE if info.has("skill") else 0.0)
	return Rect2(_mid() - wide * 0.5, dock - 36.0, wide, 36)


## Pengisi skill: garis tipis di bawah nama senjata dan persennya di kanan.
func _draw_meter() -> void:
	if not info.has("skill"):
		return
	var wide := SKILL_WIDE if touching else _arm().size.x
	var tint: Color = SKILL_TINT[info["skill"]]
	var value: float = clampf(info["charge"], 0.0, 1.0)
	var full := value >= 1.0
	UI.icon(_meter, "bolt", Vector2(14, 14), 6.5, tint) if touching else null
	_line(_meter, Vector2(0, 20), Txt.t("skill.ready") if full else "%d%%" % int(value * 100.0), 12, tint if full else SOFT, wide - 10, HORIZONTAL_ALIGNMENT_RIGHT, full)
	_meter.draw_rect(Rect2(10, 26, wide - 20, 3), UI.INK)
	_meter.draw_rect(Rect2(10, 26, (wide - 20) * value, 3), tint)


## Digambar sekali di sekitar titik nol; gerak dan pudarnya dari skala dan modulate.
func _draw_banner() -> void:
	if _call == "":
		return
	var tint: Color = SKILL_TINT[_call]
	var label := Txt.t("skill." + _call).to_upper()
	var half := _bold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x * 0.5
	for side in [-1.0, 1.0]:
		_banner.draw_line(Vector2(side * (half + 14.0), -8), Vector2(side * (half + 60.0), -8), tint * Color(1, 1, 1, 0.8), 2.0)
	_line(_banner, Vector2(-half, 0), label, 22, tint.lightened(0.35))


func _text(at: Vector2, text: String, px: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, bold := false) -> void:
	var font: Font = _bold if bold else UI.font()
	_bake.ink.draw_string_outline(font, at, text, align, width, px, 4 if px < 20 else 6, UI.INK)
	_bake.ink.draw_string(font, at, text, align, width, px, color)


## Batang dengan jejak nilai yang baru hilang.
func _bar(r: Rect2, value: float, trail: float, color: Color, parts: int) -> void:
	UI.chip(_bake.ink, r.grow(2.5), UI.INK, 5, 0)
	if trail > value + 0.004:
		_bake.ink.draw_rect(Rect2(r.position, Vector2(r.size.x * trail, r.size.y)), Color(1, 0.85, 0.6, 0.75))
	if value > 0.004:
		var fill := Rect2(r.position, Vector2(r.size.x * value, r.size.y))
		_bake.ink.draw_rect(fill, color.darkened(0.16))
		_bake.ink.draw_rect(Rect2(fill.position, Vector2(fill.size.x, fill.size.y * 0.5)), color.lightened(0.12))
	for i in range(1, parts):
		var x := r.position.x + r.size.x * i / parts
		_bake.ink.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(UI.INK, 0.55), 2.0)


func _wide(text: String, px: int) -> float:
	return _bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func _draw() -> void:
	var w := _mid() * 2.0
	var mates: int = info.get("squad", []).size()
	_bake.show_on(self, [Rect2(w * 0.5 - 170, 2, 340, 78 if info.get("boss", 0.0) > 0.0 else 46), _purse_at(_purse_wide()).grow(4),
		Rect2(8, 4, 166, mates * 27 + 4), _life().grow(4).merge(Rect2(12, size.y - 78, 220 if info.has("hint") and not touching else 1, 10) if not touching else _life()),
		_arm().grow(4) if not touching else Rect2(0, 0, 1, 1)])


func _paint(part: int) -> void:
	var w := _mid() * 2.0
	match part:
		0: _draw_wave(w)
		1: _draw_purse()
		2: _draw_squad()
		3: _draw_life(w)
		4: _draw_arm()


## Tim di kiri atas.
func _draw_squad() -> void:
	var y := 8.0
	for mate in info.get("squad", []):
		var row := Rect2(12, y, 156, 24)
		UI.chip(_bake.ink, row, Color(UI.COAL, 0.82), 4, 1, mate["color"])
		var alive: bool = mate["note"] == ""
		_text(row.position + Vector2(9, 15), mate["name"], 12, WHITE if alive else SOFT, 96)
		_text(row.position + Vector2(0, 15), str(mate["hp"]) if alive else mate["note"], 12, WHITE if alive else RED, row.size.x - 8, HORIZONTAL_ALIGNMENT_RIGHT, true)
		_bake.ink.draw_rect(Rect2(row.position + Vector2(8, 18), Vector2(140, 3)), UI.INK)
		_bake.ink.draw_rect(Rect2(row.position + Vector2(8, 18), Vector2(140.0 * clampf(float(mate["hp"]) / mate.get("max_hp", 100), 0, 1), 3)), UI.GREEN if mate["hp"] > 35 else RED)
		y += 27.0


## Satu baris tipis: nomor wave, sisa zombie, dan garis kemajuannya.
func _draw_wave(w: float) -> void:
	if not info.has("wave_no"):
		var title: String = info.get("title", "")
		if title != "":
			var wide := _wide(title, 17) + 36
			var strip := Rect2((w - wide) * 0.5, 8, wide, 34)
			_bake.ink.draw_style_box(_glass, strip)
			_text(strip.position + Vector2(0, 23), title, 17, WHITE, wide, HORIZONTAL_ALIGNMENT_CENTER, true)
		return
	var label := Txt.t("hud.wave")
	var number := str(info["wave_no"])
	var left := str(info["left"])
	var plaque := Rect2(w * 0.5 - 98, 8, 196, 36)
	_bake.ink.draw_style_box(_glass, plaque)
	_text(plaque.position + Vector2(14, 23), label, 13, SOFT, -1.0, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(plaque.position + Vector2(20 + _wide(label, 13), 25), number, 22, AMBER, -1.0, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(plaque.position + Vector2(0, 25), left, 20, WHITE, plaque.size.x - 14, HORIZONTAL_ALIGNMENT_RIGHT, true)
	UI.skull(_bake.ink, plaque.position + Vector2(plaque.size.x - 26 - _wide(left, 20), 18), 8.0, SOFT, UI.INK)
	var done := 1.0 - float(info["left"]) / maxf(1.0, _wave_total)
	_bake.ink.draw_rect(Rect2(plaque.position + Vector2(12, 30), Vector2(plaque.size.x - 24, 2)), UI.INK)
	_bake.ink.draw_rect(Rect2(plaque.position + Vector2(12, 30), Vector2((plaque.size.x - 24) * done, 2)), UI.GREEN)
	if info.get("boss", 0.0) > 0.0:
		_text(Vector2(w * 0.5 - 150, 60), Txt.t("boss"), 13, Color("f07a5c"), 300, HORIZONTAL_ALIGNMENT_CENTER, true)
		_bar(Rect2(w * 0.5 - 130, 66, 260, 6), info["boss"], info["boss"], Color("c8342c"), 10)


func _purse_parts() -> Array:
	var parts := [["token", str(info.get("tokens", 0)), UI.FAMILY["undead"], 16], ["coin", str(info.get("cash", 0)), WHITE, 18]]
	if not touching:
		parts.append(["", str(info.get("clock", "")), SOFT, 13])
	return parts


func _purse_wide() -> float:
	var wide := 14.0
	for part in _purse_parts():
		wide += _wide(part[1], part[3]) + (36.0 if part[0] != "" else 14.0)
	return wide


## Satu baris di kanan atas: waktu (hanya PC), koin, lalu token.
func _draw_purse() -> void:
	var parts := _purse_parts()
	var purse := _purse_at(_purse_wide())
	var x := purse.end.x - 14.0
	_bake.ink.draw_style_box(_glass, purse)
	for part in parts:
		x -= _wide(part[1], part[3])
		_text(Vector2(x, purse.position.y + 16 + part[3] * 0.36), part[1], part[3], part[2], -1.0, HORIZONTAL_ALIGNMENT_LEFT, true)
		if part[0] == "coin":
			UI.coin(_bake.ink, Vector2(x - 13, purse.position.y + 16), 7.5)
		elif part[0] == "token":
			UI.token(_bake.ink, Vector2(x - 13, purse.position.y + 16), 7.5)
		x -= 36.0


func _draw_life(_w: float) -> void:
	var h := size.y
	var life := _life()
	var low := _hp <= 30.0
	_bake.ink.draw_style_box(_glass, life)
	var tint := RED.lightened(0.18 + 0.18 * sin(Time.get_ticks_msec() * 0.012)) if low else WHITE
	UI.icon(_bake.ink, "heal", life.position + Vector2(20, 19), 7.0, tint)
	_text(life.position + Vector2(33, 27), str(int(ceil(_hp))), 22, tint, 44, HORIZONTAL_ALIGNMENT_LEFT, true)
	var line := life.position + Vector2(80, 14)
	var long := life.size.x - 94 - (SKILL_WIDE - 6.0 if touching and info.has("skill") else 0.0)
	_bar(Rect2(line, Vector2(long, 8)), _hp / _max, _ghost / _max, RED if low else Color("8cc044"), 4)
	# Petunjuk tombol hanya muncul saat bersiap.
	if not touching and info.has("view") and not info.has("wave_no") and info.has("hint"):
		_text(Vector2(16, h - 62), Txt.t("hud.view_" + info["view"]), 13, WHITE, -1.0, HORIZONTAL_ALIGNMENT_LEFT, true)


## Kartu senjata: nama, garis skill, lalu rak empat tahap di PC.
func _draw_arm() -> void:
	if info.get("weapon", "") == "" or touching:
		return
	var arm := _arm()
	_bake.ink.draw_style_box(_glass, arm)
	var title: String = info["weapon"].to_upper()
	var px := 15
	while px > 10 and _wide(title, px) > arm.size.x - 66:
		px -= 1
	_text(arm.position + Vector2(10, 20), title, px, WHITE, -1.0, HORIZONTAL_ALIGNMENT_LEFT, true)
	if info.has("owned"):
		_rack(Rect2(arm.position + Vector2(7, 33), Vector2(arm.size.x - 14, 27)))


## Rak senjata: nomor tombol, yang dipakai perunggu bertepi emas, tahap berikutnya menampilkan harga.
func _rack(area: Rect2) -> void:
	var ids: Array = Cfg.TIERS
	var step := (area.size.x + 4.0) / ids.size()
	var tier: int = info.get("tier_no", 0)
	for i in ids.size():
		var cell := Rect2(area.position + Vector2(step * i, 0), Vector2(step - 4, area.size.y))
		var used: bool = info["slot"] == ids[i]
		var has: bool = info["owned"].has(ids[i])
		var ink := WHITE if used else Color(1, 1, 1, 0.85 if has else 0.25)
		UI.chip(_bake.ink, cell, Color("7d5423") if used else Color(UI.INK, 0.55), 3, 1, AMBER if used else UI.INK)
		if not has and i == tier + 1 and info.has("price"):
			UI.coin(_bake.ink, cell.position + Vector2(10, 14), 4.5)
			_text(cell.position + Vector2(17, 18), str(info["price"]), 12, SOFT, -1.0, HORIZONTAL_ALIGNMENT_LEFT, true)
			continue
		_text(cell.position + Vector2(4, 11), str(i + 1), 9, ink, -1.0, HORIZONTAL_ALIGNMENT_LEFT, true)
		var id: String = info["arsenal"][ids[i]]
		UI.gun(_bake.ink, cell.get_center() + Vector2(3.0 - UI.gun_width(id) * 0.19, -3.0), id, 0.38, ink)
