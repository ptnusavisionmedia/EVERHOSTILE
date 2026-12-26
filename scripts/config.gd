class_name Cfg
extends RefCounted
## Satu sumber konfigurasi: senjata, musuh, harga dan rumus wave.

const PROTOCOL := 10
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

## Tiga keluarga senjata dengan lima kelas yang sama. Id = keluarga + "_" + kelas; senjata
## laut memakai nama kelasnya saja. "cost" = harga di lobby memakai koin tabungan.
const WEAPONS := {
	"knife": {"damage": 45, "pellets": 1, "range": 1.5, "cooldown": 0.45, "auto": true, "price": 0, "head": 1.0, "ads_fov": 70.0},
	"pistol": {"damage": 34, "pellets": 1, "range": 75.0, "cooldown": 0.115, "auto": true, "price": 0, "head": 2.0, "ads_fov": 62.0},
	"shotgun": {"damage": 16, "pellets": 8, "range": 18.0, "cooldown": 0.33, "auto": true, "price": 400, "head": 1.5, "ads_fov": 65.0},
	"rifle": {"damage": 27, "pellets": 1, "range": 75.0, "cooldown": 0.065, "auto": true, "price": 1200, "head": 2.0, "ads_fov": 55.0},
	"minigun": {"damage": 32, "pellets": 1, "range": 75.0, "cooldown": 0.045, "auto": true, "price": 3000, "head": 1.5, "ads_fov": 60.0},
	"classic_knife": {"damage": 45, "pellets": 1, "range": 1.5, "cooldown": 0.45, "auto": true, "price": 0, "head": 1.0, "ads_fov": 70.0},
	"classic_pistol": {"damage": 34, "pellets": 1, "range": 75.0, "cooldown": 0.115, "auto": true, "price": 0, "head": 2.0, "ads_fov": 62.0},
	"classic_shotgun": {"damage": 16, "pellets": 8, "range": 18.0, "cooldown": 0.33, "auto": true, "price": 400, "head": 1.5, "ads_fov": 65.0},
	"classic_rifle": {"damage": 27, "pellets": 1, "range": 75.0, "cooldown": 0.065, "auto": true, "price": 1200, "head": 2.0, "ads_fov": 55.0},
	"classic_minigun": {"damage": 32, "pellets": 1, "range": 75.0, "cooldown": 0.045, "auto": true, "price": 3000, "head": 1.5, "ads_fov": 60.0},
	"arcane_knife": {"damage": 65, "pellets": 1, "range": 2.0, "cooldown": 0.42, "auto": true, "price": 0, "head": 1.0, "ads_fov": 70.0, "cost": 4000},
	"arcane_pistol": {"damage": 42, "pellets": 1, "range": 75.0, "cooldown": 0.115, "auto": true, "price": 0, "head": 2.0, "ads_fov": 62.0, "cost": 6000},
	"arcane_shotgun": {"damage": 18, "pellets": 9, "range": 20.0, "cooldown": 0.33, "auto": true, "price": 400, "head": 1.5, "ads_fov": 65.0, "cost": 12000},
	"arcane_rifle": {"damage": 34, "pellets": 1, "range": 75.0, "cooldown": 0.065, "auto": true, "price": 1200, "head": 2.0, "ads_fov": 55.0, "cost": 20000},
	"arcane_minigun": {"damage": 40, "pellets": 1, "range": 75.0, "cooldown": 0.045, "auto": true, "price": 3000, "head": 1.5, "ads_fov": 60.0, "cost": 30000},
}
const FAMILIES := ["classic", "sea", "arcane"]

const ENEMIES := {
	"walker": {"hp": 30, "speed": 3.2, "damage": 15, "windup": 0.3, "cooldown": 1.3, "cash": 6, "radius": 0.35},
	"runner": {"hp": 24, "speed": 5.4, "damage": 10, "windup": 0.22, "cooldown": 1.0, "cash": 8, "radius": 0.32},
	"armored": {"hp": 80, "speed": 2.8, "damage": 25, "windup": 0.45, "cooldown": 1.7, "cash": 12, "radius": 0.4},
	"crusher": {"hp": 480, "speed": 3.0, "damage": 40, "windup": 1.2, "cooldown": 3.2, "cash": 100, "radius": 0.55},
}

const ATTACK_RANGE := 1.2
const CRUSHER_RADIUS := 3.0

## Urutan item di toko.
## Tahap senjata: dibeli berurutan dengan koin kapan saja saat bermain.
## Skill senjata tahap 4. `by`: "shots" = tembakan, "kills" = zombie yang dibunuh senjata itu.
const SKILLS := {
	"classic_minigun": {"key": "rockets", "by": "shots", "need": 150, "count": 6, "damage": 110, "radius": 2.6},
	"minigun": {"key": "kraken", "by": "kills", "need": 18, "count": 6, "damage": 28, "slam": 130, "radius": 4.5},
	"arcane_minigun": {"key": "souls", "by": "kills", "need": 15, "count": 8, "damage": 130, "radius": 1.7},
}
const SKILL_RANGE := 17.0
const SKILL_CONE := 0.80        # cos sudut ke arah tembak: sekitar 37 derajat ke tiap sisi

