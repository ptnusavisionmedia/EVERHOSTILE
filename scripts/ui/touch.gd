extends Control
## Kontrol dua jempol. Tiap jari diberi satu peran sampai diangkat.

signal pressed(action: String)
signal released(action: String)

## posisi ternormalisasi dalam area aman, diameter dp, kunci teks
const DEFS := {
	"stick": [Vector2(0.15, 0.74), 112.0, ""],
	"fire": [Vector2(0.88, 0.68), 72.0, "touch.fire"],
	"fire_left": [Vector2(0.07, 0.40), 56.0, "touch.fire"],
	"ads": [Vector2(0.90, 0.43), 54.0, "touch.ads"],
	"interact": [Vector2(0.73, 0.56), 58.0, "touch.interact"],
	"sprint": [Vector2(0.27, 0.52), 48.0, "touch.sprint"],
	"knife": [Vector2(0.33, 0.92), 48.0, "touch.knife"],
	"pistol": [Vector2(0.415, 0.92), 48.0, "touch.pistol"],
	"shotgun": [Vector2(0.50, 0.92), 48.0, "touch.shotgun"],
	"rifle": [Vector2(0.585, 0.92), 48.0, "touch.rifle"],
	"minigun": [Vector2(0.67, 0.92), 48.0, "touch.minigun"],
	"view": [Vector2(0.77, 0.42), 48.0, "touch.view"],
	"shop": [Vector2(0.77, 0.27), 54.0, "touch.shop"],
	"ready": [Vector2(0.50, 0.74), 72.0, "touch.ready"],
	"spec_prev": [Vector2(0.40, 0.78), 56.0, "<"],
	"spec_next": [Vector2(0.60, 0.78), 56.0, ">"],
	"skip": [Vector2(0.30, 0.08), 56.0, "touch.skip"],
	"upgrade": [Vector2(0.70, 0.08), 60.0, "touch.upgrade"],
	"menu": [Vector2(0.84, 0.07), 48.0, "touch.menu"],
}

const UI := preload("res://scripts/ui/ui_kit.gd")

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
var look_mode := false             # first person: geseran sisi kanan memutar kamera
var _look := Vector2.ZERO          # geseran yang belum diambil, dalam dp
var _last := {}                    # id -> posisi jari terakhir

var _fingers := {}                   # id -> peran
var _stick_center := Vector2.ZERO
var _sprint_hold := 0.0
var _held := {}
var _knob: Control                   # kenop stik: digeser, tidak digambar ulang
var _seen := 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_knob = Control.new()
	_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_knob.draw.connect(_draw_knob)
	add_child(_knob)


## Dipanggil tiap frame. Menggambar ulang semua tombol memakan sekitar 7 ms di HP,
## jadi hanya dilakukan bila ada yang benar-benar berubah.
func refresh() -> void:
	var now := hash([enabled, blocked, editing, shown, glowing, labels, arsenal, _held, layout, opacity, left_handed, floating_stick,
		size_scale, safe, get_viewport_rect().size, Txt.lang, _stick_at()])
	if now != _seen:
		_seen = now
		queue_redraw()
		_knob.queue_redraw()
	_place_knob()


func _stick_at() -> Vector2:
	return _stick_center if floating_stick and _fingers.values().has("stick") else center_of("stick")


func _place_knob() -> void:
	_knob.visible = enabled and not blocked and (shown.get("stick", false) or editing)
	_knob.position = _stick_at() + move_vector * radius_of("stick") * 0.7


func _draw_knob() -> void:
	var r := radius_of("stick")
	_knob.draw_circle(Vector2.ZERO, r * 0.36, Color(1.0, 0.68, 0.22, opacity), true, -1.0, true)
	_knob.draw_circle(Vector2.ZERO, r * 0.26, Color(1.0, 0.80, 0.42, opacity), true, -1.0, true)



func dp() -> float:
	var vp := get_viewport_rect().size
	if OS.has_feature("mobile"):
		var win := Vector2(DisplayServer.window_get_size())
		return DisplayServer.screen_get_dpi() / 160.0 * vp.y / maxf(1.0, win.y) * size_scale
	return vp.y / 420.0 * size_scale


func center_of(id: String) -> Vector2:
	var n: Vector2 = DEFS[id][0]
	if layout.has(id):
		n = Vector2(layout[id][0], layout[id][1])
	if left_handed and id != "menu":
		n.x = 1.0 - n.x
	var r := radius_of(id)
	var p := safe.position + safe.size * n
	return p.clamp(safe.position + Vector2(r, r), safe.end - Vector2(r, r))


func radius_of(id: String) -> float:
	return float(DEFS[id][1]) * dp() * 0.5


func held(action: String) -> bool:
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
	move_vector = Vector2.ZERO
	aim_vector = Vector2.ZERO
	stick_sprint = false
	_sprint_hold = 0.0
	queue_redraw()


