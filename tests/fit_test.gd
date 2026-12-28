extends SceneTree
## Antarmuka adaptif di banyak layar dan pegangan semua senjata.
## godot --headless --path . -s tests/fit_test.gd

const Fit := preload("res://scripts/ui/fit.gd")
const Touch := preload("res://scripts/ui/touch.gd")
const Combat := preload("res://scripts/ui/combat_panel.gd")

## Piksel, kerapatan (0 = PC), dan lebar lubang kamera.
const SCREENS := {
	"HP 20:9": [2400, 1080, 450, 105], "HP kecil 16:9": [1280, 720, 320, 0], "HP panjang 21:9": [2520, 1080, 420, 90],
	"HP murah": [1600, 720, 270, 60], "HP rapat": [3200, 1440, 560, 120], "tablet 16:10": [1280, 800, 160, 0],
	"tablet 4:3": [2048, 1536, 320, 0], "layar lipat": [2176, 1812, 420, 0],
	"PC": [1920, 1080, 0, 0], "laptop": [1366, 768, 0, 0], "jendela kecil": [960, 540, 0, 0], "ultrawide": [3440, 1440, 0, 0],
}
const PLAY := ["stick", "aim", "fire", "fire_left", "ads", "interact", "pistol", "shotgun", "rifle", "minigun", "upgrade", "health", "skip", "view", "menu"]

var checks := 0
var failed := 0


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		print("  GAGAL: ", what)


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = Vector2i(Fit.BASE)
	for name in SCREENS:
		await _screen(name, SCREENS[name])
	Fit.fake_dpi = 0.0
	Fit.fake_cut = 0.0
	root.content_scale_factor = 1.0
	_grips()
	print("%d pemeriksaan, %d gagal" % [checks, failed])
	quit(1 if failed > 0 else 0)


func _screen(name: String, spec: Array) -> void:
	Fit.fake_dpi = spec[2]
	Fit.fake_cut = spec[3]
	var window := Vector2(spec[0], spec[1])
	root.size = Vector2i(window)
	for wish in [0.8, 1.0, 1.4]:
		root.content_scale_factor = Fit.factor(window, wish)
		await process_frame
		var view := root.get_visible_rect().size
		check(view.x >= Fit.LEAST.x - 2.0 and view.y >= Fit.LEAST.y - 2.0, "%s %.1f: ruang %s cukup" % [name, wish, view])
	root.content_scale_factor = Fit.factor(window, 1.0)
	await process_frame
	var view := root.get_visible_rect().size
	if spec[2] == 0:
		var px := window.y / view.y
		check(px >= 0.89, "%s: satu satuan %.2f piksel, tulisan tidak mengecil" % [name, px])
		return
	var unit: float = window.y / view.y * 160.0 / spec[2]
	check(unit >= 0.80 and unit <= 1.15, "%s: satu satuan UI %.2f dp" % [name, unit])
	var touch := Touch.new()
	root.add_child(touch)
	touch.enabled = true
	touch.safe = Fit.safe(view, window)
	for id in PLAY:
		touch.shown[id] = true
	for left in [false, true]:
		touch.left_handed = left
		_layout("%s%s" % [name, " kidal" if left else ""], touch, view)
	touch.queue_free()


