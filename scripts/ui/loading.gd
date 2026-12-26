extends Control
## Layar loading: gambar pembuka yang sama dengan boot splash, plus batang kemajuan.
## Game dimuat di utas lain, lalu layar ini memudar setelah frame pertamanya jadi.

const UI := preload("res://scripts/ui/ui_kit.gd")
const ART := preload("res://assets/brand/splash.png")
const GAME := "res://scenes/Main.tscn"

var _layer := CanvasLayer.new()
var _root := Control.new()
var _bar: ProgressBar
var _switched := false


func _ready() -> void:
	get_tree().quit_on_go_back = false
	_layer.layer = 100
	add_child(_layer)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_root)
	var art := TextureRect.new()
	art.texture = ART
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(art)
	_bar = UI.meter(_root, UI.AMBER, 14.0)
	_bar.max_value = 1.0
	_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_bar.offset_left = -220.0
	_bar.offset_right = 220.0
	_bar.offset_top = -52.0
	_bar.offset_bottom = -38.0
	var percent := UI.text(_bar, "", 15, UI.WHITE, true)
	# Di kanan batang, supaya tidak menimpa judul.
	percent.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	percent.offset_left = 10.0
	percent.offset_right = 70.0
	percent.offset_top = -10.0
	percent.offset_bottom = 10.0
	percent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bar.value_changed.connect(func(v: float): percent.text = "%d%%" % roundi(v * 100.0))
	ResourceLoader.load_threaded_request(GAME)


func _process(delta: float) -> void:
	if _switched:
		return
	var progress: Array = []
	var status := ResourceLoader.load_threaded_get_status(GAME, progress)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_bar.value = maxf(_bar.value, progress[0] * 0.7)
		return
	_bar.value = move_toward(_bar.value, 0.85, delta * 3.0)
	if _bar.value < 0.85:
		return
	_switched = true
	_enter()


func _enter() -> void:
	var tree := get_tree()
	# Lapisan pindah ke akar supaya tetap menutupi layar selagi game dibangun.
	remove_child(_layer)
	tree.root.add_child(_layer)
	await tree.process_frame
	await tree.process_frame
	var layer := _layer
	var root := _root
	var bar := _bar
	var game: PackedScene = ResourceLoader.load_threaded_get(GAME)
	tree.change_scene_to_packed(game)
	# Layar ini sudah dibuang; sisanya ditangani lapisan itu sendiri.
	var fade := layer.create_tween()
	fade.tween_property(bar, "value", 1.0, 0.2)
	fade.tween_interval(0.15)
	fade.tween_property(root, "modulate:a", 0.0, 0.35)
	fade.tween_callback(layer.queue_free)
