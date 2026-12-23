// Cahaya peta yang sudah dipanggang (tools/bake_arena.gd).
// arena_light: R = cahaya hangat lentera/jendela, G = sinar bulan (0 = di dalam bayangan), B = celah gelap.
// Semua shader arena "unshaded": bulan, lentera, dan kilatan tembakan dihitung di sini,
// sebagian besar per titik sudut, jadi biaya per piksel sangat kecil.
uniform sampler2D arena_light : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D detail_map : filter_linear_mipmap, repeat_enable;

// Kilatan tembakan terakhir: posisi dunia dan kekuatan (diisi scripts/effects.gd).
global uniform vec4 flash_a;
global uniform vec4 flash_b;

const vec2 ARENA_POS = vec2(180.0, 0.0);
const vec2 ARENA_SIZE = vec2(96.0, 84.0);
const vec3 WARM = vec3(1.0, 0.50, 0.17);
const vec3 NIGHT = vec3(0.007, 0.011, 0.022);
// Sama dengan lampu bulan di scripts/cemetery.gd dan ambient di scripts/game.gd.
const vec3 MOON_DIR = vec3(0.6496, 0.6428, -0.4059);
const vec3 MOON = vec3(0.60, 0.74, 1.12);
const vec3 SHADE = vec3(0.115, 0.155, 0.300);

vec3 arena_at(vec2 xz) {
	vec2 uv = (xz - ARENA_POS) / ARENA_SIZE + 0.5;
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	return mix(vec3(0.0, 1.0, 1.0), textureLod(arena_light, uv, 0.0).rgb, inside.x * inside.y);
}

float flash_one(vec4 f, vec3 p) {
	vec3 d = f.xyz - p;
	float fall = clamp(1.0 - dot(d, d) / 30.0, 0.0, 1.0);
	return f.w * fall * fall * fall;
}

vec3 flash_at(vec3 p) {
	return vec3(1.0, 0.456, 0.102) * (flash_one(flash_a, p) + flash_one(flash_b, p));
}

// Di luar tembok makin gelap sampai menyatu dengan malam.
float beyond(vec3 p) {
	vec2 d = max(abs(p.xz - ARENA_POS) - vec2(30.5, 24.5), 0.0);
	return clamp(length(d) / 11.0, 0.0, 1.0);
}
