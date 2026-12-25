extends Control
## Panel tempur: wave, tim, HP, stamina, koin, dan senjata. Digambar ulang hanya
## saat datanya berubah.

const UI := preload("res://scripts/ui/ui_kit.gd")
const AMBER := UI.AMBER
const RED := UI.RED
const SOFT := UI.SOFT
const WHITE := UI.WHITE
## Warna tiap skill, sama dengan cahaya senjatanya.
const SKILL_TINT := {"rockets": Color("ff9a3c"), "kraken": Color("3cc8ff"), "souls": Color("b27bff")}
const CALL_TIME := 1.5

var info := {}
var touching := false
var _bold: Font
var _glass: StyleBox
var _wave := 0
var _wave_total := 1.0    # iblis terbanyak yang terlihat pada wave ini
var _hp := 0.0            # HP yang tergambar, menyusul nilai asli
var _ghost := 0.0         # jejak HP yang baru hilang
var _stamina := 0.0
var _seen := ""
## Nama skill dan pengisinya digambar terpisah supaya gerakannya tidak menggambar ulang seluruh HUD.
var _banner: Control
var _meter: Control
var _call := ""            # skill yang namanya sedang ditampilkan besar
var _call_time := 0.0
var _meter_seen := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bold = UI.font(true, 1)
	_glass = UI.box("glass")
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
	var target: float = data.get("hp", 0)
	_hp = lerpf(_hp, target, minf(1.0, delta * 14.0)) if absf(_hp - target) > 0.3 else target
	_ghost = maxf(_hp, _ghost - delta * 45.0)
	_stamina = data.get("stamina", 0.0)
	var low := target > 0.0 and target <= 30.0
	var now := "%d|%d|%d|%s|%s|%s" % [int(_hp * 2), int(_ghost * 2), int(_stamina), size, touching, Txt.lang]
	for key in ["wave_no", "left", "title", "clock", "cash", "weapon", "tier_no", "slot", "arsenal", "boss", "squad", "auto_fire"]:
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
		_meter.position = Vector2(size.x - 236, 168) if touching else Vector2(size.x - 272, size.y - 156)
		_meter.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.014) if full else 1.0
	if _call_time > 0.0:
		_call_time = maxf(0.0, _call_time - delta)
		var t := CALL_TIME - _call_time
		_banner.position = Vector2(size.x * 0.5, size.y * 0.335)
		_banner.scale = Vector2.ONE * lerpf(1.35, 1.0, smoothstep(0.0, 0.16, t))
		_banner.modulate.a = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(CALL_TIME - 0.4, CALL_TIME, t))
		_banner.visible = _call_time > 0.0


## Nama skill besar di atas layar saat skill keluar.
func announce(key: String) -> void:
	_call = key
	_call_time = CALL_TIME
	_banner.queue_redraw()


func _line(on: Control, at: Vector2, text: String, px: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, bold := true) -> void:
	var font: Font = _bold if bold else ThemeDB.fallback_font
	on.draw_string(font, at + Vector2(1, 1.5), text, align, width, px, Color(0, 0, 0, 0.7))
	on.draw_string(font, at, text, align, width, px, color)


func _draw_meter() -> void:
	if not info.has("skill"):
		return
	var r := Vector2(224 if touching else 256, 30)
	var tint: Color = SKILL_TINT[info["skill"]]
	var value: float = clampf(info["charge"], 0.0, 1.0)
	var full := value >= 1.0
	_meter.draw_rect(Rect2(Vector2.ZERO, r), Color(0.05, 0.06, 0.08, 0.8))
	_meter.draw_rect(Rect2(0, 0, 3, r.y), tint)
	_line(_meter, Vector2(12, 16), Txt.t("skill." + str(info["skill"])), 13, tint if full else WHITE)
	_line(_meter, Vector2(0, 16), Txt.t("skill.ready") if full else "%d%%" % int(value * 100.0), 12, tint if full else SOFT, r.x - 10, HORIZONTAL_ALIGNMENT_RIGHT, full)
	_meter.draw_rect(Rect2(12, 21, r.x - 22, 4), Color(1, 1, 1, 0.14))
	_meter.draw_rect(Rect2(12, 21, (r.x - 22) * value, 4), tint)


## Digambar sekali di sekitar titik nol; gerak dan pudarnya dari skala dan modulate.
func _draw_banner() -> void:
	if _call == "":
		return
	var tint: Color = SKILL_TINT[_call]
	var label := Txt.t("skill." + _call).to_upper()
	var half := _bold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x * 0.5
	for side in [-1.0, 1.0]:
		_banner.draw_line(Vector2(side * (half + 18.0), -10), Vector2(side * (half + 88.0), -10), tint * Color(1, 1, 1, 0.8), 2.0)
	_line(_banner, Vector2(-half, 0), label, 30, tint.lightened(0.35))


