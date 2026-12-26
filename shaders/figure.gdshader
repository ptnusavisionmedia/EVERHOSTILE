shader_type spatial;
render_mode unshaded;
// Besi dan kayu: warna rata dari vertex atau tekstur dengan cahaya bertingkat.
#include "arena.gdshaderinc"

uniform sampler2D tex_c : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float tile = 0.0;
uniform float rim = 0.0;

varying vec3 warm;
varying vec2 lamp;      // x arah bulan, y terhalang atau tidak
varying vec3 at;
varying vec3 face;
varying vec3 tint;
varying float far;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 lit = arena_at(p.xz);
	lit.r *= clamp(1.2 - p.y * 0.2, 0.0, 1.0);
	lamp = vec2(dot(n, p.x > 100.0 ? MOON_DIR : vec3(0.351, 0.682, 0.642)), lit.g);
	warm = WARM * lit.r * 0.9 + flash_at(p);
	at = VERTEX;
	face = abs(NORMAL);
	tint = tile > 0.0 ? vec3(1.0) : COLOR.rgb;
	far = beyond(p);
}

void fragment() {
	vec3 col = tint;
	if (tile > 0.0) {
		vec2 uv = face.y > max(face.x, face.z) ? at.xz : (face.x > face.z ? at.zy : at.xy);
		col *= texture(tex_c, uv * tile).rgb;
	}
	float edge = rim_of(clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0));
	ALBEDO = mix(col * (SHADE + MOON * steps3(lamp.x) * lamp.y + warm) + vec3(0.10, 0.12, 0.26) * edge, NIGHT, far);
}
