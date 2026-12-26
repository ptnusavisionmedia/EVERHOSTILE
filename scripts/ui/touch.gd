extends Control
## Kontrol dua jempol. Tiap jari diberi satu peran sampai diangkat.

signal pressed(action: String)
signal released(action: String)

## sudut acuan (0..1), geseran dari sudut itu dalam dp, ukuran dalam dp, kunci teks.
## Ditempel ke sudut supaya jaraknya ke jempol sama di HP pendek, HP panjang, dan tablet.
const DEFS := {
	"stick": [Vector2(0, 1), Vector2(100, -100), Vector2(136, 136), ""],
	"fire": [Vector2(1, 1), Vector2(-84, -88), Vector2(92, 92), "touch.fire"],
	"fire_left": [Vector2(0, 1), Vector2(56, -208), Vector2(56, 56), "touch.fire"],
	"ads": [Vector2(1, 1), Vector2(-50, -178), Vector2(56, 56), "touch.ads"],
	"interact": [Vector2(1, 1), Vector2(-174, -118), Vector2(60, 60), "touch.interact"],
	"sprint": [Vector2(1, 1), Vector2(-160, -42), Vector2(54, 54), "touch.sprint"],
	"pistol": [Vector2(0.5, 1), Vector2(0, -27), Vector2(68, 40), "touch.pistol"],
	"shotgun": [Vector2(0.5, 1), Vector2(0, -27), Vector2(68, 40), "touch.shotgun"],
	"rifle": [Vector2(0.5, 1), Vector2(0, -27), Vector2(68, 40), "touch.rifle"],
	"minigun": [Vector2(0.5, 1), Vector2(0, -27), Vector2(68, 40), "touch.minigun"],
	"shop": [Vector2(1, 1), Vector2(-192, -184), Vector2(58, 58), "touch.shop"],
	"ready": [Vector2(0.5, 1), Vector2(0, -134), Vector2(72, 72), "touch.ready"],
	"spec_prev": [Vector2(0.5, 1), Vector2(-72, -60), Vector2(58, 58), "<"],
	"spec_next": [Vector2(0.5, 1), Vector2(72, -60), Vector2(58, 58), ">"],
	"upgrade": [Vector2(1, 1), Vector2(-124, -184), Vector2(60, 60), "touch.upgrade"],
	"skip": [Vector2(1, 0), Vector2(-138, 30), Vector2(46, 46), "touch.skip"],
	"view": [Vector2(1, 0), Vector2(-84, 30), Vector2(46, 46), "touch.view"],
	"menu": [Vector2(1, 0), Vector2(-30, 30), Vector2(46, 46), "touch.menu"],
}
const SLOT_GAP := 72.0               # jarak antar kotak senjata, dp
const TOP_ROW := ["skip", "view", "menu"]

const UI := preload("res://scripts/ui/ui_kit.gd")
const Baked := preload("res://scripts/ui/baked.gd")
const Fit := preload("res://scripts/ui/fit.gd")

var enabled := false
var editing := false
var blocked := false                 # panel terbuka
var layout := {}                     # nama -> [x, y]
var size_scale := 1.0
var opacity := 0.6
var left_handed := false
var floating_stick := false
var safe := Rect2()
var labels := {}                     # label kontekstual
var arsenal := Cfg.arsenal({})       # senjata untuk tiap tombol kelas
var glowing := {}                    # tombol yang sedang menyala
var shown := {"stick": true, "menu": true}

var move_vector := Vector2.ZERO
var aim_vector := Vector2.ZERO     # arah bidik di layar, nol = bantuan bidik
var _aim_start := {}
var stick_sprint := false
var firing := false                  # tembak otomatis: sekali ketuk nyala, ketuk lagi berhenti
var running := false                 # tombol lari: sama, ketuk nyala dan ketuk mati
var _stops := {}                     # id jari yang, bila diangkat tanpa digeser, mematikan tembakan
var look_mode := false             # first person: geseran sisi kanan memutar kamera
var _look := Vector2.ZERO          # geseran yang belum diambil, dalam dp
var _last := {}                    # id -> posisi jari terakhir

var _fingers := {}                   # id -> peran
var _stick_center := Vector2.ZERO
var _held := {}
var _base: Control                   # lingkaran stik dan kenopnya: digeser, tidak digambar ulang
var _knob: Control
var _seen := 0
var _bake := Baked.new()
var _drawn: Array = []                # tombol yang tergambar, urut petaknya


func _init() -> void:
	add_child(_bake)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = Baked.material()
	_bake.paint = _paint
	_base = Control.new()
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base.draw.connect(_draw_base)
	add_child(_base)
	_knob = Control.new()
	_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_knob.draw.connect(_draw_knob)
	add_child(_knob)


