shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Semburan laras dan hantaman model Blender (tools/blender/vfx.py): mekar cepat, lalu larut.
// INSTANCE_CUSTOM: x = umur (0..1), y = putaran acak. COLOR.a = nyala.

varying vec3 at;
varying float age;

void vertex() {
	age = INSTANCE_CUSTOM.x;
	at = VERTEX;
	float left = 1.0 - age;
	float open = 1.0 - left * left * left;
	float a = INSTANCE_CUSTOM.y;
	mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	// Ledakan tepat di depan mata tidak boleh memenuhi layar: lebarnya dibatasi menurut jarak.
	float far = length(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
	float fit = min(1.0, 0.24 * far / max(length(MODEL_MATRIX[0].xyz), 0.01));
	VERTEX = vec3(turn * VERTEX.xy, VERTEX.z) * mix(0.30, 1.0, open) * fit;
	NORMAL = vec3(turn * NORMAL.xy, NORMAL.z);
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 low = vec4(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)));
	i.z += 1.0;
	vec4 high = vec4(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)));
	vec4 m = mix(low, high, f.z);
	return mix(mix(m.x, m.y, f.x), mix(m.z, m.w, f.x), f.y);
}

void fragment() {
	float gone = (age - 0.35) / 0.65;
	if (gone > 0.0 && noise(at * 9.0) < gone * 1.05) {
		discard;
	}
	vec3 n = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 solid = COLOR.rgb * (0.55 + 0.75 * facing) + vec3(0.12, 0.16, 0.22) * (1.0 - facing);
	vec3 glow = COLOR.rgb * (0.95 + 0.35 * facing) + vec3(0.45) * facing * facing * (1.0 - age);
	ALBEDO = mix(solid, glow, COLOR.a);
}
