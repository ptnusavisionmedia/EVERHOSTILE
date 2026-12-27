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
// Palet kartun: senja ungu, bulan biru muda, lentera jingga. Peta Neraka menggantinya lewat Look.set_map.
uniform vec3 warm_tone = vec3(1.0, 0.50, 0.13);
uniform vec3 night_tone = vec3(0.135, 0.075, 0.290);
uniform vec3 moon_tone = vec3(0.46, 0.52, 0.38);
uniform vec3 shade_tone = vec3(0.50, 0.45, 0.70);
#define WARM warm_tone
#define NIGHT night_tone
#define MOON moon_tone
#define SHADE shade_tone
const vec3 INK = vec3(0.070, 0.030, 0.140);
// Sama dengan lampu bulan di scripts/cemetery.gd.
const vec3 MOON_DIR = vec3(0.6496, 0.6428, -0.4059);
// Perender ini menghitung langsung di ruang warna layar: angka di sini = warna yang terlihat,
// jadi warna vertex dan tekstur tidak perlu diubah ke ruang linear.

// Cahaya bertingkat: gelap, sedang, terang, dengan batas yang tegas.
float steps3(float x) {
	return 0.55 * smoothstep(0.10, 0.16, x) + 0.45 * smoothstep(0.52, 0.58, x);
}

// Kolam cahaya lentera: tiga lingkaran bertingkat.
float pool(float x) {
	return 0.34 * smoothstep(0.050, 0.085, x) + 0.33 * smoothstep(0.17, 0.215, x) + 0.33 * smoothstep(0.42, 0.48, x);
}

// Tepi bentuk yang menyala, sempit dan tegas.
float rim_of(float facing) {
	return smoothstep(0.56, 0.64, 1.0 - facing);
}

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
	return vec3(0.10, 0.56, 1.0) * (flash_one(flash_a, p) + flash_one(flash_b, p));
}

// Di luar tembok makin gelap sampai menyatu dengan malam.
float beyond(vec3 p) {
	vec2 d = max(abs(p.xz - ARENA_POS) - vec2(30.5, 24.5), 0.0);
	return p.x < 100.0 ? 0.0 : clamp(length(d) / 11.0, 0.0, 1.0);
}