## Dipanggil tiap frame. Menggambar ulang semua tombol memakan sekitar 7 ms di HP,
## jadi hanya dilakukan bila ada yang benar-benar berubah.
func refresh() -> void:
	# Gugur atau tumbang: tombol tembak hilang, jadi tembakan otomatis ikut mati.
	if firing and not shown.get("fire", false):
		firing = false
	var now := hash([enabled, blocked, editing, shown, glowing, labels, arsenal, _held, firing, running, layout, opacity, left_handed, floating_stick,
		size_scale, safe, get_viewport_rect().size, dp(), Txt.lang])
	if now != _seen:
		_seen = now
		queue_redraw()
		_base.queue_redraw()
		_knob.queue_redraw()
	_place_knob()


func _stick_at() -> Vector2:
	return _stick_center if floating_stick and _fingers.values().has("stick") else center_of("stick")


func _place_knob() -> void:
	_knob.visible = enabled and not blocked and (shown.get("stick", false) or editing)
	_base.visible = _knob.visible
	_base.position = _stick_at()
	_knob.position = _stick_at() + move_vector * radius_of("stick") * 0.7


func _draw_base() -> void:
	var r := radius_of("stick")
	var u := dp()
	_base.draw_circle(Vector2.ZERO, r, Color(0.05, 0.045, 0.04, opacity * 0.42), true, -1.0, true)
	_base.draw_arc(Vector2.ZERO, r, 0, TAU, 56, Color(1, 1, 1, opacity * 0.45), 1.6 * u, true)
	for n in 4:
		var d := Vector2.RIGHT.rotated(n * PI / 2)
		_base.draw_line(d * r * 0.80, d * r * 0.90, Color(1, 1, 1, opacity * 0.7), 1.6 * u, true)


func _draw_knob() -> void:
	var r := radius_of("stick")
	_knob.draw_circle(Vector2.ZERO, r * 0.36, Color(1, 1, 1, opacity * 0.75), true, -1.0, true)
	_knob.draw_arc(Vector2.ZERO, r * 0.36, 0, TAU, 40, Color(0.90, 0.66, 0.22, minf(1.0, opacity + 0.2)), r * 0.05, true)


func dp() -> float:
	var window := Vector2(get_window().size)
	return Fit.unit(window, get_viewport_rect().size) * Fit.reach(window) * size_scale


func center_of(id: String) -> Vector2:
	var half := half_of(id)
	var p: Vector2
	if layout.has(id):
		p = safe.position + safe.size * Vector2(layout[id][0], layout[id][1])
	else:
		p = safe.position + safe.size * (DEFS[id][0] as Vector2) + (DEFS[id][1] as Vector2) * dp()
		if id in Cfg.TIERS:
			# Kotak senjata selalu berjajar di tengah, berapa pun yang dimiliki.
			var row: Array = Cfg.TIERS.filter(func(t): return shown.get(t, false) or editing or t == id)
			p.x += (row.find(id) - (row.size() - 1) * 0.5) * SLOT_GAP * dp()
	if _mirrored(id):
		p.x = safe.position.x * 2.0 + safe.size.x - p.x
	return p.clamp(safe.position + half, safe.end - half)


## Mode kidal menukar sisi kontrol jempol; baris atas dan kotak senjata tetap.
func _mirrored(id: String) -> bool:
	return left_handed and not id in TOP_ROW and not id in Cfg.TIERS


func half_of(id: String) -> Vector2:
	return (DEFS[id][2] as Vector2) * dp() * 0.5


func radius_of(id: String) -> float:
	return half_of(id).x


## Kotak yang ditempati satu tombol, untuk panel lain yang harus menghindarinya.
func rect_of(id: String) -> Rect2:
	var half := half_of(id)
	return Rect2(center_of(id) - half, half * 2.0)


## Batas atas deretan kotak senjata (dasar panel HP).
func dock() -> float:
	var top := safe.end.y - 6.0 * dp()
	for id in Cfg.TIERS:
		if shown.get(id, false) and not layout.has(id):
			top = minf(top, rect_of(id).position.y - 5.0 * dp())
	return top


func held(action: String) -> bool:
	if action.begins_with("fire"):
		return firing
	if action == "sprint":
		return running
	return _held.get(action, 0) > 0


## Geseran kamera sejak pemanggilan terakhir (dp).
func take_look() -> Vector2:
	var out := _look
	_look = Vector2.ZERO
	return out