func _layout(name: String, touch, view: Vector2) -> void:
	var px_dp: float = Fit.unit(Vector2(root.size), view)
	for i in PLAY.size():
		var a: String = PLAY[i]
		var box: Rect2 = touch.rect_of(a)
		check(touch.safe.grow(0.5).encloses(box), "%s: %s di dalam layar aman" % [name, a])
		if not a in Touch.STICKS:
			check(touch._button_at(touch.center_of(a)) == a, "%s: menyentuh tengah %s menekan %s" % [name, a, a])
			# Jari yang meleset 14 dp dari tengah masih mengenai tombolnya.
			check(touch._button_at(touch.center_of(a) + Vector2(14, 0) * px_dp) == a, "%s: %s cukup besar untuk jari" % [name, a])
		for j in range(i + 1, PLAY.size()):
			var b: String = PLAY[j]
			if [a, b] == ["aim", "ads"]:
				continue                   # tidak pernah tampil bersamaan
			var other: Rect2 = touch.rect_of(b)
			var apart: bool = not box.intersects(other)
			if box.size.x == box.size.y and other.size.x == other.size.y:
				apart = box.get_center().distance_to(other.get_center()) >= (box.size.x + other.size.x) * 0.5
			check(apart, "%s: %s tidak menumpuk %s" % [name, a, b])
	var panel := Combat.new()
	panel.touching = true
	panel.size = touch.safe.size
	panel.info = {"skill": {"key": "kraken"}}
	var shift: Vector2 = touch.safe.position
	for id in Touch.TOP_ROW:
		panel.keep_out.append(Rect2(touch.rect_of(id).position - shift, touch.rect_of(id).size))
	panel.dock = touch.dock() - shift.y
	var parts := {"HP": panel._life(), "koin": panel._purse_at(170.0), "wave": Rect2(panel.size.x * 0.5 - 98, 8, 196, 36)}
	for part in parts:
		var at := Rect2(parts[part].position + shift, parts[part].size)
		check(touch.safe.encloses(at), "%s: panel %s di dalam layar" % [name, part])
		for id in PLAY:
			check(not at.intersects(touch.rect_of(id)), "%s: panel %s bebas dari tombol %s" % [name, part, id])
	check(not parts["koin"].intersects(parts["wave"]), "%s: kotak koin bebas dari panel wave" % name)
	# Bagian tengah layar tetap kosong supaya pandangan tidak terganggu.
	var middle := Rect2(view * Vector2(0.3, 0.16), view * Vector2(0.4, 0.5))
	for id in PLAY:
		check(not middle.intersects(touch.rect_of(id)), "%s: %s tidak menutup tengah layar" % [name, id])
	panel.free()


## Kedua tangan menempel pada permukaan senjata yang sebenarnya, di semua pose.
func _grips() -> void:
	for family in Cfg.FAMILIES:
		for kind in Cfg.TIERS:
			var id: String = Cfg.weapon_id(family, kind)
			var hold: Dictionary = Models3D.hold_of(id)
			var shape := Models3D.weapon_arena_mesh(id).generate_triangle_mesh()
			check(_gap(shape, hold["right"]) < 0.045, "%s: tangan kanan di gagang (%.3f m)" % [id, _gap(shape, hold["right"])])
			if kind != "pistol":
				check(_gap(shape, hold["left"]) < 0.045, "%s: tangan kiri di pegangan (%.3f m)" % [id, _gap(shape, hold["left"])])
			var rig := SoldierRig.new()
			root.add_child(rig)
			rig.setup(Models3D.soldier_mesh("soldier_arena"), Look.soldier("soldier"), Color.WHITE)
			rig.hold(id, Models3D.weapon_arena_mesh(id))
			for pose in ["diam", "lari", "bidik"]:
				rig.calm = pose == "diam"
				rig.velocity = Vector3(0, 0, -5.5) if pose == "lari" else Vector3.ZERO
				rig.sprinting = pose == "lari"
				for i in 90:
					rig.advance(1.0 / 60.0)
				for side in ["r", "l"]:
					var off: float = rig.bone_at("hand_" + side).distance_to(rig.grip(side, rig.gun.transform)[0])
					if side == "r" or kind != "pistol" or pose == "bidik":
						check(off < 0.03, "%s %s: tangan %s menempel (%.3f m)" % [id, pose, side, off])
			rig.free()


## Jarak titik ke permukaan terdekat menurut 26 arah.
func _gap(shape: TriangleMesh, at: Vector3) -> float:
	var best := INF
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				if x or y or z:
					var way := Vector3(x, y, z).normalized()
					for start in [at, at + way * 0.05]:
						var hit := shape.intersect_ray(start, way if start == at else -way)
						if not hit.is_empty():
							best = minf(best, at.distance_to(hit["position"]))
	return best
