shader_type spatial;
// Senjata laut di lobby: memakai lampu dan pantulan langit.
#include "relic.gdshaderinc"
#include "relic_motion.gdshaderinc"

uniform sampler2D detail_map : filter_linear_mipmap, repeat_enable;

varying vec3 at;
varying vec3 face;

void vertex() {
	// Tekstur memakai letak diam supaya tidak meluncur di permukaan.
	at = VERTEX;
	face = abs(NORMAL);
	relic_move(VERTEX, NORMAL, CUSTOM0, CUSTOM1, CUSTOM2);
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec2 uv = box_uv(at, face);
	vec3 d = texture(detail_map, uv * 2.4).rgb;
	float fine = texture(detail_map, uv * 7.0).r;
	float kind = UV.y;
	float metal = 1.0 - min(1.0, abs(abs(kind) - 0.5) * 2.0);
	float pearl = max(0.0, kind - 0.5) * 2.0;
	// Relief halus dari tekstur, tanpa peta normal tambahan.
	float h = (d.r + fine * 0.6 - d.b * 0.7) * mix(0.0011, 0.0002, pearl) * (kind < -0.1 ? 0.22 : 1.0);
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX);
	vec3 r1 = cross(py, NORMAL), r2 = cross(NORMAL, px);
	float area = dot(px, r1);
	vec3 slope = sign(area) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(area) * NORMAL - slope);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 col = relic_color(COLOR.rgb, kind, d);
	col *= mix(vec3(1.0), nacre(facing, d.g) * 1.1, pearl);
	float glow = COLOR.a;
	float flow = texture(detail_map, uv * 1.6 + vec2(TIME * 0.05, TIME * 0.02)).g;
	ALBEDO = col * (1.0 - glow * 0.92);
	METALLIC = metal * 0.85;
	ROUGHNESS = clamp(UV.x + (fine - 0.5) * 0.25, 0.08, 1.0);
	vec3 mirror = reflect(-VIEW, NORMAL);
	float rim = pow(1.0 - facing, 5.0);
	vec3 shine = mix(vec3(0.045), col, metal) + (1.0 - ROUGHNESS) * rim * 0.5;
	float sharp = 1.0 - ROUGHNESS * 0.72;
	EMISSION = relic_glow(COLOR.rgb, kind, facing, flow) * glow
		+ (shine * studio(mirror, ROUGHNESS) * sharp * mix(0.9, 1.7, metal) + col * (0.10 + 0.10 * NORMAL.y)) * (1.0 - glow);
}
