// Cahaya peta yang sudah dipanggang (tools/bake_arena.gd).
// arena_light: R = cahaya hangat lentera/jendela, G = sinar bulan (0 = di dalam bayangan), B = celah gelap.
uniform sampler2D arena_light : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D detail_map : filter_linear_mipmap, repeat_enable;

const vec2 ARENA_POS = vec2(180.0, 0.0);
const vec2 ARENA_SIZE = vec2(96.0, 84.0);
const vec3 WARM = vec3(1.0, 0.50, 0.17);
const vec3 NIGHT = vec3(0.007, 0.011, 0.022);

varying vec3 wpos;
varying float moon;
varying float gloss;

vec3 arena_at(vec2 xz) {
	vec2 uv = (xz - ARENA_POS) / ARENA_SIZE + 0.5;
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	return mix(vec3(0.0, 1.0, 1.0), textureLod(arena_light, uv, 0.0).rgb, inside.x * inside.y);
}

bool in_arena() {
	return wpos.x > 100.0;
}

// Kabut tipis yang merayap di tanah.
float mist_at(vec3 p, float time) {
	float a = texture(detail_map, p.xz * 0.021 + vec2(time * 0.006, time * 0.002)).g;
	float b = texture(detail_map, p.xz * 0.047 - vec2(time * 0.004, -time * 0.007)).g;
	return smoothstep(0.42, 0.95, a * 0.6 + b * 0.55) * clamp(1.0 - p.y * 1.6, 0.0, 1.0) * 0.42;
}

// Di luar tembok makin gelap sampai menyatu dengan malam.
float beyond(vec3 p) {
	vec2 d = max(abs(p.xz - ARENA_POS) - vec2(30.5, 24.5), 0.0);
	return in_arena() ? clamp(length(d) / 11.0, 0.0, 1.0) : 0.0;
}
