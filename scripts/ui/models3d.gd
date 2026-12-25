class_name Models3D
extends RefCounted
## Model senjata dan prajurit. Dibuat di Blender: tools/blender/.

const Kit := preload("res://scripts/ui/model_kit.gd")



static var _baked := {}

## Titik genggam tangan kanan dan kiri pada tiap senjata (ruang lokal).
const GRIPS := {
	"pistol": [Vector3(0.0, -0.11, 0.15), Vector3(-0.012, -0.145, 0.135)],
	"rifle": [Vector3(0.0, -0.12, 0.175), Vector3(0.0, -0.055, -0.36)],
	"shotgun": [Vector3(0.0, -0.1, 0.2), Vector3(0.0, -0.075, -0.38)],
	"knife": [Vector3(0.0, -0.005, 0.14), Vector3.ZERO],
	"minigun": [Vector3(0.0, -0.12, 0.3), Vector3(0.0, 0.135, -0.02)],
}


## Laras mengarah ke -Z, titik pusat di tengah senjata.
static func weapon(id: String) -> Node3D:
	var out := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = weapon_mesh(id)
	out.add_child(mi)
	return out


## Model rinci untuk lobby. Dibuat di Blender lewat tools/blender/build_weapons.py.
static func weapon_mesh(id: String) -> ArrayMesh:
	return _load_weapon(id, SeaWeapons.lobby_material())


## Model ringan untuk arena, bentuk dan warnanya sama.
static func weapon_arena_mesh(id: String) -> ArrayMesh:
	return _load_weapon(id + "_arena", SeaWeapons.arena_material())


static func _load_weapon(file: String, material: Material) -> ArrayMesh:
	if not _baked.has(file):
		var mesh: ArrayMesh = load("res://assets/weapons/%s.res" % file)
		mesh.surface_set_material(0, material)
		_baked[file] = mesh
	return _baked[file]


## Prajurit (tools/blender/soldier.py): "soldier" rinci, "soldier_arena" ringan, "soldier_hands" lengan saja.
static func soldier_mesh(file: String) -> ArrayMesh:
	if not _baked.has(file):
		_baked[file] = load("res://assets/soldier/%s.res" % file)
	return _baked[file]


static var _muzzles := {}


## Ujung laras dalam ruang lokal prajurit (pose membidik).
static func muzzle_local(weapon_id: String) -> Vector3:
	if _muzzles.has(weapon_id):
		return _muzzles[weapon_id]
	var out := Vector3(0.1, 1.2, -0.7)
	if Cfg.kind(weapon_id) != "knife":
		out = SoldierRig.pose_of(SoldierRig.AIM, Cfg.kind(weapon_id)) * muzzle_tip(weapon_id)
	_muzzles[weapon_id] = out
	return out


## Ujung laras (atau bilah) dalam ruang senjata itu sendiri.
static func muzzle_tip(weapon_id: String) -> Vector3:
	var height: float = {"pistol": 0.062, "shotgun": 0.03, "rifle": 0.02}.get(Cfg.kind(weapon_id), 0.0)
	return Vector3(0, height, weapon_arena_mesh(weapon_id).get_aabb().position.z)
