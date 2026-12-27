extends VBoxContainer
## Simulator sasaran; lorong dan bonekanya digambar stage3d.gd di belakang panel.
## Data sementara; tidak menyentuh pertandingan, Cash atau profil.

const DISTANCES := [3.6, 7.2, 10.8]
const UI := preload("res://scripts/ui/ui_kit.gd")

var game
var stage                       # stage3d.gd, boleh null
var weapon := "classic_pistol"
var distance := 7.2
var shots := 0
var last_damage := 0
var total := 0
var holding := false
var fire_button: Button

var _cd := 0.0
var _tiles := {}                # nama -> label angka
var _foes := {}                 # jenis zombie -> label jumlah tembakan
var _low: Control
var _weapon_buttons := {}       # kelas -> tombol
var _family_buttons := {}
var _distance_buttons := {}


func setup(owner_game, owner_stage = null) -> void:
	game = owner_game
	stage = owner_stage


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Atas: senjata (ikon) dan keluarganya, ringkas di tepi kiri.
	var top := _flow(self)
	var weapons := _strip(top)
	for slot in Cfg.TIERS:
		var b := _button(weapons, "", func(): choose(Cfg.weapon_id(Cfg.family(weapon), slot)))
		b.custom_minimum_size.x = 56
		b.draw.connect(_draw_weapon.bind(b, slot))
		_weapon_buttons[slot] = b
	# Senjata yang belum dibeli tetap bisa dicoba di sini; yang belum dibuka disembunyikan.
	var families := _strip(top)
	for family in Cfg.FAMILIES:
		var b := _button(families, "", func(): choose(Cfg.weapon_id(family, Cfg.kind(weapon))))
		b.add_theme_font_size_override("font_size", 12)
		b.disabled = family in Cfg.SOON
		b.visible = not b.disabled
		Txt.bind(b, "weapons.soon" if b.disabled else "family." + family)
		_family_buttons[family] = b
	# Angka hasil satu baris di bawahnya; lorong tembak tetap terlihat.
	var stats := PanelContainer.new()
	stats.add_theme_stylebox_override("panel", UI.box("glass", 6))
	stats.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(stats)
	var board := HBoxContainer.new()
	board.add_theme_constant_override("separation", 14)
	stats.add_child(board)
	for data in [["train.shots", "fire"], ["train.hit", "skull"], ["train.dps", "bolt"], ["train.total", "upgrade"]]:
		_tiles[data[0]] = _tile(board, data[0], data[1])
	# Jumlah tembakan per zombie: hanya di layar tinggi.
	var need := PanelContainer.new()
	need.add_theme_stylebox_override("panel", UI.box("glass", 6))
	need.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(need)
	_low = need
	var foes := HBoxContainer.new()
	foes.add_theme_constant_override("separation", 14)
	need.add_child(foes)
	Txt.bind(UI.text(foes, "", 12, UI.GOLD, true), "train.need")
	for type in Cfg.ENEMIES:
		_foes[type] = _tile(foes, "foe." + type, "")
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gap)
	# Bawah: tembak dan jarak.
	var row := _strip(self)
	fire_button = _button(row, "", func(): pass)
	Txt.bind(fire_button, "train.fire", "tooltip_text")
	UI.iconize(fire_button, "icons/fire", 26)
	UI.paint(fire_button, "on")
	fire_button.button_down.connect(func():
		holding = true
		fire())
	fire_button.button_up.connect(func(): holding = false)
	fire_button.custom_minimum_size.x = 96
	for d in DISTANCES:
		_distance_buttons[d] = _button(row, "%.1f m" % d, func():
			distance = d
			_refresh())
		_distance_buttons[d].custom_minimum_size.x = 62
	var again := _button(row, "", reset)
	Txt.bind(again, "train.reset", "tooltip_text")
	UI.iconize(again, "icons/turn", 22)
	again.custom_minimum_size.x = 48
	reset()
	choose(weapon)
	_cd = 0.0
	fire_button.grab_focus.call_deferred()
	add_to_group(Txt.LIVE)


