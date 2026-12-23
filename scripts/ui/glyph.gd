extends Control
## Ikon dari ui_kit.gd sebagai Control untuk dipasang di dalam wadah.

const UI := preload("res://scripts/ui/ui_kit.gd")

var kind := ""
var tint := Color.WHITE


func _init(what: String, size_px: float, color: Color) -> void:
	kind = what
	tint = color
	custom_minimum_size = Vector2(size_px, size_px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.36
	if kind == "coin":
		UI.coin(self, size * 0.5, r)
	else:
		UI.icon(self, kind, size * 0.5, r, tint)
