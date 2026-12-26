extends RefCounted
## Ukuran antarmuka mengikuti ukuran fisik layar, bukan jumlah pikselnya. Satu satuan UI
## dijaga sekitar 1 dp di HP (ukuran tulisan baku Android) dan tidak lebih kecil dari 0,9 piksel di jendela PC, jadi
## tulisan tetap terbaca di layar kecil dan tidak membesar berlebihan di tablet.

const BASE := Vector2(1280, 720)     # sama dengan ukuran dasar di project.godot
const LEAST := Vector2(760, 390)     # ruang tersempit yang masih muat semua halaman

## Untuk uji dan foto: berpura-pura menjadi HP dengan kerapatan dan tepi aman tertentu.
static var fake_dpi := 0.0
static var fake_cut := 0.0           # piksel yang tertutup kamera di sisi kiri


static func handheld() -> bool:
	return fake_dpi > 0.0 or OS.has_feature("mobile")


static func dpi() -> float:
	return fake_dpi if fake_dpi > 0.0 else maxf(72.0, DisplayServer.screen_get_dpi())


## Pengali ukuran UI untuk jendela ini; `wish` = pilihan pemain di Pengaturan.
static func factor(window: Vector2, wish: float) -> float:
	var stretch := maxf(0.05, minf(window.x / BASE.x, window.y / BASE.y))
	var own := clampf(0.9 / stretch, 1.0, 1.4)
	if handheld():
		own = clampf(1.0 / (stretch * 160.0 / dpi()), 1.0, 2.2)
	var most := minf(window.x / LEAST.x, window.y / LEAST.y) / stretch
	return maxf(0.6, minf(own * wish, most))


## Banyaknya satuan UI dalam satu dp.
static func unit(window: Vector2, view: Vector2) -> float:
	if handheld():
		return dpi() / 160.0 * view.y / maxf(1.0, window.y)
	return view.y / 420.0


## Tombol sentuh sedikit membesar di tablet dan mengecil di HP mungil.
static func reach(window: Vector2) -> float:
	return clampf(minf(window.x, window.y) * 160.0 / dpi() / 390.0, 0.92, 1.25) if handheld() else 1.0


## Bagian layar yang bebas dari lubang kamera, dalam satuan UI.
static func safe(view: Vector2, window: Vector2) -> Rect2:
	var rect := Rect2(Vector2.ZERO, view)
	if fake_cut > 0.0:
		var cut := fake_cut * view.x / maxf(1.0, window.x)
		return Rect2(cut, 0, view.x - cut, view.y)
	if OS.has_feature("mobile"):
		var screen := Vector2(DisplayServer.screen_get_size())
		var area := Rect2(DisplayServer.get_display_safe_area())
		if screen.x > 0 and area.size.x > 0:
			rect = Rect2(area.position / screen * view, area.size / screen * view)
	return rect