func _button_at(pos: Vector2) -> String:
	var best := ""
	var best_d := INF
	for id in DEFS:
		if id == "stick" or not (shown.get(id, false) or editing):
			continue
		var d := pos.distance_to(center_of(id))
		if d <= radius_of(id) * 1.1 and d < best_d:
			best = id
			best_d = d
	return best


func _input(event: InputEvent) -> void:
	if not enabled:
		return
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
	v = v.limit_length(1.0)
	var length := v.length()
	move_vector = Vector2.ZERO if length < 0.12 else v.normalized() * ((length - 0.12) / 0.88)
	_place_knob()


func _drag(id: int, pos: Vector2) -> void:
	var role: String = _fingers.get(id, "")
	var moved: Vector2 = pos - _last.get(id, pos)
	_last[id] = pos
	if look_mode and role in ["look", "fire", "fire_left"]:
		# Jari di tombol tembak juga boleh memutar kamera sambil terus menembak.
		_look += moved / dp()
		return
	if role.begins_with("edit:"):
		var n := (pos - safe.position) / safe.size
		n = n.clamp(Vector2.ZERO, Vector2.ONE)
		if left_handed and role != "edit:menu":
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
	if role == "look" or role == "fire" or role == "fire_left":
		aim_vector = Vector2.ZERO
	if role == "stick":
		move_vector = Vector2.ZERO
		stick_sprint = false
		_sprint_hold = 0.0
	elif role == "fire" or role == "fire_left" or role.begins_with("btn:"):
		var button := role.trim_prefix("btn:")
		_held[button] = maxi(0, _held.get(button, 0) - 1)
		released.emit(button)
	queue_redraw()


func _process(delta: float) -> void:
	if not enabled:
		return
	var forward := move_vector.length()
	if forward > 0.9:
		_sprint_hold += delta
		if _sprint_hold >= 0.2:
			stick_sprint = true
	else:
		_sprint_hold = 0.0
		if forward < 0.75:
			stick_sprint = false


func _draw() -> void:
	if not enabled or blocked:
		return
	var font := UI.font(false, 1)
	for id in DEFS:
		if not (shown.get(id, false) or editing):
			continue
		var c := center_of(id)
		var r := radius_of(id)
		if id == "stick":
			c = _stick_at()
			draw_circle(c, r, Color(0.035, 0.045, 0.065, opacity * 0.55), true, -1.0, true)
			draw_arc(c, r, 0, TAU, 56, Color(1, 1, 1, opacity * 0.35), 2.0, true)
			for i in 4:
				draw_arc(c, r * 0.86, i * PI / 2 - 0.22, i * PI / 2 + 0.22, 8, Color(1.0, 0.68, 0.22, opacity), 3.0, true)
			continue
		var active: bool = held(id)
		var main: bool = id.begins_with("fire")
		var ready: bool = active or glowing.get(id, false)
		var ink := Color(0.08, 0.09, 0.11, minf(1.0, opacity + 0.35)) if ready else Color(1, 1, 1, minf(1.0, opacity + 0.3))
		draw_circle(c, r, Color(1.0, 0.69, 0.18, opacity) if ready else (Color(0.70, 0.13, 0.10, opacity * 0.9) if main else Color(0.05, 0.065, 0.085, opacity * 0.85)), true, -1.0, true)
		draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, opacity * (0.75 if main else 0.4)), 2.5 if main else 1.5, true)
		draw_arc(c, r * 0.9, -PI * 0.85, -PI * 0.15, 20, Color(1, 1, 1, opacity * 0.2), 2.0, true)
		var at := c - Vector2(0, r * 0.18)
		match id:
			"pistol":
				UI.gun(self, at - Vector2(20, 11) * r / 38.0, arsenal[id], r / 38.0, ink)
			"knife", "shotgun", "rifle", "minigun":
				UI.gun(self, at - Vector2(43, 8) * r / 72.0, arsenal[id], r / 72.0, ink)
			"spec_prev", "spec_next":
				UI.icon(self, id, c, r * 0.5, ink)
				continue
			_:
				UI.icon(self, "fire" if main else ("stop" if id == "skip" and ready else id), at, r * (0.46 if main else 0.38), ink)
		var text: String = labels.get(id, Txt.t("touch." + arsenal[id] if arsenal.has(id) else DEFS[id][2]))
		var fs := int(clampf(r * 0.27, 11.0, 24.0))
		# Teks panjang dikecilkan agar tetap di dalam lingkaran.
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var px := mini(fs, int(fs * r * 1.45 / maxf(1.0, wide)))
		draw_string(font, c + Vector2(-r, r * 0.62), text, HORIZONTAL_ALIGNMENT_CENTER, r * 2, px, ink)
