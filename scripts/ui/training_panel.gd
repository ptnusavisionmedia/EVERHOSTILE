extends VBoxContainer
## Simulator sasaran 2D. Data sementara; tidak menyentuh pertandingan, Cash atau profil.

const DISTANCES := [3.6, 7.2, 10.8]
const ORDER := ["pistol", "shotgun", "rifle", "minigun", "knife"]
const UI := preload("res://scripts/ui/ui_kit.gd")
const View3D := preload("res://scripts/ui/view3d.gd")

var game
var weapon := "pistol"
var distance := 7.2
var shots := 0
var last_damage := 0
var holding := false
var fire_button: Button

var _cd := 0.0
var _flash := 0.0
var _view
var _gun
var _dummy: Node3D
var _info: Label
var _weapon_buttons := {}
var _distance_buttons := {}


func setup(owner_game) -> void:
	game = owner_game


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var title := Label.new()
	Txt.bind(title, "train.title")
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_font_override("font", UI.font(true, 1))
	title.add_theme_color_override("font_color", Color("ffae38"))
	add_child(title)
	var weapons := HBoxContainer.new()
	add_child(weapons)
	for id in ORDER:
		_weapon_buttons[id] = _button(weapons, "", func(): choose(id))
	var ranges := HBoxContainer.new()
	add_child(ranges)
	for d in DISTANCES:
		_distance_buttons[d] = _button(ranges, "%.1f m" % d, func():
			distance = d
			_refresh())
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, 90)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.clip_contents = true
	add_child(stage)
	_view = View3D.new(Color("141a21"))
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(_view)
	_view.look(Vector3(0, 1.6, 1.4), Vector3(0, 1.15, -6.0), 28.0)
	var set_root := Node3D.new()
	_view.viewport.add_child(set_root)
	var floor_box := BoxMesh.new()
	floor_box.size = Vector3(5.0, 0.1, 16.0)
	Build.mesh(set_root, floor_box, Vector3(0, -0.05, -7.0), Build.mat(Color("2a323b")))
	for x in [-2.2, 2.2]:
		Build.vbox(set_root, Vector3(0.08, 0.02, 14.0), Vector3(x, 0.01, -6.5), Color("ffae38"), 0.6)
	_dummy = Models3D.target()
	_view.viewport.add_child(_dummy)
	_gun = View3D.new()
	_gun.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gun.anchor_left = 0.58
	_gun.anchor_top = 0.35
	stage.add_child(_gun)
	_gun.look(Vector3(0, 0.22, 1.0), Vector3(0, 0.0, 0), 40.0)
	_info = Label.new()
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_info)
	var row := HBoxContainer.new()
	add_child(row)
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
	if _gun:
		var model := Models3D.weapon(id)
		model.scale = Vector3.ONE * {"pistol": 1.15, "knife": 1.0, "shotgun": 0.68, "rifle": 0.66, "minigun": 0.62}[id]
		_gun.show_model(model, 0.55)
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
	_flash = 0.08
	game.audio.shot(0, weapon, Vector3.ZERO, true)
	_refresh()
	return true


func _process(delta: float) -> void:
	_cd = maxf(0.0, _cd - delta)
	if _flash > 0.0:
		_flash -= delta
	_dummy.rotation.x = -0.16 if _flash > 0.0 else move_toward(_dummy.rotation.x, 0.0, delta * 1.5)
	_gun.pivot.position.z = 0.09 if _flash > 0.0 else move_toward(_gun.pivot.position.z, 0.0, delta * 1.2)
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
	_dummy.position.z = -target_distance() + 0.6
