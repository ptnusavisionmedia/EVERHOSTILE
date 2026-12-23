extends Control
## Panel tempur: wave, tim, HP, stamina, koin, dan senjata. Digambar ulang hanya
## saat datanya berubah.

const AMBER := Color("ffae38")
const RED := Color("e0413a")
const SOFT := Color("aab3c0")
const WHITE := Color("f2f4f6")
const GLASS := Color(0.035, 0.045, 0.065, 0.72)

var info := {}
var touching := false
var _bold: FontVariation
var _hp := 0.0            # HP yang tergambar, menyusul nilai asli
var _ghost := 0.0         # jejak HP yang baru hilang
var _stamina := 0.0
var _seen := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bold = FontVariation.new()
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 0.9


func feed(data: Dictionary, touch_mode: bool, delta: float) -> void:
	info = data
	touching = touch_mode
	visible = not data.is_empty()
	if not visible:
		return
	var target: float = data.get("hp", 0)
	_hp = lerpf(_hp, target, minf(1.0, delta * 14.0)) if absf(_hp - target) > 0.3 else target
	_ghost = maxf(_hp, _ghost - delta * 45.0)
	_stamina = data.get("stamina", 0.0)
	var low := target > 0.0 and target <= 30.0
	var now := "%d|%d|%d|%s|%s" % [int(_hp * 2), int(_ghost * 2), int(_stamina), size, touching]
	for key in ["wave_no", "left", "title", "clock", "cash", "weapon", "tier", "boss", "squad"]:
		now += "|" + str(data.get(key, ""))
	if low:
		now += str(Time.get_ticks_msec() / 60)
	if now != _seen:
		_seen = now
		queue_redraw()


## Panel kaca bersudut potong dengan garis aksen.
func _glass(r: Rect2, accent: Color, cut := 10.0) -> void:
	var a := r.position
	var b := r.end
	var shape := PackedVector2Array([a + Vector2(cut, 0), Vector2(b.x, a.y), Vector2(b.x, b.y - cut), b - Vector2(cut, 0), Vector2(a.x, b.y), a + Vector2(0, cut)])
	draw_colored_polygon(shape, GLASS)
	shape.append(shape[0])
	draw_polyline(shape, Color(1, 1, 1, 0.10), 1.0, true)
	draw_line(a + Vector2(cut, 0), a + Vector2(cut + minf(54.0, r.size.x * 0.4), 0), accent, 2.0)


func _text(at: Vector2, text: String, px: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, bold := false) -> void:
	var font: Font = _bold if bold else ThemeDB.fallback_font
	draw_string(font, at + Vector2(1, 1.5), text, align, width, px, Color(0, 0, 0, 0.6))
	draw_string(font, at, text, align, width, px, color)


## Batang miring berisi ruas.
func _bar(r: Rect2, value: float, trail: float, color: Color, parts: int) -> void:
	var lean := r.size.y * 0.5
	var quad := func(from: float, to: float) -> PackedVector2Array:
		var x0 := r.position.x + r.size.x * from
		var x1 := r.position.x + r.size.x * to
		return PackedVector2Array([Vector2(x0 + lean, r.position.y), Vector2(x1 + lean, r.position.y), Vector2(x1, r.end.y), Vector2(x0, r.end.y)])
	draw_colored_polygon(quad.call(0.0, 1.0), Color(0, 0, 0, 0.55))
	if trail > value + 0.004:
		draw_colored_polygon(quad.call(value, trail), Color(1, 0.85, 0.6, 0.75))
	if value > 0.004:
		draw_colored_polygon(quad.call(0.0, value), color)
		var top: PackedVector2Array = quad.call(0.0, value)
		draw_line(top[0], top[1], Color(1, 1, 1, 0.35), 1.5)
	for i in range(1, parts):
		var x := r.position.x + r.size.x * i / parts
		draw_line(Vector2(x + lean, r.position.y), Vector2(x, r.end.y), Color(0, 0, 0, 0.55), 1.5)


func _coin(c: Vector2, r: float) -> void:
	draw_circle(c, r, Color("8a5a12"), true, -1.0, true)
	draw_circle(c, r * 0.86, Color("ffc23d"), true, -1.0, true)
	draw_circle(c, r * 0.58, Color("e39a1e"), true, -1.0, true)


func _gun(at: Vector2, tier: int, s: float) -> void:
	var shapes: Array = [
		[[0, 0, 40, 0, 40, 9, 17, 9, 15, 13, 13, 26, 3, 26, 5, 9, 0, 9]],
		[[0, 3, 16, 0, 78, 0, 78, 5, 30, 8, 24, 12, 20, 9, 2, 17], [38, 7, 62, 7, 62, 12, 38, 12]],
		[[0, 4, 18, 2, 24, 0, 56, 0, 58, 3, 84, 3, 84, 6, 58, 7, 56, 10, 44, 10, 47, 24, 39, 24, 35, 10, 28, 10, 25, 20, 19, 20, 20, 9, 2, 14], [30, -5, 46, -5, 46, -1, 30, -1]],
		[[0, 0, 26, 0, 26, 18, 0, 18], [28, 1, 88, 1, 88, 5, 28, 5], [28, 7, 88, 7, 88, 11, 28, 11], [28, 13, 88, 13, 88, 17, 28, 17], [8, -9, 24, -9, 24, -6, 11, -6, 11, 0, 8, 0], [46, 0, 50, 0, 50, 18, 46, 18]],
	]
	for flat in shapes[clampi(tier, 0, 3)]:
		var pts := PackedVector2Array()
		for i in range(0, flat.size(), 2):
			pts.append(at + Vector2(flat[i], flat[i + 1]) * s)
		draw_colored_polygon(pts, WHITE)