func _text(at: Vector2, text: String, px: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, bold := false) -> void:
	var font: Font = _bold if bold else ThemeDB.fallback_font
	draw_string(font, at + Vector2(1, 1.5), text, align, width, px, Color(0, 0, 0, 0.6))
	draw_string(font, at, text, align, width, px, color)


## Batang dengan jejak nilai yang baru hilang.
func _bar(r: Rect2, value: float, trail: float, color: Color, parts: int) -> void:
	draw_rect(r.grow(1.0), Color(0, 0, 0, 0.6))
	draw_rect(r, Color(1, 1, 1, 0.08))
	if trail > value + 0.004:
		draw_rect(Rect2(r.position, Vector2(r.size.x * trail, r.size.y)), Color(1, 0.85, 0.6, 0.75))
	if value > 0.004:
		var fill := Rect2(r.position, Vector2(r.size.x * value, r.size.y))
		draw_rect(fill, color.darkened(0.22))
		draw_rect(Rect2(fill.position, Vector2(fill.size.x, fill.size.y * 0.5)), color)
	for i in range(1, parts):
		var x := r.position.x + r.size.x * i / parts
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(0, 0, 0, 0.45), 1.5)


func _draw() -> void:
	var w := size.x
	var h := size.y
	# Wave di tengah atas; di layar sentuh lebih sempit agar tidak menutupi tombol.
	var wide := 260.0 if touching else 360.0
	var plaque := Rect2(w / 2 - wide / 2, 8, wide, 58)
	draw_style_box(_glass, plaque)
	if info.has("wave_no"):
		var shift: float = _bold.get_string_size(Txt.t("hud.wave"), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 26
		_text(plaque.position + Vector2(18, 39), Txt.t("hud.wave"), 17, SOFT, -1.0, HORIZONTAL_ALIGNMENT_LEFT, true)
		_text(plaque.position + Vector2(shift, 41), str(info["wave_no"]), 34, AMBER, -1.0, HORIZONTAL_ALIGNMENT_LEFT, true)
		var number := str(info["left"])
		_text(plaque.position + Vector2(0, 41), number, 30, WHITE, wide - 18, HORIZONTAL_ALIGNMENT_RIGHT, true)
		var room: float = _bold.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 28
		_text(plaque.position + Vector2(0, 38), Txt.t("hud.left"), 12, SOFT, wide - room, HORIZONTAL_ALIGNMENT_RIGHT)
		# Garis kemajuan wave.
		var done := 1.0 - float(info["left"]) / maxf(1.0, _wave_total)
		draw_rect(Rect2(plaque.position + Vector2(18, 50), Vector2(wide - 36, 3)), Color(1, 1, 1, 0.14))
		draw_rect(Rect2(plaque.position + Vector2(18, 50), Vector2((wide - 36) * done, 3)), AMBER)
	else:
		_text(plaque.position + Vector2(0, 39), info.get("title", ""), 26, WHITE, plaque.size.x, HORIZONTAL_ALIGNMENT_CENTER, true)
	if info.get("boss", 0.0) > 0.0:
		_text(Vector2(w / 2 - 190, 88), Txt.t("boss"), 17, Color("ff7a70"), 380, HORIZONTAL_ALIGNMENT_CENTER, true)
		_bar(Rect2(w / 2 - 190, 94, 380, 9), info["boss"], info["boss"], Color("d8332f"), 10)
	# Waktu dan koin di kanan atas.
	var purse := Rect2(w - 156, 8, 144, 58)
	draw_style_box(_glass, purse)
	_text(purse.position + Vector2(0, 21), info.get("clock", ""), 14, SOFT, purse.size.x - 16, HORIZONTAL_ALIGNMENT_RIGHT)
	UI.coin(self, purse.position + Vector2(26, 36), 10.0)
	_text(purse.position + Vector2(0, 48), str(info.get("cash", 0)), 26, WHITE, purse.size.x - 16, HORIZONTAL_ALIGNMENT_RIGHT, true)
	# Tim di kiri atas.
	var y := 8.0
	for mate in info.get("squad", []):
		var row := Rect2(12, y, 184, 30)
		draw_rect(row, Color(0.05, 0.06, 0.08, 0.72))
		draw_rect(Rect2(row.position, Vector2(3, row.size.y)), mate["color"])
		var alive: bool = mate["note"] == ""
		_text(row.position + Vector2(12, 17), mate["name"], 13, WHITE if alive else SOFT, 112)
		_text(row.position + Vector2(0, 17), str(mate["hp"]) if alive else mate["note"], 14, WHITE if alive else RED, row.size.x - 9, HORIZONTAL_ALIGNMENT_RIGHT, true)
		draw_rect(Rect2(row.position + Vector2(12, 23), Vector2(163, 3)), Color(1, 1, 1, 0.14))
		draw_rect(Rect2(row.position + Vector2(12, 23), Vector2(163.0 * clampf(mate["hp"] / 100.0, 0, 1), 3)), UI.GREEN if mate["hp"] > 35 else RED)
		y += 34.0
	# HP dan stamina.
	var life := Rect2(w * 0.5 - 160, h * 0.863 - 64, 320, 60) if touching else Rect2(12, h - 78, 340, 66)
	var low := _hp <= 30.0
	draw_style_box(_glass, life)
	var beat := 0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.012) if low else 1.0
	var tint := (RED if low else WHITE) * Color(1, 1, 1, beat)
	UI.icon(self, "heal", life.position + Vector2(28, life.size.y * 0.5), 10.0, tint)
	_text(life.position + Vector2(48, life.size.y * 0.5 + 14), str(int(ceil(_hp))), 38, tint, 66, HORIZONTAL_ALIGNMENT_LEFT, true)
	var line := life.position + Vector2(118, life.size.y * 0.5 - 13)
	_bar(Rect2(line, Vector2(life.size.x - 138, 14)), _hp / 100.0, _ghost / 100.0, RED if low else Color("e9edf1"), 4)
	_bar(Rect2(line + Vector2(0, 22), Vector2(life.size.x - 138, 4)), _stamina / 100.0, 0.0, AMBER, 1)
	if not touching and info.has("auto_fire"):
		var on: bool = info["auto_fire"]
		var chip := Rect2(12, h - 112, 340, 28)
		draw_rect(chip, Color(0.05, 0.06, 0.08, 0.78))
		draw_rect(Rect2(chip.position, Vector2(4, chip.size.y)), AMBER if on else SOFT)
		_text(chip.position + Vector2(16, 19), Txt.t("hud.fire_on" if on else "hud.fire_off"), 14, AMBER if on else WHITE, -1.0, HORIZONTAL_ALIGNMENT_LEFT, true)
	if not touching and info.has("owned"):
		_rack(Rect2(w - 272, h - 122, 260, 38))
	# Senjata.
	var tier: int = info.get("tier_no", 0)
	var arm := Rect2(w - 236, 104, 224, 60) if touching else Rect2(w - 272, h - 78, 260, 66)
	draw_style_box(_glass, arm)
	if info.get("weapon", "") != "":
		var melee: bool = info.get("melee", false)
		var shape: String = info["gun"]
		var gun_wide: float = 60.0 if melee else UI.gun_width(shape)
		var title: String = info["weapon"].to_upper()
		var px := 24
		# Nama panjang dikecilkan supaya tidak menabrak gambar senjata.
		while px > 11 and _bold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > arm.size.x - gun_wide - 46:
			px -= 1
		_text(arm.position + Vector2(18, 34), title, px, WHITE, -1.0, HORIZONTAL_ALIGNMENT_LEFT, true)
		for i in 4:
			draw_rect(Rect2(arm.position + Vector2(18 + i * 25, 44), Vector2(21, 4)), AMBER if i <= tier else Color(1, 1, 1, 0.18))
		var at := arm.position + Vector2(arm.size.x - 18 - (88.0 if melee else UI.gun_width(shape)), arm.size.y * 0.5 - 9)
		if melee:
			UI.icon(self, "knife", at + Vector2(66, 9), 20.0, WHITE)
		else:
			UI.gun(self, at, shape, 1.0, WHITE)


