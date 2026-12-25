shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
// Petir dalam satu bidang: garis patah-patah yang berubah bentuk beberapa kali selama hidupnya.

// Bidangnya berputar pada sumbu kilat supaya selalu menghadap kamera.
void vertex() {
	vec3 axis = MODEL_MATRIX[2].xyz;
	vec3 at = MODEL_MATRIX[3].xyz + axis * (UV.y - 0.5);
	vec3 eye = CAMERA_POSITION_WORLD - at;
	vec3 side = normalize(cross(eye, axis) + vec3(0.0, 0.0, 0.00001));
	VERTEX = at + side * (UV.x - 0.5) * length(MODEL_MATRIX[0].xyz) * clamp(length(eye) / 9.0, 0.12, 1.0);
}

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

float kink(float t, float seed) {
	float i = floor(t);
	return mix(hash(i + seed), hash(i + 1.0 + seed), fract(t)) - 0.5;
}

void fragment() {
	float along = UV.y;
	float seed = floor(TIME * 30.0) * 7.31 + floor(NODE_POSITION_WORLD.x);
	float pin = smoothstep(0.0, 0.08, along) * smoothstep(1.0, 0.94, along);
	float x = UV.x * 2.0 - 1.0;
	float main = x - (kink(along * 11.0, seed) * 0.9 + kink(along * 29.0, seed + 5.0) * 0.35) * pin;
	float fork = x - (kink(along * 7.0, seed + 19.0) * 1.7) * pin;
	float glow = exp(-abs(main) * 7.0) * 0.75 + exp(-abs(fork) * 16.0) * 0.35;
	float core = smoothstep(0.12, 0.03, abs(main));
	float edge = smoothstep(1.0, 0.75, abs(x));
	ALBEDO = (COLOR.rgb * glow + vec3(0.85, 0.94, 1.0) * core) * COLOR.a * edge;
}
