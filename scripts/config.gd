class_name Cfg
extends RefCounted
## Satu sumber konfigurasi: senjata, musuh, harga dan rumus wave.

const PROTOCOL := 2
const BUILD := "0.2.0"
const PORT := 24580
const MAX_PLAYERS := 8

const COUNTDOWN_LONG := 20.0
const COUNTDOWN_SHORT := 5.0
const PREPARE_TIME := 10.0
const SHOP_TIME := 20.0
const RESULTS_TIME := 12.0

const DOWN_TIME := 30.0
const REVIVE_TIME := 4.0
const REVIVE_RANGE := 1.8
const HIT_INVULN := 0.4
const REVIVE_INVULN := 2.0
const EQUIP_TIME := 0.25

const WALK_SPEED := 4.2
const SPRINT_SPEED := 6.0
const ADS_SPEED := 3.0
const CRAWL_SPEED := 0.9
const ACCEL := 24.0
const DECEL := 30.0

const WEAPONS := {
	"knife": {"name": "Pisau", "damage": 45, "pellets": 1, "range": 1.5, "cooldown": 0.45, "auto": true, "price": 0, "head": 1.0, "ads_fov": 70.0},
	"pistol": {"name": "Pistol", "damage": 34, "pellets": 1, "range": 75.0, "cooldown": 0.115, "auto": true, "price": 0, "head": 2.0, "ads_fov": 62.0},
	"shotgun": {"name": "Shotgun", "damage": 16, "pellets": 8, "range": 18.0, "cooldown": 0.33, "auto": true, "price": 400, "head": 1.5, "ads_fov": 65.0},
	"rifle": {"name": "Rifle", "damage": 27, "pellets": 1, "range": 75.0, "cooldown": 0.065, "auto": true, "price": 1200, "head": 2.0, "ads_fov": 55.0},
	"minigun": {"name": "Minigun", "damage": 32, "pellets": 1, "range": 75.0, "cooldown": 0.045, "auto": true, "price": 3000, "head": 1.5, "ads_fov": 60.0},
}

const ENEMIES := {
	"walker": {"name": "Imp", "hp": 60, "speed": 2.4, "damage": 15, "windup": 0.5, "cooldown": 1.6, "cash": 25, "radius": 0.35},
	"runner": {"name": "Anjing Neraka", "hp": 40, "speed": 5.1, "damage": 10, "windup": 0.35, "cooldown": 1.2, "cash": 35, "radius": 0.32},
	"armored": {"name": "Ksatria Neraka", "hp": 130, "speed": 2.1, "damage": 25, "windup": 0.7, "cooldown": 2.0, "cash": 50, "radius": 0.4},
	"crusher": {"name": "Raja Iblis", "hp": 800, "speed": 2.7, "damage": 40, "windup": 1.5, "cooldown": 4.0, "cash": 250, "radius": 0.55},
}

const ATTACK_RANGE := 1.2
const CRUSHER_RADIUS := 3.0

## Urutan item di toko.
## Tahap senjata: dibeli berurutan dengan koin kapan saja saat bermain.
const TIERS := ["pistol", "shotgun", "rifle", "minigun"]
const SHOP := ["heal", "upgrade1", "upgrade2"]
const PRICES := {"heal": 100, "upgrade1": 600, "upgrade2": 1200}
const ITEM_NAMES := {"heal": "Pulihkan 40 HP", "upgrade1": "Upgrade I (+20% damage)", "upgrade2": "Upgrade II (+40% total)"}
const ITEM_INFO := {"heal": "Menambah 40 HP, maksimal 100.", "upgrade1": "Damage semua senjata api +20%.", "upgrade2": "Damage semua senjata api total +40%. Butuh Upgrade I."}


static func wave_regular(w: int, p: int) -> int:
	# Makin jauh wavenya, tambahannya makin besar: W1 12, W5 38, W10 79, W20 186 (solo).
	@warning_ignore("integer_division")
	var solo: int = 12 + 6 * (w - 1) + (w - 1) * (w - 1) / 6
	return int(ceil(solo * (1.0 + 0.5 * (p - 1)) - 0.000001))


static func wave_proportions(w: int) -> Vector2i:
	## (persen runner, persen armored)
	if w >= 30:
		return Vector2i(30, 20)
	if w >= 20:
		return Vector2i(25, 15)
	if w >= 10:
		return Vector2i(20, 10)
	if w >= 5:
		return Vector2i(20, 0)
	return Vector2i(0, 0)


static func wave_composition(w: int, p: int) -> Dictionary:
	var n := wave_regular(w, p)
	var pct := wave_proportions(w)
	@warning_ignore("integer_division")
	var r: int = n * pct.x / 100
	@warning_ignore("integer_division")
	var a: int = n * pct.y / 100
	return {"walker": n - r - a, "runner": r, "armored": a, "crusher": 1 if w % 10 == 0 else 0}


static func wave_queue(w: int, p: int, rng: RandomNumberGenerator) -> Array:
	var comp := wave_composition(w, p)
	var list: Array = []
	for type in ["walker", "runner", "armored"]:
		for i in comp[type]:
			list.append(type)
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = list[i]
		list[i] = list[j]
		list[j] = t
	if comp["crusher"] > 0:
		list.insert(int(ceil(list.size() / 3.0)), "crusher")
	return list


static func alive_cap(w: int, p: int) -> int:
	return mini(20 + 4 * (p - 1) + 3 * (w - 1), 56)


static func spawn_interval(w: int, p: int) -> float:
	return maxf(0.09, 0.8 * pow(0.87, w - 1) / (1.0 + 0.25 * (p - 1)))


## Jumlah iblis yang keluar sekaligus: 2 di awal, tambah 1 tiap 3 wave, paling banyak 6.
static func spawn_batch(w: int) -> int:
	@warning_ignore("integer_division")
	return mini(2 + (w - 1) / 3, 6)


static func enemy_hp(type: String, w: int, p: int) -> int:
	if type == "crusher":
		return int(round(800.0 * (1.0 + 0.6 * (p - 1)) * w / 10.0))
	return int(round(ENEMIES[type]["hp"] * (1.0 + 0.025 * (w - 1))))


static func wave_bonus(w: int) -> int:
	return mini(150 + 10 * w, 400)


static func upgrade_factor(level: int) -> float:
	return [1.0, 1.2, 1.4][clampi(level, 0, 2)]


static func distance_factor(weapon: String, dist: float) -> float:
	if weapon != "shotgun":
		return 1.0 if dist <= float(WEAPONS[weapon]["range"]) else 0.0
	if dist <= 5.4:
		return 1.0
	if dist > 18.0:
		return 0.0
	return lerpf(1.0, 0.3, (dist - 5.4) / (18.0 - 5.4))


## Damage satu pelet, belum dibulatkan. part = "head" | "torso".
static func pellet_damage(weapon: String, level: int, dist: float, part: String, type: String) -> float:
	var d: float = WEAPONS[weapon]["damage"]
	if weapon != "knife":
		d *= upgrade_factor(level)
		d *= distance_factor(weapon, dist)
	if part == "head":
		d *= float(WEAPONS[weapon]["head"])
	elif type == "armored":
		d *= 0.65
	return d


static func is_better_record(completed: int, active_ms: int, best: Dictionary) -> bool:
	if completed != int(best.get("completed", 0)):
		return completed > int(best.get("completed", 0))
	return active_ms > int(best.get("active_ms", 0))