## Rak senjata di PC: nomor tombol, yang dimiliki terang, yang dipakai bergaris kuning.
func _rack(area: Rect2) -> void:
	var ids: Array = Cfg.SLOTS
	var step := area.size.x / ids.size()
	for i in ids.size():
		var cell := Rect2(area.position + Vector2(step * i, 0), Vector2(step - 4, area.size.y))
		var used: bool = info["slot"] == ids[i]
		var has: bool = ids[i] == "knife" or info["owned"].has(ids[i])
		var ink := AMBER if used else Color(1, 1, 1, 0.85 if has else 0.22)
		draw_rect(cell, Color(0.05, 0.06, 0.08, 0.78 if has else 0.5))
		if used:
			draw_rect(Rect2(cell.position + Vector2(0, cell.size.y - 3), Vector2(cell.size.x, 3)), AMBER)
		_text(cell.position + Vector2(4, 13), str(i + 1), 11, ink, -1.0, HORIZONTAL_ALIGNMENT_LEFT, true)
		if ids[i] == "knife":
			UI.icon(self, "knife", cell.get_center() + Vector2(2, 1), 10.0, ink)
		else:
			var id: String = info["arsenal"][ids[i]]
			UI.gun(self, cell.get_center() + Vector2(2.0 - UI.gun_width(id) * 0.2, 0), id, 0.4, ink)
