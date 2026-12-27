class_name ProfileStore
extends RefCounted
## Profil lokal JSON: rekor, token undead, senjata yang dibeli, dan pengaturan. Tidak menyimpan data pertandingan.

const VERSION := 1
## Profil lama menabung koin untuk senjata Arkana; koin itu ditukar sekali menjadi token.
const OLD_COINS := 30
const OLD_BLADE := 130         # token pengganti Pedang Bulan yang sudah dibeli

var path := "user://profile.json"
var data := {}
var status := ""          # kunci teks Txt untuk pemain bila ada masalah
var read_only := false    # berkas dari versi lebih baru tidak ditimpa
var dirty := false


static func defaults() -> Dictionary:
	return {
		"version": VERSION,
		"best_solo": {"completed": 0, "active_ms": 0},
		"best_coop": {"completed": 0, "active_ms": 0},
		"tokens": 0,
		"demon_tokens": 0,
		"owned": [],
		"settings": {
			"look_sensitivity": 1.0, "ads_sensitivity": 0.7, "fov": 75.0, "cam_distance": 20.0, "camera_view": "top", "master": 0.8, "music": 0.4,
			"effects": 0.8, "camera_shake": 0.5, "reduce_flashes": false, "touch_layout": {},
			"touch_opacity": 0.6, "left_handed": false, "preset": "seimbang", "ui_scale": 1.0,
			"high_contrast": false, "tap_revive": false, "hold_ads": false,
			"left_fire": false, "force_touch": false, "player_name": "Operator",
			"language": "id", "map": "graveyard", "loadout": "classic_pistol", "arsenal": Cfg.arsenal({}),
		},
	}


func load_profile() -> void:
	data = defaults()
	status = ""
	read_only = false
	if not FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			_apply(_read(path + ".bak"))
		return
	var parsed = _read(path)
	if parsed == null:
		DirAccess.copy_absolute(path, path + ".rusak")
		status = "profile.broken"
		_apply(_read(path + ".bak"))
		return
	if int(parsed.get("version", 0)) > VERSION:
		read_only = true
		status = "profile.newer"
	_apply(parsed)


func _read(file: String):
	if not FileAccess.file_exists(file):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file)) != OK:
		return null
	if not (json.data is Dictionary) or not json.data.has("version"):
		return null
	return json.data


func _apply(src) -> void:
	if not (src is Dictionary):
		return
	for key in ["best_solo", "best_coop"]:
		var best = src.get(key)
		if best is Dictionary:
			data[key] = {"completed": maxi(0, int(_num(best.get("completed"), 0))), "active_ms": maxi(0, int(_num(best.get("active_ms"), 0)))}
	if not src.has("tokens") and src.has("coins"):
		src = _from_coins(src)
	data["tokens"] = clampi(int(_num(src.get("tokens"), 0)), 0, 999999999)
	data["demon_tokens"] = clampi(int(_num(src.get("demon_tokens"), 0)), 0, 999999999)
	data["owned"] = []
	if src.get("owned") is Array:
		for id in src["owned"]:
			if id is String and Cfg.WEAPONS.has(id) and Cfg.cost(id) > 0 and not data["owned"].has(id):
				data["owned"].append(id)
	var settings = src.get("settings")
	if settings is Dictionary:
		for key in data["settings"]:
			var current = data["settings"][key]
			var value = settings.get(key)
			if current is float and (value is float or value is int):
				data["settings"][key] = float(value)
			elif value != null and typeof(value) == typeof(current):
				data["settings"][key] = value
	var s: Dictionary = data["settings"]
	if not Txt.LANGS.has(s["language"]):
		s["language"] = "id"
	if not Look.MAPS.has(s["map"]):
		s["map"] = "graveyard"
	s["arsenal"] = Cfg.arsenal(s["arsenal"])
	for slot in Cfg.TIERS:
		if not owns(s["arsenal"][slot]):
			s["arsenal"][slot] = Cfg.weapon_id(Cfg.STARTER, slot)
	if not Cfg.WEAPONS.has(s["loadout"]) or not owns(s["loadout"]):
		s["loadout"] = "classic_pistol"
	s["arsenal"][Cfg.kind(s["loadout"])] = s["loadout"]
	s["look_sensitivity"] = clampf(s["look_sensitivity"], 0.1, 3.0)
	s["ads_sensitivity"] = clampf(s["ads_sensitivity"], 0.1, 3.0)
	if not s["camera_view"] in ["top", "fps"]:
		s["camera_view"] = "top"
	s["fov"] = clampf(s["fov"], 60.0, 100.0)
	s["cam_distance"] = clampf(s["cam_distance"], 14.0, 28.0)
	s["ui_scale"] = clampf(s["ui_scale"], 0.8, 1.4)
	s["touch_opacity"] = clampf(s["touch_opacity"], 0.2, 1.0)
	for key in ["master", "music", "effects", "camera_shake"]:
		s[key] = clampf(s[key], 0.0, 1.0)


## Profil sebelum ada token: senjata Arkana yang sudah dibeli menjadi senjata Undead tahap yang sama.
func _from_coins(old: Dictionary) -> Dictionary:
	var src: Dictionary = old.duplicate(true)
	@warning_ignore("integer_division")
	src["tokens"] = maxi(0, int(_num(src.get("coins"), 0))) / OLD_COINS
	if src.get("owned") is Array:
		if src["owned"].has("arcane_knife"):
			src["tokens"] += OLD_BLADE
		src["owned"] = src["owned"].map(_renamed)
	var s = src.get("settings")
	if s is Dictionary:
		s["loadout"] = _renamed(s.get("loadout"))
		if s.get("arsenal") is Dictionary:
			for slot in s["arsenal"]:
				s["arsenal"][slot] = _renamed(s["arsenal"][slot])
	return src


func _renamed(id):
	return id.replace("arcane_", "undead_") if id is String else id


func owns(id: String) -> bool:
	return not Cfg.soon(id) and (Cfg.cost(id) == 0 or data["owned"].has(id))


## Beli senjata dengan token zombie atau token iblis (Cfg.currency). Dikembalikan bila profil gagal disimpan.
func buy(id: String) -> bool:
	if not Cfg.WEAPONS.has(id) or Cfg.soon(id) or owns(id) or data[Cfg.currency(id)] < Cfg.cost(id):
		return false
	var purse := Cfg.currency(id)
	data[purse] -= Cfg.cost(id)
	data["owned"].append(id)
	if save():
		return true
	data[purse] += Cfg.cost(id)
	data["owned"].erase(id)
	return false


func _num(value, fallback: float) -> float:
	return float(value) if (value is float or value is int) else fallback


## Tulis sementara, baca ulang, baru ganti profil sambil menjaga cadangan.
func save() -> bool:
	if read_only:
		return false
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		dirty = true
		status = "profile.unsaved"
		return false
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	if _read(tmp) == null:
		dirty = true
		status = "profile.unsaved"
		return false
	if _read(path) != null:
		DirAccess.copy_absolute(path, path + ".bak")
	if DirAccess.rename_absolute(tmp, path) != OK:
		dirty = true
		status = "profile.unsaved"
		return false
	dirty = false
	status = ""
	return true


## Mengembalikan true bila rekor baru.
func submit(category: String, completed: int, active_ms: int) -> bool:
	var key := "best_coop" if category == "coop" else "best_solo"
	if not Cfg.is_better_record(completed, active_ms, data[key]):
		return false
	data[key] = {"completed": completed, "active_ms": active_ms}
	save()
	return true