const TIERS := ["pistol", "shotgun", "rifle", "minigun"]
const SLOTS := ["pistol", "shotgun", "rifle", "minigun", "knife"]
const SHOP := ["heal", "upgrade1", "upgrade2"]
const PRICES := {"heal": 100, "upgrade1": 600, "upgrade2": 1200}


## Kelas senjata: pistol, shotgun, rifle, minigun, atau knife.
static func kind(id: String) -> String:
	return id.get_slice("_", id.get_slice_count("_") - 1)


static func family(id: String) -> String:
	return id.get_slice("_", 0) if id.contains("_") else "sea"


static func weapon_id(from_family: String, slot: String) -> String:
	return slot if from_family == "sea" else from_family + "_" + slot


static func cost(id: String) -> int:
	return int(WEAPONS[id].get("cost", 0))


## Senjata yang dibawa untuk tiap kelas; pilihan yang tidak sah kembali ke bawaan.
static func arsenal(choice: Dictionary) -> Dictionary:
	var out := {}
	for slot in SLOTS:
		var id = choice.get(slot, slot)
		out[slot] = id if id is String and WEAPONS.has(id) and kind(id) == slot else slot
	return out


static func wave_regular(w: int, p: int) -> int:
	# Makin jauh wavenya, tambahannya makin besar: W1 30, W5 98, W10 205, W20 495 (solo).
	@warning_ignore("integer_division")
	var solo: int = 30 + 15 * (w - 1) + (w - 1) * (w - 1) / 2
	return int(ceil(solo * (1.0 + 0.5 * (p - 1)) - 0.000001))


static func wave_proportions(w: int) -> Vector2i:
	## (persen runner, persen armored)
	if w <= 1:
		return Vector2i(0, 0)
	return Vector2i(mini(45, 6 * (w - 1)), clampi(2 * (w - 5), 0, 20))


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
	return mini(30 + 4 * (p - 1) + 5 * (w - 1), 64)


static func spawn_interval(w: int, p: int) -> float:
	return maxf(0.05, 0.3 * pow(0.86, w - 1) / (1.0 + 0.25 * (p - 1)))


## Jumlah zombie yang keluar sekaligus: 3 di awal, tambah 1 tiap 2 wave, paling banyak 8.
static func spawn_batch(w: int) -> int:
	@warning_ignore("integer_division")
	return mini(3 + (w - 1) / 2, 8)


## Kecepatan jalan naik 3% tiap wave sampai batasnya. Pemain berjalan 4,2 dan berlari 6: Warga kalah cepat dari
## pemain yang berjalan sampai wave 11 dan selalu bisa ditinggal lari; Pelari hanya di wave awal.
static func enemy_speed(type: String, w: int) -> float:
	var top: float = {"walker": 5.0, "runner": 7.5, "armored": 4.4, "crusher": 4.6}[type]
	return minf(top, ENEMIES[type]["speed"] * (1.0 + 0.03 * (w - 1)))


## Ancang-ancang serangan 3% lebih singkat tiap wave, paling cepat separuhnya.
static func enemy_windup(type: String, w: int) -> float:
	return ENEMIES[type]["windup"] * maxf(0.5, pow(0.97, w - 1))


static func enemy_hp(type: String, w: int, p: int) -> int:
	if type == "crusher":
		return int(round(ENEMIES[type]["hp"] * (1.0 + 0.6 * (p - 1)) * w / 10.0))
	return int(round(ENEMIES[type]["hp"] * (1.0 + 0.025 * (w - 1))))


static func wave_bonus(w: int) -> int:
	return mini(150 + 10 * w, 400)


static func upgrade_factor(level: int) -> float:
	return [1.0, 1.2, 1.4][clampi(level, 0, 2)]


static func distance_factor(weapon: String, dist: float) -> float:
	var reach: float = WEAPONS[weapon]["range"]
	if dist > reach:
		return 0.0
	if kind(weapon) != "shotgun" or dist <= reach * 0.3:
		return 1.0
	return lerpf(1.0, 0.3, (dist / reach - 0.3) / 0.7)


## Peluru menembus zombie: tiap zombie yang ditembus mengurangi damage 15%, paling rendah separuh.
const PIERCE_KEEP := 0.85
const PIERCE_LOWEST := 0.5
const PIERCE_MAX := 12


static func pierce_factor(passed: int) -> float:
	return maxf(PIERCE_LOWEST, pow(PIERCE_KEEP, passed))


## Peluru pengejar untuk bidikan manual: tembakan yang meleset berbelok ke zombie di dekat garis tembak,
## sampai sekitar 25 derajat. Belokan tidak pernah kena kepala. Auto aim mengunci zombienya langsung.
const SEEK_RANGE := 38.0
const SEEK_EDGE := 0.6         # meter dari tengah badan, berlaku di jarak berapa pun
const SEEK_SLOPE := 0.4        # tambahan meter per meter jarak
const SEEK_MAX := 6.0
const SEEK_TAIL := 6.0         # sisa jalur lurus setelah mengenai sasaran
const MINIGUN_SPREAD := 1.2    # derajat


static func seek_reach(along: float) -> float:
	return minf(SEEK_MAX, SEEK_EDGE + SEEK_SLOPE * along)


## Damage satu pelet, belum dibulatkan. part = "head" | "torso".
static func pellet_damage(weapon: String, level: int, dist: float, part: String, type: String) -> float:
	var d: float = WEAPONS[weapon]["damage"]
	if kind(weapon) != "knife":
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