func release_all() -> void:
	_look = Vector2.ZERO
	_last.clear()
	for id in _fingers:
		var role: String = _fingers[id]
		if role.begins_with("btn:") or role == "fire" or role == "fire_left":
			released.emit(role.trim_prefix("btn:"))
		_fingers[id] = "ignore"
	_held.clear()
	_stops.clear()
	firing = false
	running = false
	move_vector = Vector2.ZERO
	aim_vector = Vector2.ZERO
	stick_sprint = false
	queue_redraw()


func _button_at(pos: Vector2) -> String:
	var best := ""
	var best_d := 1.0
	var least := 22.0 * dp()         # bidang sentuh paling kecil 44 dp
	for id in DEFS:
		if id == "stick" or not (shown.get(id, false) or editing):
			continue
		var half := half_of(id)
		var off := (pos - center_of(id)).abs()
		var d: float
		if half.x == half.y:
			d = off.length() / maxf(half.x * 1.1, least)
		else:
			d = maxf(off.x / (SLOT_GAP * 0.5 * dp()), off.y / maxf(half.y, least))
		if d <= best_d:
			best = id
			best_d = d
	return best


func _input(event: InputEvent) -> void:
	if not enabled:
		return
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	# Posisi jari datang dalam koordinat layar; tombol berada di dalam area aman yang
	# tergeser oleh lubang kamera. Tanpa ini bidang sentuh meleset dari gambarnya.
	event = make_input_local(event)
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			_down(event.index, event.position)
		else:
			_up(event.index)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)


func _down(id: int, pos: Vector2) -> void:
	if _fingers.has(id):
		_up(id)
	_last[id] = pos
	if editing:
		var target := _button_at(pos)
		if target == "" and pos.distance_to(center_of("stick")) <= radius_of("stick"):
			target = "stick"
		_fingers[id] = "edit:" + target if target != "" else "ignore"
		return
	if blocked:
		_fingers[id] = "ignore"
		return
	var button := _button_at(pos)
	if button != "":
		var role := button if button.begins_with("fire") else "btn:" + button
		_fingers[id] = role
		_aim_start[id] = pos
		_held[button] = _held.get(button, 0) + 1
		if button.begins_with("fire"):
			if firing:
				_stops[id] = true          # mati bila diangkat; digeser = hanya membidik
				queue_redraw()
				return
			firing = true
		elif button == "sprint":
			running = not running
		pressed.emit(button)
		queue_redraw()
		return
	var stick_side := (pos.x > safe.get_center().x) if left_handed else (pos.x < safe.get_center().x)
	if stick_side and shown.get("stick", false) and not _fingers.values().has("stick"):
		if floating_stick or pos.distance_to(center_of("stick")) <= radius_of("stick") * 1.5:
			_stick_center = pos if floating_stick else center_of("stick")
			_fingers[id] = "stick"
			_update_stick(pos)
			return
	if not stick_side and not _fingers.values().has("look"):
		_fingers[id] = "look"
		_aim_start[id] = pos
		return
	_fingers[id] = "ignore"


func _update_stick(pos: Vector2) -> void:
	var v := (pos - _stick_center) / radius_of("stick")
	# Mode mengikuti jari: pusatnya ikut terseret, jadi berbalik arah cukup geser sedikit.
	if floating_stick and v.length() > 1.25:
		_stick_center = pos - v.normalized() * radius_of("stick") * 1.25
	v = v.limit_length(1.0)
	var length := v.length()
	move_vector = Vector2.ZERO if length < 0.12 else v.normalized() * ((length - 0.12) / 0.88)
	_place_knob()


func _drag(id: int, pos: Vector2) -> void:
	var role: String = _fingers.get(id, "")
	var moved: Vector2 = pos - _last.get(id, pos)
	_last[id] = pos
	if _stops.has(id) and pos.distance_to(_aim_start.get(id, pos)) > 14.0 * dp():
		_stops.erase(id)
	if look_mode and role in ["look", "fire", "fire_left"]:
		# Jari di tombol tembak juga boleh memutar kamera sambil terus menembak.
		_look += moved / dp()
		return
	if role.begins_with("edit:"):
		var n := (pos - safe.position) / safe.size
		n = n.clamp(Vector2.ZERO, Vector2.ONE)
		if _mirrored(role.trim_prefix("edit:")):
			n.x = 1.0 - n.x
		layout[role.trim_prefix("edit:")] = [n.x, n.y]
		queue_redraw()
	elif role == "stick":
		_update_stick(pos)
	elif role == "look" or ((role == "fire" or role == "fire_left") and not _fingers.values().has("look")):
		var offset: Vector2 = pos - _aim_start.get(id, pos)
		if offset.length() > 14.0 * dp():
			aim_vector = offset.normalized()