func _draw() -> void:
	var w := size.x
	var h := size.y
	# Wave di tengah atas.
	# Di layar sentuh lebih sempit agar tidak menutupi tombol SKIP dan UPGRADE.
	var wide := 260.0 if touching else 340.0
	var plaque := Rect2(w / 2 - wide / 2, 8, wide, 54)
	_glass(plaque, AMBER)
	draw_line(Vector2(plaque.end.x - 64, plaque.end.y), Vector2(plaque.end.x - 10, plaque.end.y), AMBER, 2.0)
	if info.has("wave_no"):
		_text(plaque.position + Vector2(18, 22), "WAVE", 13, SOFT)
		_text(plaque.position + Vector2(18, 46), str(info["wave_no"]), 26, AMBER, -1.0, HORIZONTAL_ALIGNMENT_LEFT, true)
		_text(plaque.position + Vector2(90, 22), "IBLIS TERSISA", 13, SOFT, wide - 108, HORIZONTAL_ALIGNMENT_RIGHT)
		_text(plaque.position + Vector2(90, 46), str(info["left"]), 26, WHITE, wide - 108, HORIZONTAL_ALIGNMENT_RIGHT, true)
	else:
		_text(plaque.position + Vector2(0, 36), info.get("title", ""), 24, WHITE, plaque.size.x, HORIZONTAL_ALIGNMENT_CENTER, true)
	if info.get("boss", 0.0) > 0.0:
		_text(Vector2(w / 2 - 170, 82), "RAJA IBLIS", 14, Color("ff6a7d"), 340, HORIZONTAL_ALIGNMENT_CENTER, true)
		_bar(Rect2(w / 2 - 170, 88, 336, 12), info["boss"], info["boss"], Color("c22a56"), 8)
	# Waktu dan koin di kanan atas.
	var purse := Rect2(w - 150, 8, 138, 54)
	_glass(purse, AMBER)
	_text(purse.position + Vector2(0, 20), info.get("clock", ""), 14, SOFT, purse.size.x - 14, HORIZONTAL_ALIGNMENT_RIGHT)
	_coin(purse.position + Vector2(24, 36), 9.0)
	_text(purse.position + Vector2(0, 44), str(info.get("cash", 0)), 22, WHITE, purse.size.x - 14, HORIZONTAL_ALIGNMENT_RIGHT, true)
	# Tim di kiri atas.
	var y := 8.0
	for mate in info.get("squad", []):
		var row := Rect2(12, y, 178, 28)
		draw_rect(row, Color(0.035, 0.045, 0.065, 0.6))
		draw_rect(Rect2(row.position, Vector2(3, row.size.y)), mate["color"])
		var alive: bool = mate["note"] == ""
		_text(row.position + Vector2(11, 15), mate["name"], 13, WHITE if alive else SOFT, 112)
		_text(row.position + Vector2(0, 15), str(mate["hp"]) if alive else mate["note"], 13, WHITE if alive else RED, row.size.x - 8, HORIZONTAL_ALIGNMENT_RIGHT)
		draw_rect(Rect2(row.position + Vector2(11, 20), Vector2(159, 4)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(row.position + Vector2(11, 20), Vector2(159.0 * clampf(mate["hp"] / 100.0, 0, 1), 4)), Color("6fcf7a") if mate["hp"] > 35 else RED)
		y += 31.0
	# HP dan stamina.
	var life := Rect2(w * 0.5 - 150, h - 154, 300, 58) if touching else Rect2(12, h - 74, 312, 62)
	var low := _hp <= 30.0
	_glass(life, RED)
	var beat := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.012) if low else 1.0
	var c := life.position + Vector2(24, life.size.y * 0.42)
	draw_rect(Rect2(c - Vector2(3.5, 10), Vector2(7, 20)), RED * Color(1, 1, 1, beat))
	draw_rect(Rect2(c - Vector2(10, 3.5), Vector2(20, 7)), RED * Color(1, 1, 1, beat))
	_text(life.position + Vector2(42, 34), str(int(ceil(_hp))), 27, WHITE if not low else Color("ff8a80"), 54, HORIZONTAL_ALIGNMENT_LEFT, true)
	_bar(Rect2(life.position + Vector2(98, 14), Vector2(life.size.x - 118, 18)), _hp / 100.0, _ghost / 100.0, RED * Color(beat, beat, beat), 5)
	_bar(Rect2(life.position + Vector2(98, 40), Vector2(life.size.x - 118, 7)), _stamina / 100.0, 0.0, AMBER, 1)
	# Senjata.
	var tier: int = info.get("tier_no", 0)
	var arm := Rect2(w - 232, 102, 220, 56) if touching else Rect2(w - 252, h - 74, 240, 62)
	_glass(arm, AMBER)
	if info.get("weapon", "") != "":
		_text(arm.position + Vector2(16, 26), info["weapon"].to_upper(), 19, WHITE, 116, HORIZONTAL_ALIGNMENT_LEFT, true)
		for i in 4:
			draw_rect(Rect2(arm.position + Vector2(16 + i * 24, 38), Vector2(20, 5)), AMBER if i <= tier else Color(1, 1, 1, 0.16))
		if info["weapon"] != "Pisau":
			_gun(arm.position + Vector2(arm.size.x - 104, 22), info.get("gun", tier), 1.0)