## Baris yang pindah ke baris berikutnya bila tidak muat.
func _flow(parent: Node) -> HFlowContainer:
	var box := HFlowContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("h_separation", 12)
	box.add_theme_constant_override("v_separation", 4)
	parent.add_child(box)
	return box


func _strip(parent: Node) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_theme_constant_override("separation", 4)
	parent.add_child(box)
	return box


func _glass(parent: Node, margin: float) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.box("glass", margin))
	parent.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	return box


## Satu angka berjudul; ikonnya boleh kosong.
func _tile(parent: Node, key: String, kind: String) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)
	if kind != "":
		var mark := Control.new()
		mark.custom_minimum_size = Vector2(14, 14)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mark.draw.connect(func(): UI.icon(mark, kind, Vector2(7, 7), 6.0, UI.GOLD))
		row.add_child(mark)
	var caption := UI.text(row, "", 11, UI.SOFT)
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Txt.bind(caption, key)
	return UI.text(row, "", 13, UI.WHITE, true)


## Siluet senjata; namanya muncul sebagai keterangan tombol.
func _draw_weapon(b: Button, slot: String) -> void:
	var id := Cfg.weapon_id(Cfg.family(weapon), slot)
	UI.gun_in(b, Rect2(Vector2(6, 6), b.size - Vector2(12, 12)), id, UI.WHITE)


func retranslate() -> void:
	_refresh()


func _button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func reset() -> void:
	shots = 0
	last_damage = 0
	total = 0
	holding = false
	_cd = 0.0
	_refresh()


func choose(id: String) -> void:
	weapon = id
	shots = 0
	last_damage = 0
	total = 0
	_cd = Cfg.EQUIP_TIME
	_refresh()


## Damage maksimum pada badan sasaran untuk satu serangan.
func volley_damage() -> int:
	var w: Dictionary = Cfg.WEAPONS[weapon]
	return int(round(Cfg.pellet_damage(weapon, 0, distance, "torso", "walker") * w["pellets"]))


func fire() -> bool:
	if _cd > 0.0:
		return false
	shots += 1
	_cd = Cfg.WEAPONS[weapon]["cooldown"]
	last_damage = volley_damage()
	total += last_damage
	if stage:
		stage.range_shot()
	game.audio.shot(0, weapon, Vector3.ZERO, true)
	_refresh()
	return true


func _process(delta: float) -> void:
	_cd = maxf(0.0, _cd - delta)
	if holding:
		fire()


func _refresh() -> void:
	if _foes.is_empty():
		return
	for family in _family_buttons:
		UI.paint(_family_buttons[family], "pick" if family == Cfg.family(weapon) else "slim")
	for slot in _weapon_buttons:
		UI.paint(_weapon_buttons[slot], "pick" if slot == Cfg.kind(weapon) else "slim")
		_weapon_buttons[slot].tooltip_text = Txt.weapon(Cfg.weapon_id(Cfg.family(weapon), slot))
		_weapon_buttons[slot].queue_redraw()
	for d in _distance_buttons:
		UI.paint(_distance_buttons[d], "pick" if d == distance else "")
	_tiles["train.shots"].text = str(shots)
	_tiles["train.hit"].text = str(volley_damage())
	_tiles["train.dps"].text = str(roundi(volley_damage() / Cfg.WEAPONS[weapon]["cooldown"]))
	_tiles["train.total"].text = str(total)
	for type in _foes:
		var hit: float = Cfg.pellet_damage(weapon, 0, distance, "torso", type) * Cfg.WEAPONS[weapon]["pellets"]
		_foes[type].text = "%d×" % ceili(Cfg.ENEMIES[type]["hp"] / hit)
	_low.visible = get_parent_area_size().y >= 480.0
	if stage:
		stage.set_range(weapon, distance)
