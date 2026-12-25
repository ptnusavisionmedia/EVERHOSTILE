extends VBoxContainer
## Simulator sasaran; lorong dan bonekanya digambar stage3d.gd di belakang panel.
## Data sementara; tidak menyentuh pertandingan, Cash atau profil.

const DISTANCES := [3.6, 7.2, 10.8]
const ORDER := ["pistol", "shotgun", "rifle", "minigun", "knife"]
const UI := preload("res://scripts/ui/ui_kit.gd")

var game
var stage                       # stage3d.gd, boleh null
var weapon := "pistol"
var distance := 7.2
var shots := 0
var last_damage := 0
var holding := false
var fire_button: Button

var _cd := 0.0
var _info: Label
var _weapon_buttons := {}
var _distance_buttons := {}


func setup(owner_game, owner_stage = null) -> void:
	game = owner_game
	stage = owner_stage


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := _glass()
	var title := Label.new()
	Txt.bind(title, "train.title")
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_font_override("font", UI.font(true, 1))
	title.add_theme_color_override("font_color", Color("ffae38"))
	top.add_child(title)
	var weapons := HBoxContainer.new()
	top.add_child(weapons)
	for id in ORDER:
		_weapon_buttons[id] = _button(weapons, "", func(): choose(id))
	var ranges := HBoxContainer.new()
	top.add_child(ranges)
	for d in DISTANCES:
		_distance_buttons[d] = _button(ranges, "%.1f m" % d, func():
			distance = d
			_refresh())
	# Celah bening: lorong tembak terlihat di sini.
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gap)
	var low := _glass()
	_info = Label.new()
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	low.add_child(_info)
	var row := HBoxContainer.new()
	low.add_child(row)
	fire_button = _button(row, "", func(): pass)
	Txt.bind(fire_button, "train.fire")
	fire_button.custom_minimum_size.y = 60
	UI.paint(fire_button, "on")
	fire_button.button_down.connect(func():
		holding = true
		fire())
	fire_button.button_up.connect(func(): holding = false)
	Txt.bind(_button(row, "", reset), "train.reset")
	reset()
	choose(weapon)
	_cd = 0.0
	fire_button.grab_focus.call_deferred()
	add_to_group(Txt.LIVE)


func _glass() -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.box("glass", 12))
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	return box


func retranslate() -> void:
	_refresh()


func _button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func reset() -> void:
	shots = 0
	last_damage = 0
	holding = false
	_cd = 0.0
	_refresh()


func choose(id: String) -> void:
	weapon = id
	shots = 0
	last_damage = 0
	_cd = Cfg.EQUIP_TIME
	_refresh()


func target_distance() -> float:
	return 1.0 if weapon == "knife" else distance


## Damage maksimum pada badan sasaran untuk satu serangan.
func volley_damage() -> int:
	var w: Dictionary = Cfg.WEAPONS[weapon]
	return int(round(Cfg.pellet_damage(weapon, 0, target_distance(), "torso", "walker") * w["pellets"]))


func fire() -> bool:
	if _cd > 0.0:
		return false
	shots += 1
	_cd = Cfg.WEAPONS[weapon]["cooldown"]
	last_damage = volley_damage()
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
	if _info == null:
		return
	for id in _weapon_buttons:
		_weapon_buttons[id].text = ("▶ " if id == weapon else "") + Txt.weapon(id)
	for d in _distance_buttons:
		_distance_buttons[d].disabled = weapon == "knife"
		_distance_buttons[d].text = ("▶ " if d == distance and weapon != "knife" else "") + "%.1f m" % d
	var ammo := Txt.t("train.melee" if weapon == "knife" else "train.ammo")
	_info.text = Txt.t("train.info", [target_distance(), ammo, last_damage])
	if stage:
		stage.set_range(weapon, target_distance())