func _up(id: int) -> void:
	var role: String = _fingers.get(id, "")
	_fingers.erase(id)
	_last.erase(id)
	if _stops.erase(id):
		firing = false
	if role == "look" or role == "fire" or role == "fire_left":
		aim_vector = Vector2.ZERO
	if role == "stick":
		move_vector = Vector2.ZERO
		stick_sprint = false
	elif role == "fire" or role == "fire_left" or role.begins_with("btn:"):
		var button := role.trim_prefix("btn:")
		_held[button] = maxi(0, _held.get(button, 0) - 1)
		released.emit(button)
	queue_redraw()


## Stik didorong sampai tepi = langsung lari.
func _process(_delta: float) -> void:
	if not enabled:
		return
	var forward := move_vector.length()
	if forward > 0.9:
		stick_sprint = true
	elif forward < 0.7:
		stick_sprint = false


func _draw() -> void:
	_drawn.clear()
	if not enabled or blocked:
		return
	var parts: Array = []
	for id in DEFS:
		if shown.get(id, false) or editing:
			if id == "stick":
				continue                   # digambar _base, karena bisa berpindah
			var box := rect_of(id)
			_drawn.append(id)
			parts.append(box.grow(2.0))
	_bake.show_on(self, parts)


func _paint(i: int) -> void:
	if i >= _drawn.size():
		return
	var id: String = _drawn[i]
	var u := dp()
	if id in Cfg.TIERS:
		_draw_slot(id, u)
	else:
		_draw_button(id, center_of(id), u)


## Tombol bulat: dasar gelap tipis, cincin halus, dan ikon. Yang menyala berwarna emas.
func _draw_button(id: String, c: Vector2, u: float) -> void:
	var r := radius_of(id)
	var main: bool = id.begins_with("fire")
	var ready: bool = held(id) or glowing.get(id, false)
	var fill := Color(0.05, 0.045, 0.04, opacity * 0.62)
	if ready:
		fill = Color(0.90, 0.64, 0.20, minf(1.0, opacity + 0.2))
	elif main:
		fill = Color(0.72, 0.17, 0.12, opacity * 0.85)
	var ink := Color(UI.DARK, 1.0) if ready else Color(1, 1, 1, minf(1.0, opacity + 0.35))
	_bake.ink.draw_circle(c, r, fill, true, -1.0, true)
	_bake.ink.draw_arc(c, r - 0.8 * u, 0, TAU, 48, Color(1, 1, 1, opacity * (0.9 if main else 0.5)), (2.0 if main else 1.4) * u, true)
	# Tulisan hanya untuk tombol yang ikonnya belum cukup jelas, dan saat menata tombol.
	var worded: bool = editing or id in ["upgrade", "shop", "ready", "interact"]
	if id in ["spec_prev", "spec_next"]:
		worded = false
	var at := c - Vector2(0, r * 0.2) if worded else c
	var shape := "fire" if main else ("stop" if id == "skip" and ready else id)
	UI.icon(_bake.ink, shape, at, r * (0.36 if worded else (0.52 if main else 0.46)), ink)
	if worded:
		var text: String = labels.get(id, Txt.t(DEFS[id][3]))
		_words(c + Vector2(-r, r * 0.62), text, r * 2.0, maxf(9.0 * u, r * 0.34), ink)


## Kotak senjata: siluet di atas dasar tipis; yang dipakai bertepi emas.
func _draw_slot(id: String, u: float) -> void:
	var box := rect_of(id)
	var used: bool = glowing.get(id, false) or held(id)
	var level := snappedf(opacity, 0.05)
	UI.chip(_bake.ink, box, Color(0.49, 0.33, 0.14, minf(1.0, level + 0.15)) if used else Color(0.05, 0.045, 0.04, level * 0.62), int(5 * u), maxi(1, int((1.8 if used else 1.0) * u)), UI.AMBER if used else Color(1, 1, 1, level * 0.4))
	var gun: String = arsenal[id]
	var s := minf((box.size.x - 12.0 * u) / UI.gun_width(gun), (box.size.y - 6.0 * u) / 34.0)
	UI.gun(_bake.ink, box.get_center() - Vector2(UI.gun_width(gun), 16.0) * s * 0.5, gun, s, Color(1, 1, 1, 1.0 if used else minf(1.0, opacity + 0.15)))


func _words(at: Vector2, text: String, wide: float, px: float, ink: Color) -> void:
	var font := UI.font(false, 1)
	var full := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px)).x
	_bake.ink.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, mini(int(px), int(px * wide * 0.78 / maxf(1.0, full))), ink)
